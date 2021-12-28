CREATE procedure  stage.eeMapper.[sp_br_Replace_Char_For_Job]
							(
							@intJobsID 	int,
							@cFind		varchar(10),
							@cReplace	varchar(10)
							)

/*
	PURPOSE:	This procedure will go through all the tables and replaces data in the fields

	INPUT:		@intmapJobsID		map Job ID
				@varFunction		FunctionName

				--Example
				@varFunction = 'UPPER'
				This will Upper Case All the fields in the Outbound File

	OUTPUT:		Error code

	AUTHORS:	Christopher Richards	11/13/2001
				Thuy Bui				11/15/2004	Created
*/

AS

SET NOCOUNT ON

DECLARE @intErr		int

DECLARE @vcFieldName	varchar(100)
DECLARE @intLength		int
DECLARE @intZeroPad		int
DECLARE @vcSql			varchar(255)
DECLARE @vcMsg			char(255)
DECLARE @vcTableName	varchar(255)

/*
DECLARE @intJobsID 	int,
		@cFind		varchar(10),
		@cReplace	varchar(10)

SELECT	@intJobsID 	=	xxx,
		@cFind		=	'"',
		@cReplace	=	''
*/

SET @intErr = 0

--This will Get the Table Names of the Tables Involved for th Cursor
DECLARE TableCursor_JAF_JOB CURSOR FAST_FORWARD FOR		
	
SELECT 	DISTINCT MT.TableName
FROM 	mapTables MT 
		INNER JOIN mapFieldFormats AS MFF 	ON 	MT.[mapTablesID] 		= MFF.[mapTablesID]
		INNER JOIN mapJobsFileFormats MJFF 	ON 	MJFF.[mapFileFormatsID] = MFF.[mapFileFormatsID]
WHERE 	MJFF.[mapJobsID] = @intJobsID


OPEN TableCursor_JAF_JOB
--Print 'Open Table Cursor'

FETCH NEXT FROM TableCursor_JAF_JOB INTO @vcTableName

WHILE @@FETCH_STATUS = 0
BEGIN
	--Print @vcTableName
	DECLARE Fields_Cursor CURSOR FAST_FORWARD FOR

	SELECT	F.[FieldName]
	FROM	mapTables T, 
			mapFieldFormats F
	WHERE	T.[TableName] 	= @vcTableName
	AND 	T.[mapTablesID] = F.[mapTablesID]
	AND 	F.[FileActive] 	= 1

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
					SET 	[' + @vcFieldName + '] = REPLACE([' + @vcFieldName + '], ''' + @cFind + ''', ''' + @cReplace + ''')
					WHERE 	[mapJobsID] = ' + CAST(@intJobsID as varchar) + ' 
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

						CLOSE TableCursor_JAF_JOB
						DEALLOCATE TableCursor_JAF_JOB

						GOTO ERROR_HANDLER
					END

				-- Get next row
				FETCH NEXT FROM Fields_Cursor INTO
					@vcFieldName

			END

	CLOSE Fields_Cursor
	DEALLOCATE Fields_Cursor

	FETCH NEXT FROM TableCursor_JAF_JOB INTO @vcTableName
END

CLOSE TableCursor_JAF_JOB
DEALLOCATE TableCursor_JAF_JOB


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
