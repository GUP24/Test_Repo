SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_phone    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_phone]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_phone]
GO

CREATE PROCEDURE [dbo].[sp_ec_phone]
	@intJobsID 			int,
	@varTableName 		VARCHAR(50),
	@varColName 		VARCHAR(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null,
	@intPrintOnly		int = 0

AS

/******************************************************************
Purpose :	This Proc will load Census data into Campus using Bulk update

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	?????			??/??/????

History:	Thuy Bui		10/26/2005	ISNUMERIC('-nnn') will return a 1. Need to modify logic checking for positive #

Notes:		

Sample:
*******************************************************************/

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	as int
DECLARE @iErrNo					as int
DECLARE @iInternalReviewDflt	AS int
DECLARE @iExternalReviewDflt	AS int

DECLARE @cErrorTypeDflt	char(1)

DECLARE @varSelect 	as Varchar(1000)
DECLARE @vcMsg 		as Varchar(1000)


--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_phone'


SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 	
	'
	UPDATE 	tn
 	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM 	' + @varTableName + ' AS tn
	WHERE 	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND 	[' + @varColName + '] IS NOT NULL
	AND 	LEN([' + @varColName + ']) < 12
	AND 	[State] != ''FC''
	'

IF @intPrintOnly = 1
	PRINT (@varSelect)
ELSE
	EXEC (@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END


SET @varSelect = 	
	'
	UPDATE 	tn
 	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
 	FROM 	' + @varTableName + ' AS tn
	WHERE 	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND 	[' + @varColName + '] IS NOT NULL
	AND     (
				SUBSTRING([' + @varColName + '], 4, 1) != ''-'' OR
				LTRIM(RTRIM([' + @varColName + '])) = ''000-000-0000''
			)
	'

IF @intPrintOnly = 1
	PRINT (@varSelect)
ELSE
	EXEC (@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END


SET @varSelect = 	
	'
	UPDATE 	tn
 	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
 	FROM 	' + @varTableName + ' AS tn
	WHERE 	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND 	[' + @varColName + '] IS NOT NULL
	AND 	LEN(LTRIM(RTRIM([' + @varColName + ']))) >= 12
	AND     (
				ISNUMERIC(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 1, 3)) = 0 OR
				ISNUMERIC(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 5, 3)) = 0 OR
				ISNUMERIC(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 9, 4)) = 0 OR
				CAST(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 1, 3) AS int) < 0 OR
				CAST(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 5, 3) AS int) < 0 OR
				CAST(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 9, 4) AS int) < 0
			)
	'

IF @intPrintOnly = 1
	PRINT (@varSelect)
ELSE
	EXEC (@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END


SET @varSelect = 
	'
	INSERT 	INTO mapErrors
	SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + '
	WHERE 	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND 	[' + @varColName + '] IS NOT NULL
	AND 	(
				(
					LEN([' + @varColName + ']) < 12	AND 	
					[State] != ''FC''
				) OR
				(
					SUBSTRING([' + @varColName + '], 4, 1) != ''-'' OR
					LTRIM(RTRIM([' + @varColName + '])) = ''000-000-0000''
				) OR
				(
					( LEN(LTRIM(RTRIM([' + @varColName + ']))) >= 12 ) AND     
					(
						ISNUMERIC(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 1, 3)) = 0 OR
						ISNUMERIC(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 5, 3)) = 0 OR
						ISNUMERIC(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 9, 4)) = 0 OR
						CAST(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 1, 3) AS int) < 0 OR
						CAST(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 5, 3) AS int) < 0 OR
						CAST(SUBSTRING(LTRIM(RTRIM([' + @varColName + '])), 9, 4) AS int) < 0
					)
				) 
			)
	'

IF @intPrintOnly = 1
	PRINT (@varSelect)
ELSE
	EXEC (@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 4

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_phone :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_phone :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect

			WHEN 3 THEN 'sp_ec_phone :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 4 THEN 'sp_ec_phone :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN










GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

