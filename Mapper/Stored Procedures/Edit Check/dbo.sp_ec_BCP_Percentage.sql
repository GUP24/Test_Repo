CREATE PROCEDURE stage.sp_ec_BCP_Percentage
					(
						@intEmployersID 	as int, 
						@intJobsID 			as int,
						@vcTableName		as varchar(100),
						@varErrorType 		as char(1) = Null,
						@intInternalReview 	as int = Null,
						@intExternalReview 	as int = Null,
						@intTest			as int = 0
					)

AS


/******************************************************************
Purpose :	This Proc will check to see if an employer send correct percentage

Inputs  :   intEmployersID	- employer id
			intJobsID		- job id
			vcTableName		- table name
		
Returns :   None

Authors	:	Thuy Bui		01/28/2005

History:	Thuy Bui		01/28/2005		Created

			Thuy Bui		05/09/2005		Correction by joining to Dependents table to group by Employee SSN
			
			Thuy Bui		04/07/2006		Correction to check the sum only
			
Notes:		

Sample:

DECLARE	@intEmployersID int
DECLARE	@intJobsID 		int

SET @intEmployersID 	= xxx
SET @intJobsID 			= xxx
SET @vcTableName 		= 'BAFFInBeneficiaryPercentage'

EXEC 	sp_ec_BCP_Percentage @intEmployersID, @intJobsID, @vcTableName
*******************************************************************/

SET NOCOUNT ON


DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@vcSQL					varchar(8000)

DECLARE @imapErrorCodesID 		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @DB_Inc 				varchar(20)
DECLARE @vcServer 				varchar(50)
DECLARE @vcDB 					varchar(50)

DECLARE @SQL 					varchar(4000)


/*
DECLARE @intEmployersID 	as int, 
		@intJobsID 			as int,
		@vcTableName		as varchar(100),
		@varErrorType 		as char(1),
		@intInternalReview 	as int,
		@intExternalReview 	as int,
		@intTest 			as int

SELECT	@intEmployersID 	=	xxx, 
		@intJobsID 			=	xxx,
		@vcTableName		=	'BAFFInBeneficiaryPercentage',
		@varErrorType 		= 	Null,
		@intInternalReview 	= 	Null,
		@intExternalReview 	= 	Null,
		@intTest 			=	1
*/


SELECT  @imapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_BCP_Percentage'

SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

/*
SET @vcSQL = 
	'
	UPDATE 	tn
	SET 	[ErrorFlag] = ' + CAST(@imapErrorCodesID AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN BAFFInDependents AS DE	ON	DE.[mapJobsID]		=	tn.[mapJobsID]
												AND	DE.[DependentsID]	=	tn.[DependentsID]
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		ISNULL(tn.[ERRORFLAG], 0) = 0
	AND		(
				CAST(tn.[Percentage] AS decimal(18, 2)) < 0 OR
				CAST(tn.[Percentage] AS decimal(18, 2)) > 100
			)
	'
	
	
IF @intTest = 1
	PRINT @vcSQL
ELSE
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
			CAST(@imapErrorCodesID AS varchar) + ', 
			tn.[RecordID], 
			''Percentage'', 
			''' + @vcTableName + ''', 
			Null, 
			''' + @varErrorType + ''', 
			' + CAST(@intInternalReview AS varchar) + ', 
			' + CAST(@intExternalReview AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN BAFFInDependents AS DE	ON	DE.[mapJobsID]		=	tn.[mapJobsID]
												AND	DE.[DependentsID]	=	tn.[DependentsID]
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		(
				CAST(tn.[Percentage] AS decimal(18, 2)) < 0 OR
				CAST(tn.[Percentage] AS decimal(18, 2)) > 100
			)
	'

IF @intTest = 1
	PRINT @vcSQL
ELSE
	EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END
*/

create table #SSNProd
	(
		EmployeeSSN	char(11),
		ProductsID	int,
		PrimaryFlag	varchar(255)
	)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


SET @vcSQL = 
	'
	INSERT	INTO #SSNProd
	
	SELECT	
			DE.[EmployeeSSN],
			tn.[ProductsID],
			tn.[PrimaryFlag]
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN BAFFInDependents AS DE 	ON 	DE.[mapJobsID] 		= 	tn.[mapJobsID]
												AND DE.[DependentsID] 	= 	tn.[DependentsID]
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	GROUP BY
			DE.[EmployeeSSN],
			tn.[ProductsID],
			tn.[PrimaryFlag]
	HAVING	
			(
				(
					SUM( CAST( ISNULL( tn.[Percentage], ''0'' ) AS decimal(18, 2) ) ) < CAST(''100.00'' AS decimal(18, 2)) 
				) OR
				(
					SUM( CAST( ISNULL( tn.[Percentage], ''0'' ) AS decimal(18, 2) ) ) > CAST(''100.00'' AS decimal(18, 2))
				)
			)
	'
	
	
IF @intTest = 1
	PRINT @vcSQL
ELSE
	EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


SET @vcSQL = 
	'
	UPDATE 	tn
	SET 	[ErrorFlag] = ' + CAST(@imapErrorCodesID AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN BAFFInDependents AS DE	ON	DE.[mapJobsID]		=	tn.[mapJobsID]
												AND	DE.[DependentsID]	=	tn.[DependentsID]
			INNER JOIN #SSNProd AS t			ON	t.[EmployeeSSN]		=	DE.[EmployeeSSN]
												AND	t.[ProductsID]		=	tn.[ProductsID]
												AND	t.[PrimaryFlag]		=	tn.[PrimaryFlag]
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		ISNULL(tn.[ERRORFLAG], 0) = 0
	'
	
	
IF @intTest = 1
	PRINT @vcSQL
ELSE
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
			CAST(@imapErrorCodesID AS varchar) + ', 
			tn.[RecordID], 
			''Percentage'', 
			''' + @vcTableName + ''', 
			Null, 
			''' + @varErrorType + ''', 
			' + CAST(@intInternalReview AS varchar) + ', 
			' + CAST(@intExternalReview AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN BAFFInDependents AS DE	ON	DE.[mapJobsID]		=	tn.[mapJobsID]
												AND	DE.[DependentsID]	=	tn.[DependentsID]
			INNER JOIN #SSNProd AS t			ON	t.[EmployeeSSN]		=	DE.[EmployeeSSN]
												AND	t.[ProductsID]		=	tn.[ProductsID]
												AND	t.[PrimaryFlag]		=	tn.[PrimaryFlag]
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	'

IF @intTest = 1
	PRINT @vcSQL
ELSE
	EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


DROP TABLE #SSNProd


RETURN


ERRORHANDLER:
	DROP TABLE #SSNProd

	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem executing update statement.' + char(10) + @vcSQL
			WHEN 2 THEN 'Error! There was a problem executing insert statement.' + char(10) + @vcSQL
			WHEN 3 THEN 'Error! There was a problem create table #SSNProd.'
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
