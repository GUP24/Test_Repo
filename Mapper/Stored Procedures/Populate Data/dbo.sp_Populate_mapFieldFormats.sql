CREATE PROCEDURE stage.[sp_Populate_mapFieldFormats]
	@iFileFormatsID		int,
	@vcTableName		varchar(30)

/******************************************************************
Purpose :   This stored procedure will populate the mapFieldFormats table with information
			It will:
			1) Get the table id based on table name
			2) Populate mapFieldFormats with information from the sys.columns table and
			predefined values

Inputs  :	@iFileFormatsID		file format id
			@vcTableName 	table name

Returns :   None

Authors :	Hung Bui		Created		08/09/2001
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iTablesID 		int
DECLARE @iErrNo		int

DECLARE @iStartPos		int
DECLARE @iJustification	int
DECLARE @iFileActive		int
DECLARE @iTableActive	int
DECLARE @iZeroPad		int
DECLARE @iColId		int
DECLARE @iLength		int

DECLARE @vcFieldName	varchar(30)
DECLARE @vcMsg		varchar(255)
DECLARE @vcSql		varchar(3000)

SET @iStartPos = 3
SET @iJustification = 0
SET @iFileActive = 1
SET @iTableActive = 1
SET @iZeroPad = 0

IF @vcTableName IS NULL OR LEN(@vcTableName) = 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END

-- Get table id
SELECT 	@iTablesID = mapTablesID
FROM	mapTables
WHERE	TableName = @vcTableName

IF @iTablesID = 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

-- Get fields information for table
-- Declare a cursor to set the values of the boolean variables
/*
SET @vcSql = 'DECLARE Fields_Info_Cursor CURSOR FOR' + char(13)
SET @vcSql = @vcSql + 'SELECT name, colid, length' + char(13)
SET @vcSql = @vcSql + "FROM [dbo].[sys.columns]" + char(13)
SET @vcSql = @vcSql + "WHERE id = object_id(N'[dbo].[" + @vcTableName + "]')" + char(13)
SET @vcSql = @vcSql + "AND OBJECTPROPERTY(id, N'IsUserTable') = 1"
*/

SET @vcSql = '
	DECLARE Fields_Info_Cursor CURSOR FAST_FORWARD FOR
	SELECT 	name, 
			column_id as colid, 
			max_length as length
	FROM 	sys.columns
	WHERE 	object_id = object_id(''' + @vcTableName + ''')
	AND 	OBJECTPROPERTY(object_id, N''IsUserTable'') = 1
	'

-- PRINT @vcSql
EXEC(@vcSql)

-- Open Cursor --
OPEN  Fields_Info_Cursor

-- Looping through cursor
-- 	If a field name matched
-- 		set update boolean variable for that field to 1
-- 		set trigger update variable for that field to value retrieved from the table

FETCH NEXT FROM Fields_Info_Cursor into @vcFieldName, @iColId, @iLength

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- PRINT @vcFieldName + ' Start Position ' + CONVERT(varchar(30), @iStartPos)

		INSERT INTO mapFieldFormats(mapFileFormatsID, mapTablesID, FieldName, FieldOrder, Length, PositionStart, Justification, FileActive, TableFieldLength, TableActive, ZeroPad)
		VALUES(@iFileFormatsID, @iTablesID, @vcFieldName, @iColId, @iLength, @iStartPos, @iJustification, @iFileActive, @iLength, @iTableActive, @iZeroPad)

		IF @@ERROR <> 0 
			BEGIN
				CLOSE  Fields_Info_Cursor

				DEALLOCATE Fields_Info_Cursor
						
				SET @iErrNo  = 3
				
				GOTO ERRORHANDLER
			END
		
		SET @iStartPos = @iStartPos + @iLength

		FETCH NEXT FROM Fields_Info_Cursor into @vcFieldName, @iColId, @iLength
	END

-- Close Cursor --
CLOSE  Fields_Info_Cursor
DEALLOCATE Fields_Info_Cursor

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'TableName is empty.'
		
			WHEN 2 THEN 'TableName is not exist in mapTables.'
		
			WHEN 3 THEN 'Cannot INSERT into ' + @vcTableName + ' for field ' + @vcFieldName + '.'
		
			ELSE 'Unknown error occured.'

		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO
dba.stagetodbo
go
