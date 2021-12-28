CREATE PROCEDURE stage.sp_834_DataIO_FieldConversion
								(
								@intClientID	as int, 
								@intJobID 		as int,
								@intJobRunLogID	as int
								)


AS


/******************************************************************
Purpose :   This procedure will convert fields for 834 specifications

Inputs  :   ClientID
			JobID
			JobRunLogID
		
Returns :   None

Authors	:	Bobby Viall			10/07/2010

History	:	Bobby Viall			10/16/2011
					Added logic to remove punctuation characters and spaces from PER fields
					Tightened a join in the twins logic
					Added mapDataProcessorMonitor logging
					
			Bobby Viall			10/18/2011
					Added DO.[PER0x_Comm_Number_Qual] = NULL to clear out invalid emails

Notes	:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE	@varRMDashOF		varchar(255)
DECLARE	@varHD01Term		varchar(255)
DECLARE	@varAllUpper		varchar(255)

DECLARE	@uTempMemberID		varchar(50) --uniqueidentifier
DECLARE	@intCount			int

DECLARE @varWhereClause1	varchar(255)
DECLARE	@varWhereClause2	varchar(255)
DECLARE	@varFromClause1		varchar(255)
DECLARE	@varFromClause2		varchar(255)

DECLARE @varSelect 			varchar(1000)
DECLARE @vcMsg 				varchar(1000)

DECLARE @varStoredProc		varchar(200)
DECLARE @varLogMsg			varchar(500)


SET @varStoredProc	= 'sp_834_DataIO_FieldConversion'

SET @varLogMsg	= 'Starting 834 Field Conversions'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  


/*************************************************************************
	Replace the SSN dashes in REF
*************************************************************************/
SET @varLogMsg = 'Registry Key: RemoveDashesFromOF'

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'RemoveDashesFromOF',  	
							@varRMDashOF OUTPUT
							
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Replace the SSN dashes REF RMDashOF = ' + ISNULL(@varRMDashOF,'')

IF	@varRMDashOF IS NOT NULL
	IF	LTRIM(RTRIM(@varRMDashOF)) = '1'
		EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 210, 'DataIO834REF', 'REF02_Reference_Ident', '-', ''
		
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
		

/*************************************************************************
	Date Formats
*************************************************************************/
SET @varLogMsg = 'Date Format DTP'

EXEC sp_br_DataIO_ChangeDateFormat_For_Job		@intJobID, 'DataIO834DTP', 'DTP03_Date_Time_Period', 112

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	
					
	
SET @varLogMsg = 'Date Format DMG'
	
EXEC sp_br_DataIO_ChangeDateFormat_For_Job		@intJobID, 'DataIO834DMG', 'DMG02_Date_Time_Period', 112

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END						
	
	
/*************************************************************************
	Replace the SSN dashes in NM1
*************************************************************************/
SET @varLogMsg = 'Registry Key: RemoveDashesFromNM109'

	SET		@varRMDashOF = NULL
	EXEC	sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'RemoveDashesFromNM109',  	
								@varRMDashOF OUTPUT

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END
	
								
	SET @varLogMsg = 'Replace the SSN dashes NM1 RMDashOF = ' + ISNULL(@varRMDashOF,'')

	IF	@varRMDashOF IS NOT NULL
		IF	LTRIM(RTRIM(@varRMDashOF)) = '1'
			EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 215, 'DataIO834NM1', 'NM109_ID_Code', '-', ''
			
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END						
		

/*************************************************************************
	UpdateHD01To024Where349Term Logic
*************************************************************************/
SET @varLogMsg = 'Registry Key: UpdateHD01To024Where349Term'

	EXEC	sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'UpdateHD01To024Where349Term',  	
								@varHD01Term OUTPUT

	IF	@varHD01Term IS NOT NULL
		IF	LTRIM(RTRIM(@varHD01Term)) = '1'
		BEGIN
			SET @varLogMsg = 'UpdateHD01To024Where349Term = ' + ISNULL(@varHD01Term,'')
			
			UPDATE	DO
			SET		HD01_Maintenance_Type_Code		= '024'
			FROM	DataIO834HD DO
			INNER JOIN DataIO834DTP DODTP
				ON	DO.mapJobID						= DODTP.mapJobID
				AND DO.MemberID						= DODTP.MemberID
			WHERE	DO.mapJobID						= @intJobID
				AND	DO.mapSegmentID					= 247
				AND	DO.mapSegmentID					= 248
				AND	DODTP.DTP01_Date_Time_Qualifier	= '349'
				AND	DODTP.DTP03_Date_Time_Period	IS NOT NULL
				AND	DO.HD01_Maintenance_Type_Code	= '030'
				
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END
		END		
			
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END
	

/*************************************************************************
	Convert the File to all UPPER case
*************************************************************************/
SET @varLogMsg = 'Registry Key: AllUpper'

	EXEC	sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'AllUpper',  	
								@varAllUpper OUTPUT
								
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END						
		
	SET @varLogMsg = 'Convert the File to all UPPER case AllUpper = ' + ISNULL(@varAllUpper,'')

	IF	@varAllUpper IS NOT NULL
		IF	LTRIM(RTRIM(@varAllUpper)) = '1'
			EXEC sp_br_DataIO_JobApplyFunctionToFields		@intClientID, @intJobID, 'UPPER'
			
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END

/*************************************************************************
	Twins Logic in INS
*************************************************************************/
--Order the INS17
SET @varLogMsg = 'Twins Logic in INS - Create #tmpTwins'

CREATE TABLE #tmpTwins
	(
	mapJobID				int,
	SubscriberID 			varchar(50),	-- uniqueidentifier,
	OptionBAFFCode 			varchar(50),
	DMG02_Date_Time_Period	varchar(75)
	)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
	
SET @varLogMsg = 'Twins Logic in INS - Populate #tmpTwins'

INSERT INTO #tmpTwins
	SELECT	mapJobID,
			SubscriberID,
			OptionBAFFCode,
			DMG02_Date_Time_Period
	FROM	DataIO834DMG
	WHERE	mapJobID				= @intJobID
		AND	mapSegmentID			= 219
		AND	MemberID				IS NOT NULL
		AND	IsSubscriber			= 0
		AND	DMG02_Date_Time_Period	IS NOT NULL
	GROUP BY
			mapJobID,
			SubscriberID,
			OptionBAFFCode,
			DMG02_Date_Time_Period
	HAVING COUNT(DMG02_Date_Time_Period) > 1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Cursor Through all Twins - Start'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 
	
