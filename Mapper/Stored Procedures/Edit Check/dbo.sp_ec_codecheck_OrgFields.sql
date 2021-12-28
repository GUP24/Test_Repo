/****** Object:  Stored Procedure dbo.sp_ec_codecheck_OrgFields    Script Date: 2002-06-03 4:53:52 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_codecheck_OrgFields]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_codecheck_OrgFields]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_codecheck_OrgFields    Script Date: 2002-06-03 4:53:52 PM ******/

CREATE PROCEDURE [dbo].[sp_ec_codecheck_OrgFields]
	@intmapEmployersID 	int,
	@imapJobsID 		int,
	@iMin				int,
	@iMax				int,
	@vcTableName		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

SET NOCOUNT ON

DECLARE @imapErrorCodesID 		int
DECLARE @iFieldCount			int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @vcSelect 				varchar(1000)
DECLARE @vcMsg 					varchar(1000)

SET @iFieldCount = @iMin

WHILE @iFieldCount < @iMax + 1
	BEGIN
		SET @vcSelect = '
			UPDATE tn
			SET 	ErrorFlag = 1
			FROM	(' + @vcTableName + ' AS tn
					INNER JOIN camEmployers AS ce ON ce.EmployerKey = ''' + CAST(@intmapEmployersID AS varchar) + ''')
					LEFT JOIN camOrgFieldsValues31 AS cofv ON cofv.EmployersID = ce.EmployersID
						AND cofv.OrgFieldLabel = ce.OrgField' + CAST(@iFieldCount AS char(1)) + 'Label
						AND CAST(cofv.OrgFieldID AS varchar) = tn.OrgField' + CAST(@iFieldCount AS char(1)) + 'ID
			WHERE 	tn.mapEmployersID = ' + CAST(@intmapEmployersID AS varchar) + '
			AND		tn.mapJobsID = ' + CAST(@imapJobsID AS varchar) + '
			AND		(tn.ERRORFLAG = 0 OR tn.ERRORFLAG IS NULL)
			AND		cofv.OrgFieldID IS Null
			AND 	tn.OrgField' + CAST(@iFieldCount AS char(1)) + 'ID IS NOT Null'
		
		-- PRINT @vcSelect
		EXEC(@vcSelect)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 1

				GOTO ERRORHANDLER
			END

		-- Error Logging 
		SELECT  @imapErrorCodesID = mapErrorCodesID,
				@cErrorTypeDflt = ErrorTypeDefault,
				@iInternalReviewDflt = InternalReviewDefault,
				@iExternalReviewDflt = ExternalReviewDefault

		FROM 	mapErrorCodes

		WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_codecheck_OrgFields'

		SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
		SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
		SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

		SET @vcSelect = '
			INSERT INTO mapErrors
			SELECT	' +  CAST(@imapJobsID AS varchar) + ', ' + CAST(@imapErrorCodesID AS varchar) + ', RecordID, ''OrgField' + CAST(@iFieldCount AS char(1)) + 'ID'', ''' + 
					@vcTableName + ''', Null, ''' + 
					@varErrorType + ''', ' + 
					CAST(@intInternalReview AS varchar) + ', ' + 
					CAST(@intExternalReview AS varchar) + '
			FROM	(' + @vcTableName + ' AS tn
					INNER JOIN camEmployers AS ce ON ce.EmployerKey = ''' + CAST(@intmapEmployersID AS varchar) + ''')
					LEFT JOIN camOrgFieldsValues31 AS cofv ON cofv.EmployersID = ce.EmployersID
						AND cofv.OrgFieldLabel = ce.OrgField' + CAST(@iFieldCount AS char(1)) + 'Label
						AND CAST(cofv.OrgFieldID AS varchar) = tn.OrgField' + CAST(@iFieldCount AS char(1)) + 'ID
			WHERE 	tn.mapEmployersID = ' + CAST(@intmapEmployersID AS varchar) + '
			AND		tn.mapJobsID = ' + CAST(@imapJobsID AS varchar) + '
			AND		cofv.OrgFieldID IS Null
			AND 	tn.OrgField' + CAST(@iFieldCount AS char(1)) + 'ID IS NOT Null'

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
			WHEN 1 THEN 'sp_ec_codecheck_OrgFields :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSelect

			WHEN 2 THEN 'sp_ec_codecheck_OrgFields :: Cannot insert into mapErrors using SQL statement ' + char(13) + @vcSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN











GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
