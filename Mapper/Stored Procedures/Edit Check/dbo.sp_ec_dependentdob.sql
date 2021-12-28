SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_dependentdob    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_dependentdob]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_dependentdob]
GO

CREATE PROCEDURE [dbo].[sp_ec_dependentdob]
	@intJobsID 			int,
	@varTableName 		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int 	= Null,
	@intExternalReview 	int 	= Null,
	@intPrintOnly		int		= 0

/*
** 	Thuy Bui		06/10/2005	Corrected bug. sp_ec_dependentdob was not defined in mapErrorCodes table & cleaned up code.
	
	Richard Collins	06/10/2005	Added code to error out child records for Dependents Errored out.
*/

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @intmapErrorCodesIDEC 	int

DECLARE @iErrNo					int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @varSelect 				varchar(1000)
DECLARE @vcMsg					varchar(1000)

/*
DECLARE 	@intJobsID 			int,
			@varTableName 		varchar(50),
			@varErrorType 		char(1),
			@intInternalReview 	int,
			@intExternalReview 	int,
			@intPrintOnly		int

SELECT		@intJobsID 			= xxx,
			@varTableName 		= 'BAFFInDependents',
			@varErrorType 		= Null,
			@intInternalReview 	= Null,
			@intExternalReview 	= Null,
			@intPrintOnly		= 0

*/

--Error Logging 
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@intmapErrorCodesIDEC 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_dependentdob'

SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


-- DOB field is blank
SELECT @varSelect = 
	'
	UPDATE 	tn
	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM	' + @varTableName + ' AS tn
	WHERE 	[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		ISNULL([ErrorFlag], 0) = 0
	AND 	(CONVERT(int, [IsBeneficiary]) IN (0, 2, 3))
	AND 	(
				(DateOfBirth IS NULL) OR 
				(LTRIM(DateOfBirth) = '''')
			)
	'
	

IF @intPrintOnly = 1
	PRINT @varSelect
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
	SELECT 	' +  
			CONVERT(VARCHAR(20),@intJobsID) + ', ' + 
			CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', 
			RecordID, 
			''DateOfBirth'', ''' + 
			@varTableName + 
			''', Null, ''' +
			@varErrorType + ''', ' + 
			CONVERT(varchar(10), @intInternalReview) + ', ' + 
			CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + '
	WHERE 	[mapJobsID] = ' + CONVERT(varchar(20), @intJobsID) + '
	AND 	(CONVERT(int, IsBeneficiary) IN (0, 2, 3))
	AND 	(
			(DateOfBirth IS NULL) OR 
			(LTRIM(DateOfBirth) = '''')
			)
	'

IF @intPrintOnly = 1
	PRINT @varSelect
ELSE
	EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END
	

/***********

	Error out Child Records for Dependents Errored 

**********/

--Get DE_Error_Cascaded_to_Other error data
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'DE_Error_Cascaded_to_Other'

SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

/*****************************************************************************

	Update Dependent Coverage to Error out on those Dependents errored out.
	
*****************************************************************************/
SELECT @varSelect = 
	'
	UPDATE 	DC
	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM	BAFFInDependentCoverage DC
	JOIN	' + @varTableName + ' AS tn 	On 	tn.[mapJobsID]		=	DC.[mapJobsID]
											AND tn.[DependentsID]	=	DC.[DependentsID]
	WHERE 	DC.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		ISNULL(DC.[ErrorFlag], 0) = 0
	AND		tn.[ErrorFlag] = ' + Cast(@intmapErrorCodesIDEC as varchar)
	
	
IF @intPrintOnly = 1
	PRINT @varSelect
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
	SELECT 	' +  
			CONVERT(VARCHAR(20),@intJobsID) + ', ' + 
			CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', 
			RecordID, 
			''RecordID'', ''BAFFInDependentCoverage'', Null, ''' +
			@varErrorType + ''', ' + 
			CONVERT(varchar(10), @intInternalReview) + ', ' + 
			CONVERT(varchar(10), @intExternalReview) + '
	FROM 	BAFFInDependentCoverage
	WHERE 	[mapJobsID] = ' + CONVERT(varchar(20), @intJobsID) + '
	AND 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID as varchar) + '
	'

IF @intPrintOnly = 1
	PRINT @varSelect
ELSE
	EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 4

		GOTO ERRORHANDLER
	END

/*****************************************************************************

	Update Beneficiary Percents to Error out on those Dependents errored out.

*****************************************************************************/
SELECT @varSelect = 
	'
	UPDATE 	BP
	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM	BAFFInBeneficiaryPercentage BP
	JOIN	' + @varTableName + ' AS tn 	On 	tn.[mapJobsID]		=	BP.[mapJobsID]
											AND tn.[DependentsID]	=	BP.[DependentsID]
	WHERE 	BP.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		ISNULL(BP.[ErrorFlag], 0) = 0
	AND		tn.[ErrorFlag] = ' + Cast(@intmapErrorCodesIDEC as varchar)
	
	

IF @intPrintOnly = 1
	PRINT @varSelect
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
	SELECT 	' +  
			CONVERT(VARCHAR(20),@intJobsID) + ', ' + 
			CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', 
			RecordID, 
			''RecordID'', ''BAFFInBeneficiaryPercentage'', Null, ''' +
			@varErrorType + ''', ' + 
			CONVERT(varchar(10), @intInternalReview) + ', ' + 
			CONVERT(varchar(10), @intExternalReview) + '
	FROM 	BAFFInBeneficiaryPercentage
	WHERE 	[mapJobsID] = ' + CONVERT(varchar(20), @intJobsID) + '
	AND 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID as varchar) + '
	'

IF @intPrintOnly = 1
	PRINT @varSelect
ELSE
	EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 4

		GOTO ERRORHANDLER
	END

RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_dependentdob :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_dependentdob :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
			
			WHEN 3 THEN 'DE_Error_Cascaded_to_Other :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect
			
			WHEN 4 THEN 'DE_Error_Cascaded_to_Other :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

