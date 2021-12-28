SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_zip    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_zip]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_zip]
GO

CREATE PROCEDURE [dbo].[sp_ec_zip] 
	@intJobsID 			int,
	@varTableName 		VARCHAR(50),
	@varColName 		VARCHAR(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo					int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @varSelect 				Varchar(1000)
DECLARE @vcMsg					Varchar(1000)

IF @varTableName = 'BAFFInDependents'
	SELECT @varSelect = '
		UPDATE 	' + @varTableName + '
		SET 	ErrorFlag = 1
		WHERE 	(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
		AND 	RecordID IN 
				(
				SELECT 	RecordID 
				FROM 	' + @varTableName + '
				WHERE 	mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
				AND		CAST(SameAddressAsPerson AS int) = 0
				AND 	(LEN(' + @varColName + ') = 5 AND  ISNUMERIC(' + @varColName + ') = 0)
				OR 		(LEN(' + @varColName + ') < 5)
				OR 		(LEN(' + @varColName + ') BETWEEN 6 AND 9)
				OR 		(LEN(' + @varColName + ') = 10 AND  (ISNUMERIC(SUBSTRING(' + @varColName + ', 1, 5)) = 0
				OR 		SUBSTRING(' + @varColName + ', 6, 1) <> ''-''  
				OR 		ISNUMERIC(SUBSTRING(' + @varColName + ', 7, 4)) = 0))
				)'
ELSE
	SELECT @varSelect = '
		UPDATE 	' + @varTableName + '
		SET 	ErrorFlag = 1
		WHERE 	(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
		AND 	RecordID IN 
				(
				SELECT 	RecordID 
				FROM 	' + @varTableName + '
				WHERE 	mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
				AND 	(LEN(' + @varColName + ') = 5 AND  ISNUMERIC(' + @varColName + ') = 0)
				OR 		(LEN(' + @varColName + ') < 5)
				OR 		(LEN(' + @varColName + ') BETWEEN 6 AND 9)
				OR 		(LEN(' + @varColName + ') = 10 AND  (ISNUMERIC(SUBSTRING(' + @varColName + ', 1, 5)) = 0
				OR 		SUBSTRING(' + @varColName + ', 6, 1) <> ''-''  
				OR 		ISNUMERIC(SUBSTRING(' + @varColName + ', 7, 4)) = 0))
				)'

-- PRINT (@varSelect)
EXEC (@varSelect)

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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_zip'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

IF @varTableName = 'BAFFInDependents'
	SELECT @varSelect = '
		INSERT 	INTO mapErrors
		SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
		FROM 	' + @varTableName + '
		WHERE 	mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
		AND		CAST(SameAddressAsPerson AS int) = 0
		AND 	(LEN(' + @varColName + ') = 5 AND  ISNUMERIC(' + @varColName + ') = 0)
		OR 		(LEN(' + @varColName + ') < 5)
		OR 		(LEN(' + @varColName + ') between 6 AND 9)
		OR 		(LEN(' + @varColName + ') = 10 AND  (ISNUMERIC(SUBSTRING(' + @varColName + ', 1, 5)) = 0
		OR 		SUBSTRING(' + @varColName + ', 6, 1) <> ''-''  
		OR  		ISNUMERIC(SUBSTRING(' + @varColName + ', 7, 4)) = 0))'
ELSE
	SELECT @varSelect = '
		INSERT 	INTO mapErrors
		SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
		FROM 	' + @varTableName + '
		WHERE 	mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
		AND 	(LEN(' + @varColName + ') = 5 AND  ISNUMERIC(' + @varColName + ') = 0)
		OR 		(LEN(' + @varColName + ') < 5)
		OR 		(LEN(' + @varColName + ') between 6 AND 9)
		OR 		(LEN(' + @varColName + ') = 10 AND  (ISNUMERIC(SUBSTRING(' + @varColName + ', 1, 5)) = 0
		OR 		SUBSTRING(' + @varColName + ', 6, 1) <> ''-''  
		OR  		ISNUMERIC(SUBSTRING(' + @varColName + ', 7, 4)) = 0))'
	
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
			WHEN 1 THEN 'sp_ec_zip :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_zip :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

