CREATE PROCEDURE	stage.sp_JobLogic_Paychex_ETB_Split
						(  
							@intClientID	  	as int,   
							@intJobID    		as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode  		as int,  
							@intAuditMode  		as int,  
							@intTrackChanges	as int  
						)  


AS

/******************************************************************
Purpose :	This Proc will run job-specific logic for the Paychex
			ETB jobs

Inputs  :   ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Jeremy Gannaway			01/07/2010

History:	

Notes:		

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)

DECLARE @vcRegValue				varchar(255)  
DECLARE @intArchiveLoadLogID	int

DECLARE @key					varchar(30)

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID			int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 20022
	SET		@intJobID 			= 1460
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET @varStoredProc	= 'sp_JobLogic_Paychex_ETB_Split'	

/******************************************************************
  Check for Empty File
*******************************************************************/

SET @varMessage = 'Check for Empty File'
EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	
	
IF (SELECT COUNT(*) FROM DataIOGeneric WHERE mapJobID = @intJobID and mapDirectionFlag = 1) = 0
BEGIN
	SET @varMessage = 'Error: No Records in File'
	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	SET @intError = 2 
	GOTO ERRORHANDLER  
END

/******************************************************************
  Check for Empty Columns (Policy & POC)
*******************************************************************/

SET @varMessage = 'Check for Empty Columns (Policy & POC)'
EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	
	
IF (SELECT COUNT(*) FROM DataIOGeneric WHERE mapJobID = @intJobID AND ISDATE(Field5) = 0) > 0
BEGIN
	SET @varMessage = 'Error: Invalid or null value in POC field'
	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	SET @intError = 3
	GOTO ERRORHANDLER  
END

IF (SELECT COUNT(*) FROM DataIOGeneric WHERE mapJobID = @intJobID AND Field4 IS NULL) > 0
BEGIN
	SET @varMessage = 'Error: Null value in Carrier Policy Number field'
	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	SET @intError = 4 
	GOTO ERRORHANDLER  
END

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/******************************************************************
  Unum Classic Edit Checks
*******************************************************************/
	
IF (@intJobID = 1497)
BEGIN
	SET @varLogMsg = 'Unum Classic Edit Checks'	

	--Zero Pad Policies with a length less than 6
	UPDATE D
		SET Field4 = CASE 
			WHEN LEN(Field4) = 1 THEN '00000' + Field4
			WHEN LEN(Field4) = 2 THEN '0000' + Field4
			WHEN LEN(Field4) = 3 THEN '000' + Field4
			WHEN LEN(Field4) = 4 THEN '00' + Field4
			WHEN LEN(Field4) = 5 THEN '0' + Field4
			ELSE Field4
		END							
	FROM DataIOGeneric D
	WHERE D.mapJobID = @intJobID
		AND D.mapDirectionFlag = 1
		AND LEN(D.Field4) < 6
		
	--Take the first 6 characters for Policies with length more than 6 and have no '-' in them
	UPDATE D
		SET Field4 = LEFT(Field4, 6)						
	FROM DataIOGeneric D
	WHERE D.mapJobID = @intJobID
		AND D.mapDirectionFlag = 1
		AND LEN(D.Field4) > 6
		AND D.Field4 NOT LIKE '%-%'
		
	UPDATE D
		SET Field4 = substring(Field4, charindex('-', Field4) - 6, 6)						
	FROM DataIOGeneric D
	WHERE D.mapJobID = @intJobID
		AND D.mapDirectionFlag = 1
		AND LEN(D.Field4) > 6
		AND D.Field4 LIKE '%-%'

	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

	IF @@ERROR != 0   
	 BEGIN  
	  SET @intError = 1  
	  GOTO ERRORHANDLER  
	 END  
END

/******************************************************************
  Remove Duplicates
*******************************************************************/
	
SET @varLogMsg = 'Remove Duplicates'	
	
INSERT INTO DataIOGeneric
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		
		,[KeyField1]
		,[KeyField2]
		,[KeyField3]
		,[Field4]
		,[Field5])
SELECT DISTINCT  @intJobID									-- [mapJobID]
		,@intJobRunLogID									-- [mapJobRunLogID]
		,0													-- [mapDirectionFlag]
		,@intSystemID										-- [mapSystemID]
		,@intClientID										-- [mapClientID]
		,NULL												-- [mapRecordType]
		,NULL												-- [mapActionCode]
		,NULL												-- [mapErrorCode]
		
		,[Field4]												-- PolicyNum
		,[Field5]												-- POC
		,CONVERT(VARCHAR(10), CONVERT(DATETIME, [Field5]), 101)	-- POC
		,[Field4]												-- PolicyNum
		,CONVERT(VARCHAR(10), CONVERT(DATETIME, [Field5]), 101)	-- POC
FROM DataIOGeneric G
WHERE G.mapJobID = @intJobID
	AND G.mapDirectionFlag = 1		
	
UPDATE DO
SET Field1 = DI.Field1,
	Field2 = DI.Field2,
	Field3 = DI.Field3
FROM DataIOGeneric DO
	INNER JOIN DataIOGeneric DI
		ON DO.mapJobID = DI.mapJobID
		AND DO.KeyField1 = DI.Field4
		AND DO.KeyField2 = DI.Field5
WHERE DO.mapJobID = @intJobID
	AND DO.mapDirectionFlag = 0
	AND DI.mapDirectionFlag = 1

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 
 
RETURN

ERRORHANDLER:
	--Get the SP Name
	Select @varStoredProc = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			WHEN 2 THEN 'Error: No Records in File'
			WHEN 3 THEN 'Error: Invalid or null value in POC field'
			WHEN 4 THEN 'Error: Null value in Carrier Policy Number field'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN