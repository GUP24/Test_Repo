CREATE  PROCEDURE stage.sp_dt_Transfer_Mapper_Archive_Data_Between_Mapper_Databases
								(
								@intJobsID					as int,
								@intSourceLoadLogID			as int,
								@varSourceServerName		as varchar(50),
								@varDestServerName 			as varchar(50),
								@varSourceMapperDBName		as varchar(50),
								@varDestMapperDBName 		as varchar(50)
								)

AS


/******************************************************************
Purpose :	This Proc will transfer Mapper Archive data from one Mapper environment
			to another.

Inputs  :   @vcTableName
		
Returns :   None

Authors	:	Richard W Collins	12/31/2007	Created

History:	

Notes:		

Sample:

DECLARE @intJobsID as int
DECLARE @intSourceLoadLogID as int
DECLARE @varSourceServerName as varchar(50)
DECLARE @varDestServerName as varchar(50)
DECLARE @varSourceMapperDBName as varchar(50)
DECLARE @varDestMapperDBName as varchar(50)



SELECT	@intJobsID				= xxxx,
		@intSourceLoadLogID 	= xxxxx,
		@varSourceServerName	= 'CAESSQLNNNH124',
		@varDestServerName		= 'CAEDBSA40\LOB1',
		@varSourceMapperDBName	= 'Mapper_50',
		@varDestMapperDBName  	= 'Mapper_50'


EXEC sp_dt_Transfer_Mapper_Archive_Data_Between_Mapper_Databases @intJobsID,
																 @intSourceLoadLogID,
																 @varSourceServerName, 
																 @varDestServerName,
																 @varSourceMapperDBName,
																 @varDestMapperDBName
																 
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)
DECLARE @intEmployersID				int	
DECLARE @intCount 					int
DECLARE @intTotal 					int
DECLARE @varArchiveTableName 		varchar(255)
DECLARE @varHistoryTableName 		varchar(255)
DECLARE @varExternalTableName 		varchar(255)
DECLARE @varSQL 					varchar(8000)
DECLARE	@intDestMapFileLoadLogID 	int


/*

DECLARE @intJobsID as int
DECLARE @intSourceLoadLogID as int
DECLARE @varSourceServerName as varchar(50)
DECLARE @varDestServerName as varchar(50)
DECLARE @varSourceMapperDBName as varchar(50)
DECLARE @varDestMapperDBName as varchar(50)



SELECT	@intJobsID				= xxx,
		@intSourceLoadLogID 	= xxxxx,
		@varSourceServerName	= 'CAESSQLNNNH124',
		@varDestServerName		= 'CAEDBSA40\LOB1',
		@varSourceMapperDBName	= 'Mapper_50',
		@varDestMapperDBName  	= 'Mapper_50'

*/





SET NOCOUNT ON

SELECT 	@intEmployersID = mapEmployersID
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

CREATE TABLE #mt
(
	RecordID int identity(1,1),
	ArchiveTableName varchar(255),
	HistoryTableName varchar(255),
	ExternalTableName varchar(255)
)

INSERT INTO #mt (ArchiveTableName, HistoryTableName, ExternalTableName)
SELECT	DISTINCT mt.ArchiveTableName, mt.HistoryTableName, mt.ExternalTableName
FROM	mapJobsFileFormats mjff
		INNER JOIN mapFieldFormats mff
			ON mff.mapFileFormatsID = mjff.mapFileFormatsID
		INNER JOIN mapTables mt
			ON mt.mapTablesID = mff.mapTablesID
WHERE	mjff.mapJobsID = @intJobsID
AND		(mt.ArchiveData = 1 OR mt.ExternalTableName IS NOT NULL)



SET @intCount = 0

SELECT @intTotal = COUNT(*)
FROM	#mt

IF(@intTotal > 0)
BEGIN

	-- Creat get new mapFileLoadLog record for transferred data
	EXEC sp_dp_GetLoadLogID @intEmployersID, @intJobsID, @intDestMapFileLoadLogID OUTPUT

END

