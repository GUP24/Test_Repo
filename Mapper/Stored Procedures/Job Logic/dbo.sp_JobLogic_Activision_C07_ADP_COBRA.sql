CREATE PROCEDURE stage.sp_JobLogic_Activision_C07_ADP_COBRA
		(
				@intEmployersID  as int,   
				@intJobsID    as int,  
				@intLogLoadID  as int,  
				@intTestMode  as int,  
				@intAuditMode  as int,  
				@intTrackChanges  as int  
		)
AS
/******************************************************************
Purpose :	This Proc will run Job specific logic for the COBRA data feed 
			from Activision to ADP
Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None
Authors	:	Thuy Bui				11/01/2005
History:	Thuy Bui				11/01/2005	Created
			Thuy Bui				04/07/2006	TD #335, Latest comments
			Thuy Bui				04/28/2006	Document Revision # 2006.11
												Created By: Eric Vaughn
												On: 4/27/2006
												Details: Updated field # 4 in the Dependent record and field #4 in 
												the Participant record to leave blank when dependent does not have 
												an SSN.  The old logic used to create an SSN based on the 
												Subscriber's SSN and a sequence number should not be used and is 
												marked out now.
												
			Richard W Collins		05/10/2006	TD #1324 (BAEDI) and ITG #37427
												Document Revision # 2006.12
												Created By: Eric Vaughn
												On: 5/9/2006
												Details: Updated field #23 in the Beneficiary record and field #6 in the Coverage record
												with special logic to handle Domestic Partners.	
												
			Richard W Collins		05/23/2006	TD #1324 (BAEDI) and ITG #37427
												* Converted To DP.NET
												
			Richard W Collins		07/24/2006	TD #922 (BAEDI) and ITG #39198
												* Removed ZeroPad TD #922									
Notes:		
Sample:
DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int
SET 	@intEmployersID		= 957
SET		@intJobsID 			= 778
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0
EXEC 	[dbo].[sp_JobLogic_Activision_C07_ADP_COBRA] 		@intEmployersID, 
															@intJobsID,
															@intLogLoadID,
															@intTestMode,
															@intAuditMode,
															@intTrackChanges
												
												
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int
	SET 	@intEmployersID		= 957
	SET		@intJobsID 			= 778
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/
SET NOCOUNT ON
SET @varStoredProc = 'sp_JobLogic_Activision_C07_ADP_COBRA'
/*************************************************************************
	Get previous header's FileNumber value
*************************************************************************/
DECLARE	@cFileNumber	char(3)
SELECT	@cFileNumber = [FileNumber]
FROM	ArchiveDataOutActivisionC07ADPCOBRAHeader
WHERE	[mapJobsID] = @intJobsID
IF @cFileNumber IS NULL
	SET @cFileNumber = '001'
ELSE
	SET @cFileNumber = RIGHT('000' + CAST(CAST(@cFileNumber AS int) + 2 AS varchar), 3)
	
SET @varLogMsg = 'New File Number = ' + @cFileNumber
						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
	
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_Activision_C07_ADP_COBRA	@intEmployersID, 
											@intJobsID,
											@intLogLoadID
						
SET @varLogMsg = 'DataOut Stored Procedure'
						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
SET @varLogMsg = 'Conversions'
								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
/*************************************************************************
	TD #1324
	Update Beneficiary Record if this is a domestic partner
*************************************************************************/
UPDATE	DO
SET		RelationshiptoEmployee = 'S'
FROM 	DataOutActivisionC07ADPCOBRABen DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[QualifyingEventReason] = '003'
AND		DO.[RelationshiptoEmployee] = 'U'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Beneficiary Record if this is a domestic partner', 1
	
/*************************************************************************
	TD #1324
	Update CoverageClass to 001 if QualifyingEventReason = '003'
	regardless of eeCoverageLevelsID
*************************************************************************/
UPDATE	DOC
SET		CoverageClassID = '001'
FROM 	DataOutActivisionC07ADPCOBRACov DOC
		INNER JOIN DataOutActivisionC07ADPCOBRABen DOB
			ON	DOB.[mapJobsID] 				=	DOC.[mapJobsID]
			AND	DOB.[PersonsID] 				=	DOC.[PersonsID]
			AND	DOB.[QualifyingEventReason]		= 	'003'
WHERE	DOC.[mapJobsID]= @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update CoverageClass to 001 if QualifyingEventReason = 003 regardless of eeCoverageLevelsID', 1
	
	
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Remove the non-alpha characters', 1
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Address2 = Num + DO.[Address2]', 1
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Dependent - Remove test or fake SSN', 1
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Subscriber - Remove test or fake SSN', 1
/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'DateofBirth', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'COBRAQualifyingEventDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRADep', 	'DateofBirth', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAAWaitPeriodStartDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAACoverageStartDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAACoverageEndDate',		112
SET @varLogMsg = 'Business Rules'
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/
/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
IF(@intTestMode = 0)
	BEGIN
	
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID					=	@intEmployersID,
									@intJobsID						=	@intJobsID,
									@varDOTableName 				= 	'DataOutActivisionC07ADPCOBRAPart',
									@intCOBRAProducts 				= 	5,
									@varAryCOBRARecordIDFieldNames 	= 	'TableRecordIDMed,TableRecordIDDent,TableRecordIDVis,TableRecordIDFSA,TableRecordIDEAP',
									@varErrorFlagFieldName 			= 	'ErrorFlag'
	
		SET @varLogMsg = 'Set COBRA Flags Logic'
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
		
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Delete Old Header', 1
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert New Header', 1
--Purge the data for the load
DELETE
FROM	DataOutActivisionC07ADPCOBRATrailer
WHERE	mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Delete Old Trailer', 1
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
				NULL,                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert New Trailer', 1
/*************************************************************************
	Custom Update Filename
*************************************************************************/
UPDATE 	mapFileCreator
SET 	FileName = @cFileNumber
WHERE 	mapJobsID = @intJobsID
SET @varLogMsg = 'Custom Update FileName = ' + cast(@cFileNumber as varchar)
IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
RETURN
ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
			
		END
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)
	RETURN

go
dba.stagetodbo
go
