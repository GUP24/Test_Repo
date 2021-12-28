SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_IllogicalDateCondition_BegDate_ChangeDate    Script Date: 3/17/2006 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_employee_dead_in_campus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_employee_dead_in_campus]
GO

CREATE procedure [dbo].[sp_ec_employee_dead_in_campus]
	@intJobsId 			int,
	@varTableName 		varchar(255),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null,
	@intPrintSQLOnly 	int = 0
						
/******************************************************************
Purpose :   This edit check will verify Person status = LOA has a LOA Date
			
		
Inputs  :   EmployersID
			JobID
			The Table to be affected
			
		
Returns :   None

Author	:	Thuy Bui		03/17/2006	Created

History : 	

Notes	:	

Sample	:

DECLARE	@intJobsID 			int
DECLARE	@varTableName		as varchar(100)
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int

SET @intJobsID 			= xxx
SET @varTableName 		= 'BAFFInEmployeeCoverage'
SET @varErrorType 		= Null
SET @intInternalReview 	= Null
SET @intExternalReview 	= Null

EXEC 	sp_ec_employee_dead_in_campus @intEmployersID, @intJobsID, @vcTableName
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

SELECT  @intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_employee_dead_in_campus'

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
											AND	PC.[eePersonStatusID] 	= 	2
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		ISNULL(tn.[ErrorFlag], 0) = 0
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
											AND	PC.[eePersonStatusID] 	= 	2
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar)
	
		
IF(@intPrintSQLOnly = 1)
	PRINT @varSelect
ELSE
	EXEC(@varSelect)


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END
	
	
/******************************
	Richard W. Collins
	Modified to error out status from Active to Death without a Status Date in the file
*****************************/	

SELECT  @intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_employee_dead_in_campus2'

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
											AND	PC.[eePersonStatusID] 	= 	14
											AND	tn.[PersonStatusID]		=	2
			INNER JOIN DataInStateofMichiganEM DI 
											ON DI.[mapJobsID]			=	tn.[mapJobsID]
											AND	DI.[employeeid]			=	Replace(tn.[SSN],''-'','''')
											AND	ISNULL(DI.[StatusEffDate],'''')	=	''''
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		ISNULL(tn.[ErrorFlag], 0) = 0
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
											AND	PC.[eePersonStatusID] 	= 	14
											AND	tn.[PersonStatusID]		=	2
			INNER JOIN DataInStateofMichiganEM DI 
											ON DI.[mapJobsID]			=	tn.[mapJobsID]
											AND	DI.[employeeid]			=	Replace(tn.[SSN],''-'','''')
											AND	ISNULL(DI.[StatusEffDate],'''')	=	''''
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar)
	
		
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
			WHEN 1 THEN 'sp_ec_employee_dead_in_campus :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_employee_dead_in_campus :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN










GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

