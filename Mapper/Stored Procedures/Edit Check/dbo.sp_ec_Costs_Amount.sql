CREATE PROCEDURE stage.sp_ec_Costs_Amount
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@vcTableName		as varchar(100),
								@varErrorType 		as char(1) = Null,
								@intInternalReview 	as int = Null,
								@intExternalReview 	as int = Null
								)

AS


/******************************************************************
Purpose :	This Proc will check to see if the costs value is in the right columns

Inputs  :   intEmployersID	- employer id
			intJobsID		- job id
			vcTableName		- table name
		
Returns :   None

Authors	:	Hung Bui		09/17/2002

History:	Hung Bui		09/17/2002		Created

Notes:		

Sample:

DECLARE	@intEmployersID int
DECLARE	@intJobsID 		int
DECLARE	@vcTableName 	varchar(100)

SET @intEmployersID = 49
SET @intJobsID 		= 12
SET @vcTableName 	= 'BAFFInEmployeeCoverage'

EXEC 	sp_ec_Costs_Amount @intEmployersID, @intJobsID, @vcTableName
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@vcSQL			varchar(8000)

DECLARE @imapErrorCodesID 		int
DECLARE @iInternalReviewDflt	 int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

SELECT  @imapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_Costs_Amount'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @vcSQL = 
	'
	UPDATE tn
	SET 	ErrorFlag = 1
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(tn.mapEmployersID AS varchar)
			INNER JOIN camProducts AS prd ON prd.EmployersID = ce.EmployersID
				AND prd.ProductsID = tn.ProductsID
	WHERE 	tn.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
	AND		tn.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND		(tn.ERRORFLAG = 0 OR tn.ERRORFLAG IS NULL)
	AND		(
			(
			(prd.TaxBasis = 1) AND								-- Pretax
			(CAST(tn.PayPeriodCostPosttax AS float) > 0)
			) OR
			(
			(prd.TaxBasis = 1) AND								-- Pretax
			(CAST(tn.MonthlyCostPosttax AS float) > 0)
			) OR
			(
			(prd.TaxBasis IN (0, 2)) AND						-- Posttax
			(CAST(tn.PayPeriodCost AS float) > 0)
			) OR
			(
			(prd.TaxBasis IN (0, 2)) AND						-- Posttax
			(CAST(tn.MonthlyCost AS float) > 0)
			)
			)
	'
	
	
-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


SET @vcSQL = 
	'
	INSERT INTO mapErrors
	SELECT	' +  CAST(@intJobsID AS varchar) + ', ' + 
			CAST(@imapErrorCodesID AS varchar) + 
			', tn.RecordID, ''ProductsID'', ''' + 
			@vcTableName + ''', Null, ''' + 
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(tn.mapEmployersID AS varchar)
			INNER JOIN camProducts AS prd ON prd.EmployersID = ce.EmployersID
				AND prd.ProductsID = tn.ProductsID
	WHERE 	tn.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
	AND		tn.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND		(
			(
			(prd.TaxBasis = 1) AND								-- Pretax
			(CAST(tn.PayPeriodCostPosttax AS float) > 0)
			) OR
			(
			(prd.TaxBasis = 1) AND								-- Pretax
			(CAST(tn.MonthlyCostPosttax AS float) > 0)
			) OR
			(
			(prd.TaxBasis IN (0, 2)) AND						-- Posttax
			(CAST(tn.PayPeriodCost AS float) > 0)
			) OR
			(
			(prd.TaxBasis IN (0, 2)) AND						-- Posttax
			(CAST(tn.MonthlyCost AS float) > 0)
			)
			)
	'
	
-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem executing update statement.' + char(10) + @vcSQL
			WHEN 2 THEN 'Error! There was a problem executing insert statement.' + char(10) + @vcSQL
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
