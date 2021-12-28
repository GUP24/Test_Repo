CREATE PROCEDURE stage.sp_br_DeleteTablesForJob
								(
								@intEmployersID 			int, 
								@intJobsID 					int,
								@intDeleteAll				int = 0,
								@intPrintOnly				int	= 0
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui					06/21/2004	Added FAST_FORWARD for cursor creation

			Thuy Bui					09/22/2005	Added distinct to query to get table name.
			
			Richard W Collins			06/15/2006	TD #1402 (BAEDI) and ITG #38250
			* Cursor Removal 
			* DP.NET Logging 
			* Registry Key addition to skip DataOut Table deletion

Notes:		

Sample:

DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@intDeleteAll 		int
DECLARE	@intPrintOnly 		int

SET		@intEmployersID	=	xx
SET		@intJobsID		=	xxx
SET		@intDeleteAll	=	0
SET		@intPrintOnly	=	1


EXEC 	sp_br_DeleteTablesForJob @intEmployersID, @intJobsID, @intDeleteAll, @intPrintOnly



*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varSQL					varchar(8000)
DECLARE	@varTableName			varchar(500)
DECLARE	@intMapFileFormatsID	int
DECLARE @intLogLoadID			int

DECLARE @intRecordCount			int
DECLARE @intTotalRecordCount	int

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE @varDPDeleteTablesForJob	varchar(50)

/*

DECLARE @intEmployersID 		int, 
		@intJobsID 				int,
		@intDeleteAll			int,
		@intPrintOnly			int

SELECT	@intEmployersID 		= xxx, 
		@intJobsID 				= xxx,
		@intDeleteAll			= 0,
		@intPrintOnly			= 1
		
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_br_DeleteTablesForJob'

/*************************************************************************
	Get Job Registry Key DP_DeleteTablesForJob
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'DP_DeleteTablesForJob',
							@varDPDeleteTablesForJob OUTPUT

/*************************************************************************
	Get Job Registry Key DP_DeleteTablesForJob
	When DP_DeleteTablesForJob = 0 we will skip deletion of DO Tables
	for this job (for debugging purposes).  If the key is not present
	or equals 1 then we will delete the tables as usual
*************************************************************************/
IF( ISNULL(@varDPDeleteTablesForJob,'1') = '1')
BEGIN

	SET @intRecordCount = 0
	SET @intTotalRecordCount = 0

	/**********************************************************************************************	
	--		Delete the mapError's Table
	**********************************************************************************************/
	DELETE
	FROM	mapErrors
	WHERE 	mapJobsID = @intJobsID

	/*************************************************************************
		Get current Load Log ID for this job
	*************************************************************************/
	EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT

	/*************************************************************************
		Create Temp table to hold all tables for this interface
	*************************************************************************/
	CREATE TABLE #t
	(
		RecordID			int		Identity(1,1)	NOT NULL,
		mapFileFormatsID	int 					NULL
	)


	INSERT INTO #t (mapFileFormatsID)
	SELECT 	mapFileFormatsID
	FROM 	mapJobsFileFormats
	WHERE 	mapJobsID = @intJobsID
	AND 	[Active]=1


	SELECT 	@intTotalRecordCount	=	Count(*)
	FROM	#t


	WHILE (@intRecordCount < @intTotalRecordCount)
		BEGIN

			SET	@intRecordCount = @intRecordCount + 1
			--Get the Table Name and the Archive Table Name

			SELECT 	
					DISTINCT
					@varTableName = TableName
			FROM 	mapTables MT
					INNER JOIN mapFieldFormats MFF 
						ON 	MT.[mapTablesID] 		= 	MFF.[mapTablesID]
					INNER JOIN #t t					
						ON	t.[mapFileFormatsID]	= 	MFF.[mapFileFormatsID]
			WHERE 	t.[RecordID] = @intRecordCount

			SET	@varSQL = '
							DELETE
							FROM	' + @varTableName + '
							WHERE	mapJobsID = ' + CAST(@intJobsID as varchar)

			SET @varLogMsg = 'Delete SQL: ' + @varSQL
			
			IF @intPrintOnly = 1
				Print	(@varSQL)
			ELSE
				EXEC	(@varSQL)

				
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


			IF @@ERROR != 0 
				BEGIN
					SET @intError = 2
					GOTO ERRORHANDLER
				END


			IF	@intDeleteAll = 1
				BEGIN
					/****************
						Archive Table
					****************/
					SELECT 	@varTableName = ArchiveTableName
					FROM 	mapTables MT
							INNER JOIN mapFieldFormats MFF 	ON MT.mapTablesID = MFF.mapTablesID
					WHERE 	mapFileFormatsID = @intMapFileFormatsID
					AND		ArchiveTableName IS NOT NULL

					SET	@varSQL = '
									DELETE
									FROM	' + @varTableName + '
									WHERE	mapJobsID = ' + CAST(@intJobsID as varchar)

					
					SET @varLogMsg = 'Delete SQL: ' + @varSQL
					
					IF @intPrintOnly = 1
						Print	(@varSQL)
					ELSE
						EXEC	(@varSQL)


						EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

					/****************
						Archive History Table
					****************/
					SELECT 	@varTableName = HistoryTableName
					FROM 	mapTables MT
							INNER JOIN mapFieldFormats MFF 	ON MT.mapTablesID = MFF.mapTablesID
					WHERE 	mapFileFormatsID = @intMapFileFormatsID
					AND		HistoryTableName IS NOT NULL

					SET	@varSQL = '
									DELETE
									FROM	' + @varTableName + '
									WHERE	mapJobsID = ' + CAST(@intJobsID as varchar)

					
					SET @varLogMsg = 'Delete SQL: ' + @varSQL
					
					IF @intPrintOnly = 1
						Print	(@varSQL)
					ELSE
						EXEC	(@varSQL)

						
						EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

				END


		END -- WHILE (@intRecordCount < @intTotalRecordCount)

END --IF( ISNULL(@varDPDeleteTablesForJob,'0') = '0')
ELSE
BEGIN
	SET @varLogMsg = 'DP_DeleteTablesForJob = 1 - Skipping Deletion of DataOut Tables for Job'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
END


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
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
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
