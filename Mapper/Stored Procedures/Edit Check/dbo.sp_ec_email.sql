SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_email    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_email]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_email]
GO

CREATE PROCEDURE [dbo].[sp_ec_email]
	@iJobID 			int,
	@vcTableName 		VARCHAR(30),
    @vcColName 			VARCHAR(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null,
	@iPrintOnly			int = 0

/*
	AND NOT
	(
			CHARINDEX(' ',LTRIM(RTRIM([Email]))) = 0 											-- No embedded spaces
	AND 	LEFT(LTRIM([Email]),1) <> '@'  														-- '@' can't be the first character of an email address
	AND 	RIGHT(RTRIM([Email]),1) <> '.' 														-- '.' can't be the last character of an email address
	AND 	CHARINDEX('.',[Email],CHARINDEX('@',[Email])) - CHARINDEX('@',[Email]) > 1 			-- There must be a '.' after '@'
	AND 	LEN(LTRIM(RTRIM([Email]))) - LEN(REPLACE(LTRIM(RTRIM([Email])),'@','')) = 1 		-- Only one '@' sign is allowed
	AND 	CHARINDEX('.',REVERSE(LTRIM(RTRIM([Email])))) >= 3 									-- Domain name should end with at least 2 character extension
	AND 	(CHARINDEX('.@',[Email]) = 0 AND CHARINDEX('..',[Email]) = 0) 						-- can't have patterns like '.@' and '..'
	)
	
	History:
				Thuy Bui	09/30/2005	TD #231
										Thuy Bui <tbui>, 9/30/2005: [Developer's Note: Modified sp_ec_email to allow "+". 
										
				Thuy Bui	10/05/2005	Added check for Single quote
				
				Thuy Bui	11/10/2005	TD #470
										allow the following special characters in addition to the ones we already allow.
										& ' * / = ? ^ { } ~
*/

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID		int
DECLARE @iErrNo					int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @vcSelect 				varchar(1000)
DECLARE @vcMsg					varchar(1000)


/*
DECLARE	@iJobID 			int,
		@vcTableName 		VARCHAR(30),
		@vcColName 			VARCHAR(50),
		@varErrorType 		char(1),
		@intInternalReview 	int,
		@intExternalReview 	int,
		@iPrintOnly			int

SELECT	@iJobID 			=	xxx,
		@vcTableName 		=	'BAFFInEmployees',
		@vcColName 			=	'Email',
		@varErrorType 		= 	NULL,
		@intInternalReview 	=	NULL,
		@intExternalReview 	=	NULL,
		@iPrintOnly			=	1
*/


--Error Logging 
SELECT	@intmapErrorCodesID 	= 	[mapErrorCodesID],
		@cErrorTypeDflt 		= 	[ErrorTypeDefault],
		@iInternalReviewDflt 	= 	[InternalReviewDefault],
		@iExternalReviewDflt 	= 	[ExternalReviewDefault]
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim([StoredProcedure]))) = 'sp_ec_email'

SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


SET @vcSelect = 
	'
	UPDATE 	' + @vcTableName + '
	SET 	[ErrorFlag] = 	' + CAST(@intmapErrorCodesID AS varchar) + '
	WHERE 	[mapJobsID]	=	' + CAST(@iJobID AS varchar) + '
	AND 	NOT
			(
					CHARINDEX(CHAR(32), LTRIM(RTRIM([Email]))) = 0 											
			AND 	LEFT(LTRIM([Email]), 1) <> ''@''  														
			AND 	RIGHT(RTRIM([Email]), 1) <> ''.'' 														
			AND 	CHARINDEX(''.'',[Email],CHARINDEX(''@'', [Email])) - CHARINDEX(''@'', [Email]) > 1 		
			AND 	LEN(LTRIM(RTRIM([Email]))) - LEN(REPLACE(LTRIM(RTRIM([Email])), ''@'', '''')) = 1 		
			AND 	CHARINDEX(''.'', REVERSE(LTRIM(RTRIM([Email])))) >= 3 									
			AND 	(CHARINDEX(''.@'', [Email]) = 0 AND CHARINDEX(''..'', [Email]) = 0) 					
			)
	'

IF @iPrintOnly = 1
	PRINT (@vcSelect)
ELSE
	EXEC(@vcSelect)

IF @@ERROR != 0 
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END


DECLARE	@vcInvalidChar	varchar(255)
DECLARE	@iListLen		int
DECLARE	@iCharPos		int


-- 	Removed these characters [& ' * / = ? ^ { } ~] from the list of invalid characters
SET @vcInvalidChar = '`!#$%()[]|\;:",<>'
SET @iListLen = LEN(@vcInvalidChar)
SET @iCharPos = 1

WHILE @iCharPos <= @iListLen
BEGIN
	SET @vcSelect = 
		'
		UPDATE 	' + @vcTableName + '
		SET 	[ErrorFlag] = 	' + CAST(@intmapErrorCodesID AS varchar) + '
		WHERE 	[mapJobsID]	=	' + CAST(@iJobID AS varchar) + '
   		AND		CHARINDEX(SUBSTRING(''' + @vcInvalidChar + ''', ' + CAST(@iCharPos AS varchar) + ', 1), [Email]) > 0
		'

	IF @iPrintOnly = 1
		PRINT (@vcSelect)
	ELSE
		EXEC(@vcSelect)

	IF @@ERROR != 0 
		BEGIN
			SET @iErrNo = 1

			GOTO ERRORHANDLER
		END


   SET 		@iCharPos = @iCharPos + 1
END


/*
-- Check for single quote character
SET @vcSelect = 
	'
	UPDATE 	' + @vcTableName + '
	SET 	[ErrorFlag] = 	' + CAST(@intmapErrorCodesID AS varchar) + '
	WHERE 	[mapJobsID]	=	' + CAST(@iJobID AS varchar) + '
	AND		CHARINDEX(char(39), [Email]) > 0
	'

IF @iPrintOnly = 1
	PRINT (@vcSelect)
ELSE
	EXEC(@vcSelect)

IF @@ERROR != 0 
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END
*/


SET @vcSelect = 
	'
	INSERT 	INTO mapErrors
	SELECT 	' + CONVERT(VARCHAR(20), @iJobID) + ', ' +
			CONVERT(VARCHAR(20), @intmapErrorCodesID) + 
			', RecordID, ''' + 
			@vcColName + ''', ''' + 
			@vcTableName + 
			''', Null, ''' 	+ 
			@varErrorType + ''', ' + 
			CONVERT(varchar(10), @intInternalReview) + ', ' + 
			CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @vcTableName + '
	WHERE 	[mapJobsID]	=	' + CAST(@iJobID AS varchar) + '
	AND 	[ErrorFlag] = 	' + CAST(@intmapErrorCodesID AS varchar)


IF @iPrintOnly = 1
	PRINT (@vcSelect)
ELSE
	EXEC(@vcSelect)

IF @@ERROR != 0 
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_email :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSelect

			WHEN 2 THEN 'sp_ec_email :: Cannot insert into mapErrors using SQL statement ' + char(13) + @vcSelect

			WHEN 3 THEN 'sp_ec_email :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSelect

			WHEN 4 THEN 'sp_ec_email :: Cannot insert into mapErrors using SQL statement ' + char(13) + @vcSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

