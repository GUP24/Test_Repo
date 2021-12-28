CREATE PROCEDURE stage.sp_sync_Tables_ArchiveCount
								(
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History	:	Bobby Viall					12/03/2010
				added bSwift functionality

Notes	:		

Sample	:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE	@varArcTableName	varchar(500)
DECLARE @SQL				nvarchar(4000)
DECLARE @intRC				int
DECLARE @intFL				int
DECLARE @intCount			int 
DECLARE @intTotal			int 
DECLARE @varJobsID			varchar(10)
DECLARE @paramdef			nvarchar(50)
DECLARE @dteJobRun			datetime

/*

DECLARE @intJobsID as int

SET @intJobsID = xxx

*/

SET NOCOUNT ON

CREATE TABLE #MT
(
	RecordID int identity(1,1),
	mapTablesID int,
	ArchiveTableName varchar(255),
	ArchiveCount int,
	mapFileLoadLogID int,
	JobDate datetime
		
)

INSERT INTO #MT (mapTablesID, ArchiveTableName)
	SELECT DISTINCT MT.mapTablesID, ArchiveTableName
	FROM	mapTables MT  
	INNER JOIN mapFieldFormats MFF 
		ON	MT.mapTablesID			= MFF.mapTablesID  
	INNER JOIN mapJobsFileFormats JFF 
		ON	MFF.mapFileFormatsID	= JFF.mapFileFormatsID  
	WHERE	 mapJobsID				= @intJobsID  	

SELECT	@intTotal = COUNT(*)
FROM	#MT

SET @intCount = 0
SET @varJobsID = CAST(@intJobsID as varchar)

WHILE(@intCount < @intTotal)
	BEGIN
		SET	@SQL = ''	
		SET	@intCount = @intCount + 1
		SELECT	@varArcTableName = ArchiveTableName FROM #MT WHERE RecordID = @intCount
		
		IF(@varArcTableName LIKE '%DataIO%')
			BEGIN	
				SELECT @SQL =  
						N'
						SELECT	@intRC = COUNT(*)
						FROM	' + t.ArchiveTableName + '
						WHERE	mapJobID = ' + CAST(@varJobsID as nvarchar) + '
						
						SELECT	@intFL = mapJobRunLogID
						FROM 	' + t.ArchiveTableName + '
						WHERE	mapJobID = ' + CAST(@varJobsID as nvarchar) + '
						'
				FROM	#MT t
				WHERE	t.RecordID = @intCount
					AND	t.ArchiveTableName IS NOT NULL
			END
		ELSE
			BEGIN
				SELECT @SQL =  
						N'
						SELECT	@intRC = COUNT(*)
						FROM	' + t.ArchiveTableName + '
						WHERE	mapJobsID = ' + CAST(@varJobsID as nvarchar) + '
						
						SELECT	@intFL = mapFileLoadLogID
						FROM 	' + t.ArchiveTableName + '
						WHERE	mapJobsID = ' + CAST(@varJobsID as nvarchar) + '
						'
				FROM	#MT t
				WHERE	t.RecordID = @intCount
					AND	t.ArchiveTableName IS NOT NULL
			END
			
		
		IF(@SQL != '')
			BEGIN		
				SET @paramdef = N' @intRC int OUTPUT, @intFL int OUTPUT'
			
				EXEC sp_executesql @SQL, @paramdef, @intRC OUTPUT, @intFL OUTPUT

				SELECT	@dteJobRun			= max(DataChangeDate)
				FROM	mapJobsLog
				WHERE	mapFileLoadLogID	= ISNULL(@intFL,0)
					AND DataChangeDate		IS NOT NULL

				UPDATE t
				SET		ArchiveCount		= ISNULL(@intRC,0),
						mapFileLoadLogID	= ISNULL(@intFL,0),
						JobDate				= @dteJobRun
				FROM	#MT t
				WHERE	t.RecordID			= @intCount
					AND	t.ArchiveTableName	IS NOT NULL
			END

	END


SELECT	DISTINCT MT.*, t.ArchiveCount, t.mapFileLoadLogID, t.JobDate as Date
FROM	mapTables MT
INNER JOIN #MT t
	ON	t.[mapTablesID] = MT.[mapTablesID]

DROP TABLE #MT


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

SET NOCOUNT OFF

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem counting archive records.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