DECLARE Csr CURSOR FAST_FORWARD FOR
	SELECT 	DO.SubscriberID, DO.MemberID
	FROM    DataIO834DMG DO
	INNER JOIN #tmpTwins T
		ON	DO.mapJobID					= T.mapJobID
		AND	DO.SubscriberID				= T.SubscriberID
		AND	DO.OptionBAFFCode			= T.OptionBAFFCode
		AND	DO.DMG02_Date_Time_Period	= T.DMG02_Date_Time_Period
	WHERE   DO.mapJobID					= @intJobID
		AND	DO.mapSegmentID				= 219
		AND	DO.MemberID					IS NOT NULL
		AND	DO.IsSubscriber				= 0
	ORDER BY 
			DO.SubscriberID, 
			DO.MemberID

DECLARE	@uSubscriberID varchar(50),		-- uniqueidentifier, 
		@uMemberID varchar(50)			-- uniqueidentifier

SET NOCOUNT ON
OPEN Csr
FETCH NEXT FROM Csr INTO @uSubscriberID, @uMemberID
WHILE (@@fetch_status <> -1)
	BEGIN
		IF (@@FETCH_STATUS <> -2)
			BEGIN    	
    			IF	@uTempMemberID IS NULL
					BEGIN
						SET	@uTempMemberID = @uSubscriberID
						SET	@intCount = 0
					END
				
  				IF	@uTempMemberID = @uSubscriberID
  					SET	@intCount = @intCount + 1
		  			
  				IF	@uTempMemberID != @uSubscriberID
					BEGIN
						SET	@uTempMemberID = @uSubscriberID
						SET	@intCount = 1
					END
		  			
    			UPDATE	DO
    			SET		INS17_Number	= @intCount
    			FROM	DataIO834INS DO
    			WHERE	mapJobID		= @intJobID
    				AND	mapSegmentID	= 209
    				AND	MemberID		= CAST(@uMemberID as varchar(50))

			END
		FETCH NEXT FROM Csr INTO @uSubscriberID, @uMemberID
	    
	END
CLOSE Csr
DEALLOCATE Csr

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Cursor Through all Twins - End'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1


SET @varLogMsg = 'Remove the D8 in the INS if there is no Death Date'

UPDATE	DO
SET		INS11_Date_Time_Format_Qual	= NULL
FROM	DataIO834INS DO
WHERE	mapJobID					= @intJobID
	AND	mapSegmentID				= 209
	AND	INS12_Date_Time_Period		IS NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Remove NM108 where NM109 is null (SSN)'

UPDATE	DO
SET		NM108_ID_Code_Qualifier	= NULL
FROM	DataIO834NM1 DO
WHERE	mapJobID				= @intJobID
	AND	mapSegmentID			= 215
	AND	(	NM109_ID_Code				IS NULL
		OR	LTRIM(RTRIM(NM109_ID_Code))	= ''	)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Remove PCP if there is none'

UPDATE	DO
SET		IncludeInFile	= 99
FROM	DataIO834NM1 DO
WHERE	mapJobID		= @intJobID
	AND	mapSegmentID	= 253
	AND	(	NM109_ID_Code				IS NULL
		OR	LTRIM(RTRIM(NM109_ID_Code))	= ''	)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

	
--Check if field length for NM109 is less than minimum field requirement.  If so, pad with zeros. 
SET @varLogMsg = 'Check if field length for NM109 is less than minimum field requirement.  If so, pad with zeros. '

UPDATE	DO
SET NM109_ID_Code			= CASE LEN(NM109_ID_Code)
								WHEN 0 THEN '00'
								WHEN 1 THEN '0' + NM109_ID_Code
							END
FROM	DataIO834NM1 DO
WHERE	mapJobID			= @intJobID
	AND	mapSegmentID		= 253
	AND	LEN(NM109_ID_Code)	< 2

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	


SET @varLogMsg = 'Remove LX in NM1 is not in file'

UPDATE	DO
SET		IncludeInFile		= 99
FROM	DataIO834LX DO
INNER JOIN DataIO834NM1 DO1
	ON	DO.mapJobID			= DO1.mapJobID
	AND	DO.MemberID			= DO1.MemberID
	AND DO.LoopRepeatCount	= DO1.LoopRepeatCount
WHERE	DO.mapJobID			= @intJobID
	AND	DO.mapSegmentID		= 252
	AND	DO1.mapSegmentID	= 253
	AND	DO1.IncludeInFile	= 99

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Fix Loop 2000 DTP Segments'

UPDATE	DO
SET		IncludeInFile				= 99
FROM	DataIO834DTP DO
WHERE	mapJobID					= @intJobID
	AND	mapSegmentID				IN (214,248)
	AND	DTP01_Date_Time_Qualifier	IN ('337','357')
	AND	DTP03_Date_Time_Period		IS NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	
	

SET @varLogMsg = 'Update the QQ items or the MemberID IS NULL'

UPDATE	DO
SET		IncludeInFile = 99
FROM	DataIO834REF DO
WHERE	mapJobID = @intJobID
	AND	(	(	mapSegmentID = 213
			AND	(	REF02_Reference_Ident IS NULL
				OR	REF02_Reference_Ident = '0'
				)
			)
		OR	(	mapSegmentID			= 212
			AND	REF02_Reference_Ident	IS NULL
			)
		)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	
	

SET @varLogMsg = 'Blank Out invalid phone # by checking length PER03,PER04'

UPDATE	DO
SET		DO.[PER03_Comm_Number_Qual] 	= NULL,
		DO.[PER04_Comm_Number] 			= NULL
FROM	DataIO834PER DO
WHERE	DO.[mapJobID]					= @intJobID
	AND	LEN(DO.[PER04_Comm_Number])		< 10

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	


SET @varLogMsg = 'Blank Out invalid phone # by checking length PER05,PER06'

UPDATE	DO
SET		DO.[PER05_Comm_Number_Qual] 	= NULL,
		DO.[PER06_Comm_Number] 			= NULL
FROM	DataIO834PER DO
WHERE	DO.[mapJobID]					= @intJobID
	AND	LEN(DO.[PER06_Comm_Number])		< 10

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Blank Out invalid phone # by checking length PER07,PER08'

UPDATE	DO
SET		DO.[PER07_Comm_Number_Qual] 	= NULL,
		DO.[PER08_Comm_Number] 			= NULL
FROM	DataIO834PER DO
WHERE	DO.[mapJobID]					= @intJobID
	AND	LEN(DO.[PER08_Comm_Number])		< 10

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Update Communication Numbers PER07,PER08'

UPDATE	DO
SET		PER07_Comm_Number_Qual	= NULL,
		PER08_Comm_Number		= NULL
FROM	DataIO834PER DO
WHERE	mapJobID				= @intJobID
	AND	(	PER08_Comm_Number				IS NULL
		OR	LTRIM(RTRIM(PER08_Comm_Number))	= ''	)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	


SET @varLogMsg = 'Update Communication Numbers FX to WP position'

