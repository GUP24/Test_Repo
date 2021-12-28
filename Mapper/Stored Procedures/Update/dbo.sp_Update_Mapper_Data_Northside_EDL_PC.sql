CREATE PROCEDURE stage.sp_Update_Mapper_Data_Northside_EDL_PC
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		10/07/2003

History:	Hung Bui		10/07/2003		Created

			R.Collins		08/24/2005		Modified
			Replaced Trunc. with Delete From per TD #4018

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Northside_EDL_PC 24, 410
*******************************************************************/

SET NOCOUNT ON

DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @intErrNo				int
DECLARE @intError				int

DECLARE @cCF					char(1)

DECLARE @vcMsg					varchar(255)
DECLARE @vcSql					varchar(3000)

DECLARE @varSPMapperData	varchar(255)

SET @cCF = 'S'		-- S for Synchronization with Campus


/*							
DECLARE	@intEmployersID 		int,
		@intJobsID 			int,
		@intFileLoadLogID		int,
		@varLSPrefix			varchar(500),
		@intNextYearMode		int,
		@intCampusEmployersID	int

SELECT	@intEmployersID 		= 24,
		@intJobsID 			= 410,
		@intFileLoadLogID 		= -1,
		@varLSPrefix 			= '[10.25.146.10].[V50_Campus].[dbo].',
		@intNextYearMode 		= 0,
		@intCampusEmployersID 	= 4
*/


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intErrNo = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intErrNo = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intErrNo = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables		@intEmployersID, 
										@intJobsID,
										@varLSPrefix,
										@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intErrNo = 6
		GOTO 	ERRORHANDLER
	END
	

/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables		@intEmployersID, 
										@intJobsID,
										@intLogLoadID,
										@varLSPrefix,
										@intNextYearMode,
										@intCampusEmployersID


/*************************************************************************
		Copy data from BAFFInEmployeeCoverage to ArchiveBAFFInEmployeeCoverage 
*************************************************************************/
DELETE
FROM	ArchiveBAFFInEmployeeCoverage
WHERE	[mapJobsID] = @intJobsID


INSERT	INTO ArchiveBAFFInEmployeeCoverage
SELECT	*
FROM	BAFFInEmployeeCoverage


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_conversion_BAFF						@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-- Need to customize this
EXEC sp_EditCheck_NISD_EDL					@intEmployersID, @intJobsID


/*************************************************************************
BUSINESS RULES
*************************************************************************/
EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID


-- Clean out the table first
DELETE FROM DataOrphanRecord

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
DELETE FROM Persons50
DELETE FROM PersonCOBCoverage50
DELETE FROM PersonInfoValue50
DELETE FROM PersonOrgDateValue50
DELETE FROM PersonOrgValue50
DELETE FROM PersonSalaryIllustration50
DELETE FROM PersonSalaryValue50
DELETE FROM PersonAdditionalInfo50
DELETE FROM NextYearSalaries50

exec sp_populate_PersonCoverage_EDL			@intEmployersID, @intJobsID

DELETE FROM PendingPersCoverage50
DELETE FROM Dependents50
DELETE FROM DependentsAdditionalInfo50
DELETE FROM AppDependentCoverage50
DELETE FROM DependentCOBCoverage50
DELETE FROM BeneficiaryCoveragePercents50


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


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Update CoverageCostChangeDate.'
			WHEN 2 THEN 'Error There was a Problem Update TaxFlag.'
			WHEN 3 THEN 'Error There was a Problem Inserting EC record for Product 24 and 26.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
