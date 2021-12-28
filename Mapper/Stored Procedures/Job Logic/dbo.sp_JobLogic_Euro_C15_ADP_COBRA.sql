CREATE PROCEDURE stage.sp_JobLogic_Euro_C15_ADP_COBRA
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
Purpose :	This Proc will run Job specific logic for the COBRA data feed from Euro to ADP

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui				11/01/2005

History:	Thuy Bui				11/01/2005		Created

			Thuy Bui				03/02/2006		TD #525
			
			Richard W Collins		04/18/2006		Rewritten for DP.NET (TD #922 and ITG #33950)
			

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 793
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


exec 	dbo.sp_JobLogic_Euro_C15_ADP_COBRA 		@intEmployersID, 
												@intJobsID,
												@intLogLoadID,
												@intTestMode,
												@intAuditMode,
												@intTrackChanges
												
												
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @vcEmployerID			varchar(12)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 45
	SET		@intJobsID 			= 793
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET	@vcEmployerID = '22010'
SET @varStoredProc = 'sp_JobLogic_Euro_C15_ADP_COBRA'

/*************************************************************************
	Set File Number
*************************************************************************/
DECLARE	@cFileNumber	char(3)

SELECT	@cFileNumber = [FileNumber]
FROM	ArchiveDataOutActivisionC07ADPCOBRAHeader
WHERE	[mapJobsID] = @intJobsID

IF @cFileNumber IS NULL
	SET @cFileNumber = '001'
ELSE
	SET @cFileNumber = RIGHT('000' + CAST(CAST(@cFileNumber AS int) + 2 AS varchar), 3)
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END



/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_Euro_C15_ADP_COBRA	@intEmployersID, 
									@intJobsID,
									@intLogLoadID


SET @varLogMsg = 'sp_DATAOUT_Euro_C15_ADP_COBRA'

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
		PlanID
*************************************************************************/
UPDATE	DOC
SET		[PlanID] = Car.[PlanID]
FROM	DataOutActivisionC07ADPCOBRACov AS DOC
		INNER JOIN DataOutActivisionC07ADPCOBRABen AS DOB	ON	DOB.[mapJobsID]			=	DOC.[mapJobsID]
															AND	DOB.[PersonsMapperID]	=	DOC.[PersonsMapperID]
		INNER JOIN carEuroC15ADPCOBRAPlanID AS Car			ON	Car.[ProductBAFFCode]	=	DOC.[ProductBAFFCode]
															AND	Car.[OptionBAFFCode]	=	DOC.[OptionBAFFCode]
															AND	Car.[EmployerID]		=	DOB.[EmployerID]
WHERE	DOC.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Plan ID Beneficiary', 1

UPDATE	DOP
SET		[PlanID] = Car.[PlanID]
FROM	DataOutActivisionC07ADPCOBRAPart AS DOP
		INNER JOIN DataOutActivisionC07ADPCOBRABen AS DOB	ON	DOB.[mapJobsID]			=	DOP.[mapJobsID]
															AND	DOB.[PersonsMapperID]	=	DOP.[PersonsMapperID]
		INNER JOIN carEuroC15ADPCOBRAPlanID AS Car			ON	Car.[ProductBAFFCode]	=	DOP.[ProductBAFFCode]
															AND	Car.[OptionBAFFCode]	=	DOP.[OptionBAFFCode]
															AND	Car.[EmployerID]		=	DOB.[EmployerID]
WHERE	DOP.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Plan ID Participant', 1

/*************************************************************************
		Sharon Sneed <ssneed>, 3/1/2006:  Currently the only fix we need to 
		make is to remove the non-alpha characters in the name fields.  
		New ISD updated to LAN version 2006.06.  
*************************************************************************/
DECLARE @vcSelect 		varchar(1000)
DECLARE	@vcInvalidChar	varchar(255)
DECLARE	@vcInvalidNumeric	varchar(10)
DECLARE	@iListLen		int
DECLARE	@iCharPos		int
DECLARE	@iPrintOnly		int


SET @vcInvalidChar = '`~!@#$%^&*()-_+=[{]}|\;:"<,>.?/'
SET @vcInvalidNumeric = '0123456789'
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
												'''DataOutActivisionC07ADPCOBRABen'''	+ ', ' +
												'''City'''						+ ', ''' +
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


		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRADep'''	+ ', ' +
												'''City'''						+ ', ''' +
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

		/***************************
			RWC
			Remove Numbers from Name Fields
			Per TD #525
		*****************************/
		SET @vcSelect = 
			'
			EXEC [dbo].[sp_br_ReplaceField]	' + CAST(@intEmployersID AS varchar) 	+ ', ' +
												CAST(@intJobsID AS varchar) 		+ ', ' +
												'''DataOutActivisionC07ADPCOBRABen'''	+ ', ' +
												'''FirstName'''						+ ', ''' +
												SUBSTRING(@vcInvalidNumeric, @iCharPos, 1) + ''', '''', 0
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
												SUBSTRING(@vcInvalidNumeric, @iCharPos, 1) + ''', '''', 0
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
												SUBSTRING(@vcInvalidNumeric, @iCharPos, 1) + ''', '''', 0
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
												SUBSTRING(@vcInvalidNumeric, @iCharPos, 1) + ''', '''', 0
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
												SUBSTRING(@vcInvalidNumeric, @iCharPos, 1) + ''', '''', 0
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
												SUBSTRING(@vcInvalidNumeric, @iCharPos, 1) + ''', '''', 0
			'

		IF @iPrintOnly = 1
			PRINT (@vcSelect)
		ELSE
			EXEC(@vcSelect)
		

	   SET	@iCharPos = @iCharPos + 1
	END
	
SET @varLogMsg = 'Removal of non-alphabetic characters'								
								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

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
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutActivisionC07ADPCOBRAPart',
									@intCOBRAProducts 				= 5,
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMed,TableRecordIDDent,TableRecordIDVis,TableRecordIDFSA,TableRecordIDEAP',
									@varErrorFlagFieldName 			= 'ErrorFlag'
									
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
UPDATE	FC
SET		[FileName] = @cFileNumber
FROM	mapFileCreator AS FC
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Header - FileNumber', 1

-- Clean out old data
DELETE
FROM	DataOutActivisionC07ADPCOBRAHeader
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Header - Cleanup', 1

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
				@vcEmployerID,                                                   -- [EmployerID]
				@cFileNumber,                                                   -- [FileNumber]
				GETDATE(),                                             -- [FileCreationDate]
				'4.1',                                                   -- [EDTVersion]
				NULL,                                                       -- [Filler]
				'X',                                                   -- [Terminator]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Header - Insert Record into DataOutActivisionC07ADPCOBRAHeader', 1

--Purge the data for the load
DELETE
FROM	DataOutActivisionC07ADPCOBRATrailer
WHERE	mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Trailer - Cleanup', 1


/************************************************************
		Fix Header Date Format.
************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAHeader', 	'FileCreationDate', 112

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
AND		[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Trailer - Count of DataOutActivisionC07ADPCOBRABen', 1
	
SELECT	@iDepCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRADep
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Trailer - Count of DataOutActivisionC07ADPCOBRADep', 1
	
SELECT	@iCovCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRACov
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Trailer - Count of DataOutActivisionC07ADPCOBRACov', 1

SELECT	@iParCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRAPart
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Trailer - Count of DataOutActivisionC07ADPCOBRAPart', 1
	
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
				@vcEmployerID,                                                   -- [EmployerID]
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

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Trailer - Insert record into DataOutActivisionC07ADPCOBRATrailer', 1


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