UPDATE	DO
SET		PER05_Comm_Number_Qual	= PER07_Comm_Number_Qual,
		PER06_Comm_Number		= PER08_Comm_Number,
		PER07_Comm_Number_Qual	= NULL,
		PER08_Comm_Number		= NULL
FROM	DataIO834PER DO
WHERE	mapJobID				= @intJobID
	AND	(	PER06_Comm_Number				IS NULL
		OR	LTRIM(RTRIM(PER06_Comm_Number))	= ''	)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	


SET @varLogMsg = 'Update Communication Numbers WP to HP position'

UPDATE	DO
SET		PER03_Comm_Number_Qual	= PER05_Comm_Number_Qual,
		PER04_Comm_Number		= PER06_Comm_Number,
		PER05_Comm_Number_Qual	= PER07_Comm_Number_Qual,
		PER06_Comm_Number		= PER08_Comm_Number,
		PER07_Comm_Number_Qual	= NULL,
		PER08_Comm_Number		= NULL
FROM	DataIO834PER DO
WHERE	mapJobID				= @intJobID
	AND	(	PER04_Comm_Number				IS NULL
		OR	LTRIM(RTRIM(PER04_Comm_Number))	= ''	)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	


SET @varLogMsg = 'Remove PER if no Numbers'

UPDATE	DO
SET		IncludeInFile		= 99
FROM	DataIO834PER DO
WHERE	mapJobID			= @intJobID
	AND	(	PER04_Comm_Number				IS NULL
		OR	LTRIM(RTRIM(PER04_Comm_Number))	= ''	)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	


-- Finalize the Phone Number information
SET	@varLogMsg = 'Finalize the Phone Number information PER04'

EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER04_Comm_Number', '-', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER04_Comm_Number', ' ', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER04_Comm_Number', '(', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER04_Comm_Number', ')', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER04_Comm_Number', '/', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER04_Comm_Number', '[', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER04_Comm_Number', ']', ''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
	
SET @varLogMsg = 'Finalize the Phone Number information PER06'
	
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER06_Comm_Number', '-', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER06_Comm_Number', ' ', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER06_Comm_Number', '(', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER06_Comm_Number', ')', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER06_Comm_Number', '/', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER06_Comm_Number', '[', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER06_Comm_Number', ']', ''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
	
