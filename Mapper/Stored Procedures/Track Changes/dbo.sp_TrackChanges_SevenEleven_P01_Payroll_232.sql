CREATE PROCEDURE stage.sp_TrackChanges_SevenEleven_P01_Payroll_232  
        (    
          @intClientID		 as int,     
          @intJobID			 as int, 
          @intJobRunLogID	 as int,    
          @intTestMode		 as int,    
          @intAuditMode		 as int,
          @intTrackChanges	 as int         
        )    
  
  
AS  

/******************************************************************  
Purpose :	This Proc will perform post-track change logic for the 
			7/11 P01
  
Inputs  :   ClientID  
			JobID  
			LoadLogID  
			TestMode  
			AuditMode  
			Print SQL Only    
  
Returns :   None  
  
Authors :	Jeremy Gannaway   02/23/2011
  
History:   
  
Notes:   

Example:	EXEC dbo.[sp_TrackChanges_SevenEleven_P01_Payroll]	@intClientID=20012, 
														@intJobID=1461, 
														@intJobRunLogID =-1,
														@intTestMode=0,
														@intAuditMode=0,
														@intTrackChanges=1
														
*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)
DECLARE	@vcRegValue			varchar(255)

DECLARE @intLastJobRunLogID	int

    SET  @varSPName = object_name(@@procid)   

IF(@intTrackChanges = 1)
BEGIN

/*************************************************************************
 Get Previous JobRunLogID
*************************************************************************/ 
/*
SET  @varLogMsg = 'Get Previous JobRunLogID'

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'RestoreArchiveFromLoadLogID',
							@vcRegValue OUTPUT
							
IF ISNUMERIC(@vcRegValue) = 1
BEGIN
	SET @intLastJobRunLogID = CONVERT(INT, @vcRegValue)
END
							
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
*/
/*************************************************************************
 Send add record for new termination records
*************************************************************************/ 
SET  @varLogMsg = 'Send add record for new termination records'

UPDATE D
SET 
	Field10 = 'A',
	Field25 = NULL,
	Field26 = Null
FROM DataIOGeneric_232 D
WHERE D.mapJobID = @intJobID
	AND mapRecordType = 'DT'
	AND mapActionCode = 'A'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Exclude Term Changes
*************************************************************************/ 
SET  @varLogMsg = 'Exclude Term Changes'

UPDATE D
SET mapErrorCode = 99
FROM DataIOGeneric_232 D
	INNER JOIN ArchiveDataIOGeneric_232 AD
		ON D.KeyField1 = AD.KeyField1
		AND D.KeyField2 = AD.KeyField2
		AND D.KeyField3 = AD.KeyField3
		AND D.mapJobID = AD.mapJobID
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'DT'	
	AND D.mapActionCode NOT IN ('A')
	And D.Field10 = 'T'
	And AD.Field10 = 'T'
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Populate the Reinstated Date
*************************************************************************/ 
SET  @varLogMsg = 'Populate the Reinstated Date'

UPDATE D
SET Field29 = CASE
	WHEN AD.Field32 IS NOT NULL THEN CONVERT(VARCHAR(10), AD.Field32)
	WHEN CS.ClaimStatusEffectiveDate IS NOT NULL THEN CONVERT(VARCHAR(10), CS.ClaimStatusEffectiveDate, 120)
	ELSE CONVERT(VARCHAR(10), CS.RowCreateDate, 120)
END
FROM DataIOGeneric_232 D
	INNER JOIN DataIOClaimStatus_232 CS
		ON D.KeyField2 = CS.ClaimID
		AND D.mapJobID = CS.mapJobID
	INNER JOIN ArchiveDataIOGeneric_232 AD
		ON D.KeyField1 = AD.KeyField1
		AND D.KeyField2 = AD.KeyField2
		AND D.KeyField3 = AD.KeyField3
		AND D.mapJobID = AD.mapJobID
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'DT'	
	AND D.mapActionCode NOT IN ('A')
	AND CS.mapActionCode IN ('R')
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Populate dis. Days
*************************************************************************/ 
SET  @varLogMsg = 'Populate dis. Days'	

--Get Term Date First
UPDATE D
SET Field30 = CASE
	WHEN CS.ClaimStatusEffectiveDate IS NULL THEN CONVERT(VARCHAR(10), CS.RowCreateDate, 120)
	ELSE CONVERT(VARCHAR(10), CS.ClaimStatusEffectiveDate, 120)
END
FROM DataIOGeneric_232 D
	INNER JOIN DataIOClaimStatus_232 CS
		ON D.KeyField2 = CS.ClaimID
		AND D.mapJobID = CS.mapJobID
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'DT'	
	AND Field29 Is Not Null
--Calculate dis. Days
UPDATE D
	Set Field30 =	Case When 
						CASE  
						 WHEN CONVERT(DATETIME, D.Field29) > CONVERT(DATETIME, D.Field30) THEN DATEDIFF(dd, D.Field30, D.Field29)   
						 ELSE DATEDIFF(dd, D.Field12, D.Field30)  
						END >= 0 Then
						Right ('000' + Cast (CASE  
							 WHEN CONVERT(DATETIME, D.Field29) > CONVERT(DATETIME, D.Field30) THEN DATEDIFF(dd, D.Field30, D.Field29)   
							 ELSE DATEDIFF(dd, D.Field12, D.Field30)  
							END As VarChar (3)),3)
					Else
						'-' + Right ('00' + Cast (Abs (CASE  
							 WHEN CONVERT(DATETIME, D.Field29) > CONVERT(DATETIME, D.Field30) THEN DATEDIFF(dd, D.Field30, D.Field29)   
							 ELSE DATEDIFF(dd, D.Field12, D.Field30)  
							END) As VarChar (2)),2)
					End
FROM DataIOGeneric_232 D
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'DT'	
	AND Field29 Is Not Null

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

END
ELSE
BEGIN
	SET  @varLogMsg = 'Skipping since intTrackChanges=1'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	
END

RETURN

ERRORHANDLER:  
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
