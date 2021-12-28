CREATE PROCEDURE stage.sp_Interface_Activision_C07_ADP_COBRA
		(
			@intEmployersID as int, 
			@intJobsID 		as int
		)


AS


/******************************************************************
Purpose :	This Proc will pull new hires data for xxxxx

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		11/01/2005

History:	Thuy Bui		11/01/2005		Created

			Thuy Bui				04/07/2006	TD #335, Latest comments

			Thuy Bui				04/28/2006	Document Revision # 2006.11
												Created By: Eric Vaughn
												On: 4/27/2006
												Details: Updated field # 4 in the Dependent record and field #4 in 
												the Participant record to leave blank when dependent does not have 
												an SSN.  The old logic used to create an SSN based on the 
												Subscriber’s SSN and a sequence number should not be used and is 
												marked out now.
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 957
SET		@intJobsID 		= 778

exec 	dbo.sp_Interface_Activision_C07_ADP_COBRA 	@intEmployersID, 
													@intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(500)

DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE	@intTableRecordIDMed	int
DECLARE	@intTableRecordIDDent	int
DECLARE	@intTableRecordIDFSA	int
DECLARE	@intTableRecordIDOth	int
DECLARE	@intTableRecordIDVis	int
DECLARE	@intTableRecordIDEAP	int

DECLARE @varSQL					varchar(8000)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intLogLoadID		int
	
	SET 	@intEmployersID 	= 957
	SET 	@intJobsID 			= 778
	SET		@intLogLoadID		= -1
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
		SET		@intError = 1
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
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
-- Get previsous header's FileNumber value
DECLARE	@cFileNumber	char(3)

SELECT	@cFileNumber = [FileNumber]
FROM	DataOutActivisionC07ADPCOBRAHeader
WHERE	[mapJobsID] = @intJobsID

IF @cFileNumber IS NULL
	SET @cFileNumber = '001'
ELSE
	SET @cFileNumber = RIGHT('000' + CAST(CAST(@cFileNumber AS int) + 2 AS varchar), 3)
	

EXEC sp_br_DeleteTablesForJob				@intEmployersID, 
											@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  				@intJobsID, 
											DEFAULT, 
											@varLSServerName 		OUTPUT, 
											@varLSDatabaseName 		OUTPUT, 
											@intLSCurrentDatabase 	OUTPUT, 
											@intLSServerAddressesID OUTPUT


exec sp_Util_AddLinkedServer_WithReturn 	@intEmployersID,
											@intJobsID,
											@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables			@intEmployersID, 
											@intJobsID,
											@varLSPrefix,
											@intCampusEmployersID 	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables			@intEmployersID, 
											@intJobsID,
											@intLogLoadID,
											@varLSPrefix,
											@intNextYearMode,
											@intCampusEmployersID


--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables					@intEmployersID,
											@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_Activision_C07_ADP_COBRA	@intEmployersID, 
											@intJobsID,
											@intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Sharon Sneed <ssneed>, 3/1/2006:  Currently the only fix we need to 
		make is to remove the non-alpha characters in the name fields.  
		New ISD updated to LAN version 2006.06.  
*************************************************************************/
DECLARE @vcSelect 		varchar(1000)
DECLARE	@vcInvalidChar	varchar(255)
DECLARE	@iListLen		int
DECLARE	@iCharPos		int
DECLARE	@iPrintOnly		int


SET @vcInvalidChar = '`~!@#$%^&*()-_+=[{]}|\;:"<,>.?/'
SET @iListLen = LEN(@vcInvalidChar)
SET @iCharPos = 1
SET @iPrintOnly = 0

