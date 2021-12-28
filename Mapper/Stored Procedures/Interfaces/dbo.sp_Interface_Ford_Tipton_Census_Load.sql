/******** File 			-	sp_Interface_Ford_Tipton_Census_Load.sql			******** 
 ******** Created By   	- 	Hung Bui									******** 
 ******** Date 			- 	09/05/2002									********/
   
/***************************************************************   
****************************************************************
****************************************************************
MAKE SURE YOU REMOVE ALL THE $ IN THIS TEMPLATE
****************************************************************
****************************************************************
***************************************************************/

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Ford_Tipton_Census_Load]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Ford_Tipton_Census_Load]
GO

CREATE PROCEDURE [dbo].[sp_Interface_Ford_Tipton_Census_Load]	(	@intEmployersID 	as int,
																	@intJobsID 			as int)

AS

/******************************************************************
Purpose :   This store procedure is use to load a standard BAFF Census inbound data.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		09/05/2002

History:	Hung Bui		09/05/2002		Created		
*******************************************************************/

DECLARE @intLogLoadID			int

DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)

DECLARE	@dteMaxDate				smalldatetime


/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = 	58
	SET @intJobsID = 		18
*/

SET NOCOUNT ON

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
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
	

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
															@inteeDependentRelation 	= 1,
															@inteeGender				= 1,
															@inteeMaritalStatus			= 1,
															@inteeSalutation			= 1,
															@intEmployerPersonStatus	= 1

	
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information from CLIENT SPECIFIC TABLES to BAFF TABLES
*************************************************************************/
-- Put dashes in for SSN
UPDATE	e
SET		SSN = LEFT(SSN, 3) + '-' + SUBSTRING(SSN, 4, 2) + '-' + RIGHT(SSN, 4)
FROM	BAFFInEmployees AS e
WHERE	e.mapEmployersID = @intEmployersID
AND		e.mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(SSN))) = 9

-- Put dashes in for SSN
UPDATE	ec
SET		SSN = LEFT(SSN, 3) + '-' + SUBSTRING(SSN, 4, 2) + '-' + RIGHT(SSN, 4)
FROM	BAFFInEmployeeCoverage AS ec
WHERE	ec.mapEmployersID = @intEmployersID
AND		ec.mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(SSN))) = 9

-- Put dashes in for SSN
UPDATE	d
SET		SSN = LEFT(SSN, 3) + '-' + SUBSTRING(SSN, 4, 2) + '-' + RIGHT(SSN, 4)
FROM	BAFFInDependents AS d
WHERE	d.mapEmployersID = @intEmployersID
AND		d.mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(SSN))) = 9

-- Put dashes in for SSN
UPDATE	d
SET		EmployeeSSN = LEFT(EmployeeSSN, 3) + '-' + SUBSTRING(EmployeeSSN, 4, 2) + '-' + RIGHT(EmployeeSSN, 4)
FROM	BAFFInDependents AS d
WHERE	d.mapEmployersID = @intEmployersID
AND		d.mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(SSN))) = 9

-- Dependent SSN
UPDATE	D
SET		[SSN] = Null
FROM	[BAFFInDependents] AS D
WHERE	D.[mapEmployersID] = @intEmployersID
AND		D.[mapJobsID] = @intJobsID
AND		LTRIM(RTRIM([SSN])) = '000-00-0000'

EXEC sp_copy_BAFFIn40_Tables	@intEmployersID, @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_conversion_BAFF						@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-- HTB, Don't load terminated people
UPDATE	e
SET		ErrorFlag = 1
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		((PersonStatusID = '1') OR (PersonStatusID = 'T'))
AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)

EXEC sp_EditCheck_BAFF						@intEmployersID, @intJobsID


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


RETURN
GO