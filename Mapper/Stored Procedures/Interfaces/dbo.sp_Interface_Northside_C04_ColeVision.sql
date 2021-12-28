CREATE PROCEDURE stage.sp_Interface_Northside_C04_ColeVision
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

History:	

Notes:		

Sample:

exec 	sp_Interface_Northside_C04_ColeVision 24, 240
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
exec sp_DATAOUT_PLIC_C05_ColeVision	@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail'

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
DELETE 
FROM DataOutPLICC05ColeVisionHeader
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	
--JobType
SET @varJobType = CASE @intTestMode
			WHEN 1 THEN 'TST'
			WHEN 0 THEN 'ENR'
			WHEN 2 THEN 'AUD'
			END

--Insert the New Header
INSERT INTO DataOutPLICC05ColeVisionHeader
		([mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[FileType],
		[SenderName],
		[SenderContact],
		[CreateDate],
		[CreateTime],
		--[EnrollmentEntityID],
		[JobType],
		[FullFileIndicator]
		--[DisenrollAfterFullFileIndicator]
		--[EnrollmentDate],
		--[DisenrollmentDate],
		)
		VALUES
			(@intEmployersID,
			@intJobsID,
			@intLogLoadID,
			'HDR',
			'ENROLL',
			'NISD',
			'Nuchada 650-995-2161',
			CONVERT(varchar, GetDate(), 101),
			CONVERT(varchar, GetDate(), 108),
			--
			@varJobType,
			'Y'
			--'Y'
			)

/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutPLICC05ColeVisionTrailer
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutPLICC05ColeVisionDetail
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag = 0)

--Insert the new Trailer
INSERT INTO DataOutPLICC05ColeVisionTrailer
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[RecordCount])
	VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'TRL',
		@intCountParticipant + 2)


IF @@ERROR != 0 
	BEGIN
	SET		@intError = 11
	GOTO 	ERRORHANDLER
	END

/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'SubscriberSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberSSN'

exec sp_br_Chop_Field		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberAreaCode', 3
exec sp_br_Chop_Field		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberWorkAreaCode', 3


UPDATE 	DataOutPLICC05ColeVisionDetail
SET 	MemberPhone = SUBSTRING(MemberPhone,5,8)
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
	
UPDATE 	DataOutPLICC05ColeVisionDetail
SET 	MemberWorkPhone = SUBSTRING(MemberWorkPhone,5,8)
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

UPDATE 	DataOutPLICC05ColeVisionDetail
SET 	MemberWorkExtension = SUBSTRING(MemberWorkExtension,CHARINDEX(' ',MemberWorkExtension,1) + 1, Len(MemberWorkExtension) - CHARINDEX(' ',MemberWorkExtension,1) + 1)
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberPhone', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberWorkPhone', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberPostalCode', '-', NULL

--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'SubscriberDOB', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberDOB', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'EffectiveDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'DisenrollDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberDeceasedDate', 999

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionHeader', 'CreateDate', 999

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionHeader', 'CreateTime', ':', NULL

--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
--UPDATE 	mapFileCreator
--SET 	FileName = CONVERT(varchar, GetDate(), 112)
--WHERE 	mapJobsID = @intJobsID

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
