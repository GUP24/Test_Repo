CREATE PROCEDURE stage.sp_ec_MonthlyCost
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
Purpose :	This Proc will check to see if the monthly cost is correct

Inputs  :   intEmployersID	- employer id
			intJobsID		- job id
			vcTableName		- table name
		
Returns :   None

Authors	:	Hung Bui			06/13/2002

History:	Hung Bui			06/13/2002		Created
			Hung Bui			07/12/2002		Modified
												Added code to check when the values are negatives
			Thuy Bui			08/13/2004		Changed data type from float to decimal(18, 2)
			
			Richard W Collins	10/26/2006		TD #1683 (BAEDI) and ITG #43410
												Added Registry Key to allow skipping of edit check
			
Notes:		

Sample:

DECLARE	@intEmployersID int
DECLARE	@intJobsID 		int
DECLARE	@vcTableName 	varchar(100)

SET @intEmployersID = 49
SET @intJobsID 		= 12
SET @vcTableName 	= 'BAFFInEmployeeCoverage'

exec 	sp_ec_MonthlyCost @intEmployersID, @intJobsID, @vcTableName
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
DECLARE @varEditOff	varchar(255)

/*
DECLARE @intEmployersID 	as int, 
		@intJobsID 			as int,
		@vcTableName		as varchar(100),
		@varErrorType 		as char(1),
		@intInternalReview 	as int,
		@intExternalReview 	as int

SELECT	@intEmployersID 	= 35, 
		@intJobsID 			= 337,
		@vcTableName		= 'BAFFInEmployeeCoverage'
*/


/**********************************
	Check for Registry key to skip this edit check
**********************************/
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'sp_ec_MonthlyCost_OFF', @varEditOff OUTPUT

IF(ISNULL(@varEditOff,'') = '1') 
	RETURN





SELECT  @imapErrorCodesID 		= mapErrorCodesID,
		@cErrorTypeDflt 		= ErrorTypeDefault,
		@iInternalReviewDflt 	= InternalReviewDefault,
		@iExternalReviewDflt 	= ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_MonthlyCost'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @vcSQL = 
	'
	UPDATE tn
	SET 	ErrorFlag = ' + CAST(@imapErrorCodesID AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN BAFFInEmployees AS e 
				ON 	e.mapEmployersID = tn.mapEmployersID
				AND e.mapJobsID = tn.mapJobsID
				AND e.SSN = tn.SSN
			INNER JOIN camEmployers AS ce 
				ON 	ce.EmployerKey = CAST(tn.mapEmployersID AS varchar)
			INNER JOIN camPayCycle AS cpc 
				ON 	cpc.EmployersID = ce.EmployersID
				AND cpc.PayCycleID = e.PayCycleID
			INNER JOIN camProducts AS PROD
				ON 	PROD.EmployersID = ce.EmployersID
				AND PROD.ProductsID = tn.Productsid
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		PROD.[TaxBasis] = 1
	AND		(tn.[ERRORFLAG] = 0 OR tn.[ERRORFLAG] IS NULL)
	AND		( (CAST(tn.[PayPeriodCost] AS decimal(18, 2)) != 0) AND (CAST(tn.[MonthlyCost] AS decimal(18, 2)) != 0) )
	AND		(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								CAST(tn.[PayPeriodCost] AS decimal(18, 2))
							) AS decimal(18, 2)
					)	> 
					(	ABS(
							CAST(tn.[MonthlyCost] AS decimal(18, 2))
							) + .02
					)
			) OR
			(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								CAST(tn.[PayPeriodCost] AS decimal(18, 2))
							) AS decimal(18, 2)
					)	<
					(	ABS(
							CAST(tn.[MonthlyCost] AS decimal(18, 2))
							) - .02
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
	INSERT 	INTO mapErrors
	SELECT	' +  CAST(@intJobsID AS varchar) + ', ' + 
			CAST(@imapErrorCodesID AS varchar) + 
			', tn.RecordID, ''MonthlyCost'', ''' + 
			@vcTableName + ''', Null, ''' + 
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN BAFFInEmployees AS e 
				ON 	e.mapEmployersID = tn.mapEmployersID
				AND e.mapJobsID = tn.mapJobsID
				AND e.SSN = tn.SSN
			INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(tn.mapEmployersID AS varchar)
			INNER JOIN camPayCycle AS cpc ON cpc.EmployersID = ce.EmployersID
				AND cpc.PayCycleID = e.PayCycleID
			INNER JOIN camProducts AS PROD
				ON 	PROD.EmployersID = ce.EmployersID
				AND PROD.ProductsID = tn.Productsid
	WHERE 	tn.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND		PROD.TaxBasis = 1
	AND		( (CAST(tn.[PayPeriodCost] AS decimal(18, 2)) != 0) AND (CAST(tn.[MonthlyCost] AS decimal(18, 2)) != 0) )
	AND		(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								CAST(tn.[PayPeriodCost] AS decimal(18, 2))
							) AS decimal(18, 2)
					)	> 
					(	ABS(
							CAST(tn.[MonthlyCost] AS decimal(18, 2))
							) + .02
					)
			) OR
			(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								CAST(tn.[PayPeriodCost] AS decimal(18, 2))
							) AS decimal(18, 2)
					)	<
					(	ABS(
							CAST(tn.[MonthlyCost] AS decimal(18, 2))
							) - .02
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


SET @vcSQL = 
	'
	UPDATE 	tn
	SET 	ErrorFlag = ' + CAST(@imapErrorCodesID AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN BAFFInEmployees AS e 
				ON 	e.mapEmployersID = tn.mapEmployersID
				AND e.mapJobsID = tn.mapJobsID
				AND e.SSN = tn.SSN
			INNER JOIN camEmployers AS ce 
				ON ce.EmployerKey = CAST(tn.mapEmployersID AS varchar)
			INNER JOIN camPayCycle AS cpc 
				ON 	cpc.EmployersID = ce.EmployersID
				AND cpc.PayCycleID = e.PayCycleID
			INNER JOIN camProducts AS PROD
				ON 	PROD.EmployersID = ce.EmployersID
				AND PROD.ProductsID = tn.Productsid
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		PROD.[TaxBasis] IN (0, 2)
	AND		(tn.[ERRORFLAG] = 0 OR tn.[ERRORFLAG] IS NULL)
	AND		( (CAST(tn.[PayPeriodCostPosttax] AS decimal(18, 2)) != 0) AND (CAST(tn.[MonthlyCostPosttax] AS decimal(18, 2)) != 0) )
	AND		(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								CAST(tn.[PayPeriodCostPosttax] AS decimal(18, 2))
							) AS decimal(18, 2)
					)	> 
					(	ABS(
							CAST(tn.[MonthlyCostPosttax] AS decimal(18, 2))
							) + .02
					)
			) OR
			(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								CAST(tn.[PayPeriodCostPosttax] AS decimal(18, 2))
							) AS decimal(18, 2)
					)	<
					(	ABS(
							CAST(tn.[MonthlyCostPosttax] AS decimal(18, 2))
							) - .02
					)
			)
	'

