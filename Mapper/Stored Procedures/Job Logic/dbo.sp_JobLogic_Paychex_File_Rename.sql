CREATE PROCEDURE	stage.sp_JobLogic_Paychex_File_Rename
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
			File Rename jobs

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
  Move Minus signs to correct position
*******************************************************************/

SET @varMessage = 'Move Minus signs to correct position'

UPDATE d
SET Field11 = '-' + REPLACE(Field11, '-', '')
FROM DataIOGeneric d
WHERE d.mapJobID = @intJobID
	AND RIGHT(RTRIM(d.Field11), 1) = '-'

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	
 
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