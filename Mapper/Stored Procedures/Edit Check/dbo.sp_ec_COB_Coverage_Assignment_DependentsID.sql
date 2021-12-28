SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_COB_Coverage_Assignment_DependentsID    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_COB_Coverage_Assignment_DependentsID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_COB_Coverage_Assignment_DependentsID]
GO

CREATE PROCEDURE [dbo].[sp_ec_COB_Coverage_Assignment_DependentsID]
	@intJobsID 			int,
	@varTableName 		varchar(255),
	@varFieldName 		varchar(255),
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

DECLARE @varSelect 				varchar(1000)
DECLARE @vcMsg					varchar(1000)


SELECT @varSelect = 
	'
	UPDATE 	tn
	SET 	ErrorFlag = 1
	FROM	' + @varTableName + ' AS tn
	WHERE 	mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
	AND		tn.[' + @varFieldName + '] IS NOT NULL
	AND		tn.[' + @varFieldName + '] IN
	(
	SELECT	DISTINCT DependentsID
	FROM	BAFFInDependents AS D
	WHERE 	mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	)
	'

-- PRINT (@varSelect)
EXEC(@varSelect)

IF @@ERROR !=0 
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_COB_Coverage_Assignment_DependentsID_1'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = 
	'
	INSERT INTO mapErrors
	SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''Address'', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM	' + @varTableName + ' AS tn
	WHERE 	mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND		tn.[' + @varFieldName + '] IS NOT NULL
	AND		tn.[' + @varFieldName + '] IN
	(
	SELECT	DISTINCT DependentsID
	FROM	BAFFInDependents AS D
	WHERE 	mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	)
	'

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END


RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_COB_Coverage_Assignment_DependentsID :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_COB_Coverage_Assignment_DependentsID :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

