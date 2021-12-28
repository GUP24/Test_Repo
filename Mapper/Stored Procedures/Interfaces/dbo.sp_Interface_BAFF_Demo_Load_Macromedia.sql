CREATE PROCEDURE stage.sp_Interface_BAFF_Demo_Load_Macromedia	
	(	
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
			Thuy Bui		03/08/2005		Added sp_ec_codecheck_EmployersLocationname_Prior_Conversion
			Thuy Bui		03/11/2005		UnumProvident will compare the status in the file to the status in Campus. 
											If the status in Campus is Leave of Absence, UnumProvident will not update 
											the status in Campus with the status in the file, UnumProvident will not 
											update Leave of Absence Date and Leave of Absence Return Date from the file. 
											If the status in the file is Active or Termination and status in Campus is 
											not Leave of Absence, UnumProvident will update the status in Campus with the 
											status in the file.

											In the H01 file, Macromedia send us status = LOA and Leave of Absence date is 
											null, the record failed the edit check. If the status = LOA, we should ignore 
											status id as well as LOA date, and update the rest of the fields in the 
											record. Since the record failed the edit check, it did not go through this 
											logic. Are there anyways we can workaround this problem?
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
	SET @intEmployersID = 	$		
	SET @intJobsID = 		$	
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
exec sp_get_BAFF_CampusConfigTables		@intEmployersID, 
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
CONVERSION
*************************************************************************/
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 'EmployersLocationName'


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
		Remove LeaveOfAbsenceDate error
*************************************************************************/
UPDATE	tn
SET		[ErrorFlag] = NULL
FROM	BAFFInEmployees AS tn
		INNER JOIN mapErrors AS E	ON	E.[mapJobsID]		=	tn.[mapJobsID]
									AND	E.[mapErrorCodesID]	=	602
									AND	E.[RecordID]		=	tn.[RecordID]
WHERE	tn.[mapJobsID] = @intJobsID


DELETE	E
FROM	mapErrors AS E
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[mapErrorCodesID]	=	602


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
