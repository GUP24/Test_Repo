SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_Invalid_Cost_Value_Sent    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_Invalid_Cost_Value_Sent]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_Invalid_Cost_Value_Sent]
GO

CREATE PROCEDURE [dbo].[sp_ec_Invalid_Cost_Value_Sent]
	@intJobsID 			int,
	@varTableName 		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null,
	@intPrintOnly		int = 0

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo		 			int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @varSelect 				varchar(1000)
DECLARE @vcMsg					varchar(1000)

/*
DECLARE @intJobsID 			int,
		@varTableName 		varchar(50),
		@varErrorType 		char(1),
		@intInternalReview 	int,
		@intExternalReview 	int,
		@intPrintOnly		int

SELECT	@intJobsID 			= xxx,
		@varTableName 		= 'BAFFInEmployeeCoverage',
		@varErrorType 		= Null,
		@intInternalReview 	= Null,
		@intExternalReview 	= Null,
		@intPrintOnly		= 1
*/

--Error Logging 
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_Invalid_Cost_Value_Sent'


SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


--  Post Tax
SELECT @varSelect = 
	'
	UPDATE	tn
	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM	' + @varTableName + ' AS tn
			INNER JOIN camEmployers	AS E	ON	E.[EmployerKey]		=	CAST(tn.[mapEmployersID] AS varchar)
			INNER JOIN camProducts 	AS PROD	ON	PROD.[EmployersID]	=	E.[EmployersID]
											AND	PROD.[ProductsID]	=	tn.[ProductsID]
											AND	PROD.[TaxBasis]		=	0
											AND	(
													CAST(tn.[PayPeriodCost] AS decimal(18, 2)) > CAST(0 AS decimal(18, 2))	OR
													CAST(tn.[MonthlyCost] AS decimal(18, 2)) > CAST(0 AS decimal(18, 2))
												)
	WHERE 	tn.[mapJobsID]	= 	' + CAST(@intJobsID AS varchar)


IF @intPrintOnly = 1
	PRINT (@varSelect)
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
	SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + 
			CONVERT(VARCHAR(20), @intmapErrorCodesID) + ', 
			tn.RecordID, 
			''ProductsID'', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + 
			CONVERT(varchar(10), @intInternalReview) + ', ' + 
			CONVERT(varchar(10), @intExternalReview) + '
	FROM	' + @varTableName + ' AS tn
			INNER JOIN camEmployers	AS E	ON	E.[EmployerKey]		=	CAST(tn.[mapEmployersID] AS varchar)
			INNER JOIN camProducts 	AS PROD	ON	PROD.[EmployersID]	=	E.[EmployersID]
											AND	PROD.[ProductsID]	=	tn.[ProductsID]
											AND	PROD.[TaxBasis]		=	0
											AND	(
													CAST(tn.[PayPeriodCost] AS decimal(18, 2)) > CAST(0 AS decimal(18, 2))	OR
													CAST(tn.[MonthlyCost] AS decimal(18, 2)) > CAST(0 AS decimal(18, 2))
												)
	WHERE 	tn.[mapJobsID]	= 	' + CAST(@intJobsID AS varchar)

IF @intPrintOnly = 1
	PRINT (@varSelect)
ELSE
	EXEC(@varSelect)


IF @@ERROR != 0 
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END


--  Pre Tax
SELECT @varSelect = 
	'
	UPDATE	tn
	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM	' + @varTableName + ' AS tn
			INNER JOIN camEmployers	AS E	ON	E.[EmployerKey]		=	CAST(tn.[mapEmployersID] AS varchar)
			INNER JOIN camProducts 	AS PROD	ON	PROD.[EmployersID]	=	E.[EmployersID]
											AND	PROD.[ProductsID]	=	tn.[ProductsID]
											AND	PROD.[TaxBasis]		=	1
											AND	(
													CAST(tn.[PayPeriodCostPosttax] AS decimal(18, 2)) > CAST(0 AS decimal(18, 2))	OR
													CAST(tn.[MonthlyCostPosttax] AS decimal(18, 2)) > CAST(0 AS decimal(18, 2))
												)
	WHERE 	tn.[mapJobsID]	= 	' + CAST(@intJobsID AS varchar)


IF @intPrintOnly = 1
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
	SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + 
			CONVERT(VARCHAR(20), @intmapErrorCodesID) + ', 
			tn.RecordID, 
			''ProductsID'', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + 
			CONVERT(varchar(10), @intInternalReview) + ', ' + 
			CONVERT(varchar(10), @intExternalReview) + '
	FROM	' + @varTableName + ' AS tn
			INNER JOIN camEmployers	AS E	ON	E.[EmployerKey]		=	CAST(tn.[mapEmployersID] AS varchar)
			INNER JOIN camProducts 	AS PROD	ON	PROD.[EmployersID]	=	E.[EmployersID]
											AND	PROD.[ProductsID]	=	tn.[ProductsID]
											AND	PROD.[TaxBasis]		=	1
											AND	(
													CAST(tn.[PayPeriodCostPosttax] AS decimal(18, 2)) > CAST(0 AS decimal(18, 2))	OR
													CAST(tn.[MonthlyCostPosttax] AS decimal(18, 2)) > CAST(0 AS decimal(18, 2))
												)
	WHERE 	tn.[mapJobsID]	= 	' + CAST(@intJobsID AS varchar)

IF @intPrintOnly = 1
	PRINT (@varSelect)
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
			WHEN 1 THEN 'sp_ec_Invalid_Cost_Value_Sent :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect
			WHEN 2 THEN 'sp_ec_Invalid_Cost_Value_Sent :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
			WHEN 3 THEN 'sp_ec_Invalid_Cost_Value_Sent :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect
			WHEN 4 THEN 'sp_ec_Invalid_Cost_Value_Sent :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN
	
	
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

