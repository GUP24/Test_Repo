SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_codecheck_OrgFields_PLI    Script Date: 4/5/2002 10:25:38 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_codecheck_OrgFields_PLI]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_codecheck_OrgFields_PLI]
GO

CREATE PROCEDURE [dbo].[sp_ec_codecheck_OrgFields_PLI]
	@iEmpID 		int,
	@iJobID 		int,
	@iMin			int,
	@iMax			int,
	@vcTableName		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

SET NOCOUNT ON

DECLARE @imapErrorCodesID 	int
DECLARE @iFieldCount		int
DECLARE @iErrNo 		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt	char(1)

DECLARE @vcSelect 		varchar(1000)
DECLARE @vcMsg 		varchar(1000)

SET @iFieldCount = @iMin

WHILE @iFieldCount < @iMax + 1
	BEGIN
		SET @vcSelect = 'UPDATE ' + @vcTableName + char(13)
		SET @vcSelect = @vcSelect + 'SET 		ErrorFlag = 1' + char(13)
		SET @vcSelect = @vcSelect + 'WHERE 	(ERRORFLAG = 0 OR ERRORFLAG IS NULL)' + char(13)
		SET @vcSelect = @vcSelect + 'AND 		RecordID IN (SELECT RecordID' + char(13)
		SET @vcSelect = @vcSelect + '		FROM 		' + @vcTableName + char(13)
		SET @vcSelect = @vcSelect + '		WHERE 	UPPER(LTRIM(RTRIM(OrgField' + CONVERT(char(1), @iFieldCount) + 'ID))) IS NOT NULL' + char(13)
		SET @vcSelect = @vcSelect + '		AND 		UPPER(LTRIM(RTRIM(OrgField' + CONVERT(char(1), @iFieldCount) + 'ID))) NOT IN ' + char(13)
		SET @vcSelect = @vcSelect + '			(SELECT 	UPPER(LTRIM(RTRIM(cofl.EmployerKey)))' + char(13)
		SET @vcSelect = @vcSelect + '			FROM 		camOrgFieldsValues31 AS cofl INNER JOIN camEmployers AS e' + char(13)
		SET @vcSelect = @vcSelect + '						ON cofl.EmployersID = e.EmployersID ' + char(13)
		SET @vcSelect = @vcSelect + '			WHERE 	e.EmployerKey = ' + CONVERT(varchar(5), @iEmpID) + char(13)
		SET @vcSelect = @vcSelect + '			AND 		e.orgfield' + CONVERT(char(1), @iFieldCount) + 'label = cofl.orgfieldlabel)' + char(13)
		SET @vcSelect = @vcSelect + '		AND mapJobsID = ' + CAST(@iJobID AS varchar) + ')'
		
		-- PRINT @vcSelect
		EXEC(@vcSelect)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 1

				GOTO ERRORHANDLER
			END

		-- Error Logging 
		SELECT  	@imapErrorCodesID = mapErrorCodesID,
				@cErrorTypeDflt = ErrorTypeDefault,
				@iInternalReviewDflt = InternalReviewDefault,
				@iExternalReviewDflt = ExternalReviewDefault

		FROM 		mapErrorCodes

		WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_codecheck_OrgFields_PLI'

		SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
		SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
		SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

		SET @vcSelect = 'INSERT INTO mapErrors' + char(13)
		SET @vcSelect = @vcSelect + 'SELECT 	' +  CONVERT(varchar(20), @iJobID) + ', ' + CONVERT(varchar(20), @imapErrorCodesID) + ', RecordID, ''OrgField' + CONVERT(char(1), @iFieldCount) + 'ID'', '''
		SET @vcSelect = @vcSelect + @vcTableName + ''', Null, '''+ @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + char(13)
		SET @vcSelect = @vcSelect + 'FROM 		' + @vcTableName + char(13)
		SET @vcSelect = @vcSelect + 'WHERE 	UPPER(LTRIM(RTRIM(OrgField' + CONVERT(char(1), @iFieldCount) + 'ID))) IS NOT NULL' + char(13)
		SET @vcSelect = @vcSelect + 'AND 		UPPER(LTRIM(RTRIM(OrgField' + CONVERT(char(1), @iFieldCount) + 'ID))) NOT IN' + char(13)
		SET @vcSelect = @vcSelect + '		(SELECT 	UPPER(LTRIM(RTRIM(cofl.EmployerKey)))' + char(13)
		SET @vcSelect = @vcSelect + '		FROM 		camOrgFieldsValues31 AS cofl INNER JOIN camEmployers AS e' + char(13)
		SET @vcSelect = @vcSelect + '					ON cofl.EmployersID = e.EmployersID ' + char(13)
		SET @vcSelect = @vcSelect + '		WHERE 	e.EmployerKey = ' + CONVERT(varchar(5), @iEmpID) + char(13)
		SET @vcSelect = @vcSelect + '		AND 		e.orgfield' + CONVERT(char(1), @iFieldCount) + 'label = cofl.orgfieldlabel)' + char(13)
		SET @vcSelect = @vcSelect + 'AND 		mapJobsID = ' + CAST(@iJobID AS varchar)

		-- PRINT @vcSelect
		EXEC(@vcSelect)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 2

				GOTO ERRORHANDLER
			END

		SET @iFieldCount = @iFieldCount + 1
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_codecheck_OrgFields_PLI :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSelect

			WHEN 2 THEN 'sp_ec_codecheck_OrgFields_PLI :: Cannot insert into mapErrors using SQL statement ' + char(13) + @vcSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN









GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