SET @varLogMsg = 'Finalize the Phone Number information PER08'
		
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER08_Comm_Number', '-', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER08_Comm_Number', ' ', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER08_Comm_Number', '(', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER08_Comm_Number', ')', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER08_Comm_Number', '/', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER08_Comm_Number', '[', ''
EXEC sp_br_DataIO_Seg_ReplaceField		@intJobID, 216, 'DataIO834PER', 'PER08_Comm_Number', ']', ''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	
	
	
SET @varLogMsg = 'Move HP back one position if there is a Phone Extension'

UPDATE	DO
SET		PER04_Comm_Number		= LEFT(PER04_Comm_Number,10),
		PER05_Comm_Number_Qual	= 'EX',
		PER06_Comm_Number		= RIGHT(PER04_Comm_Number,LEN(PER04_Comm_Number)-10),
		PER07_Comm_Number_Qual	= PER05_Comm_Number_Qual,
		PER08_Comm_Number		= PER06_Comm_Number
FROM	DataIO834PER DO
WHERE	mapJobID				= @intJobID
	AND	LEN(PER04_Comm_Number)	> 10
	AND	PER04_Comm_Number		IS NOT NULL
	AND PER03_Comm_Number_Qual	!= 'EM'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	
	
	
SET @varLogMsg = 'Move WP back one position if there is a Phone Extension'

UPDATE	DO
SET		PER06_Comm_Number		= LEFT(PER06_Comm_Number,10),
		PER07_Comm_Number_Qual	= 'EX',
		PER08_Comm_Number		= RIGHT(PER06_Comm_Number,LEN(PER06_Comm_Number)-10)
FROM	DataIO834PER DO
WHERE	mapJobID				= @intJobID
	AND	LEN(PER06_Comm_Number)	> 10
	AND	PER06_Comm_Number		IS NOT NULL
	AND	PER05_Comm_Number_Qual	!= 'EM'   -- line added njohnson 4/12/04

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	
	
	
SET @varLogMsg = 'Move WP back one position if there is a Phone Extension PER08'	
	
UPDATE	DO
SET		PER08_Comm_Number		= LEFT(PER08_Comm_Number,10)
FROM	DataIO834PER DO
WHERE	mapJobID				= @intJobID
	AND	LEN(PER08_Comm_Number)	> 10
	AND	PER08_Comm_Number		IS NOT NULL
	AND PER07_Comm_Number_Qual	!= 'EM'   -- line added njohnson 4/12/04

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

DECLARE
    @intTablesID		int, 
    @varTableName		varchar(255),
	@varFieldName		varchar(255), 
	@intFieldOrder		int,
	@intLength			int, 
	@intMinLength		int, 
	@intRequiredID		int,
	@intFieldTypeID		int, 
	@intDataElementID	int

/***** Convert the Dates ********/

SET @varLogMsg = 'Date Conversion Cursor Start'	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

	
DECLARE CsrSegments CURSOR FAST_FORWARD FOR
	SELECT	DISTINCT 
			T.mapTablesID, 
			TableName, 
			FieldName, 
			FieldOrder, 
			Length, 
			MinLength, 
			mapRequiredID,
			mapFieldTypeID, 
			mapDataElementID
	FROM	mapJobsSegment JS
	INNER JOIN mapSegment S 
		ON	JS.mapSegmentID = S.mapSegmentID
	INNER JOIN mapTables T 
		ON	S.mapTablesID	= T.mapTablesID
	INNER JOIN mapFieldFormats FF 
		ON	T.mapTablesID	= FF.mapTablesID
	WHERE	JS.mapJobsID	= @intJobID
		AND	mapFieldTypeID	IS NOT NULL
		AND	mapFieldTypeID	IN (4,5)
	ORDER BY T.mapTablesID, FieldOrder

SET NOCOUNT ON
OPEN CsrSegments
FETCH NEXT FROM CsrSegments INTO @intTablesID, @varTableName, @varFieldName, @intFieldOrder, @intLength, 
									@intMinLength, @intRequiredID, @intFieldTypeID, @intDataElementID
WHILE (@@fetch_status <> -1)
	BEGIN
		IF (@@FETCH_STATUS <> -2)
			BEGIN		    	
    			IF	@intFieldTypeID = 5	-- This is a Date
    				BEGIN    		
    					IF @intDataElementID = 373
							EXEC sp_br_DataIO_ChangeDateFormat_For_Job		@intJobID, @varTableName, @varFieldName, 112	-- 8 digit date
							
						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END
						    
						IF	@intDataElementID = 10008
							EXEC sp_br_DataIO_ChangeDateFormat_For_Job		@intJobID, @varTableName, @varFieldName, 12		-- 6 digit date
							
						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END
						 
					END
				
				IF	@intFieldTypeID = 4
					BEGIN
						IF	@intDataElementID = 1251
							EXEC sp_br_DataIO_ChangeDateFormat_For_Job		@intJobID, @varTableName, @varFieldName, 112	-- 8 digit date
							
						IF @@ERROR != 0 
							BEGIN
								SET @intError = 1
								GOTO ERRORHANDLER
							END
					END		    	

			END
		FETCH NEXT FROM CsrSegments INTO @intTablesID, @varTableName, @varFieldName, @intFieldOrder, @intLength, 
    										@intMinLength, @intRequiredID, @intFieldTypeID, @intDataElementID
	    
	END
CLOSE CsrSegments
DEALLOCATE CsrSegments

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
SET @varLogMsg = 'Date Conversion Cursor End'	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 



/*******************************************************************************************
	Student Age logic revision - Removed any Dynamic SQL due to performance problems.
********************************************************************************************/
/*
-- Select into #Age Table
SET @varLogMsg = 'INS09 (Student Status Code) Load #Age Table'	

SELECT  P.ClientID, 
		P.ClientKey AS ProductBAFFCode, 
		O.ClientKey AS OptionBAFFCode, 
		O.StudentAge, 
		O.NonStudentAge
INTO	#Age
FROM	camProducts P 
INNER JOIN camOptions O 
	ON	P.ClientID		= O.ClientID 
	AND P.ProductsID	= O.ProductsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


-- Select into #StudentAges Table	
SET @varLogMsg = 'INS09 (Student Status Code) Load #StudentAges Table'	

SELECT	MemberID, dbo.CalcCorrectAge (Cast(DateOfBirth as datetime), getdate()) AS Age 
INTO	#StudentAges
FROM	DataIOMember 
WHERE	RelationCode != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	


SET @varLogMsg = 'INS09 (Student Status Code) Update'	

UPDATE 	DO 
SET 	INS09_Student_Status_Code	= NULL
FROM	DataIO834INS DO
INNER JOIN DataIO834HD HD
	ON	HD.MemberID					= DO.MemberID
INNER JOIN #StudentAges SA
	ON	SA.MemberID					= DO.MemberID
INNER JOIN #Age Age
	ON  HD.ProductBAFFCode			= Age.ProductBAFFCode
	AND HD.OptionBAFFCode			= Age.OptionBAFFCode
INNER JOIN DataIOMember BAFFDE 
	ON 	BAFFDE.MemberID				= DO.MemberID
	AND	BAFFDE.RelationCode			!= 'E'
WHERE	(	SA.Age					>= Age.StudentAge 
		OR	SA.Age					< Age.NonStudentAge 
		OR	BAFFDE.RelationCode		IN ('2','43','44','S','C','P')	) 
	AND	DO.mapJobID					= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'INS09 (Student Status Code) Drop Temp Tables'	

DROP TABLE #Age
DROP TABLE #StudentAges

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	
*/
/***********************************************************
	End Student Age logic
************************************************************/


--  Mark Records as DO NOT SEND For PER, N3, and N4 if the Dependent's address is the same as the Subscriber.
--  (This can be overridden by a registry key of 'AlwaysSendDepAddress'=1.)

SET @varLogMsg = 'Registry Key: AlwaysSendDepAddress'	

	DECLARE @SendDepAddress	int
	EXEC	sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'AlwaysSendDepAddress',  	
								@SendDepAddress OUTPUT
								
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END
		
		
	IF IsNull(@SendDepAddress, 0) <> 1
		BEGIN
		-- PER
			SET @varLogMsg = 'AlwaysSendDepAddress Registry Key - PER'	
			
			UPDATE	PER
			SET		IncludeInFile				= 199
			FROM	DataIO834PER PER
			INNER JOIN DataIOMember DE
				ON	DE.MemberID					= PER.MemberID
				AND DE.mapJobID					= PER.mapJobID
				AND	DE.RelationCode				!= 'E'
			INNER JOIN DataIOMember EM
				ON	EM.MemberID					= DE.MemberID
				AND EM.mapJobID					= DE.mapJobID
				AND	EM.RelationCode				= 'E'
			WHERE	DE.mapJobID					= @intJobID
				AND IsNull(DE.Address1,'')		= IsNull(EM.Address1,'')
				AND IsNull(DE.Address2,'')		= IsNull(EM.Address2,'')
				AND IsNull(DE.City,'')			= IsNull(EM.City,'')
				AND IsNull(DE.State,'')			= IsNull(EM.State,'')
				AND IsNull(DE.Zip,'')			= IsNull(EM.Zip,'')

			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END
								
		-- N3
			SET @varLogMsg = 'AlwaysSendDepAddress Registry Key - N3'	
			
			UPDATE	N3
			SET		IncludeInFile				= 199
			FROM	DataIO834N3 N3
			INNER JOIN DataIOMember DE
				ON	DE.MemberID					= N3.MemberID
				AND DE.mapJobID					= N3.mapJobID
				AND	DE.RelationCode				!= 'E'
			INNER JOIN DataIOMember EM
				ON	EM.MemberID					= DE.MemberID
				AND EM.mapJobID					= DE.mapJobID
				AND	EM.RelationCode				= 'E'
			WHERE	DE.mapJobID					= @intJobID
				AND IsNull(DE.Address1,'')		= IsNull(EM.Address1,'')
				AND IsNull(DE.Address2,'')		= IsNull(EM.Address2,'')
				AND IsNull(DE.City,'')			= IsNull(EM.City,'')
				AND IsNull(DE.State,'')			= IsNull(EM.State,'')
				AND IsNull(DE.Zip,'')			= IsNull(EM.Zip,'')
			
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END
				
		-- N4
			SET @varLogMsg = 'AlwaysSendDepAddress Registry Key - N4'
			
			UPDATE	N4
			SET		IncludeInFile				= 199
			FROM	DataIO834N4 N4			
			INNER JOIN DataIOMember DE
				ON	DE.MemberID					= N4.MemberID
				AND DE.mapJobID					= N4.mapJobID
				AND	DE.RelationCode				!= 'E'
			INNER JOIN DataIOMember EM
				ON	EM.MemberID					= DE.MemberID
				AND EM.mapJobID					= DE.mapJobID
				AND	EM.RelationCode				= 'E'
			WHERE	DE.mapJobID					= @intJobID
				AND IsNull(DE.Address1,'')		= IsNull(EM.Address1,'')
				AND IsNull(DE.Address2,'')		= IsNull(EM.Address2,'')
				AND IsNull(DE.City,'')			= IsNull(EM.City,'')
				AND IsNull(DE.State,'')			= IsNull(EM.State,'')
				AND IsNull(DE.Zip,'')			= IsNull(EM.Zip,'')

			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END

			
			SET @varLogMsg = 'AlwaysSendDepAddress Registry Key - Show PER Record where there is a difference in the dependents Home Phone, Work Phone or email'

			UPDATE	DataIO834PER
			SET		IncludeInFile				= 1
			FROM	DataIO834PER DOP
			INNER JOIN DataIOMember DE
				ON	DE.MemberID					= DOP.MemberID
				AND DE.mapJobID					= DOP.mapJobID
				AND	DE.RelationCode				!= 'E'
			INNER JOIN DataIOMember EM
				ON	EM.MemberID					= DE.MemberID
				AND EM.mapJobID					= DE.mapJobID
				AND	EM.RelationCode				= 'E'
			WHERE	(	-- Home Phone
						( IsNull(EM.HomePhone,'')		<> IsNull(DE.HomePhone, EM.HomePhone)
							-- AND DE.SameAddressAsEmployee		= 1
							AND IsNull(DE.Address1,'')			= IsNull(EM.Address1,'')
							AND IsNull(DE.Address2,'')			= IsNull(EM.Address2,'')
							AND IsNull(DE.City,'')				= IsNull(EM.City,'')
							AND IsNull(DE.State,'')				= IsNull(EM.State,'')
							AND IsNull(DE.Zip,'')				= IsNull(EM.Zip,'')
							AND	(	DOP.PER03_Comm_Number_Qual	= 'HP'
								OR	DOP.PER05_Comm_Number_Qual	= 'HP'
								OR	DOP.PER07_Comm_Number_Qual	= 'HP'	)
						 ) 
						-- Work Phone
						OR
						(	IsNull(EM.WorkPhone,'')			<> IsNull(DE.WorkPhone, EM.WorkPhone)
							-- AND DE.SameAddressAsEmployee		= 1
							AND IsNull(DE.Address1,'')			= IsNull(EM.Address1,'')
							AND IsNull(DE.Address2,'')			= IsNull(EM.Address2,'')
							AND IsNull(DE.City,'')				= IsNull(EM.City,'')
							AND IsNull(DE.State,'')				= IsNull(EM.State,'')
							AND IsNull(DE.Zip,'')				= IsNull(EM.Zip,'')
							AND	(	DOP.PER03_Comm_Number_Qual	= 'WP'
								OR	DOP.PER05_Comm_Number_Qual	= 'WP'
								OR	DOP.PER07_Comm_Number_Qual	= 'WP'	)
						)  

						-- Email address
						OR
						(	IsNull(EM.Email,'')				<> IsNull(DE.EMail, EM.EMail)
							-- AND DE.SameAddressAsEmployee		= 1
							AND IsNull(DE.Address1,'')			= IsNull(EM.Address1,'')
							AND IsNull(DE.Address2,'')			= IsNull(EM.Address2,'')
							AND IsNull(DE.City,'')				= IsNull(EM.City,'')
							AND IsNull(DE.State,'')				= IsNull(EM.State,'')
							AND IsNull(DE.Zip,'')				= IsNull(EM.Zip,'')
							AND	(	DOP.PER03_Comm_Number_Qual	= 'EM'
								OR	DOP.PER05_Comm_Number_Qual	= 'EM'
								OR	DOP.PER07_Comm_Number_Qual	= 'EM'	)
						)
					)
				AND DOP.IncludeInFile	= 199
				AND DOP.IsSubscriber	!= 1
				AND DOP.mapJobID		= @intJobID

			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END
		 
		END


SET @varLogMsg = 'Update INS02 to 18 for all subscribers having INS02 <> 18'

UPDATE 	DataIO834INS
SET		INS02_Individual_Relat_Code = '18'
WHERE	INS02_Individual_Relat_Code != '18'
	AND	INS01_Yes_No_Cond_Resp_Code	= 'Y'
	AND	mapJobID					= @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/*	Logic to set DTP 303, 348, or 349 to the greater of the existing date and the date in the registry key, if the key exists.  
	NOTE: does not filter on mapSegmentID, so it will update every record where (Used by keys DTP303MinDate, DTP348MinDate, and DTP349MinDate) */

DECLARE @DTPMinDate VARCHAR(20)

-- DTP*348
SET @varLogMsg = 'Registry Key: DTP348MinDate'

	EXEC sp_mapGetDBRegValue	@intClientID, 
								@intJobID, 
								'DTP348MinDate', 
								@DTPMinDate OUTPUT

	IF ISDATE(ISNULL(@DTPMinDate, '')) = 1
		BEGIN
			SET @varLogMsg = 'DTP348MinDate = ' + @DTPMinDate
			
			UPDATE  DO
			SET		DTP03_Date_Time_Period		= CONVERT(VARCHAR, (dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))),112)
			FROM	DataIO834DTP DO
			WHERE	mapJobID					= @intJobID
				AND DTP03_Date_Time_Period		IS NOT NULL
				AND DTP01_Date_Time_Qualifier	= '348'

			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END
				
		END


