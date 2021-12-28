CREATE PROCEDURE stage.sp_Interface_ICW_Demo_Load	(	@intEmployersID 	as int,
														@intJobsID 			as int)

AS

/******************************************************************
Purpose :   This store procedure is use to load a standard BAFF Demograpic changes inbound data

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		02/05/2003

History:	Hung Bui		02/05/2003		Created		

			Thuy Bui		04/19/2005		Added call to sp_update_MapperData instead of inside BASyncData50.DLL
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
	SET @intEmployersID = 	25
	SET @intJobsID = 		270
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


/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- Update LeaveOfAbsenceDate to LeaveOfAbsenceReturnDate
-- if LeaveOfAbsenceReturnDate is not null and LeaveOfAbsenceDate is null
UPDATE	E
SET		[LeaveOfAbsenceDate] = [LeaveOfAbsenceReturnDate]
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		[LeaveOfAbsenceReturnDate] IS NOT NULL
AND		[LeaveOfAbsenceDate] IS NULL


/*************************************************************************
EDIT CHECKS
*************************************************************************/
EXEC sp_EditCheck_BAFF						@intEmployersID, @intJobsID


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID
exec sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID
exec sp_populate_Dependents 				@intEmployersID, @intJobsID
exec sp_populate_DependentCoverage 			@intEmployersID, @intJobsID
exec sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID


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
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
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
