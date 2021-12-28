SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_deathdate    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_deathdate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_deathdate]
GO

CREATE PROCEDURE [dbo].[sp_ec_deathdate]
	@intJobsID 		int,
	@varTableName 	varchar(50),
	@vcColumnName	varchar(30),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID int
DECLARE @iErrNo 		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt	char(1)

DECLARE @varSelect 		varchar(1000)
DECLARE @vcMsg 		varchar(1000)

-- Death date field is blank
SELECT @varSelect = 	'UPDATE '+ @varTableName + '
 		    	SET ErrorFlag = 1' + '
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND RecordID IN (SELECT RecordID 
					FROM ' + @varTableName + '
		    			WHERE mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
					AND ((' + @vcColumnName + ' IS NULL) 
		    			OR (LTRIM(' + @vcColumnName + ') = ''''))
					AND (CONVERT(int, PersonStatusID) = 2))'
-- PRINT (@varSelect)
EXEC(@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT  	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 		mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_deathdate_1'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 'INSERT INTO mapErrors
			SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @vcColumnName + ''', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
			FROM ' + @varTableName + '
		    	WHERE mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
			AND ((' + @vcColumnName + ' IS NULL) 
		    	OR (LTRIM(' + @vcColumnName + ') = ''''))
			AND (CONVERT(int, PersonStatusID) = 2)'

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

-- Invalid Status code when death date present
SELECT @varSelect = 	'UPDATE '+ @varTableName + '
 		    	SET ErrorFlag = 1' + '
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND RecordID IN (SELECT RecordID 
					FROM ' + @varTableName + '
		    			WHERE mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
					AND ISDATE(' + @vcColumnName + ') = 1
					AND (CONVERT(int, PersonStatusID) != 2))'
-- PRINT (@varSelect)
EXEC(@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT  	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 		mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_deathdate_2'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = '	INSERT INTO mapErrors
			SELECT ' +  CONVERT(VARCHAR(20), @intJobsID) + ', ' + CONVERT(VARCHAR(20), @intmapErrorCodesID) + ', RecordID, ''' + @vcColumnName + ''', ''' + @varTableName + ''', Null, ''' + 
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
			FROM ' + @varTableName + '
		    	WHERE mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
			AND ISDATE(' + @vcColumnName + ') = 1
			AND (CONVERT(int, PersonStatusID) != 2)'

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 4

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_deathdate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_deathdate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect

			WHEN 3 THEN 'sp_ec_deathdate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 4 THEN 'sp_ec_deathdate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

