SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_terminationdate    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_terminationdate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_terminationdate]
GO

/*******************************************************************************************

MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
02/24/2004	njohnson	Added status code 16, Term due to misconduct. 
09/10/2004	tnb			Added status code  7, Active COBRA
08/24/2005	tbui		Changed PersonStatusID comparision to char instead of int because
							1) client can sen non numeric data for that field and it will be report as non numeric data 
								error.
							2) otherwise the ec will fail in this sp
11/17/2006	tnb			Added status code 5, Layoff
********************************************************************************************/


CREATE PROCEDURE [dbo].[sp_ec_terminationdate]
	@intJobsID 			int,
	@varTableName 		varchar(50),
	@vcColumnName		varchar(30),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = 	Null,
	@intExternalReview 	int = 	Null,
	@iPrintOnly			int	=	0

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo					int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @varSelect 				varchar(1000)
DECLARE @vcMsg					varchar(1000)

/*
DECLARE @intJobsID 			int,
		@varTableName 		varchar(50),
		@vcColumnName		varchar(30),
		@varErrorType 		char(1),
		@intInternalReview 	int,
		@intExternalReview 	int,
		@iPrintOnly			int

SELECT	@intJobsID 			= 	xxx,
		@varTableName 		= 	'BAFFInEmployees',
		@vcColumnName		= 	'TerminationDate',
		@varErrorType 		= 	Null,
		@intInternalReview 	= 	Null,
		@intExternalReview 	= 	Null,
		@iPrintOnly			=	1

*/

--Error Logging 
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_terminationdate_1'


SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


-- Termination date field is blank when status is terminated
SELECT @varSelect = 	
	'
	UPDATE 	' + @varTableName + '
	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	WHERE 	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		ISNULL([ERRORFLAG], 0) = 0
	AND 	(
				([' + @vcColumnName + '] IS NULL)	OR 		
				(LTRIM([' + @vcColumnName + ']) = '''')
			)
	AND 	([PersonStatusID] IN (''1'', ''5'', ''6'', ''13'', ''15'', ''16''))
	'		-- 1==Termination, 5==Layoff, 6==Terminated-COBRA, 13==Terminated with Severance, 15==Terminated with Pay, 16==Terminated due to Misconduct

IF @iPrintOnly = 1
	PRINT(@varSelect)
ELSE
	EXEC(@varSelect)
	

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END


SELECT @varSelect = 
	'
	INSERT 	INTO mapErrors
	SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @vcColumnName + ''', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + '
	WHERE 	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND 	(
				([' + @vcColumnName + '] IS NULL)	OR 		
				(LTRIM([' + @vcColumnName + ']) = '''')
			)
	AND 	([PersonStatusID] IN (''1'', ''5'', ''6'', ''13'', ''15'', ''16''))
	'		-- 1==Termination, 5==Layoff, 6==Terminated-COBRA, 13==Terminated with Severance, 15==Terminated with Pay, 16==Terminated due to Misconduct
	

IF @iPrintOnly= 1
	PRINT (@varSelect)
ELSE
	EXEC (@varSelect)
	

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END
	

--Error Logging 
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_terminationdate_2'

SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


-- Invalid Status code when termination date present
SELECT @varSelect = 	
	'
	UPDATE 	' + @varTableName + '
	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	WHERE 	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		ISNULL([ERRORFLAG], 0) = 0
	AND 	ISDATE([TerminationDate]) = 1
	AND 	([PersonStatusID] NOT IN (''1'', ''2'', ''5'', ''6'', ''7'', ''13'', ''15'', ''16''))
	'	-- 1==Termination, 2==Death, 5==Layoff, 6==Terminated-COBRA, 7==Active-COBRA, 13==Terminated with Severance, 15==Terminated with Pay, 16==Terminated due to Misconduct


IF @iPrintOnly= 1
	PRINT (@varSelect)
ELSE
	EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END


SELECT @varSelect = 
	'
	INSERT 	INTO mapErrors
	SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @vcColumnName + ''', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + '
	WHERE 	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND 	ISDATE([TerminationDate]) = 1
	AND 	([PersonStatusID] NOT IN (''1'', ''2'', ''5'', ''6'', ''7'', ''13'', ''15'', ''16''))
	'	-- 1==Termination, 2==Death, 5==Layoff, 6==Terminated-COBRA, 7==Active-COBRA, 13==Terminated with Severance, 15==Terminated with Pay, 16==Terminated due to Misconduct


IF @iPrintOnly= 1
	PRINT (@varSelect)
ELSE
	EXEC (@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 4

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_terminationdate_3'


SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


-- Termination date present, but status = Active
SELECT @varSelect = 
	'
	UPDATE 	'+ @varTableName + '
	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	WHERE 	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		ISNULL([ERRORFLAG], 0) = 0
	AND 	ISDATE([' + @vcColumnName + ']) = 1
	AND 	[PersonStatusID] = ''14''
	'	-- 14==Active

IF @iPrintOnly= 1
	PRINT (@varSelect)
ELSE
	EXEC(@varSelect)
	

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 5

		GOTO ERRORHANDLER
	END

SELECT @varSelect = 
	'
	INSERT 	INTO mapErrors
	SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @vcColumnName + ''', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + '
	WHERE 	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND 	ISDATE([' + @vcColumnName + ']) = 1
	AND 	[PersonStatusID] = ''14''
	'	-- 14==Active


IF @iPrintOnly= 1
	PRINT (@varSelect)
ELSE
	EXEC (@varSelect)
	

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 6

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_terminationdate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_terminationdate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect

			WHEN 3 THEN 'sp_ec_terminationdate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 4 THEN 'sp_ec_terminationdate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect

			WHEN 5 THEN 'sp_ec_terminationdate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 6 THEN 'sp_ec_terminationdate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

