create procedure stage.sp_DataIO_Conversion_ForJobTables
							(
								@intClientID		as int, 
								@intJobID 			as int,  
								@intJobRunLogID		as int
							)


AS


/******************************************************************
Purpose :	This Proc will call the conversion for all the Tables for the Job

Inputs  :   ClientID
			JobID
		
Returns :   None

Authors	:	Bobby Viall				03/10/2011

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE	@varTableName			varchar(500)
DECLARE	@intMapFileFormatsID	int
DECLARE @intBaseTranCount		int

SET @varStoredProc = 'sp_DataIO_Conversion_ForJobTables'


SET @varLogMsg = 'DECLARE FileFormatsCursor cursor'

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT

--Loop Through all the Tables that we are supposed to be tracking Changes for.
DECLARE FileFormatsCursor CURSOR FAST_FORWARD FOR
	SELECT 	mapFileFormatsID
	FROM 	mapJobsFileFormats
	WHERE 	mapJobsID	= @intJobID
		AND [Active]	= 1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


SET @varLogMsg = 'OPEN FileFormatsCursor'

OPEN FileFormatsCursor
	FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID

	WHILE @@FETCH_STATUS = 0
		BEGIN
			--Get the Table Name and the Archive Table Name
			SELECT 	DISTINCT @varTableName = TableName
			FROM 	mapTables MT
			INNER JOIN mapFieldFormats MFF
				ON	MT.mapTablesID		= MFF.mapTablesID
			WHERE 	mapFileFormatsID	= @intMapFileFormatsID

			EXEC 	sp_DataIO_Conversion	@intClientID, 
											@intJobID,  
											@intJobRunLogID, 
											@varTableName

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 10
					GOTO ERRORHANDLER
				END

			FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID
		END

CLOSE FileFormatsCursor
DEALLOCATE FileFormatsCursor

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at: ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