WHILE(@intCount < @intTotal)
BEGIN

	SET @intCount = @intCount + 1
	
	-- Non Ancient History Jobs
	IF(EXISTS(SELECT * FROM #mt WHERE RecordID = @intCount AND ExternalTableName IS NULL))
	BEGIN

		SELECT @varSQL = 'DELETE FROM [' + @varDestServerName + '].[' + @varDestMapperDBName + '].[dbo].[' + ISNULL(ArchiveTableName,'') + ']
						 WHERE mapJobsID = ' + CAST(@intJobsID as varchar)
		FROM	#mt t
		WHERE t.RecordID = @intCount

		EXEC (@varSQL)
		--PRINT (@varSQL)

		SELECT @varSQL = 'INSERT INTO [' + @varDestServerName + '].[' + @varDestMapperDBName + '].[dbo].[' + ISNULL(ArchiveTableName,'') + '] 
							SELECT * FROM [' + @varSourceServerName + '].[' + @varSourceMapperDBName + '].[dbo].[' + ISNULL(HistoryTableName,'') + '] 
							WHERE mapFileLoadLogID = ' + CAST(@intSourceLoadLogID as varchar)

		FROM	#mt t
		WHERE t.RecordID = @intCount
		AND	 t.ExternalTableName IS NULL

		EXEC (@varSQL)
		--PRINT (@varSQL)

		SELECT @varSQL = 'UPDATE tn SET mapFileLoadLogID = ' + CAST(@intDestMapFileLoadLogID as varchar) + '
							FROM [' + @varDestServerName + '].[' + @varDestMapperDBName + '].[dbo].[' + ISNULL(ArchiveTableName,'') + '] tn
							WHERE tn.mapFileLoadLogID = ' + CAST(@intSourceLoadLogID as varchar)
		FROM	#mt t
		WHERE t.RecordID = @intCount
		AND	 t.ExternalTableName IS NULL						

		EXEC (@varSQL)
		--PRINT (@varSQL)
	
	END
	ELSE
	-- Ancient History Jobs
	BEGIN
	
		SELECT @varSQL = 'DELETE FROM [' + @varDestServerName + '].[' + @varDestMapperDBName + '].[dbo].[' + ISNULL(HistoryTableName,'') + ']
						 WHERE mapJobsID = ' + CAST(@intJobsID as varchar)
		FROM	#mt t
		WHERE t.RecordID = @intCount

		EXEC (@varSQL)
		--PRINT (@varSQL)

		SELECT @varSQL = 'INSERT INTO [' + @varDestServerName + '].[' + @varDestMapperDBName + '].[dbo].[' + ISNULL(HistoryTableName,'') + '] 
							SELECT * FROM [' + @varSourceServerName + '].[' + @varSourceMapperDBName + '].[dbo].[' + ISNULL(ExternalTableName,'') + '] 
							WHERE mapFileLoadLogID = ' + CAST(@intSourceLoadLogID as varchar)

		FROM	#mt t
		WHERE t.RecordID = @intCount
		AND	 t.ExternalTableName IS NOT NULL

		EXEC (@varSQL)
		--PRINT (@varSQL)

		SELECT @varSQL = 'UPDATE tn SET mapFileLoadLogID = ' + CAST(@intDestMapFileLoadLogID as varchar) + '
							FROM [' + @varDestServerName + '].[' + @varDestMapperDBName + '].[dbo].[' + ISNULL(HistoryTableName,'') + '] tn
							WHERE tn.mapFileLoadLogID = ' + CAST(@intSourceLoadLogID as varchar)
		FROM	#mt t
		WHERE t.RecordID = @intCount
		AND	 t.ExternalTableName IS NOT NULL						

		EXEC (@varSQL)
		--PRINT (@varSQL)
		
		-- Set the restore Archives key to the latest value
		UPDATE 	mjr
		SET		[Value] = CAST(@intDestMapFileLoadLogID as varchar) 
		FROM	mapJobsRegistry mjr
		WHERE	mapJobsID = @intJobsID
		AND		[KeyValue] = 'RestoreArchiveFromLoadLogID'
		
	
	END

END

DROP TABLE #mt

SET NOCOUNT OFF


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
