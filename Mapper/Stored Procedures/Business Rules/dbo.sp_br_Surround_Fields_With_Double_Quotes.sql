CREATE procedure stage.sp_br_Surround_Fields_With_Double_Quotes
							(
							@intJobsID 		int,
							@intNULLDoubleQuotes int = 0,
							@intPrintSQLOnly int = 0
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
				Thuy Bui				12/16/2003
				Thuy Bui				06/32/3005	Added FAST_FORWARD to cursor creation
				Richard W Collins		04/22/2005	Added optional Debug Parameter to Display SQL only
*/

AS

SET NOCOUNT ON

DECLARE @intErr			int

DECLARE @vcFieldName	varchar(100)
DECLARE @vcSql			varchar(8000)
DECLARE @vcMsg			char(255)
DECLARE @vcTableName	varchar(255)
DECLARE @cDQ 			char(1) 

/*
DECLARE @intJobsID 	int

SET		@intJobsID 	= xx
*/

SET @intErr = 0
SET @cDQ = '"'

--This will Get the Table Names of the Tables Involved for this Cursor
DECLARE TableCursor_JAF_JOB CURSOR FAST_FORWARD FOR		

SELECT 	DISTINCT MT.TableName
FROM 	mapTables MT 
		INNER JOIN mapFieldFormats MFF ON MT.mapTablesID = MFF.mapTablesID
		INNER JOIN mapJobsFileFormats MJFF ON MJFF.mapFileFormatsID = MFF.mapFileFormatsID
WHERE 	MJFF.mapJobsID = @intJobsID

OPEN TableCursor_JAF_JOB

--Print 'Open Table Cursor'

FETCH NEXT FROM TableCursor_JAF_JOB INTO @vcTableName

WHILE @@FETCH_STATUS = 0
	BEGIN
		--Print @vcTableName
		DECLARE Fields_Cursor CURSOR FOR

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
			if @intNULLDoubleQuotes = 0
			BEGIN
			SET @vcSql = 
				'
				UPDATE 	[' + @vcTableName  + ']
				SET 	[' + @vcFieldName + '] = ''' + @cDQ + ''' + ISNULL([' + @vcFieldName + '], '''') + ''' + @cDQ + '''
				WHERE  [mapJobsID] = ' + CAST(@intJobsID as varchar) + '  
    			AND  LEFT([' + @vcFieldName + '], 1) != ''' + @cDQ + '''  
    			AND  RIGHT([' + @vcFieldName + '], 1) != ''' + @cDQ + '''  
    			' 
			END
			ELSE
			BEGIN
			SET @vcSql = 
				'
				UPDATE 	[' + @vcTableName  + ']
				SET 	[' + @vcFieldName + '] = ''' + @cDQ + ''' + ISNULL([' + @vcFieldName + '], '''') + ''' + @cDQ + '''
				WHERE 	[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
				AND		( (LEFT([' + @vcFieldName + '], 1) != ''' + @cDQ + '''
				AND		RIGHT([' + @vcFieldName + '], 1) != ''' + @cDQ + ''')
				OR		ISNULL([' + @vcFieldName + '], '''') = '''' )
				'
			
			END
			IF @intPrintSQLOnly = 1
			  BEGIN
			    PRINT (@vcSql)
			  END
			ELSE
			  BEGIN
			    EXEC(@vcSql)
			  END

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
			FETCH NEXT FROM Fields_Cursor INTO @vcFieldName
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