-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


SET @vcSQL = 
	'
	INSERT 	INTO mapErrors
	SELECT	' +  CAST(@intJobsID AS varchar) + ', ' + 
			CAST(@imapErrorCodesID AS varchar) + 
			', tn.RecordID, ''MonthlyCostPosttax'', ''' + 
			@vcTableName + ''', Null, ''' + 
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN BAFFInEmployees AS e ON e.mapEmployersID = tn.mapEmployersID
				AND e.mapJobsID = tn.mapJobsID
				AND e.SSN = tn.SSN
			INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(tn.mapEmployersID AS varchar)
			INNER JOIN camPayCycle AS cpc ON cpc.EmployersID = ce.EmployersID
				AND cpc.PayCycleID = e.PayCycleID
			INNER JOIN camProducts AS PROD
				ON PROD.EmployersID = ce.EmployersID
				AND PROD.ProductsID = tn.Productsid
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		PROD.[TaxBasis] IN (0, 2)
	AND		( (CAST(tn.[PayPeriodCostPosttax] AS decimal(18, 2)) != 0) AND (CAST(tn.[MonthlyCostPosttax] AS decimal(18, 2)) != 0) )
	AND		(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								CAST(tn.[PayPeriodCostPosttax] AS decimal(18, 2))
							) AS decimal(18, 2)
					)	> 
					(	ABS(
							CAST(tn.[MonthlyCostPosttax] AS decimal(18, 2))
							) + .02
					)
			) OR
			(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								CAST(tn.[PayPeriodCostPosttax] AS decimal(18, 2))
							) AS decimal(18, 2)
					)	<
					(	ABS(
							CAST(tn.[MonthlyCostPosttax] AS decimal(18, 2))
							) - .02
					)
			)
	'

-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


