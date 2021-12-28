CREATE PROCEDURE stage.sp_ec_Null_CoverageLevel_ProductType
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@varTableName 		as varchar(50),
								@varColName 		as varchar(50),
								@varErrorType 		as char(1) = Null,
								@intInternalReview 	as int = Null,
								@intExternalReview 	as int = Null
								)

AS

/******************************************************************
Purpose :	This stored procedure will set the ErrorFlag of the employee coverage record to 1
			if the coverage levels id is not null for products of product type id 1, 3, 5, 7

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		07/15/2002

History:	Hung Bui		07/15/2002	Created
			Thuy Bui		09/17/2003	Modified
										Allow CoverageLevelsID to be zero.

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int
DECLARE	@varTableName	varchar(50)
DECLARE	@varColName		varchar(50)

SET	@intEmployersID	= 17
SET @intJobsID = 217
SET @varTableName = 'BAFFINEmployeeCoverage'
SET @varColName = 'ProductsID'

EXEC 	sp_ec_Null_CoverageLevel_ProductType @intEmployersID, @intJobsID, @varTableName, @varColName
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@vcSQL			varchar(8000)

DECLARE @cErrorTypeDflt	char(1)
DECLARE @intmapErrorCodesID int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

SET @vcSQL =
	'
	UPDATE	EC
	SET		ErrorFlag = 1
	FROM	' + @varTableName + ' AS ec
			INNER JOIN camEmployers AS e 
				ON e.Employerkey = ''' + CAST(@intEmployersID AS varchar) + '''
			INNER JOIN camProducts AS prod
				ON prod.EmployersID = e.EmployersID
				AND prod.ProductsID = ec.' + @varColName + '
	WHERE	ec.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
	AND		(ErrorFlag = 0 OR ErrorFlag IS NULL)
	AND		prod.eeProductTypeID IN (1, 3, 5, 7)
	AND		(
				ec.CoverageLevelsID IS NOT NULL AND
				ec.CoverageLevelsID > 0
			)
	'

-- PRINT @vcSQL
EXEC (@vcSQL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_Null_CoverageLevel_ProductType'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @vcSQL =
	'
	INSERT INTO mapErrors
	SELECT 	' + CAST(@intJobsID AS varchar) + ', ' + CAST(@intmapErrorCodesID AS varchar) + ', EC.RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
					@varErrorType + ''', ' + CAST(@intInternalReview AS varchar) + ', ' + CAST(@intExternalReview AS varchar) + '
	FROM	' + @varTableName + ' AS ec
			INNER JOIN camEmployers AS e 
				ON e.Employerkey = ''' + CAST(@intEmployersID AS varchar) + '''
			INNER JOIN camProducts AS prod
				ON prod.EmployersID = e.EmployersID
				AND prod.ProductsID = ec.' + @varColName + '
	WHERE	ec.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
	AND		prod.eeProductTypeID IN (1, 3, 5, 7)
	AND		(
				ec.CoverageLevelsID IS NOT NULL AND
				ec.CoverageLevelsID > 0
			)
	'

-- PRINT @vcSQL
EXEC (@vcSQL)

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
			WHEN 1 THEN 'Error There was a problem executing the Update statement ' + char(13) + @vcSQL
			WHEN 2 THEN 'Error There was a problem executing the Insert statement ' + char(13) + @vcSQL
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
