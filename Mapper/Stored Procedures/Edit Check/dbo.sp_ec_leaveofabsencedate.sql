SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_leaveofabsencedate    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_leaveofabsencedate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_leaveofabsencedate]
GO

CREATE PROCEDURE [dbo].[sp_ec_leaveofabsencedate]
	@intJobsID 			int,
	@varTableName 		varchar(50),
	@vcColumnName		varchar(30),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo		 			int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @varSelect 				varchar(1000)
DECLARE @vcMsg 					varchar(1000)

-- Leave of absence date field is blank when status is active
SELECT @varSelect = '
	UPDATE 	' + @varTableName + '
	SET 	ErrorFlag = 1
	WHERE 	(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
	AND 	RecordID IN 
			(
			SELECT RecordID 
			FROM 	' + @varTableName + '
			WHERE 	mapJobsID = ' + CAST(@intJobsID AS varchar) + '
			AND 	ISDATE(' + @vcColumnName + ') = 1
			AND 	(CAST(PersonStatusID AS int) = 14)
			AND		LeaveOfAbsenceReturnDate IS NULL
			)'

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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_leaveofabsencedate'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = '
	INSERT INTO mapErrors
	SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @vcColumnName + ''', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + '
	WHERE 	mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND 	ISDATE(' + @vcColumnName + ') = 1
	AND 	(CAST(PersonStatusID AS int) = 14)
	AND		LeaveOfAbsenceReturnDate IS NULL'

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
			WHEN 1 THEN 'sp_ec_leaveofabsencedate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_leaveofabsencedate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