-- DTP*349
SET @varLogMsg = 'Registry Key: DTP349MinDate'

	EXEC sp_mapGetDBRegValue	@intClientID, 
								@intJobID, 
								'DTP349MinDate', 
								@DTPMinDate OUTPUT
								
	IF ISDATE(ISNULL(@DTPMinDate, '')) = 1
	BEGIN
		SET @varLogMsg = 'DTP349MinDate = ' + @DTPMinDate
			
		UPDATE  DO
		SET		DTP03_Date_Time_Period		= CONVERT(VARCHAR,(dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))),112)
		FROM	DataIO834DTP DO
		WHERE	mapJobID					= @intJobID
			AND DTP03_Date_Time_Period		IS NOT NULL
			AND DTP01_Date_Time_Qualifier	= '349'

		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1
				GOTO ERRORHANDLER
			END
	END

-- DTP*303
SET @varLogMsg = 'Registry Key: DTP303MinDate'

	EXEC sp_mapGetDBRegValue	@intClientID, 
								@intJobID, 
								'DTP303MinDate', 
								@DTPMinDate OUTPUT
								
	IF ISDATE(ISNULL(@DTPMinDate, '')) = 1
	BEGIN
		SET @varLogMsg = 'DTP303MinDate = ' + @DTPMinDate
		
		UPDATE  DO
		SET		DTP03_Date_Time_Period		= CONVERT(VARCHAR,(dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))),112)
		FROM	DataIO834DTP DO
		WHERE	mapJobID					= @intJobID
			AND DTP03_Date_Time_Period		IS NOT NULL
			AND DTP01_Date_Time_Qualifier	= '303'

		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1
				GOTO ERRORHANDLER
			END
	END


