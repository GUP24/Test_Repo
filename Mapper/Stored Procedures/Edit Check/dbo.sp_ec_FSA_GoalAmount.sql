CREATE PROCEDURE stage.sp_ec_FSA_GoalAmount
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@vcTableName		as varchar(100),
								@varErrorType 		as char(1) = Null,
								@intInternalReview 	as int = Null,
								@intExternalReview 	as int = Null,
								@intPrintSQLOnly 	as int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will check to see if the monthly cost is correct

Inputs  :   intEmployersID	- employer id
			intJobsID		- job id
			vcTableName		- table name
		
Returns :   None

Authors	:	Hung Bui				06/13/2002

History:	Hung Bui				06/13/2002		Created

			Richard W Collins		12/29/2005		Modified
			TD #850 - Per Yogesh,
			"For an amount type of product, if the option is non-optout
			 and the pay period cost (pre or post) is greater than 0 then 
			 the goal amount also needs to be greater than 0"

Notes:		

Sample:

DECLARE	@intEmployersID int
DECLARE	@intJobsID 		int
DECLARE	@vcTableName 	varchar(100)

SET 	@intEmployersID = xx
SET	 	@intJobsID 		= xxx
SET 	@vcTableName 	= 'BAFFInEmployeeCoverage'

EXEC 	sp_ec_FSA_GoalAmount @intEmployersID, @intJobsID, @vcTableName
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


--Error Logging 

SELECT  @imapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_FSA_GoalAmount'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @vcSQL = 
	'UPDATE tn
	SET 	ErrorFlag = ' + cast(@imapErrorCodesID as varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN camEmployers AS ce ON ce.EmployerKey = ''' + CAST(@intEmployersID AS varchar) + '''
			INNER JOIN camProducts AS prd ON prd.EmployersID = ce.EmployersID
				AND prd.ProductsID = tn.ProductsID
				AND prd.eeProductTypeID = 7
			INNER JOIN camOptions AS opt ON opt.EmployersID = ce.EmployersID
				AND opt.ProductsID = tn.ProductsID
				AND opt.OptionsID = tn.OptionsID
				AND opt.OptOutFlag = 0
	WHERE 	tn.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND		( 
				ISNULL(Cast(tn.PayPeriodCost as decimal(18,2)),0.0) > 0.0 
				OR 
				ISNULL(Cast(tn.PayPeriodCostPosttax as decimal(18,2)),0.0)> 0.0
			)
	AND		ISNULL(Cast(tn.GoalAmount as decimal(18,2)),0.0) = 0.0'
	
	
IF(@intPrintSQLOnly = 1)
	PRINT @vcSQL
ELSE
	EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


SET @vcSQL = 
	'INSERT INTO mapErrors
	SELECT	' +  CAST(@intJobsID AS varchar) + ', ' + 
			CAST(@imapErrorCodesID AS varchar) + 
			', tn.RecordID, ''ProductsID'', ''' + 
			@vcTableName + ''', Null, ''' + 
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN camEmployers AS ce ON ce.EmployerKey = ''' + CAST(@intEmployersID AS varchar) + '''
			INNER JOIN camProducts AS prd ON prd.EmployersID = ce.EmployersID
				AND prd.ProductsID = tn.ProductsID
				AND prd.eeProductTypeID = 7
			INNER JOIN camOptions AS opt ON opt.EmployersID = ce.EmployersID
				AND opt.ProductsID = tn.ProductsID
				AND opt.OptionsID = tn.OptionsID
				AND opt.OptOutFlag = 0
	WHERE 	tn.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND		( 
				ISNULL(Cast(tn.PayPeriodCost as decimal(18,2)),0.0) > 0.0 
				OR 
				ISNULL(Cast(tn.PayPeriodCostPosttax as decimal(18,2)),0.0)> 0.0
			)
	AND		ISNULL(Cast(tn.GoalAmount as decimal(18,2)),0.0) = 0.0'

IF(@intPrintSQLOnly = 1)
	PRINT @vcSQL
ELSE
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
			WHEN 1 THEN 'sp_ec_FSA_GoalAmount :: Cannot update ErrorFlag using SQL statement' + char(10) + @vcSQL
			WHEN 1 THEN 'sp_ec_FSA_GoalAmount :: Cannot insert into mapErrors using SQL statement ' + char(10) + @vcSQL
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