WHILE @iCharPos <= @iListLen
	BEGIN
		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRABen'''	+ ', ' +
												'''FirstName'''						+ ', ''' +
												SUBSTRING(@vcInvalidChar, @iCharPos, 1) + ''', '''', 0
			'

		IF @iPrintOnly = 1
			PRINT (@vcSelect)
		ELSE
			EXEC(@vcSelect)


		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRABen'''	+ ', ' +
												'''LastName'''						+ ', ''' +
												SUBSTRING(@vcInvalidChar, @iCharPos, 1) + ''', '''', 0
			'

		IF @iPrintOnly = 1
			PRINT (@vcSelect)
		ELSE
			EXEC(@vcSelect)


		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRABen'''	+ ', ' +
												'''MiddleInitial'''						+ ', ''' +
												SUBSTRING(@vcInvalidChar, @iCharPos, 1) + ''', '''', 0
			'

		IF @iPrintOnly = 1
			PRINT (@vcSelect)
		ELSE
			EXEC(@vcSelect)


		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRABen'''	+ ', ' +
												'''Address1'''						+ ', ''' +
												SUBSTRING(@vcInvalidChar, @iCharPos, 1) + ''', '''', 0
			'

		IF @iPrintOnly = 1
			PRINT (@vcSelect)
		ELSE
			EXEC(@vcSelect)


		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRABen'''	+ ', ' +
												'''Address2'''						+ ', ''' +
												SUBSTRING(@vcInvalidChar, @iCharPos, 1) + ''', '''', 0
			'

		IF @iPrintOnly = 1
			PRINT (@vcSelect)
		ELSE
			EXEC(@vcSelect)


		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRADep'''	+ ', ' +
												'''FirstName'''						+ ', ''' +
												SUBSTRING(@vcInvalidChar, @iCharPos, 1) + ''', '''', 0
			'

		IF @iPrintOnly = 1
			PRINT (@vcSelect)
		ELSE
			EXEC(@vcSelect)


		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRADep'''	+ ', ' +
												'''LastName'''						+ ', ''' +
												SUBSTRING(@vcInvalidChar, @iCharPos, 1) + ''', '''', 0
			'

		IF @iPrintOnly = 1
			PRINT (@vcSelect)
		ELSE
			EXEC(@vcSelect)


		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRADep'''	+ ', ' +
												'''MiddleInitial'''						+ ', ''' +
												SUBSTRING(@vcInvalidChar, @iCharPos, 1) + ''', '''', 0
			'

		IF @iPrintOnly = 1
			PRINT (@vcSelect)
		ELSE
			EXEC(@vcSelect)


		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRADep'''	+ ', ' +
												'''Address1'''						+ ', ''' +
												SUBSTRING(@vcInvalidChar, @iCharPos, 1) + ''', '''', 0
			'

		IF @iPrintOnly = 1
			PRINT (@vcSelect)
		ELSE
			EXEC(@vcSelect)


		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRADep'''	+ ', ' +
												'''Address2'''						+ ', ''' +
												SUBSTRING(@vcInvalidChar, @iCharPos, 1) + ''', '''', 0
			'

		IF @iPrintOnly = 1
			PRINT (@vcSelect)
		ELSE
			EXEC(@vcSelect)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 13

				GOTO ERRORHANDLER
			END


	   SET	@iCharPos = @iCharPos + 1
	END


UPDATE	DO
SET		[Address2] = 'Num' + DO.[Address2]
FROM	DataOutActivisionC07ADPCOBRABen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(DO.[Address2]))) = 1


UPDATE	DO
SET		[Address2] = 'Num' + DO.[Address2]
FROM	DataOutActivisionC07ADPCOBRADep AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(DO.[Address2]))) = 1


UPDATE	DO
SET		[DependentSSN] = 
			CASE [DependentSSN]
				WHEN '111-11-1111' THEN NULL
				WHEN '222-22-2222' THEN NULL
				WHEN '333-33-3333' THEN NULL
				WHEN '444-44-4444' THEN NULL
				WHEN '555-55-5555' THEN NULL
				WHEN '666-66-6666' THEN NULL
				WHEN '777-77-7777' THEN NULL
				WHEN '888-88-8888' THEN NULL
				WHEN '999-99-9999' THEN NULL
				WHEN '000-00-0000' THEN NULL
				ELSE DO.[DependentSSN]
			END
FROM	DataOutActivisionC07ADPCOBRADep AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentSSN] IS NOT NULL


UPDATE	DO
SET		[ParticipantSSN] = 
			CASE [ParticipantSSN]
				WHEN '111-11-1111' THEN NULL
				WHEN '222-22-2222' THEN NULL
				WHEN '333-33-3333' THEN NULL
				WHEN '444-44-4444' THEN NULL
				WHEN '555-55-5555' THEN NULL
				WHEN '666-66-6666' THEN NULL
				WHEN '777-77-7777' THEN NULL
				WHEN '888-88-8888' THEN NULL
				WHEN '999-99-9999' THEN NULL
				WHEN '000-00-0000' THEN NULL
				ELSE DO.[ParticipantSSN]
			END