SET @varLogMsg = 'Update CountryCode to CA if the State is in Canada'

UPDATE	DataIO834N4
SET		N404_Country_Code			= 'CA'
FROM	DataIO834N4
WHERE	mapJobID					= @intJobID
	AND	N402_State_Or_Prov_Code		IN ('AB','BC','MB','NB','NL','NS','NT','NU','ON','PE','QC','SK','YT')
	AND	mapDMTableID				IN (732, 733)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	
	
	
/*   
 Bobby Viall 05/11/2007
 TD #2289 - Send2100CUniqueAddress Job Registry Code  
 Code will send 2100C addresses that do not match 2100A addresses when  
 Send2100CUniqueAddress = 1  
 
 Bobby Viall 06/26/2007
 TD #2392 - Send 2100C Unique Addresses when no Nulls
 
 Bobby Viall 08/21/2007
 TD #2469 - Moved 2100C Unique Addresses code to precede zipcode reformatting (TD #3982)
 
 Bobby Viall 08/29/2007
 TD #2477 - Added logic to keep PAI addresses from being used if any part of them are null
*/  
  
SET @varLogMsg = 'Registry Key: Send2100CUniqueAddress'

	DECLARE @Send2100CUniqueAddress VARCHAR  
	EXEC sp_mapGetDBRegValue	@intClientID,   
								@intJobID,   
								'Send2100CUniqueAddress',     
								@Send2100CUniqueAddress OUTPUT
								
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END
			
	SET @Send2100CUniqueAddress = IsNull(@Send2100CUniqueAddress, 0)
	  
	IF @Send2100CUniqueAddress = '1'  
		BEGIN
			SET @varLogMsg = 'Exclude N3 segment if PersonsID does not exist in DataIOMemberAdditionalInfo'
			
			UPDATE	N
			SET		N.IncludeInFile	= 22
			FROM	DataIO834N3 N
			LEFT JOIN DataIOMemberAdditionalInfo MAI
				ON 	N.mapJobID		= MAI.mapJobID
				AND	N.SubscriberID	= MAI.MemberID
			WHERE	N.mapJobID		= @intJobID
				AND N.mapLoopID		= 211
				AND N.mapSegmentID	= 227
				AND MAI.MemberID	IS NULL
				
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END

				
			SET @varLogMsg = 'Exclude N3 segment if both N3 addresses match both corresponding DataIOMemberAdditionalInfo addresses'		
			
			UPDATE	N
			SET		N.IncludeInFile	= 22
			FROM	DataIO834N3 N
			INNER JOIN DataIOMemberAdditionalInfo P
				ON	N.mapClientID	= P.mapClientID
				AND N.mapJobID		= P.mapJobID
				AND N.SubscriberID	= P.MemberID
			WHERE	N.mapJobID		= @intJobID
				AND N.mapLoopID		= 211
				AND N.mapSegmentID	= 227
				AND (
						(	ISNULL(N.N301_Address_Information,'') = ISNULL(P.MailingAddress1,'')
						AND ISNULL(N.N302_Address_Information,'') = ISNULL(P.MailingAddress2,'')
						)
					OR 	(	P.MailingAddress1 IS NULL
						)
					)
				
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END

				
			SET @varLogMsg = 'Include N3 segment if no N3 addresses match their corresponding DataIOMemberAdditionalInfo addresses'
			
			UPDATE	N
			SET		N.N301_Address_Information = P.MailingAddress1, 
					N.N302_Address_Information = P.MailingAddress2
			FROM	DataIO834N3 N
			INNER JOIN DataIOMemberAdditionalInfo P
				ON	N.mapClientID				= P.mapClientID
				AND N.mapJobID					= P.mapJobID
				AND N.SubscriberID				= P.MemberID
			WHERE	N.mapJobID					= @intJobID
				AND N.mapLoopID					= 211
				AND N.mapSegmentID				= 227
				AND N.IncludeInFile				= 1
				AND (	ISNULL(N.N301_Address_Information,'')	!= ISNULL(P.MailingAddress1,'')
					OR	ISNULL(N.N302_Address_Information,'')	!= ISNULL(P.MailingAddress2,'')	)
				AND P.MailingAddress1			IS NOT NULL
				
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END
				
			SET @varLogMsg = 'Exclude N4 segment if SubscriberID does not exist in DataIOMemberAdditionalInfo'
			
			UPDATE	N
			SET		N.IncludeInFile	= 22
			FROM	DataIO834N4 N
			LEFT JOIN DataIOMemberAdditionalInfo PAI
				ON 	N.mapJobID		= PAI.mapJobID
				AND	N.SubscriberID	= PAI.MemberID
			WHERE	N.mapJobID		= @intJobID
				AND N.mapLoopID		= 211
				AND N.mapSegmentID	= 228
				AND PAI.MemberID	IS NULL
				
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END		
			
			SET @varLogMsg = 'Exclude N4 segment if all N4 addresses match all corresponding DataIOMemberAdditionalInfo addresses'
			
			UPDATE	N
			SET		N.IncludeInFile	= 22
			FROM	DataIO834N4 N
			INNER JOIN DataIOMemberAdditionalInfo P
				ON	N.mapClientID	= P.mapClientID
				AND N.mapJobID		= P.mapJobID
				AND N.SubscriberID	= P.MemberID
			WHERE	N.mapJobID		= @intJobID
				AND N.mapLoopID		= 211
				AND N.mapSegmentID	= 228
				AND (
						(	ISNULL(N.N401_City_Name,'')				= ISNULL(P.MailingCity,'')
						AND ISNULL(N.N402_State_Or_Prov_Code,'')	= ISNULL(P.MailingState,'')
						AND ISNULL(N.N403_Postal_Code,'')			= ISNULL(P.MailingZip,'')
						)
					OR (	P.MailingCity	IS NULL
						OR	P.MailingState	IS NULL
						OR	P.MailingZip	IS NULL
						)
					)
				
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END		
			
			SET @varLogMsg = 'Include N4 segment if no N4 addresses match their corresponding DataIOMemberAdditionalInfo addresses'
			
			UPDATE	N
			SET		N.N401_City_Name			= P.MailingCity, 
					N.N402_State_Or_Prov_Code	= P.MailingState, 
					N.N403_Postal_Code			= P.MailingZip
			FROM	DataIO834N4 N
			INNER JOIN DataIOMemberAdditionalInfo P
				ON	N.mapClientID				= P.mapClientID
				AND N.mapJobID					= P.mapJobID
				AND N.SubscriberID				= P.MemberID
			WHERE	N.mapJobID					= @intJobID
				AND N.mapLoopID					= 211
				AND N.mapSegmentID				= 228
				AND N.IncludeInFile				= 1
				AND (	ISNULL(N.N401_City_Name,'')				!= ISNULL(P.MailingCity,'')
					OR	ISNULL(N.N402_State_Or_Prov_Code,'')	!= ISNULL(P.MailingState,'')
					OR	ISNULL(N.N403_Postal_Code,'')			!= ISNULL(P.MailingZip,'')	)
				AND P.MailingCity				IS NOT NULL
				AND P.MailingState				IS NOT NULL
				AND P.MailingZip				IS NOT NULL
				
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END	
			
			SET @varLogMsg = 'Include N3 segment if N4 segment is included'
			
			UPDATE	N3
			SET		N3.IncludeInFile			= 1
			FROM	DataIO834N3 N3
			INNER JOIN DataIO834N4 N4
				ON	N3.mapClientID				= N4.mapClientID
				AND N3.mapJobID					= N4.mapJobID
				AND N3.MemberID					= N4.MemberID
				AND N3.mapLoopID				= N4.mapLoopID
			WHERE	N3.mapJobID					= @intJobID
				AND N3.mapLoopID				= 211
				AND N3.mapSegmentID				= 227
				AND N4.mapSegmentID				= 228
				AND N3.IncludeInFile			= 22
				AND N4.IncludeInFile			= 1
				AND N3.N301_Address_Information	IS NOT NULL
				AND N4.N401_City_Name			IS NOT NULL
				AND N4.N402_State_Or_Prov_Code	IS NOT NULL
				AND N4.N403_Postal_Code			IS NOT NULL
				
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END		
				
			SET @varLogMsg = 'Include N4 segment if N3 segment is included'
			
			UPDATE	N4
			SET		N4.IncludeInFile			= 1
			FROM	DataIO834N4 N4
			INNER JOIN DataIO834N3 N3
				ON	N4.mapClientID				= N3.mapClientID
				AND N4.mapJobID					= N3.mapJobID
				AND N4.MemberID					= N3.MemberID
				AND N3.mapLoopID				= N4.mapLoopID
			WHERE	N4.mapJobID					= @intJobID
				AND N4.mapLoopID				= 211
				AND N4.mapSegmentID				= 228
				AND N3.mapSegmentID				= 227
				AND N4.IncludeInFile			= 22
				AND N3.IncludeInFile			= 1
				AND N3.N301_Address_Information	IS NOT NULL
				AND N4.N401_City_Name			IS NOT NULL
				AND N4.N402_State_Or_Prov_Code	IS NOT NULL
				AND N4.N403_Postal_Code			IS NOT NULL
				
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END		
			
			SET @varLogMsg = 'Exclude NM1 segment if N3 and N4 segments are excluded'
			
			UPDATE	NM1
			SET		NM1.IncludeInFile	= 22
			FROM	DataIO834NM1 NM1
			INNER JOIN DataIO834N3 N3
				ON	NM1.mapClientID		= N3.mapClientID
				AND NM1.mapJobID		= N3.mapJobID
				AND NM1.MemberID		= N3.MemberID
				AND NM1.mapLoopID		= N3.mapLoopID
			INNER JOIN DataIO834N4 N4
				ON	NM1.mapClientID		= N4.mapClientID
				AND NM1.mapJobID		= N4.mapJobID
				AND NM1.MemberID		= N4.MemberID
				AND NM1.mapLoopID		= N4.mapLoopID
			WHERE	 NM1.mapJobID		= @intJobID
				AND NM1.mapLoopID		= 211
				AND NM1.mapSegmentID	= 226
				AND N3.mapSegmentID		= 227
				AND N4.mapSegmentID		= 228
				AND NM1.IncludeInFile	= 1
				AND N3.IncludeInFile	!= 1
				AND N4.IncludeInFile	!= 1
				
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END		
				
			SET @varLogMsg = 'Include NM1 segment if N3 or N4 segment is included'		

			UPDATE	NM1
			SET		NM1.IncludeInFile	= 1
			FROM	DataIO834NM1 NM1
			INNER JOIN DataIO834N3 N3
				ON	NM1.mapClientID		= N3.mapClientID
				AND NM1.mapJobID		= N3.mapJobID
				AND NM1.MemberID		= N3.MemberID
				AND NM1.mapLoopID		= N3.mapLoopID
			INNER JOIN DataIO834N4 N4
				ON	NM1.mapClientID		= N4.mapClientID
				AND NM1.mapJobID		= N4.mapJobID
				AND NM1.MemberID		= N4.MemberID
				AND NM1.mapLoopID		= N4.mapLoopID
			WHERE	NM1.mapJobID		= @intJobID
				AND NM1.mapLoopID		= 211
				AND NM1.mapSegmentID	= 226
				AND N3.mapSegmentID		= 227
				AND N4.mapSegmentID		= 228
				AND N3.IncludeInFile	= 1
				AND N4.IncludeInFile	= 1
				
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END
		END  
    
