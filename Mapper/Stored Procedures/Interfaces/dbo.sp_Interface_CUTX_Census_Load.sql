/******** File 			-	sp_Interface_CUTX_Census_Load.sql			******** 
 ******** Created By   	- 	Hung Bui									******** 
 ******** Date 			- 	07/01/2002									********/
   
/***************************************************************   
****************************************************************
****************************************************************
MAKE SURE YOU REMOVE ALL THE $ IN THIS TEMPLATE
****************************************************************
****************************************************************
***************************************************************/

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_CUTX_Census_Load]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_CUTX_Census_Load]
GO

CREATE PROCEDURE [dbo].[sp_Interface_CUTX_Census_Load]	(@intEmployersID 	as int,
															@intJobsID 			as int)

WITH ENCRYPTION

AS

/******************************************************************
Purpose :   This Proc is use to load any client data onto Mapper's BAFF tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		07/01/2002

History:	Hung Bui		07/01/2002		Created		
			Hung Bui		07/22/2002		Modified
											Change code to not loading Terminated people
*******************************************************************/

DECLARE @intLogLoadID			int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)

DECLARE @intTestMode			int
DECLARE @intCampusEmployersID	int
DECLARE @intNextYearMode		int

DECLARE @iRuleID				int

DECLARE @vcTableName 			varchar(50)
DECLARE @vcFieldName 			varchar(50)

DECLARE	@dteMaxDate				smalldatetime


/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = $		
	SET @intJobsID = $	
*/

SET NOCOUNT ON

/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
SELECT 	@intTestMode = TestMode, 
		@intNextYearMode = NextYearMode
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, NULL, NULL, NULL, NULL


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  	@intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

IF @intLSCurrentDatabase = 1
	SET @varLSPrefix = ''
ELSE	
	SET @varLSPrefix = '[' + @varLSServerName + '].[' + @varLSDatabaseName + '].[dbo].'
	

/*************************************************************************
GET CAMPUS TABLES

******* YOU NEED TO GET THE TRUE EMPLOYERID FROM CAMPUS TO BE USED WITH CONSOLIDATE **********

*************************************************************************/
EXEC sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@intEmployersID, 
															@intJobsID, 
															@varLSPrefix, 
															@intEmployers 				= 1,
															@intEmployersLocation		= 1,
															@intProducts				= 1,
															@intOptions					= 1,
															@intOrgFieldsValues			= 1,
															@intPayCycleAndCalendar		= 1,
															@intClassesOptions 			= 1,
															@intClasses 				= 1,
															@inteePersonStatus 			= 1,
															@intNegativesOptions 		= 1,
															@inteeCoverageLevels 		= 1,
															@intOptionsCoverageLevels 	= 1,
															@inteeEvents 				= 1,
															@inteeElectionType 			= 1,
															@inteeDependentRelation 	= 1

	
SELECT 	@intCampusEmployersID = EmployersID
FROM 	camEmployers
WHERE 	EmployerKey = CAST(@intEmployersID AS VARCHAR)


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information from CLIENT SPECIFIC TABLES to BAFF TABLES
*************************************************************************/


/*************************************************************************
CONVERSION
*************************************************************************/
-- Get rid of ProductsID 49
DELETE	
FROM	BAFFInEmployeeCoverage
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ProductsID = '49'

-- Get rid of ProductsID 49
DELETE	
FROM	BAFFInDependentCoverage
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ProductsID = '49'

EXEC sp_conversion_BAFF		@intEmployersID, @intJobsID, @intLogLoadID

-- CUTX sent in null values for Volume
UPDATE	ec
SET		Volume = '0'
FROM	BAFFInEmployeeCoverage AS ec
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		Volume IS NULL

-- CUTX sent in null values for MonthlyPremium
UPDATE	ec
SET		MonthlyPremium = '0'
FROM	BAFFInEmployeeCoverage AS ec
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		MonthlyPremium IS NULL


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-- PersonStatusID - Don't load those with status that is not Active ('A'), ('14')
-- HTB, Don't load terminated people
UPDATE	e
SET		ErrorFlag = 1
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		((PersonStatusID = '1') OR (PersonStatusID = 'T'))
AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)

EXEC sp_EditCheck_BAFF		@intEmployersID, @intJobsID


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate

EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'ProductsID', 'OptionsID', 'SSN', 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInDependents', 'SSN', 'EmployeeSSN'
EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInEmployeeCoverage', 'SSN'


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID
exec sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID
exec sp_populate_Dependents 				@intEmployersID, @intJobsID
exec sp_populate_DependentCoverage 			@intEmployersID, @intJobsID
exec sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID


/*************************************************************************
UPDATE ERROR TABLE NAME
*************************************************************************/
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
	

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	

GO