FROM	DataOutActivisionC07ADPCOBRAPart AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ParticipantSSN] IS NOT NULL


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'DateofBirth', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'COBRAQualifyingEventDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRADep', 	'DateofBirth', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAAWaitPeriodStartDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAACoverageStartDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAACoverageEndDate',		112


/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/
IF @intTestMode = 0
	BEGIN
		-- Mark Participant Records in Campus
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID					=	@intEmployersID,
									@intJobsID						=	@intJobsID,
									@varDOTableName 				= 	'DataOutActivisionC07ADPCOBRAPart',
									@intCOBRAProducts 				= 	5,
									@varAryCOBRARecordIDFieldNames 	= 	'TableRecordIDMed,TableRecordIDDent,TableRecordIDVis,TableRecordIDFSA,TableRecordIDEAP',
									@varErrorFlagFieldName 			= 	'ErrorFlag'
	END


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut_COBRA	@intEmployersID			=	@intEmployersID, 
								@intJobsID				=	@intJobsID,
								@intTestMode			=	@intTestMode,
								@intLogHistory			= 	1,
								@intLogErrorsToArchive 	= 	1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/*************************************************************************
HEADER / TRAILER

DataOutActivisionC07ADPCOBRAHeader.FileNumber 
	begins w/ "001" and increment by 2 each time we send a file
*************************************************************************/
-- Clean out old data
DELETE
FROM	DataOutActivisionC07ADPCOBRAHeader
WHERE	[mapJobsID] = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutActivisionC07ADPCOBRAHeader --
************************************************************/
INSERT	INTO DataOutActivisionC07ADPCOBRAHeader
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[EmployerID],
		[FileNumber],
		[FileCreationDate],
		[EDTVersion],
		[Filler],
		[Terminator],
		[AdditionalInformation],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'H',                                                   -- [RecordType]
				'21710',                                                   -- [EmployerID]
				@cFileNumber,                                                   -- [FileNumber]
				CONVERT(varchar, GETDATE(), 112),                                             -- [FileCreationDate]
				'4.1',                                                   -- [EDTVersion]
				NULL,                                                       -- [Filler]
				'X',                                                   -- [Terminator]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


--Purge the data for the load
DELETE
FROM	DataOutActivisionC07ADPCOBRATrailer
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutActivisionC07ADPCOBRATrailer --
************************************************************/
DECLARE	@iRowCount	int
DECLARE	@iBenCount	int
DECLARE	@iDepCount	int
DECLARE	@iCovCount	int
DECLARE	@iParCount	int

SELECT	@iBenCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRABen
WHERE	[mapJobsID] = @intJobsID


SELECT	@iDepCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRADep
WHERE	[mapJobsID] = @intJobsID


SELECT	@iCovCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRACov
WHERE	[mapJobsID] = @intJobsID


SELECT	@iParCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRAPart
WHERE	[mapJobsID] = @intJobsID


SET		@iRowCount = @iBenCount + @iDepCount + @iCovCount + @iParCount


INSERT	INTO DataOutActivisionC07ADPCOBRATrailer
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[EmployerID],
		[RowCount],
		[BeneficiaryRecordCount],
		[DependentRecordCount],
		[CoverageRecordCount],
		[ParticipantRecordCount],
		[Filler],
		[Terminator],
		[AdditionalInformation],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'T',                                                   -- [RecordType]
				'21710',                                                   -- [EmployerID]
				CAST(@iRowCount AS varchar),                                                     -- [RowCount]
				CAST(@iBenCount AS varchar),                                       -- [BeneficiaryRecordCount]
				CAST(@iDepCount AS varchar),                                         -- [DependentRecordCount]
				CAST(@iCovCount AS varchar),                                          -- [CoverageRecordCount]
				CAST(@iParCount AS varchar),                                       -- [ParticipantRecordCount]
				NULL,                                                       -- [Filler]
				'X',                                                   -- [Terminator]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = @cFileNumber
WHERE 	mapJobsID = @intJobsID


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAHeader', 'FileCreationDate', 112


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_DATAOUT_Activision_C07_ADP_COBRA.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
