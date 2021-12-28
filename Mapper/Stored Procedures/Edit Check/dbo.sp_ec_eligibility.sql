--EXEC DBA.StageToDBO

CREATE PROCEDURE [STAGE].[sp_ec_eligibility]
	@intEmployersID 	int,
	@intJobsID 			int,
	@varTableName 		varchar(50),
	@varColName 		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int 	= Null,
	@intExternalReview 	int 	= Null,
	@intPrintSQLOnly 	int		=	0

AS

/*
** PRODUCTION DATE:
**
** CREATION DATE:			??/??/????
** AUTHOR: 					Thuy Bui
** PURPOSE: 				To run eligibility check
**
** MODIFICATION HISTORY:	??/??/????		TNB		CREATED
**							09/22/2004		TNB		Corrected bug. It s/b using @varTableName instead of hardcoding
**							07/25/2005		RWC		Added restriction to elig checking to exclude product type 12 per TD #4411
**							03/25/2009		RWC		Removed joins to ce.camEmployer as these are too slow for large queries
*/

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)

-- Create a temporary table to hold classes, products, and options information
-- DROP TABLE TempClassesOptions
-- CREATE TABLE TempClassesOptions (
CREATE TABLE #TempClassesOptions (
	[eeClassID] 	[int],
	[EmployersID] 	[int],
	[ProductsID] 	[int],
	[OptionsID] 	[int]
) ON [PRIMARY]


CREATE TABLE #TempRecordID (
	[RecordID] 		[int]
) ON [PRIMARY]


-- Populate Temporary table with data from the camClassesOptions
INSERT 	INTO #TempClassesOptions

SELECT 	cco.eeClassID, cco.EmployersID, cco.ProductsID, cco.OptionsID
FROM	camClassesOptions AS cco 
		INNER JOIN camEmployers AS ce ON ce.EmployersID = cco.EmployersID
WHERE	ce.EmployerKey = @intEmployersID

-- Populate Temporary table with data from the NegativeOptions
INSERT 	INTO #TempClassesOptions
SELECT 	cco.eeClassID, cco.EmployersID, cco.ProductsID, eno.NegativeOptionsID
FROM	camClassesOptions AS cco 
		INNER JOIN camEmployers AS ce 					ON 	ce.EmployersID 	= cco.EmployersID
		INNER JOIN camEmployersNegativesOptions AS eno 	ON 	cco.EmployersID = eno.EmployersID
														AND cco.ProductsID 	= eno.ProductsID
														AND cco.OptionsID 	= eno.OptionsID
WHERE	ce.EmployerKey = @intEmployersID

SET @varSelect = 
	'
	INSERT 	INTO #TempRecordID
	SELECT	pc.RecordID
	FROM	BAFFInEmployees p 
			INNER JOIN ' + @varTableName + ' pc 
				ON 	p.SSN 				= 	pc.SSN
			INNER JOIN	camProducts as cp
				ON	pc.ProductsID		=	cp.ProductsID
				AND	cp.eeProductTypeID	!=	12
			INNER JOIN camOptions o 
				ON 	pc.ProductsID 		= 	o.ProductsID
				AND pc.OptionsID 		= 	o.OptionsID
			LEFT JOIN #TempClassesOptions 	co 
				ON 	p.ClassID 			= 	co.eeClassID 
				AND pc.ProductsID 		= 	co.ProductsID 
				AND pc.OptionsID 		= 	co.OptionsID
	WHERE	p.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
	AND		o.GrandFatherOptionFlag = 0
	AND		(
			(co.eeClassID IS NULL) OR
			(co.ProductsID IS NULL) OR
			(co.OptionsID IS NULL)
			)
	'
IF (@intPrintSQLOnly = 1)
	PRINT (@varSelect)
ELSE
	EXEC (@varSelect)
	

IF @@ERROR != 0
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_eligibility'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 
	'
	UPDATE 	tn
	SET 	ErrorFlag = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM	' + @varTableName + ' AS tn
			INNER JOIN #TempRecordID AS tmp	ON tmp.RecordID = tn.RecordID
	WHERE 	(tn.ERRORFLAG = 0 OR tn.ERRORFLAG IS NULL)
	'

IF (@intPrintSQLOnly = 1)
	PRINT (@varSelect)
ELSE
	EXEC (@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END


SET @varSelect = 
	'
	INSERT INTO mapErrors 
	SELECT ' +  CONVERT(VARCHAR(20), @intJobsID) + ', ' + CONVERT(VARCHAR(20), @intmapErrorCodesID) + ', tn.RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName  + ' AS tn
			INNER JOIN #TempRecordID AS tmp	ON tmp.RecordID = tn.RecordID
	'

IF (@intPrintSQLOnly = 1)
	PRINT (@varSelect)
ELSE
	EXEC (@varSelect)
	

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END


DROP TABLE #TempRecordID
DROP TABLE #TempClassesOptions


RETURN


ERRORHANDLER:
	DROP TABLE #TempRecordID
	DROP TABLE #TempClassesOptions

	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_eligibility :: Error populating TempClassesOptions. ' + @varSelect

			WHEN 2 THEN 'sp_ec_eligibility :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 3 THEN 'sp_ec_eligibility :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