SET @vcSQL = 
	'
	UPDATE 	tn
	SET 	ErrorFlag = ' + CAST(@imapErrorCodesID AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN BAFFInEmployees AS e 
				ON e.mapEmployersID = tn.mapEmployersID
				AND e.mapJobsID = tn.mapJobsID
				AND e.SSN = tn.SSN
			INNER JOIN camEmployers AS ce 
				ON ce.EmployerKey = CAST(tn.mapEmployersID AS varchar)
			INNER JOIN camPayCycle AS cpc 
				ON cpc.EmployersID = ce.EmployersID
				AND cpc.PayCycleID = e.PayCycleID
			INNER JOIN camProducts AS PROD
				ON PROD.EmployersID = ce.EmployersID
				AND PROD.ProductsID = tn.Productsid
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		PROD.[TaxBasis] = 3
	AND		(tn.[ERRORFLAG] = 0 OR tn.[ERRORFLAG] IS NULL)
	AND		( 
				(CAST(tn.[PayPeriodCost] 		AS decimal(18, 2)) != 0) AND 
				(CAST(tn.[MonthlyCost] 			AS decimal(18, 2)) != 0) AND
				(CAST(tn.[PayPeriodCostPosttax] AS decimal(18, 2)) != 0) AND 
				(CAST(tn.[MonthlyCostPosttax] 	AS decimal(18, 2)) != 0) 
			)
	AND		(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								(
									CAST(tn.[PayPeriodCost] 		AS decimal(18, 2)) +
									CAST(tn.[PayPeriodCostPosttax] 	AS decimal(18, 2))
								)
							) AS decimal(18, 2)
					)	> 
					(	ABS(
								CAST(tn.[MonthlyCost] 			AS decimal(18, 2)) +
								CAST(tn.[MonthlyCostPosttax] 	AS decimal(18, 2))
							) + .02
					)
			) OR
			(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								(
									CAST(tn.[PayPeriodCost] 		AS decimal(18, 2)) +
									CAST(tn.[PayPeriodCostPosttax] 	AS decimal(18, 2))
								)
							) AS decimal(18, 2)
					)	<
					(	ABS(
								CAST(tn.[MonthlyCost] 			AS decimal(18, 2)) +
								CAST(tn.[MonthlyCostPosttax] 	AS decimal(18, 2))
							) - .02
					)
			)
	'

-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


SET @vcSQL = 
	'
	INSERT 	INTO mapErrors
	SELECT	' +  CAST(@intJobsID AS varchar) + ', ' + 
			CAST(@imapErrorCodesID AS varchar) + 
			', tn.RecordID, ''MonthlyCost'', ''' + 
			@vcTableName + ''', Null, ''' + 
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN BAFFInEmployees AS e ON e.mapEmployersID = tn.mapEmployersID
				AND e.mapJobsID = tn.mapJobsID
				AND e.SSN = tn.SSN
			INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(tn.mapEmployersID AS varchar)
			INNER JOIN camPayCycle AS cpc ON cpc.EmployersID = ce.EmployersID
				AND cpc.PayCycleID = e.PayCycleID
			INNER JOIN camProducts AS PROD
				ON PROD.EmployersID = ce.EmployersID
				AND PROD.ProductsID = tn.Productsid
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		PROD.[TaxBasis] = 3
	AND		( 
				(CAST(tn.[PayPeriodCost] 		AS decimal(18, 2)) != 0) AND 
				(CAST(tn.[MonthlyCost] 			AS decimal(18, 2)) != 0) AND
				(CAST(tn.[PayPeriodCostPosttax] AS decimal(18, 2)) != 0) AND 
				(CAST(tn.[MonthlyCostPosttax] 	AS decimal(18, 2)) != 0) 
			)
	AND		(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								(
									CAST(tn.[PayPeriodCost] 		AS decimal(18, 2)) +
									CAST(tn.[PayPeriodCostPosttax] 	AS decimal(18, 2))
								)
							) AS decimal(18, 2)
					)	> 
					(	ABS(
								CAST(tn.[MonthlyCost] 			AS decimal(18, 2)) +
								CAST(tn.[MonthlyCostPosttax] 	AS decimal(18, 2))
							) + .02
					)
			) OR
			(
				CAST(	
						ABS(
								CAST(cpc.[NbOfPayChecks] AS decimal(18, 2)) / 
								CAST(12 AS decimal(18, 2)) * 
								(
									CAST(tn.[PayPeriodCost] 		AS decimal(18, 2)) +
									CAST(tn.[PayPeriodCostPosttax] 	AS decimal(18, 2))
								)
							) AS decimal(18, 2)
					)	<
					(	ABS(
								CAST(tn.[MonthlyCost] 			AS decimal(18, 2)) +
								CAST(tn.[MonthlyCostPosttax] 	AS decimal(18, 2))
							) - .02
					)
			)
	'

-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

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
			WHEN 3 THEN 'Error! There was a problem executing update statement.' + char(10) + @vcSQL
			WHEN 4 THEN 'Error! There was a problem executing insert statement.' + char(10) + @vcSQL
			WHEN 5 THEN 'Error! There was a problem executing update statement.' + char(10) + @vcSQL
			WHEN 6 THEN 'Error! There was a problem executing insert statement.' + char(10) + @vcSQL
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
