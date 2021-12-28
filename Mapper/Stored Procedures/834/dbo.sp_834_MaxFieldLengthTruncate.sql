CREATE PROCEDURE [Stage].[sp_834_MaxFieldLengthTruncate]
	@intMapJobsID 		int,
	@intPrintSQLOnly	int	= 0

AS

/******************************************************************
Purpose :   This will truncate any fields whose field lengths are greater than
			the maximum in ANSI 834	DataOut tables.

Inputs  :   Job ID				@intmapJobsID 
			
		
Returns :   None

Authors :	Jason Carden			Created		08/15/2005
*******************************************************************/

SET NOCOUNT ON


DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSPName				varchar(255)
DECLARE @varMessage				varchar(8000)
DECLARE @varSQL 				varchar(8000)
DECLARE @varMTTableName			varchar(255)
DECLARE @varFieldName			varchar(255)
DECLARE @intMinLength			int
DECLARE @intLength				int


/****** For testing only: *********/
--DECLARE 	@intmapJobsID 		as int
--DECLARE 	@intPrintSQLOnly 	as int
--SET 		@intmapJobsID 		= 519
--SET 		@intPrintSQLOnly	= 1


DECLARE csr CURSOR FAST_FORWARD FOR
	
SELECT 	mt.TableName, 
		mff.FieldName, 
		MinLength, 
		Length
FROM	mapFieldFormats mff
		JOIN mapTables mt 				on 	mff.mapTablesID 		= 	mt.mapTablesID
		JOIN mapJobsFileFormats mjff 	on 	mjff.mapFileFormatsID 	= 	mff.mapFileFormatsID
WHERE	mjff.mapJobsID = @intMapJobsID
AND		mff.FileActive = 1

OPEN csr

FETCH NEXT FROM csr INTO @varMTTableName, @varFieldName, @intMinLength, @intLength

WHILE @@FETCH_STATUS = 0
BEGIN
	SET @varSQL = 
		'
		UPDATE 	DO
		SET		DO.['+ @varFieldName+ '] = LEFT('+ @varFieldName +','+ cast(@intLength as varchar) +')
		FROM	' + @varMTTableName + ' AS DO
		WHERE	[mapJobsID] = ' + cast(@intMapJobsID as varchar) + '
		AND		ISNULL([ErrorFlag], 0) = 0
		AND  	Len(['+ @varFieldName + ']) > ' + cast(@intLength as varchar) + '
		'

	if @intPrintSQLOnly = 1
		print @varSQL
	else
		exec (@varSQL)

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END
	FETCH NEXT FROM csr INTO @varMTTableName, @varFieldName, @intMinLength, @intLength
END

CLOSE csr 
DEALLOCATE csr


RETURN


ERRORHANDLER:
	CLOSE csr
	DEALLOCATE csr

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error executing Dynamic SQL for DO Tables.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
Exec DBA.StagetoDBO
GO