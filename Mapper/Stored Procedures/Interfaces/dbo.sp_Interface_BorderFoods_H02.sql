CREATE PROCEDURE stage.sp_Interface_BorderFoods_H02
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a standard BAFF Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		7/19/2002

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE	@varTableName			varchar(255)


SET	@varTableName = 'DataOutBAFFEmployees'

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 29
	SET 	@intJobsID 			= 317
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
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
	SET		@intError = 3
	GOTO 	ERRORHANDLER
	END

/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
	SET		@intError = 4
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
	SET		@intError = 5
	GOTO 	ERRORHANDLER
	END

/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
--Get the Required Tables for a BAFF PULL
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate 	@intEmployersID, 
															@intJobsID,
															@varLSPrefix,
															@intEmployers 				= 1,
															@intEmployersLocation		= 1,
															@intProducts				= 0,
															@intOptions					= 0,
															@intOrgFieldsValues			= 0,
															@intPayCycleAndCalendar		= 0,
															@intClassesOptions 			= 0,
															@intClasses 				= 0,
															@inteePersonStatus 			= 0,
															@intNegativesOptions 		= 0,
															@inteeCoverageLevels 		= 0,
															@intOptionsCoverageLevels 	= 0,
															@inteeEvents 				= 0,
															@inteeElectionType 			= 0,
															@inteeDependentRelation 	= 0,
															@inteeGender				= 0,
															@inteeMaritalStatus			= 0,
															@inteeSalutation			= 0,
															@inteeDependentStatus		= 0,
															@intEmployerPersonStatus	= 0,
															@intEmployersLocationOption = 0

--Get the Real Campus EmployersID From the Employers Table
SELECT 	@intCampusEmployersID = EmployersID
FROM 	camEmployers
WHERE 	EmployerKey = CAST(@intEmployersID as varchar)

IF @@ERROR != 0 
	BEGIN
	SET		@intError = 6
	GOTO 	ERRORHANDLER
	END

/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
EXEC sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 	@intEmployersID, 
															@intJobsID, 
															@intLogLoadID
--Move the Data from Campus to ...40 Tables
exec sp_dt_Out_MapperCampusToMapper45	@intEmployersID,
										@intJobsID,
										@intPersons 						= 1,
										@intPersonCoverage 					= 0,
										@intDependents 						= 0,
										@intDependentCoverage 				= 0,
										@intBeneficiaryCoveragePercents 	= 0,
										@intPendingPersonCoverage 			= 0,
										@intPersonDependentCobraCoverage	= 0

IF @@ERROR != 0 
	BEGIN
	SET		@intError = 7
	GOTO 	ERRORHANDLER
	END

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_BorderFoods_H02		@intEmployersID, 
									@intJobsID,
									@intLogLoadID
IF @@ERROR != 0 
	BEGIN
	SET		@intError = 8
	GOTO 	ERRORHANDLER
	END

/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'AddressChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DataChangeDate',	1000

IF @@ERROR != 0 
	BEGIN
	SET		@intError = 9
	GOTO 	ERRORHANDLER
	END

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_BorderFoods_H02	@intEmployersID, 
											@intJobsID, 
											@intTestMode, 
											@intLogLoadID

IF @@ERROR != 0 
	BEGIN
	SET		@intError = 10
	GOTO 	ERRORHANDLER
	END


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	

/*
--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/
IF @@ERROR != 0 
	BEGIN
	SET @intError = 1
	GOTO ERRORHANDLER
	END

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
