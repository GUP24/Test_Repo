CREATE PROCEDURE stage.sp_dp_GetArchiveLoadLogID
	(
		@intEmployersID as int,
		@intJobsID 		as int,
		@intLoadLogID   as int,
		@intPrintOnly	int	=	0

	)

AS


/******************************************************************
Purpose :	This Proc will get the archive load log id for a given
			job. This id will eventually be store in the mapJobsLog
			table 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala				Created		12/17/2007

History:	
			
Notes:		

Sample:

exec 		sp_dp_GetArchiveLoadLogID 1094
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varArchiveTableName	varchar(255)
DECLARE	@varHistoryTableName	varchar(255)

/*
	DECLARE @intEmployersID		int
	DECLARE @intJobsID			int
	DECLARE @intLoadLogID		as int
	DECLARE @intPrintOnly		as int
	SET @intEmployersID			= 99
	SET @intJobsID 				= 9999
	SET @intLoadLogID 			= 99999
	SET @intPrintOnly 			= 1
*/

DECLARE @varLogMsg					varchar(200)
DECLARE @varSQL						nvarchar(1000)
DECLARE	@paramdef 					nvarchar(1000)
DECLARE @varCount					int
DECLARE @varArchiveFileLoadLogID 	int
DECLARE @varHistoryFileLoadLogID 	int
DECLARE @varJobsType				int
DECLARE @ProprietaryInboundChangeAnalysis int


SET @varSPName	 = 'sp_dp_GetArchiveLoadLogID'

SET @varArchiveFileLoadLogID	 = -1
SET @varCount = 0

/*************************************************************************
	Get the job type from mapJobs table
*************************************************************************/

	SET @varSQL	 = N''+
		'SET @varJobsType  = (SELECT mapJobsTypeID  
			FROM 	mapJobs MJ
			 WHERE 	mapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + ')'

	SET @paramdef = N'@varJobsType int Output'
	
	IF @intPrintOnly = 1
		PRINT @varSQL
	ELSE
		EXEC sp_executesql @varSQL, @paramdef, @varJobsType Output
		
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
	
			GOTO ERRORHANDLER
		END

