CREATE PROCEDURE stage.sp_ec_lengthcheck
	@intJobsID 			int,
	@varTableName 		VARCHAR(50),
	@varColName 		VARCHAR(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	as int
DECLARE @iErrNo					as int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @iFieldLength			int

DECLARE @cErrorTypeDflt	char(1)

DECLARE @varSelect 		as Varchar(1000)
DECLARE @vcMsg			as Varchar(1000)


SELECT	@iFieldLength = Length
FROM	mapJobsFileFormats mjff
		INNER JOIN mapFileFormats AS mff
			ON mff.mapFileFormatsID = mjff.mapFileFormatsID
		INNER JOIN mapFieldFormats AS Fld
			ON Fld.mapFileFormatsID = mff.mapFileFormatsID
		INNER JOIN mapTables AS mt
			ON mt.mapTablesID = Fld.mapTablesID
WHERE	mjff.mapjobsid = @intJobsID
AND		mt.TableName = @varTableName
AND		Fld.FieldName = @varColName


SELECT @varSelect = 
	'
	UPDATE 	tn
	SET 	ErrorFlag = 1 
	FROM 	' + @varTableName + ' AS tn
	WHERE 	mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
	AND 	LEN(' + @varColName + ') > ' + CAST(@iFieldLength AS varchar)


-- PRINT (@varSelect)
EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_lengthcheck'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = 
	'
	INSERT 	INTO mapErrors
	SELECT 	' +  CAST(@intJobsID AS varchar) + ', ' + CAST(@intmapErrorCodesID AS varchar) + ', RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + ' AS tn
	WHERE 	mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND 	LEN(' + @varColName + ') > ' + CAST(@iFieldLength AS varchar)


-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_lengthcheck :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_lengthcheck :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


go
dba.stagetodbo
go
