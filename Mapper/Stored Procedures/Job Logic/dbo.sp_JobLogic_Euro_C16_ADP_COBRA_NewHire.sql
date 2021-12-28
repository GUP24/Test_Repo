CREATE PROCEDURE stage.sp_JobLogic_Euro_C16_ADP_COBRA_NewHire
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
Purpose :	This Proc will run Job specific logic for the COBRA New Hire data feed from Euro to ADP

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		04/18/2006

History:	Richard W Collins		02/09/2007	TD #2147 (BAEDI) and ITG #48162

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 794
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_C16_ADP_COBRA_NewHire]	@intEmployersID, 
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


DECLARE @vcEmployerID			varchar(12)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 45
	SET		@intJobsID 			= 794
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET	@vcEmployerID = '22010'

SET @varStoredProc = 'sp_JobLogic_Euro_C16_ADP_COBRA_NewHire'

/*************************************************************************
	Set FileNumber
*************************************************************************/
DECLARE	@cFileNumber	char(3)

SELECT	@cFileNumber = [FileNumber]
FROM	ArchiveDataOutActivisionC07ADPCOBRAHeader
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Get Latest Euro C16 File Number', 1
	
IF @cFileNumber IS NULL
	SET @cFileNumber = '002'
ELSE
	SET @cFileNumber = RIGHT('000' + CAST(CAST(@cFileNumber AS int) + 2 AS varchar), 3)
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update File Number', 1

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_Euro_C16_ADP_COBRA_NewHire	@intEmployersID, 
											@intJobsID,
											@intLogLoadID

											
						
SET @varLogMsg = 'sp_dp_DATAOUT_Euro_C16_ADP_COBRA_NewHire'
						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
											



/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/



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
BUSINESS RULE
*************************************************************************/
--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'SocialSecurity', '-', '', 0
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'BirthDate',					999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'DateofBirth', 					112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'COBRAQualifyingEventDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'HireDateCoverageStartDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRADep', 	'DateofBirth', 					112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAAWaitPeriodStartDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAACoverageStartDate', 		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAACoverageEndDate',			112



SET @varLogMsg = 'Business Rules'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		SET @varLogMsg = 'sp_Change_Mark_New_Records'
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'xxxxDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= 'xx',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		*/
		
		
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		SET @varLogMsg = 'Track Changes Logic'
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END

/**********************************************************************************************   
  Do not send record prior to 1/1/2006  
**********************************************************************************************/  
UPDATE DO  
SET     [ErrorFlag] = 794  
FROM DataOutActivisionC07ADPCOBRABen AS DO  
WHERE DO.[mapJobsID] = @intJobsID  
AND  DO.[ErrorFlag] IS NULL  
AND  CAST(DO.HireDateCoverageStartDate AS datetime) < '01/01/2006'  	


/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0


/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/*************************************************************************
HEADER / TRAILER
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


/************************************************************
		Fix Header Date Format.
************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAHeader', 	'FileCreationDate', 112

--Purge the data for the load
DELETE
FROM	DataOutActivisionC07ADPCOBRATrailer
WHERE	mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Trailer - Cleanup', 1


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
AND		[ActionFlag] IS NOT NULL	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Trailer - Count of DataOutActivisionC07ADPCOBRABen', 1

SELECT	@iDepCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRADep
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Trailer - Count of DataOutActivisionC07ADPCOBRADep', 1

SELECT	@iCovCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRACov
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Trailer - Count of DataOutActivisionC07ADPCOBRACov', 1

SELECT	@iParCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRAPart
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL	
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



/*************************************************************************
BUSINESS RULES
*************************************************************************/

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
