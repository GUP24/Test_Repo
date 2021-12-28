CREATE procedure  stage.[sp_br_JobReplaceField](
					@intEmployersID int,
					@intJobsID 		int,
					@varFindStr 	varchar(255),
					@varReplaceStr 	varchar(255)
					)

/*
	PURPOSE:	This procedure will go through all the tables and replaces data in the fields

	INPUT:		@intmapJobsID		map Job ID
				@intmapEmployersID	map Employers ID
				@varFindStr		Search for
				@varReplaceStr		Replace with (NULL = '')

	OUTPUT:		Error code

	AUTHORS:	Christopher Richards	11/13/2001
				Thuy Bui				06/21/2004	Added FAST_FORWARD to cursor creation
				Thuy Bui				07/13/2004	Change @vcSql size to 8000
*/

AS

SET NOCOUNT ON

DECLARE @intErr		int

DECLARE @vcFieldName	varchar(100)
DECLARE @intLength		int
DECLARE @intZeroPad		int
DECLARE @vcSql			varchar(8000)
DECLARE @vcMsg			char(255)
DECLARE @vcTableName	varchar(255)

SET @intErr = 0

--select @varFindStr, @varReplaceStr

IF @varReplaceStr IS NULL
	SET @varReplaceStr = ''
	
IF @varFindStr = ''''
	SET @varFindStr = ''''''

--select @varFindStr, @varReplaceStr

--This will Get the Table Names of the Tables Involved for th Cursor
DECLARE TableCursor CURSOR FAST_FORWARD FOR		
	SELECT 	DISTINCT MT.TableName
	FROM 	mapTables MT 
			INNER JOIN mapFieldFormats MFF ON MT.mapTablesID = MFF.mapTablesID
			INNER JOIN mapJobsFileFormats MJFF ON MJFF.mapFileFormatsID = MFF.mapFileFormatsID
	WHERE 	MJFF.mapJobsID = @intJobsID

OPEN TableCursor

--Print 'Open Table Cursor'

FETCH NEXT FROM TableCursor INTO @vcTableName

WHILE @@FETCH_STATUS = 0
BEGIN
	--Print @vcTableName
	DECLARE Fields_Cursor CURSOR FAST_FORWARD FOR
		SELECT	F.FieldName
		FROM	mapTables T
			inner join mapFieldFormats F
				on T.mapTablesID = F.mapTablesID
					AND 	F.FileActive = 1
		WHERE	T.TableName = @vcTableName

	OPEN Fields_Cursor

	-- PRINT 'OPEN Fields_Cursor'

	-- Get first row
	FETCH NEXT FROM Fields_Cursor INTO @vcFieldName

	WHILE @@FETCH_STATUS = 0

	BEGIN
		--Print @vcFieldName
		-- Initialize sql statement
		SET @vcSql = ''

		-- Build update statement
		SET @vcSql = '
			UPDATE 	[' + @vcTableName  + ']
			SET 	[' + @vcFieldName + '] =	REPLACE([' + @vcFieldName + '],''' + @varFindStr + ''',''' + @varReplaceStr + ''') 
			WHERE 	mapEmployersID = ' + CAST(@intEmployersID as varchar) + ' 
			AND 	mapJobsID = ' + CAST(@intJobsID as varchar) + ' 
			AND 	[' + @vcFieldName + '] IS NOT NULL
			'

		--PRINT @vcSql
		--PRINT ''

		EXEC(@vcSql)

		SET @intErr = @@Error

		IF @intErr != 0
			BEGIN
				CLOSE Fields_Cursor
				DEALLOCATE Fields_Cursor

				CLOSE TableCursor
				DEALLOCATE TableCursor

				GOTO ERROR_HANDLER
			END

		-- Get next row
		FETCH NEXT FROM Fields_Cursor INTO @vcFieldName

	END

	CLOSE Fields_Cursor
	DEALLOCATE Fields_Cursor

	FETCH NEXT FROM TableCursor INTO @vcTableName
END

CLOSE TableCursor
DEALLOCATE TableCursor


RETURN @intErr


ERROR_HANDLER:
	BEGIN
		SET @vcMsg = 'Records  could not be UPDATED in [' + @vcTableName + '] table.'

		RAISERROR(@vcMsg, 16, 1)

		RETURN @intErr
	END




go
dba.stagetodbo
go
