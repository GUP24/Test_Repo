/****** Object:  Stored Procedure dbo.sp_ec_codecheck_Mandatory_OrgField    Script Date: 2002-06-03 4:53:52 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_codecheck_Mandatory_OrgField]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_codecheck_Mandatory_OrgField]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_codecheck_Mandatory_OrgField    Script Date: 2002-06-03 4:53:52 PM ******/
/*******************************************************************************
Document History

Date		Author			Description

08/08/2005	Thuy Bui		This sp will err record if an OrgFieldLabel was defined but there was no OrgField 
							information sent
*******************************************************************************/

CREATE PROCEDURE [dbo].[sp_ec_codecheck_Mandatory_OrgField]
	@intmapEmployersID 	int,
	@imapJobsID 		int,
	@iMin				int,
	@iMax				int,
	@vcTableName		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null,
	@iPrintOnly			int = 0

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
Declare @nvcSQL 				nvarchar(2000)
Declare @paramdef 				nvarchar(1000)
DECLARE	@vcOrgFieldLabel		varchar(50)


/*
DECLARE @intmapEmployersID 	int,
		@imapJobsID 		int,
		@iMin				int,
		@iMax				int,
		@vcTableName		varchar(50),
		@varErrorType 		char(1),
		@intInternalReview 	int,
		@intExternalReview 	int,
		@iPrintOnly			int

SELECT	@intmapEmployersID 	= xxx,
		@imapJobsID 		= xxx,
		@iMin				= x,
		@iMax				= x,
		@vcTableName		= 'TableName',
		@varErrorType 		= NULL,
		@intInternalReview 	= NULL,
		@intExternalReview 	= NULL,
		@iPrintOnly			= 0
*/

SET @iFieldCount = @iMin

-- Error Logging 
SELECT  @imapErrorCodesID 		= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_codecheck_Mandatory_OrgField'

SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


WHILE @iFieldCount < @iMax + 1
	BEGIN
		SET @vcSelect = 
			'
			UPDATE 	tn
			SET 	[ErrorFlag] 	= 	' + CAST(@imapErrorCodesID AS varchar) + '
			FROM	' + @vcTableName + ' AS tn
					INNER JOIN camEmployers AS ce 	ON 	ce.[EmployerKey] = ''' + CAST(@intmapEmployersID AS varchar) + '''
													AND	ce.[OrgField' + CAST(@iFieldCount AS char(1)) + 'Label] IS NOT NULL
			WHERE 	tn.[mapJobsID] 	= 	' + CAST(@imapJobsID AS varchar) + '
			AND		ISNULL(tn.[ERRORFLAG], 0) 	= 	0 
			AND 	tn.[OrgField' + CAST(@iFieldCount AS char(1)) + 'ID] IS NULL
			'

		IF @iPrintOnly = 1
			PRINT @vcSelect
		ELSE
			EXEC(@vcSelect)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 1

				GOTO ERRORHANDLER
			END
			
			
		SET @vcSelect = 
			'
			INSERT 	INTO mapErrors
			SELECT	' +  CAST(@imapJobsID AS varchar) + ', ' + 
					CAST(@imapErrorCodesID AS varchar) + ', 
					RecordID, 
					''OrgField' + CAST(@iFieldCount AS char(1)) + 'ID'', 
					''' + @vcTableName + ''', 
					Null, 
					''' + @varErrorType + ''', ' + 
					CAST(@intInternalReview AS varchar) + ', ' + 
					CAST(@intExternalReview AS varchar) + '
			FROM	' + @vcTableName + ' AS tn
			INNER JOIN camEmployers AS ce 	ON 	ce.[EmployerKey] = ''' + CAST(@intmapEmployersID AS varchar) + '''
													AND	ce.[OrgField' + CAST(@iFieldCount AS char(1)) + 'Label] IS NOT NULL
			WHERE 	tn.[mapJobsID] = ' + CAST(@imapJobsID AS varchar) + '
			AND 	tn.[OrgField' + CAST(@iFieldCount AS char(1)) + 'ID] IS NULL'

		
		IF @iPrintOnly = 1
			PRINT @vcSelect
		ELSE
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
			WHEN 1 THEN 'sp_ec_codecheck_Mandatory_OrgField :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSelect

			WHEN 2 THEN 'sp_ec_codecheck_Mandatory_OrgField :: Cannot insert into mapErrors using SQL statement ' + char(13) + @vcSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN











GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
