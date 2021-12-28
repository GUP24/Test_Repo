CREATE PROCEDURE [stage].[sp_JobLogic_Monitor_SyncTableRecordCount]

AS

/*************************************************************************
Purpose :	Counts records in Mapper sync tables and stores results
Inputs	:	
Returns	:	
Created	:	Jeremy Gannaway		09/08/2014
History	:	

*************************************************************************/

BEGIN TRY

DECLARE @varSPName		VARCHAR(50)
DECLARE @varMessage		VARCHAR(50)
DECLARE @intRecord INT = 1
DECLARE @varSql varchar(8000)
DECLARE @sql TABLE
(
	id int identity(1,1),
	varSql varchar(8000)
)

INSERT INTO @sql
SELECT 'INSERT INTO mapJobsSyncTableRecordCount SELECT ' + COLUMN_NAME + ' as JobID, ''' + TABLE_NAME + ''' as TableName, COUNT(*) as cnt FROM ' + TABLE_NAME + ' WITH (NOLOCK) GROUP BY ' + COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME IN (SELECT TableName FROM mapSync WHERE TableName NOT LIKE 'car%' AND TableName NOT LIKE '%log'  )
	AND TABLE_SCHEMA = 'DBO'
	AND COLUMN_NAME IN ('mapJobsID', 'mapJobID')

INSERT INTO @sql
SELECT 'INSERT INTO mapJobsSyncTableRecordCount SELECT mapJobsID as JobID, ''mapFileFormats'' as TableName, COUNT(*) as cnt FROM ' + TABLE_NAME + ' WITH (NOLOCK) GROUP BY mapJobsID'
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'mapJobsFileFormats'
	AND TABLE_SCHEMA = 'DBO'
	AND COLUMN_NAME IN ('mapFileFormatsID')

INSERT INTO @sql
SELECT 'INSERT INTO mapJobsSyncTableRecordCount SELECT mapJobsID as JobID, ''mapFieldFormats'' as TableName, COUNT(*) as cnt FROM ' + TABLE_NAME + ' WITH (NOLOCK) GROUP BY mapJobsID'
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'mapJobsFileFormats'
	AND TABLE_SCHEMA = 'DBO'
	AND COLUMN_NAME IN ('mapFileFormatsID')


--UNION

--Exceptions to the first query
--SELECT 'INSERT INTO mapJobsSyncTableRecordCount SELECT ' + COLUMN_NAME + ' as JobID, ''' + TABLE_NAME + ''' as TableName, COUNT(*) as cnt FROM ' + TABLE_NAME + ' WITH (NOLOCK) GROUP BY ' + COLUMN_NAME
--FROM INFORMATION_SCHEMA.COLUMNS
--WHERE TABLE_NAME IN ('mapJobsLog')
--	AND TABLE_SCHEMA = 'DBO'
--	AND COLUMN_NAME IN ('mapJobsID', 'mapJobID')

TRUNCATE TABLE mapJobsSyncTableRecordCount

WHILE(@intRecord <= (SELECT COUNT(*) FROM @sql))
BEGIN
	SELECT @varSql = varSql
	FROM @sql
	WHERE id = @intRecord
	
	EXEC(@varSql)

	SET @intRecord = @intRecord + 1
END

ALTER TABLE mapJobsSyncTableRecordCount REBUILD

END TRY
BEGIN CATCH

		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;
go
dba.stagetodbo