/* End Send2100CUniqueAddress Code   */ 	
	
		
-- Update ZipCode to remove hyphen, blanks or puntuation

SET @varLogMsg = 'Update ZipCode -- Remove spaces'

EXEC 	sp_br_DataIO_ReplaceField		@intClientID, @intJobID, 'DataIO834N4', 'N403_Postal_Code', ' ', ''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Update ZipCode -- Remove Hyphens'	

EXEC 	sp_br_DataIO_ReplaceField		@intClientID, @intJobID, 'DataIO834N4', 'N403_Postal_Code', '-', ''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Update ZipCode -- Remove Puntuation'
	
EXEC 	sp_br_DataIO_ReplaceField		@intClientID, @intJobID, 'DataIO834N4', 'N403_Postal_Code', '!', ''
EXEC 	sp_br_DataIO_ReplaceField		@intClientID, @intJobID, 'DataIO834N4', 'N403_Postal_Code', '.', ''
EXEC 	sp_br_DataIO_ReplaceField		@intClientID, @intJobID, 'DataIO834N4', 'N403_Postal_Code', '?', ''
EXEC 	sp_br_DataIO_ReplaceField		@intClientID, @intJobID, 'DataIO834N4', 'N403_Postal_Code', '*', ''
EXEC 	sp_br_DataIO_ReplaceField		@intClientID, @intJobID, 'DataIO834N4', 'N403_Postal_Code', '&', ''
EXEC 	sp_br_DataIO_ReplaceField		@intClientID, @intJobID, 'DataIO834N4', 'N403_Postal_Code', '@', ''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
	
-- Trim Country Code to 3 characters per TD #3690
SET @varLogMsg = 'Trim Country Code to 3 characters per TD #3690'	

