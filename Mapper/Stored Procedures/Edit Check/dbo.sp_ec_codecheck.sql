SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_codecheck    Script Date: 4/5/2002 10:25:38 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_codecheck]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_codecheck]
GO

CREATE PROCEDURE [dbo].[sp_ec_codecheck]
	@intEmployersID 	int,
	@intJobsID 		int,
	@varTableName 	varchar(50),
	@varColName 		varchar(50),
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
DECLARE @varSelect 		varchar(8000)
DECLARE @vcMsg 		varchar(1000)

-- Gender field is not require for Beneficiary Only
IF UPPER(@varTableName) = 'BAFFINDEPENDENTS' AND UPPER(@varColName) = 'GENDER'

SET @varSelect = 	'UPDATE ' + @varTableName + '
 		    	SET ErrorFlag = 1 
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND RecordID IN (SELECT RecordID 
						FROM ' + @varTableName + '
		    				WHERE  UPPER(ltrim(rtrim(' + @varColName + '))) NOT IN (SELECT UPPER(ltrim(rtrim(CodeValue))) 
													FROM Conversion
		    				 				      			WHERE TableName = ''' + @varTableName + ''' 
													AND ColumnName = ''' + @varColName + ''' 
													AND MapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) + '	
													AND  MapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + ')
						AND ' + @varColName + ' IS NOT NULL
						AND CONVERT(int, IsBeneficiary) != 1
						AND MapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) + '	
						AND  MapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + ')'

ELSE

SET @varSelect = 	'UPDATE ' + @varTableName + '
 		    	SET ErrorFlag = 1 
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND RecordID IN (SELECT RecordID 
						FROM ' + @varTableName + '
		    				WHERE  UPPER(ltrim(rtrim(' + @varColName + '))) NOT IN (SELECT UPPER(ltrim(rtrim(CodeValue))) 
													FROM Conversion
		    				 				      			WHERE TableName = ''' + @varTableName + ''' 
													AND ColumnName = ''' + @varColName + ''' 
													AND MapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) + '	
													AND  MapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + ')
						AND ' + @varColName + ' IS NOT NULL
						AND MapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) + '	
						AND  MapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + ')'

-- PRINT (@varSelect)
-- IF @varColName = 'PersonStatusID' PRINT @varSelect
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

FROM 		mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_codecheck'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

-- Gender field is not require for Beneficiary Only
IF UPPER(@varTableName) = 'BAFFINDEPENDENTS' AND UPPER(@varColName) = 'GENDER'

SET @varSelect = 'INSERT INTO mapErrors 
			SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
			FROM ' + @varTableName  + '
		    	WHERE  UPPER(ltrim(rtrim(' + @varColName + '))) NOT IN (SELECT UPPER(ltrim(rtrim(CodeValue))) 
										FROM Conversion
		    				 				WHERE TableName = ''' + @varTableName + ''' 
										AND ColumnName = ''' + @varColName + ''' 
										AND MapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) + '	
										AND  MapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + ')
			AND ' + @varColName + ' IS NOT NULL
			AND CONVERT(int, IsBeneficiary) != 1
			AND MapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) + '	
			AND  MapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID)

ELSE

SET @varSelect = 'INSERT INTO mapErrors 
			SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
			FROM ' + @varTableName  + '
		    	WHERE  UPPER(ltrim(rtrim(' + @varColName + '))) NOT IN (SELECT UPPER(ltrim(rtrim(CodeValue))) 
										FROM Conversion
		    				 				WHERE TableName = ''' + @varTableName + ''' 
										AND ColumnName = ''' + @varColName + ''' 
										AND MapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) + '	
										AND  MapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID) + ')
			AND ' + @varColName + ' IS NOT NULL
			AND MapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersID) + '	
			AND  MapJobsID = ' + CONVERT(VARCHAR(20),@intJobsID)

-- PRINT @varSelect
-- IF @varColName = 'PersonStatusID' PRINT @varSelect
EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_codecheck :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_codecheck :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN





















GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