/*************************************************************************
	Check if RestoreArchiveFromLoadLogID key exists in the mapJobRegistry
	table. if exists, use the KeyValue instead of what is in the Archive
	table.
*************************************************************************/
	SET @varSQL  = 
			'SET @varArchiveFileLoadLogID = (ISNULL((SELECT Value 
			FROM mapJobsRegistry MJ
			 WHERE 	mapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + '
			 AND KeyValue = ''RestoreArchiveFromLoadLogID'''+ '), -1))'

	SET @paramdef = N'@varArchiveFileLoadLogID int Output'
	
	IF @intPrintOnly = 1
		PRINT @varSQL
	ELSE
		BEGIN
			EXEC sp_executesql @varSQL, @paramdef, @varArchiveFileLoadLogID Output
			IF @varArchiveFileLoadLogID <> -1
				SET @varCount  = 1
		END

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 2

			GOTO ERRORHANDLER
		END

	IF (@varArchiveFileLoadLogID = -1 AND @varJobsType <> 1) -- Not an 834 job
		BEGIN

			/*************************************************************************
				Get the Archive table name 
			*************************************************************************/

			SET @varSQL	 = N''+
				'SET @varArchiveTableName  = (SELECT TOP 1 ArchiveTableName 
					FROM 	mapTables MT
							INNER JOIN mapFieldFormats MFF 		ON MT.mapTablesID 		= MFF.mapTablesID
							INNER JOIN mapJobsFileFormats MJFF 	ON MFF.mapFileFormatsID = MJFF.mapFileFormatsID
					 WHERE 	mapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + 
					 ' 	AND	ArchiveTableName IS NOT NULL
						AND	ArchiveData = 1)
					 '

			SET @paramdef = N'@varArchiveTableName varchar(255) Output'

			IF @intPrintOnly = 1
				PRINT @varSQL
			ELSE
				EXEC sp_executesql @varSQL, @paramdef, @varArchiveTableName Output

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 3

					GOTO ERRORHANDLER
				END

			/*************************************************************************
				If record count is 0, then use '-1' for load log id else use loadlogid
				from the archive file.
			*************************************************************************/

			SET @varSQL	 = N''+
				'SELECT @varCount = COUNT(*) 
					FROM ' +  @varArchiveTableName + 
					' WHERE 	mapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + ''

			SET @paramdef = N'@varCount int Output'

			IF @intPrintOnly = 1
				PRINT @varSQL
			ELSE
				EXEC sp_executesql @varSQL, @paramdef, @varCount Output
				
			IF @@ERROR != 0 
				BEGIN
					SET @intError = 4
			
					GOTO ERRORHANDLER
				END
		END
		
	IF @varCount = 0
			SET @varArchiveFileLoadLogID = -1
	ELSE 
	BEGIN
			/*************************************************************************
				Get the FileLoadLogID from the Archive table
			*************************************************************************/

			SET @varSQL  = 
					' SET @varArchiveFileLoadLogID = (SELECT TOP 1 mapFileLoadLogID 
					FROM ' +  @varArchiveTableName + 
					' WHERE 	mapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + ')'

			SET @paramdef = N'@varArchiveFileLoadLogID int Output'
			IF @intPrintOnly = 1
				PRINT @varSQL
			ELSE
				EXEC sp_executesql @varSQL, @paramdef, @varArchiveFileLoadLogID Output
			
			IF @@ERROR != 0 
				BEGIN
					SET @intError = 5
			
					GOTO ERRORHANDLER
				END
	END
	
/*************************************************************************
	If inbound job with track changes, get the file load log ID from 
	the Archive History table. This extra code is added because the 
	data processor already updates the history table with the current 
	load log id so we need to get the load log id that is the next
	greater than the max.
*************************************************************************/
	
	-- Check for registry key. This is specifically for jobs like Sate Of Michigan H01
	exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ProprietaryInboundChangeAnalysis', @ProprietaryInboundChangeAnalysis  OUTPUT

	IF @varJobsType = 55 OR  ISNULL(@ProprietaryInboundChangeAnalysis,0) = 1 -- InBound BAFF Change Analysis 
	BEGIN
			SET @varSQL	 = N''+
				'SET @varHistoryTableName  = (SELECT TOP 1 HistoryTableName 
					FROM 	mapTables MT
							INNER JOIN mapFieldFormats MFF 		ON MT.mapTablesID 		= MFF.mapTablesID
							INNER JOIN mapJobsFileFormats MJFF 	ON MFF.mapFileFormatsID = MJFF.mapFileFormatsID
					 WHERE 	mapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + 
					 ' 	AND	HistoryTableName IS NOT NULL
						AND	ArchiveData = 1)
					 '
			SET @paramdef = N'@varHistoryTableName varchar(255) Output'

			IF @intPrintOnly = 1
				PRINT @varSQL
			ELSE
				EXEC sp_executesql @varSQL, @paramdef, @varHistoryTableName Output

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 6

					GOTO ERRORHANDLER
				END

			SET @varSQL	 = N''+
				'SELECT @varCount = COUNT(*) 
					FROM ' +  @varHistoryTableName + 
					' WHERE 	mapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + ''

			SET @paramdef = N'@varCount int Output'

			IF @intPrintOnly = 1
				PRINT @varSQL
			ELSE
				EXEC sp_executesql @varSQL, @paramdef, @varCount Output
				
			IF @@ERROR != 0 
				BEGIN
					SET @intError = 7
			
					GOTO ERRORHANDLER
				END
			 
			IF @varCount = 0
					SET @varArchiveFileLoadLogID = -1
			ELSE 
			BEGIN
					/*************************************************************************
						Get the FileLoadLogID from the History table
					*************************************************************************/

					SET @varSQL  = 
							' SET @varHistoryFileLoadLogID = (SELECT TOP 1 mapFileLoadLogID 
							FROM ' +  @varHistoryTableName + 
							' WHERE 	mapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + 
							' AND mapFileLoadLogID < ' + CONVERT(VARCHAR(20),@intLoadLogID) + 
							' ORDER BY mapFileLoadLogID DESC)'

					SET @paramdef = N'@varHistoryFileLoadLogID int Output'
					IF @intPrintOnly = 1
						PRINT @varSQL
					ELSE
						EXEC sp_executesql @varSQL, @paramdef, @varHistoryFileLoadLogID Output
						
					IF @@ERROR != 0 
						BEGIN
							SET @intError = 8

							GOTO ERRORHANDLER
						END

					SET @varArchiveFileLoadLogID = @varHistoryFileLoadLogID

			END
	END	

/*************************************************************************
	Update the mapFileLoadLogID table with the ArchiveFileLoadLogID
*************************************************************************/
IF @intPrintOnly = 1
	PRINT 'Update MapFileLoadLog'
ELSE
	UPDATE mFLL
	SET ArchiveFileLoadLogID = @varArchiveFileLoadLogID
	FROM MapFileLoadLog mFLL
	WHERE mapJobsID = @intJobsID
	AND mapFileLoadLogID = @intLoadLogID
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:

	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
			'Error There was a Problem Updating ArchiveFileLoadLogID. - ' + CONVERT(VARCHAR(20),@intError)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
