CREATE procedure stage.sp_br_DataIO_JobApplyFunctionToFields
							(	
							@intClientID int,
							@intJobID int,
							@varFunction varchar(50)
							)
						
/******************************************************************
Purpose :   This procedure will go through all the tables and replace data in the fields

Inputs  :   ClientID
			JobID
			function name
		
Returns :   None

Authors	:	Bobby Viall			10/26/2010

History	:	

Notes	:

*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @vcFieldName		varchar(100)
DECLARE @intLength			int
DECLARE @intZeroPad			int
DECLARE @vcSql				varchar(8000)
DECLARE @vcMsg				char(255)
DECLARE @vcTableName		varchar(255)

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @varStoredProc		varchar(200)
DECLARE @varLogMsg			varchar(500)


-- This will Get the Table Names of the Tables Involved for the Cursor
SET @varLogMsg = 'Cursor: List of table names'

DECLARE TableCursor CURSOR FAST_FORWARD FOR		
	SELECT DISTINCT MT.TableName
	FROM	mapTables MT 
	INNER JOIN mapFieldFormats MFF 
		ON	MT.mapTablesID			= MFF.mapTablesID
	INNER JOIN mapJobsFileFormats MJFF 
		ON	MJFF.mapFileFormatsID	= MFF.mapFileFormatsID
	WHERE	MJFF.mapJobsID			= @intJobID

OPEN TableCursor

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

FETCH NEXT FROM TableCursor INTO @vcTableName

WHILE @@FETCH_STATUS = 0
	BEGIN
		SET @varLogMsg = 'Cursor: List of field names'
		
		DECLARE Fields_Cursor CURSOR FAST_FORWARD FOR
			SELECT	F.FieldName
			FROM	mapTables T
				inner join mapFieldFormats F
					on T.mapTablesID = F.mapTablesID
						AND	F.FileActive	= 1
			WHERE	T.TableName		= @vcTableName

		OPEN Fields_Cursor

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1
				GOTO ERRORHANDLER
			END


		-- Get first row
		FETCH NEXT FROM Fields_Cursor INTO @vcFieldName

		WHILE @@FETCH_STATUS = 0
			BEGIN
				SET @varLogMsg = 'Update: use the supplied function'

				-- Build update statement
				SET @vcSql	= '	UPDATE 	[' + @vcTableName  + ']
								SET 	[' + @vcFieldName + ']	= ' + @varFunction + '([' + @vcFieldName + '])
								WHERE 	mapClientID				= ' + CAST(@intClientID as varchar) + ' 
									AND	mapJobID				= ' + CAST(@intJobID as varchar) + ' 
									AND	[' + @vcFieldName + ']	IS NOT NULL	'

				EXEC(@vcSql)

				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1
						GOTO ERRORHANDLER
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
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
