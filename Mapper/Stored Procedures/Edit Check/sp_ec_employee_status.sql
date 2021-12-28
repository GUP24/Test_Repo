
create procedure [dbo].[sp_ec_employee_status]
	@intJobsId 			int,
	@varTableName 		varchar(255),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null,
	@intPrintSQLOnly 	int = 0
						
/******************************************************************
Purpose :   This edit check will verify Person status
			
		
Inputs  :   EmployersID
			JobID
			The Table to be affected
			
		
Returns :   None

Author	:	Thuy Bui		04/17/2006	Created

History : 	

Notes	:	

Sample	:

DECLARE	@intJobsID 			int
DECLARE	@varTableName		as varchar(100)
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int

SET @intJobsID 			= xxx
SET @varTableName 		= 'BAFFInEmployees'
SET @varErrorType 		= Null
SET @intInternalReview 	= Null
SET @intExternalReview 	= Null

EXEC 	sp_ec_employee_status @intEmployersID, @intJobsID, @vcTableName
*******************************************************************/

AS

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)

SET NOCOUNT ON

/*
DECLARE	@intJobsID 			int
DECLARE	@varTableName 		varchar(100)
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int
DECLARE	@intPrintSQLOnly	as int

SET 	@intJobsID 			= 838
SET 	@varTableName 		= 'BAFFInEmployees'
SET 	@varErrorType 		= Null
SET 	@intInternalReview 	= Null
SET 	@intExternalReview 	= Null
SET 	@intPrintSQLOnly 	= 1
*/

--	Term	-->		LOA
/*************************************************************************
		Not allowed – error record out, Edit check REQUIRED! Error #88
*************************************************************************/
SELECT  @intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_employee_term_loa'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


SET @varSelect = 	
	'
	UPDATE  tn
	SET 	tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM 	' + @varTableName + ' AS tn
			INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	tn.[mapJobsID]
											AND	PC.[SSN]				=	tn.[SSN]
											AND	PC.[eePersonStatusID] 	= 	1
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		ISNULL(tn.[ErrorFlag], 0) = 0
	AND		tn.[PersonStatusID] = ''4''
	'
	
IF(@intPrintSQLOnly = 1)
	PRINT @varSelect
ELSE
	EXEC(@varSelect)

	
IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1
		GOTO ERRORHANDLER
	END


SET @varSelect = 	
	'
	INSERT INTO mapErrors
	SELECT 	' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''PersonStatusID'', ''' + @varTableName + ''', Null, 
			''' + @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + ' AS tn
			INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	tn.[mapJobsID]
											AND	PC.[SSN]				=	tn.[SSN]
											AND	PC.[eePersonStatusID] 	= 	1
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		tn.[PersonStatusID] = ''4''
	'

	
		
IF(@intPrintSQLOnly = 1)
	PRINT @varSelect
ELSE
	EXEC(@varSelect)


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END
	

--	Retire	-->		LOA
/*************************************************************************
		Not allowed – error record out, Edit check REQUIRED! Error #89
*************************************************************************/
SELECT  @intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_employee_retire_loa'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


SET @varSelect = 	
	'
	UPDATE  tn
	SET 	tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM 	' + @varTableName + ' AS tn
			INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	tn.[mapJobsID]
											AND	PC.[SSN]				=	tn.[SSN]
											AND	PC.[eePersonStatusID] 	= 	3
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		ISNULL(tn.[ErrorFlag], 0) = 0
	AND		tn.[PersonStatusID] = ''4''
	'
	
IF(@intPrintSQLOnly = 1)
	PRINT @varSelect
ELSE
	EXEC(@varSelect)

	
IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1
		GOTO ERRORHANDLER
	END


SET @varSelect = 	
	'
	INSERT INTO mapErrors
	SELECT 	' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''PersonStatusID'', ''' + @varTableName + ''', Null, 
			''' + @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + ' AS tn
			INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	tn.[mapJobsID]
											AND	PC.[SSN]				=	tn.[SSN]
											AND	PC.[eePersonStatusID] 	= 	3
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		tn.[PersonStatusID] = ''4''
	'

	
		
IF(@intPrintSQLOnly = 1)
	PRINT @varSelect
ELSE
	EXEC(@varSelect)


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END
	

--	Retire	-->		Term
/*************************************************************************
		Not allowed – error record out, Edit check REQUIRED! Error #90
*************************************************************************/
SELECT  @intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_employee_retire_term'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


SET @varSelect = 	
	'
	UPDATE  tn
	SET 	tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM 	' + @varTableName + ' AS tn
			INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	tn.[mapJobsID]
											AND	PC.[SSN]				=	tn.[SSN]
											AND	PC.[eePersonStatusID] 	= 	3
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		ISNULL(tn.[ErrorFlag], 0) = 0
	AND		tn.[PersonStatusID] = ''1''
	'
	
IF(@intPrintSQLOnly = 1)
	PRINT @varSelect
ELSE
	EXEC(@varSelect)

	
IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1
		GOTO ERRORHANDLER
	END


SET @varSelect = 	
	'
	INSERT INTO mapErrors
	SELECT 	' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''PersonStatusID'', ''' + @varTableName + ''', Null, 
			''' + @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + ' AS tn
			INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	tn.[mapJobsID]
											AND	PC.[SSN]				=	tn.[SSN]
											AND	PC.[eePersonStatusID] 	= 	3
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		tn.[PersonStatusID] = ''1''
	'

	
		
IF(@intPrintSQLOnly = 1)
	PRINT @varSelect
ELSE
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
			WHEN 1 THEN 'sp_ec_employee_status :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_employee_status :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN











go
dba.stagetodbo
go