UPDATE	DataIO834N4
SET		N404_Country_Code	= Left(N404_Country_Code,3)
FROM	DataIO834N4
WHERE	mapJobID			= @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	


-- Blank State if Country Code is not CAN, USA or BLANK
SET @varLogMsg = 'Blank State if Country Code is not CAN, USA or BLANK'	

UPDATE	DO
SET		N402_State_Or_Prov_Code					= NULL
FROM	DataIO834N4 DO
WHERE	DO.[mapJobID]							= @intJobID
	AND	ISNULL(DO.[N404_Country_Code],'USA')	NOT IN ('US','USA','U.S','CAN','CA')

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	


-- Blank Email if invalid
SET @varLogMsg = 'Clear Email if invalid PER04'

UPDATE 	DO
SET 	DO.[PER03_Comm_Number_Qual]	= NULL,
		DO.[PER04_Comm_Number]		= NULL
FROM	DataIO834PER DO
WHERE 	[mapJobID]					= @intJobID
	AND	DO.[PER03_Comm_Number_Qual]	= 'EM'
	AND	NOT
		(	CHARINDEX(CHAR(32), LTRIM(RTRIM(DO.[PER04_Comm_Number]))) = 0 											
		AND LEFT(LTRIM(DO.[PER04_Comm_Number]), 1) <> '@'  													
		AND RIGHT(RTRIM(DO.[PER04_Comm_Number]), 1) <> '.' 														
		AND CHARINDEX('.',DO.[PER04_Comm_Number],CHARINDEX('@', DO.[PER04_Comm_Number])) - CHARINDEX('@', DO.[PER04_Comm_Number]) > 1 		
		AND LEN(LTRIM(RTRIM(DO.[PER04_Comm_Number]))) - LEN(REPLACE(LTRIM(RTRIM(DO.[PER04_Comm_Number])), '@', '')) = 1 		
		AND CHARINDEX('.', REVERSE(LTRIM(RTRIM(DO.[PER04_Comm_Number])))) >= 3 									
		AND (	CHARINDEX('.@', DO.[PER04_Comm_Number]) = 0 
			AND CHARINDEX('..', DO.[PER04_Comm_Number]) = 0) 					
		)
	AND	ISNULL(DO.[PER04_Comm_Number],'') != ''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg = 'Clear Email if invalid PER06'

UPDATE 	DO
SET 	DO.[PER05_Comm_Number_Qual]	= NULL,
		DO.[PER06_Comm_Number]		= NULL
FROM	DataIO834PER DO
WHERE 	[mapJobID]					= @intJobID
	AND	DO.[PER05_Comm_Number_Qual]	= 'EM'
	AND	NOT
		(	CHARINDEX(CHAR(32), LTRIM(RTRIM(DO.[PER06_Comm_Number]))) = 0 											
		AND LEFT(LTRIM(DO.[PER06_Comm_Number]), 1) <> '@'  														
		AND RIGHT(RTRIM(DO.[PER06_Comm_Number]), 1) <> '.' 														
		AND CHARINDEX('.',DO.[PER06_Comm_Number],CHARINDEX('@', DO.[PER06_Comm_Number])) - CHARINDEX('@', DO.[PER06_Comm_Number]) > 1 		
		AND LEN(LTRIM(RTRIM(DO.[PER06_Comm_Number]))) - LEN(REPLACE(LTRIM(RTRIM(DO.[PER06_Comm_Number])), '@', '')) = 1 		
		AND CHARINDEX('.', REVERSE(LTRIM(RTRIM(DO.[PER06_Comm_Number])))) >= 3 									
		AND (	CHARINDEX('.@', DO.[PER06_Comm_Number]) = 0 
			AND CHARINDEX('..', DO.[PER06_Comm_Number]) = 0) 					
		)
	AND	ISNULL(DO.[PER06_Comm_Number],'') != ''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END	

	
SET @varLogMsg = 'Clear Email if invalid PER08'

UPDATE 	DO
SET 	DO.[PER07_Comm_Number_Qual]	= NULL,
		DO.[PER08_Comm_Number]		= NULL
FROM	DataIO834PER DO
WHERE 	[mapJobID]					= @intJobID
	AND	DO.[PER07_Comm_Number_Qual]	= 'EM'
	AND	NOT
		(	CHARINDEX(CHAR(32), LTRIM(RTRIM(DO.[PER08_Comm_Number]))) = 0 											
		AND LEFT(LTRIM(DO.[PER08_Comm_Number]), 1) <> '@'  														
		AND RIGHT(RTRIM(DO.[PER08_Comm_Number]), 1) <> '.' 														
		AND CHARINDEX('.',DO.[PER08_Comm_Number],CHARINDEX('@', DO.[PER08_Comm_Number])) - CHARINDEX('@', DO.[PER08_Comm_Number]) > 1 		
		AND LEN(LTRIM(RTRIM(DO.[PER08_Comm_Number]))) - LEN(REPLACE(LTRIM(RTRIM(DO.[PER08_Comm_Number])), '@', '')) = 1 		
		AND CHARINDEX('.', REVERSE(LTRIM(RTRIM(DO.[PER08_Comm_Number])))) >= 3 									
		AND (	CHARINDEX('.@', DO.[PER08_Comm_Number]) = 0
			AND CHARINDEX('..', DO.[PER08_Comm_Number]) = 0) 					
		)
	AND	ISNULL(DO.[PER08_Comm_Number],'') != ''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END		


SET @varLogMsg = 'Postal code should be no longer than 9 characters '

UPDATE	DO
SET		DO.[N403_Postal_Code]	= LEFT(DO.[N403_Postal_Code],9)
FROM	DataIO834N4 DO
WHERE	DO.[mapJobID]			= @intJobID		

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

-- INS08 should be NULL when INS01 != 'Y'
/*
UPDATE	DO
SET		DO.[INS08_Employment_Status_Code] = NULL
FROM	DataIO834INS DO
WHERE	DO.[mapJobID] = @intJobID
AND		ISNULL(DO.[INS01_Yes_No_Cond_Resp_Code],'') != 'Y'
*/


-- HD05 should be NULL when INS01 != 'Y'
SET @varLogMsg = 'HD05 should be NULL when INS01 != Y'

UPDATE	HD
SET		HD.[HD05_Coverage_Level_Code]	= NULL
FROM	DataIO834HD	HD
JOIN	DataIO834INS INS
	ON	INS.[mapJobID]					= HD.[mapJobID]
	AND	INS.[MemberID]					= HD.[MemberID]
WHERE	HD.[mapJobID]					= @intJobID
	AND	ISNULL(INS.[INS01_Yes_No_Cond_Resp_Code],'') != 'Y'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1 

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET @varLogMsg	= 'Ending 834 Field Conversions'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1
	

RETURN



ERRORHANDLER:
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN