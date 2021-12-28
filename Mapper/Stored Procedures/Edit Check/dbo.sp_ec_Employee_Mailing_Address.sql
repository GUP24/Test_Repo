SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_Employee_Mailing_Address    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_Employee_Mailing_Address]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_Employee_Mailing_Address]
GO

CREATE PROCEDURE [dbo].[sp_ec_Employee_Mailing_Address]
	@intJobsID 			int,
	@varTableName 		varchar(50),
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

-- Address field is blank
SELECT @varSelect = 
	'
	UPDATE 	'+ @varTableName + '
	SET 	ErrorFlag = 1
	WHERE 	mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
	AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
	AND 	(
			(MailingAddress IS NULL) OR 
			(LTRIM(MailingAddress) = '''')
			)
	AND 	(CONVERT(int, SameMailingAddressFlag) = 0)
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_Employee_Mailing_Address_1'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = 
	'
	INSERT INTO mapErrors
	SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''Address'', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + '
	WHERE 	mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
	AND 	(
			(MailingAddress IS NULL) OR 
			(LTRIM(MailingAddress) = '''')
			)
	AND 	(CONVERT(int, SameMailingAddressFlag) = 0)
	'

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

-- City field is blank
SELECT @varSelect = 
	'
	UPDATE 	'+ @varTableName + '
	SET 	ErrorFlag = 1
	WHERE 	mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
	AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
	AND		(
			(MailingCity IS NULL) OR 
			(LTRIM(MailingCity) = '''')
			)
	AND 	(CONVERT(int, SameMailingAddressFlag) = 0)
	'

-- PRINT (@varSelect)
EXEC(@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_Employee_Mailing_Address_2'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = 
	'
	INSERT INTO mapErrors
	SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''City'', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + '
	WHERE 	(
			(MailingCity IS NULL) OR 
			(LTRIM(MailingCity) = '''')
			)
	AND 	(CONVERT(int, SameMailingAddressFlag) = 0)
	'

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 4

		GOTO ERRORHANDLER
	END

-- State field is blank
SELECT @varSelect = 
	'
	UPDATE 	' + @varTableName + '
	SET 	ErrorFlag = 1
	WHERE 	mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
	AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
	AND		(
			(MailingState IS NULL) OR 
			(LTRIM(MailingState) = '''')
			)
	AND 	(CONVERT(int, SameMailingAddressFlag) = 0)
	'

-- PRINT (@varSelect)
EXEC(@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 5

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_Employee_Mailing_Address_3'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = 
	'
	INSERT INTO mapErrors
	SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''State'', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + '
	WHERE 	(
			(MailingState IS NULL) OR 
			(LTRIM(MailingState) = '''')
			)
	AND 	(CONVERT(int, SameMailingAddressFlag) = 0)
	'

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 6

		GOTO ERRORHANDLER
	END

-- Zip field is blank
SELECT @varSelect = 
	'
	UPDATE 	'+ @varTableName + '
	SET 	ErrorFlag = 1
	WHERE 	mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
	AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
	AND 	(
			(MailingZip IS NULL) OR 
			(LTRIM(MailingZip) = '''')
			)
	AND 	(CONVERT(int, SameMailingAddressFlag) = 0)
	'

-- PRINT(@varSelect)
EXEC(@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 7

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_Employee_Mailing_Address_4'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = 
	'
	INSERT 	INTO mapErrors
	SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''Zip'', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + '
	WHERE 	(
			(MailingZip IS NULL) OR 
			(LTRIM(MailingZip) = '''')
			)
	AND 	(CONVERT(int, SameMailingAddressFlag) = 0)
	'

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 8

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_Employee_Mailing_Address :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_Employee_Mailing_Address :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect

			WHEN 3 THEN 'sp_ec_Employee_Mailing_Address :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 4 THEN 'sp_ec_Employee_Mailing_Address :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect

			WHEN 5 THEN 'sp_ec_Employee_Mailing_Address :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 6 THEN 'sp_ec_Employee_Mailing_Address :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect

			WHEN 7 THEN 'sp_ec_Employee_Mailing_Address :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 8 THEN 'sp_ec_Employee_Mailing_Address :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

