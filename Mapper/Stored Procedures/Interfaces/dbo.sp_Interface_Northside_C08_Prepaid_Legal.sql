CREATE PROCEDURE stage.sp_Interface_Northside_C08_Prepaid_Legal
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Northside_C04_ColeVision Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			10/25/2002

History:	R.Collins			08/24/2005	Removed TRUNC. and replaced with Delete from

			Thuy Bui			02/23/2006	Per Justin Sharp, Electronic Process Consultant, Pre-Paid Legal Services, Inc. 
											The file's trailer total should not include the header or trailer in the count.

Notes:		

Sample:

exec 	sp_Interface_Northside_C08_Prepaid_Legal 24, 240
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

DECLARE @varJobType				varchar(20)
DECLARE @intCountParticipant	int
DECLARE @intCountDependent		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= 240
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
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID


--Move the Data from Campus to ... Tables
exec sp_dt_Out_MapperCampusToMapper	@intEmployersID,
									@intJobsID,
									@intPersons = 1,
									@intPersonCoverage = 1,
									@intDependents = 1,
									@intDependentCoverage = 1


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_Northside_C8_Prepaid_Legal	@intEmployersID, 
											@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant'
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalDependent'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_BAFF_Coverage_Options_Standard	@intEmployersID, 
														@intJobsID, 
														@intTestMode, 
														@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE FROM DataOutPLICC011PrepaidLegalHeader
	
--JobType

--Insert the New Header
INSERT INTO DataOutPLICC011PrepaidLegalHeader(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[FileDate],
	[TransmitterName]
	-- [Filler],
	-- [ErrorFlag],
	-- [ActionFlag] 
	)
	VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		GETDATE(),
		'Northside ISD'
		)

/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE FROM DataOutPLICC011PrepaidLegalTrailer

--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutPLICC011PrepaidLegalParticipant
WHERE 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag = 0)

SELECT 	@intCountDependent = ISNULL(Count(*), 0)
FROM 	DataOutPLICC011PrepaidLegalDependent
WHERE 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag = 0)

--Insert the new Trailer
INSERT 	INTO DataOutPLICC011PrepaidLegalTrailer
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[FileDate],
		[TransmitterName],
		[CountOfRecords]
		-- [Filler],
		-- [ErrorFlag],
		-- [ActionFlag] 
		)
VALUES	(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'T',
		GETDATE(),
		'Northside ISD',
		@intCountParticipant + @intCountDependent	--	 + 2
		)


IF @@ERROR != 0 
	BEGIN
	SET		@intError = 11
	GOTO 	ERRORHANDLER
	END

/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- Get Work Phone Extension
UPDATE 	DataOutPLICC011PrepaidLegalParticipant
SET 	WorkPhoneExtension = SUBSTRING(WorkPhone, 
										CHARINDEX(' ', WorkPhone, 1) + 1, 
										Len(WorkPhone) - CHARINDEX(' ', WorkPhone, 1) + 1)
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

-- Strip out dashes in fields
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 	'HomePhone', 	'-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 	'WorkPhone', 	'-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 	'MemberNumber', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 	'MemberNumber', '-', NULL

--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'CoverageEffectiveDate', 20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'DateOfBirth', 20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'DateOfBirth', 20

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalHeader', 'FileDate', 20

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalTrailer', 'FileDate', 20


--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

-- Blank out AgentofRecord field
UPDATE	DO
SET		[AgentOfRecord] = NULL
FROM	DataOutPLICC011PrepaidLegalParticipant AS DO
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		[AgentOfRecord] IS NOT NULL


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-- Check Required fields

-- Employee
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'RecordType'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'LastName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'FirstName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'Address'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'City'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'State'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'PostalCode'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'MemberNumber'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'DateOfBirth'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'HomePhone'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'GroupNumber'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'AgentOfRecord'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'CoverageType'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'RecordType'

-- Dependent
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'RecordType'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'MemberNumber'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'LastName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'FirstName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'DateOfBirth'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'RelationshipID'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'RecordType'


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID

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
