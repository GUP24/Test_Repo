CREATE PROCEDURE stage.sp_br_ZeroPad
			@intmapEmployersID	int,
			@intmapJobsID		int

/*
	PURPOSE:	This procedure will pad the fields in indicated table with zeros in front 
			if the ZeroPad field in the mapFieldFormats was set to 1.

	INPUT:		@intmapJobsID		map Job ID
			@intmapEmployersID	map Employers ID

	OUTPUT:	Error code

	AUTHORS:	Hung Bui	07/20/2001	Created
			Christopher Richards	7/30/01	Modified
				1. Changed the Order of input Params Employers and Jobs to match the other sp's.
				2. Removed the Input Param of the Table name.
					This now will look at the Tables needed from mapJobFileFormats to 
					determine the FileFormats / Tables that will be affected.

*/

AS

SET NOCOUNT ON

DECLARE @intErr		int

DECLARE @vcFieldName	varchar(100)
DECLARE @intLength		int
DECLARE @intZeroPad		int
DECLARE @vcSql		varchar(255)
DECLARE @cPad		char(1)
DECLARE @vcMsg		char(255)
DECLARE @vcTableName	varchar(255)

SET @intErr = 0

-- Initialize padding character to zero
SET @cPad = '0'

--This will Get the Table Names of the Tables Involved for th Cursor
DECLARE TableCursor CURSOR FOR		
	SELECT DISTINCT MT.TableName
	FROM mapTables MT 
		INNER JOIN mapFieldFormats MFF ON MT.mapTablesID = MFF.mapTablesID
		INNER JOIN mapJobsFileFormats MJFF ON MJFF.mapFileFormatsID = MFF.mapFileFormatsID
	WHERE MJFF.mapJobsID = @intmapJobsID

OPEN TableCursor

--Print 'Open Table Cursor'

FETCH NEXT FROM TableCursor INTO @vcTableName

WHILE @@FETCH_STATUS = 0
BEGIN
		

	DECLARE Fields_Cursor CURSOR FOR
		SELECT	F.FieldName, F.Length, F.ZeroPad

		FROM		mapTables T
			inner join mapFieldFormats F
				on T.mapTablesID = F.mapTablesID

		WHERE	T.TableName = @vcTableName


	OPEN Fields_Cursor

	-- PRINT 'OPEN Fields_Cursor'

	-- Get first row
	FETCH NEXT FROM Fields_Cursor INTO
		@vcFieldName, @intLength, @intZeroPad

	WHILE @@FETCH_STATUS = 0

	BEGIN

		-- If ZeroPad = 1
		If @intZeroPad != 0
			BEGIN
				-- Initialize sql statement
				SET @vcSql = ''

				-- Build update statement
				SET @vcSql = 'UPDATE ' + @vcTableName + char(13)
				SET @vcSql = @vcSql + 'SET [' + @vcFieldName
				SET @vcSql = @vcSql + '] = RIGHT(REPLICATE(' + @cPad + ', ' + CONVERT(varchar(5), @intLength) + ')' 
				SET @vcSql = @vcSql + ' + ISNULL([' + @vcFieldName + '], 0), ' + CONVERT(varchar(5), @intLength) + ')' +  char(13)
				SET @vcSql = @vcSql + 'WHERE mapJobsID = ' + CONVERT(varchar(5), @intmapJobsID) + char(13)
				SET @vcSql = @vcSql + 'AND mapEmployersID = ' + CONVERT(varchar(5), @intmapEmployersID)

				-- PRINT @vcSql
				-- PRINT ''

				EXEC(@vcSql)

				SET @intErr = @@Error

				IF @intErr != 0
					BEGIN
						CLOSE Fields_Cursor
						DEALLOCATE Fields_Cursor

						GOTO ERROR_HANDLER
					END
			END

		-- Get next row
		FETCH NEXT FROM Fields_Cursor INTO
			@vcFieldName, @intLength, @intZeroPad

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
