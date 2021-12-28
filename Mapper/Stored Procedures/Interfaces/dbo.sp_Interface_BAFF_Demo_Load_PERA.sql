CREATE PROCEDURE stage.sp_Interface_BAFF_Demo_Load_PERA	(@intEmployersID 	as int,
														@intJobsID 			as int)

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
			Thuy Bui		03/17/2005		sp_update_MapperData is now calling out side of BASyncData50.DLL

			Nathan Johnson	04/01/2005		Modified
											Created new Interface SP based on template, added code to set the LOADate/LOAReturn date 
											per TD #3664.
			Thuy Bui		04/13/2005		Per TD #3772:
											If person comes in as 4 and is 4 in Campus, then the LOA should not be updated.
			Thuy Bui		05/25/2005		QB #240 - Version 2005.06
											Remove edit checks: sp_ec_IllogicalDateCondition_HireDate_RetireDate & PersonStatus_Retire_Active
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
CONVERSION
*************************************************************************/
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 			'EmployersLocationName'
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment', 	'EmployersLocationName'


EXEC sp_conversion_BAFF						@intEmployersID, @intJobsID, @intLogLoadID




/******************************************************************
Per TD #3664:
	- If a member's PersonStatusId changes from 14 (Active) to 4 (Inactive),
	  then populate the LOA date with the file send date.
	- If a member's PersonStatusId change from 4 (Inactive) to 14 (Active),
	  then populate the LOA Return date with the file send date.
*******************************************************************/
UPDATE	EM
SET		[LeaveofAbsenceDate] = convert(varchar, getdate(), 101)
FROM	BAFFInEmployees AS EM
		INNER JOIN PersonsCampus AS P	ON 	P.[mapJobsID] 	= 	EM.[mapJobsID]
										AND	P.[SSN] 		= 	EM.[SSN]
										AND	P.[eePersonStatusID] = 14
WHERE	EM.[mapJobsID] = @intJobsID
AND		EM.[PersonStatusID] = 4
AND		EM.[LeaveofAbsenceDate] IS NULL


UPDATE	EM
SET		[LeaveofAbsenceDate] 		= 	P.[LeaveofAbsenceDate],
		[LeaveofAbsenceReturnDate] 	= 	convert(varchar, getdate(), 101)
FROM	BAFFInEmployees AS EM
		INNER JOIN PersonsCampus AS P	ON 	P.[mapJobsID] 	= 	EM.[mapJobsID]
										AND	P.[SSN] 		= 	EM.[SSN]
										AND	P.[eePersonStatusID] = 4
WHERE	EM.[mapJobsID] = @intJobsID
AND		EM.[PersonStatusID] = 14
AND		EM.[LeaveofAbsenceReturnDate] IS NULL


/******************************************************************
Per TD #3772:
		If person comes in as 4 and is 4 in Campus, then the LOA should not be updated.
*******************************************************************/
UPDATE	EM
SET		[LeaveofAbsenceDate] = P.[LeaveofAbsenceDate]
FROM	BAFFInEmployees AS EM
		INNER JOIN PersonsCampus AS P	ON 	P.[mapJobsID] 	= 	EM.[mapJobsID]
										AND	P.[SSN] 		= 	EM.[SSN]
										AND	P.[eePersonStatusID] = 4
										AND	ISNULL(P.[LeaveofAbsenceDate], '') 	!= 	ISNULL(EM.[LeaveofAbsenceDate], '')
WHERE	EM.[mapJobsID] = @intJobsID
AND		EM.[PersonStatusID] = 4


/*************************************************************************
EDIT CHECKS
*************************************************************************/
EXEC sp_EditCheck_BAFF						@intEmployersID, @intJobsID


EXEC sp_ec_PERA_Death_Status				@intEmployersID, @intJobsID, 'BAFFInEmployees'


/*************************************************************************
		Remove edit checks: sp_ec_IllogicalDateCondition_HireDate_RetireDate 
		& PersonStatus_Retire_Active
*************************************************************************/
DECLARE @intmapErrorCodesID		int


SELECT	@intmapErrorCodesID 	= 	[mapErrorCodesID]
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim([StoredProcedure]))) = 'sp_ec_IllogicalDateCondition_HireDate_RetireDate'


IF ISNULL(@intmapErrorCodesID, 0) > 0
	BEGIN
		UPDATE	E
		SET		[ErrorFlag] = NULL
		FROM	BAFFInEmployees AS E
		WHERE	E.[mapJobsID] = @intJobsID
		AND		ISNULL(E.[ErrorFlag], 0) = @intmapErrorCodesID


		DELETE 	
		FROM	mapErrors
		WHERE 	[mapJobsID] 		= 	@intJobsID
		AND		[mapErrorCodesID]	=	@intmapErrorCodesID
	END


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
exec sp_populate_PremiumPayment				@intEmployersID, @intJobsID, 0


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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
