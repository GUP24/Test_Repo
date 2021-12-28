/******** File 			-	sp_Interface_Sprint_Census_Load.sql		******** 
 ******** Created By   	- 	Hung Bui									******** 
 ******** Date 			- 	06/16/2003									********/
   
/***************************************************************   
****************************************************************
****************************************************************
MAKE SURE YOU REMOVE ALL THE $ IN THIS TEMPLATE
****************************************************************
****************************************************************
***************************************************************/

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Sprint_Census_Load]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Sprint_Census_Load]
GO

CREATE PROCEDURE [dbo].[sp_Interface_Sprint_Census_Load]	(	@intEmployersID 	as int,
																@intJobsID 			as int)

AS

/******************************************************************
Purpose :   This store procedure is use to load a non standard BAFF Demograpic changes inbound data

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		06/16/2003

History:	Hung Bui		06/16/2003		Created	
			
			R.Collins		08/24/2005		Removed TRUNC. and replaced with Delete from
*******************************************************************/

DECLARE @intLogLoadID			int

DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)

DECLARE @dtFileDateTime 		smalldatetime
DECLARE	@dteMaxDate				smalldatetime

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = 	42
	SET @intJobsID = 		381
	
	EXEC dbo.sp_Interface_Sprint_Census_Load @intEmployersID, @intJobsID
*/

SET NOCOUNT ON

/*************************************************************************
Delete Data From BAFFIn Tables
*************************************************************************/
EXEC dbo.sp_Delete_BAFF_DATAIN_Tables 	


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
SET @dtFileDateTime = GETDATE()

EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, 'SprintH01DATA.TXT', 2450000, @dtFileDateTime, NULL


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
															@inteeDependentStatus		= 1,
															@intEmployerPersonStatus	= 1,
															@intEmployersLocationOption	= 1,
															@intEmployerDependentRelation = 1

	
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information from CLIENT SPECIFIC TABLES to BAFF TABLES
*************************************************************************/
EXEC sp_DATAIN_Sprint_Census_Load	@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
Copy Data From BAFFIn Tables To Error Tables
*************************************************************************/
EXEC sp_copy_BAFFIn40_Tables 		@intEmployersID, @intJobsID


DELETE FROM ArchiveBAFFInEmployees

INSERT	INTO ArchiveBAFFInEmployees
SELECT	*
FROM	BAFFInEmployees
WHERE	mapJobsID = @intJobsID

DELETE FROM ArchiveBAFFInEmployeeCoverage

INSERT	INTO ArchiveBAFFInEmployeeCoverage
SELECT	*
FROM	BAFFInEmployeeCoverage
WHERE	mapJobsID = @intJobsID




/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'BAFFInEmployees'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage'

EXEC sp_conversion_BAFF				@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
EDIT CHECKS
*************************************************************************/
EXEC sp_EditCheck_BAFF				@intEmployersID, @intJobsID

EXEC sp_ec_MonthlyPremGrCost		@intEmployersID, @intJobsID

/*************************************************************************
BUSINESS RULES
*************************************************************************/
EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID


-- Clean out the table first
DELETE FROM DataOrphanRecord

EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'ProductsID', 'OptionsID', 'SSN', 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInDependents', 'SSN', 'EmployeeSSN'
EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInEmployeeCoverage', 'SSN'

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID
exec sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID
exec sp_populate_Dependents 				@intEmployersID, @intJobsID
exec sp_populate_DependentCoverage 			@intEmployersID, @intJobsID
exec sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID


--Temp--
/*
UPDATE	Persons50
SET		ChangeFlag = 'P'
WHERE	mapJobsID = @intJobsID

UPDATE	PersonCOBCoverage50
SET		ChangeFlag = 'P'
WHERE	mapJobsID = @intJobsID

UPDATE	PersonInfoValue50
SET		ChangeFlag = 'P'
WHERE	mapJobsID = @intJobsID

UPDATE	PersonOrgDateValue50
SET		ChangeFlag = 'P'
WHERE	mapJobsID = @intJobsID

UPDATE	PersonOrgValue50
SET		ChangeFlag = 'P'
WHERE	mapJobsID = @intJobsID

UPDATE	PersonSalaryIllustration50
SET		ChangeFlag = 'P'
WHERE	mapJobsID = @intJobsID

UPDATE	PersonSalaryValue50
SET		ChangeFlag = 'S'
WHERE	mapJobsID = @intJobsID

UPDATE	PersonAdditionalInfo50
SET		ChangeFlag = 'S'
WHERE	mapJobsID = @intJobsID

UPDATE	NextYearSalaries50
SET		ChangeFlag = 'S'
WHERE	mapJobsID = @intJobsID
*/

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


/*************************************************************************
CLEAN UP MAPLOGCHANGES TABLE
*************************************************************************/
EXEC sp_del_mapLogChanges	@intEmployersID, @intJobsID


GO