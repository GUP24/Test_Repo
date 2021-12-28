CREATE PROCEDURE stage.sp_Interface_BAFF_Demo_Load_MKI	(
																@intEmployersID 	as int,
																@intJobsID 			as int
															)

AS

/******************************************************************
Purpose :   This store procedure is use to load a standard BAFF Demograpic changes inbound data

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		06/04/2002

History:	Hung Bui		06/24/2002		Created		
			Thuy Bui		08/13/2004		Added edit check code so that we can load coverage information
			Thuy Bui		12/31/2004		Added MKI customization
			Thuy Bui		03/17/2005		sp_update_MapperData is now calling out side of BASyncData50.DLL
			R.Collins		08/24/2005		Removed TRUNC. and replaced with Delete from
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int
DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)
DECLARE	@varStaticErrorFileName	varchar(255)

DECLARE	@dteMaxDate				smalldatetime

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = 	65	
	SET @intJobsID = 		625
*/

SET NOCOUNT ON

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
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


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
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT

	
/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
EXEC sp_get_BAFF_Standard_Tables		@intEmployersID, 
										@intJobsID,
										@intLogLoadID,
										@varLSPrefix,
										@intNextYearMode,
										@intCampusEmployersID


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information from CLIENT SPECIFIC TABLES to BAFF TABLES
*************************************************************************/
EXEC [dbo].[sp_Initialize_MKI_Demo_Load_Data]	@intEmployersID,
												@intJobsID,
												@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


/*************************************************************************
		Zip
*************************************************************************/
UPDATE	tn
SET		[Zip] = LEFT([Zip], 5)
FROM	BAFFInEmployees AS tn
WHERE	[mapJobsID] = @intJobsID
AND		[Zip] IS NOT NULL
AND		LEN([Zip]) > 5


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_conversion_BAFF						@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
EDIT CHECKS
*************************************************************************/
EXEC sp_EditCheck_BAFF						@intEmployersID, @intJobsID


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID


-- Clean out the table first
DELETE FROM DataOrphanRecord

EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 		'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 	'ProductsID', 				'OptionsID', 	'SSN', 			'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInDependents', 		'SSN', 			'EmployeeSSN'
EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInEmployeeCoverage', 	'SSN'

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID, 0
exec sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID, 0
exec sp_populate_Dependents 				@intEmployersID, @intJobsID, 0
exec sp_populate_DependentCoverage 			@intEmployersID, @intJobsID, 0
exec sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID, 0


EXEC sp_update_MapperData					@intEmployersID, @intJobsID


/*************************************************************************
UPDATE ERROR TABLE NAME
*************************************************************************/
--Update ErrorTableName
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'StaticErrorFileName', @varStaticErrorFileName OUTPUT
IF 	ISNULL(@varStaticErrorFileName,0) != 1
	BEGIN
		UPDATE 	mapErrorReport
		SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
		WHERE 	mapJobsID = @intJobsID
	END	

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


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a Problem performing the sp_Initialize_MKI_Demo_Load_Data stored procedure.'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			ELSE 'Encountered unknown error!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	SET ANSI_WARNINGS ON
	
	RETURN

go
dba.stagetodbo
go
