CREATE PROCEDURE stage.sp_ec_DependentCheckFlag
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int,
		@vcTableName		as varchar(100),
		@varErrorType 		as char(1) = Null,
		@intInternalReview 	as int = Null,
		@intExternalReview 	as int = Null,
		@intPrintOnly		as int = 0
	)

AS


/******************************************************************
Purpose :	This Proc will check the data sent on the file against what configured in Products.DependentCheckFlag

Inputs  :   intEmployersID	- employer id
			intJobsID		- job id
			vcTableName		- table name
		
Returns :   None

Authors	:	Thuy Bui		01/23/2006

History:	

Notes:		

Sample:

DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@vcTableName 		varchar(100)
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int
DECLARE	@intPrintOnly 		as int

SET @intEmployersID 		= xxx
SET @intJobsID 				= xxx
SET @vcTableName 			= 'BAFFInEmployeeCoverage'
SET @varErrorType 			= Null
SET @intInternalReview 		= Null
SET @intExternalReview 		= Null
SET @intPrintOnly 			= 1

EXEC 	sp_ec_DependentCheckFlag @intEmployersID, @intJobsID, @vcTableName
*******************************************************************/

SET NOCOUNT ON


/*
DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@vcTableName 		varchar(100)
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int
DECLARE	@intPrintOnly 		as int

SET @intEmployersID 		= xxx
SET @intJobsID 				= xxx
SET @vcTableName 			= 'BAFFInEmployeeCoverage'
SET @varErrorType 			= Null
SET @intInternalReview 		= Null
SET @intExternalReview 		= Null
SET @intPrintOnly 			= 1
*/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@vcSQL					varchar(8000)
DECLARE	@vcSP					varchar(100)
DECLARE	@vcRelationType			varchar(100)

DECLARE @imapErrorCodesID 		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @iLoop					tinyint

-- =============================================
-- Create temp table
-- =============================================
CREATE TABLE #tEC
	(
		mapJobsID	int			NOT NULL,
		SSN			char(11) 	NOT NULL, 
		ProductsID	int			NOT NULL
	)


SET @iLoop = 1

WHILE (@iLoop < 10)
	BEGIN
		DELETE
		FROM	#tEC


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1

				GOTO ERRORHANDLER
			END


		SELECT	@vcSP = 
					CASE @iLoop
						WHEN 1 THEN 'sp_ec_DependentCheckFlag_Spouse'
						WHEN 2 THEN 'sp_ec_DependentCheckFlag_Dependents_of_Own'
						WHEN 3 THEN 'sp_ec_DependentCheckFlag_Children_of_Own'
						WHEN 4 THEN 'sp_ec_DependentCheckFlag_Domestic_Partner'
						WHEN 5 THEN 'sp_ec_DependentCheckFlag_Domestic_Partner_Children'
						WHEN 6 THEN 'sp_ec_DependentCheckFlag_Spouse_or_Domestic_Partner'
						WHEN 7 THEN 'sp_ec_DependentCheckFlag_Own_or_Domestic_Partner_Children'
						WHEN 8 THEN 'sp_ec_DependentCheckFlag_Dependents_for_Domestic_Partner'
						WHEN 9 THEN 'sp_ec_DependentCheckFlag_Own_or_Domestic_Partner_Dependents'
						ELSE ''
					END,
				@vcRelationType	=
					CASE @iLoop
						WHEN 1 THEN '=	2'
						WHEN 2 THEN 'IN	(2, 4)'
						WHEN 3 THEN '=	4'
						WHEN 4 THEN '=	3'
						WHEN 5 THEN '=	5'
						WHEN 6 THEN 'IN	(2, 3)'
						WHEN 7 THEN 'IN	(4, 5)'
						WHEN 8 THEN 'IN	(3, 5)'
						WHEN 9 THEN 'IN	(2, 3, 4, 5)'
						ELSE ''
					END


		SET @vcSQL = 
			'
			INSERT	INTO #tEC

			SELECT 	DISTINCT
					tn.[mapJobsID],
					tn.[SSN], 
					tn.[ProductsID]
			FROM	' + @vcTableName + '	AS tn
					INNER JOIN camEmployers AS	ce 		ON 	ce.[EmployerKey] 	= 	' + CAST(@intEmployersID AS varchar) + '
					INNER JOIN camProducts	AS 	PROD	ON	PROD.[EmployersID] 	= 	ce.[EmployersID]
														AND	PROD.[ProductsID] 	= 	tn.[ProductsID]
														AND	PROD.[DependentCheckFlag] 	> 	0
														AND	PROD.[DependentCheckFlag] 	= 	' + CAST(@iLoop AS varchar) + '
					INNER JOIN camOptions 	AS	OPT 	ON 	OPT.[EmployersID] 	= 	ce.[EmployersID]
														AND	OPT.[ProductsID] 	= 	tn.[ProductsID]
														AND	OPT.[OptionsID] 	= 	tn.[OptionsID]
														AND	OPT.[OptOutFlag] 	= 	0
			WHERE 	tn.[mapJobsID]	=	' + CAST(@intJobsID AS varchar) + '
			AND		tn.[CoverageEndDate] is NULL
			and     NOT EXISTS 
					(
						SELECT 	* 
						FROM 	BAFFInDependents AS D 
								INNER JOIN cameeDependentRelation AS DR 	ON	DR.[eeDependentRelationID] 	=  D.[DependentRelationID]
																			AND	DR.[RelationType] 			' + @vcRelationType + '
						WHERE	D.[IsBeneficiary]	IN 	(2, 3)
						AND 	D.[EmployeeSSN]		= 	tn.[SSN]
						
					)
			'	

		IF @intPrintOnly = 1
			PRINT @vcSQL
		ELSE
			EXEC(@vcSQL)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 2

				GOTO ERRORHANDLER
			END


		SELECT  @imapErrorCodesID 		= 	mapErrorCodesID,
				@cErrorTypeDflt 		= 	ErrorTypeDefault,
				@iInternalReviewDflt 	= 	InternalReviewDefault,
				@iExternalReviewDflt 	= 	ExternalReviewDefault
		FROM 	mapErrorCodes
		WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = @vcSP

		SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
		SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
		SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

		/*
		SET @vcSQL = 
			'
			UPDATE 	tn
			SET 	[ErrorFlag] = ' + CAST(@imapErrorCodesID AS varchar) + '
			FROM	' + @vcTableName + '	AS tn
					INNER JOIN #tEC				AS t	ON	t.[mapJobsID]	=	tn.[mapJobsID]
														AND	t.[SSN]			=	tn.[SSN]
														AND	t.[ProductsID]	=	tn.[ProductsID]
			WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
			AND		ISNULL(tn.[ERRORFLAG], 0) = 0
			'	

		IF @intPrintOnly = 1
			PRINT @vcSQL
		ELSE
			EXEC(@vcSQL)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 3

				GOTO ERRORHANDLER
			END
		*/

		SET @vcSQL = 
			'
			INSERT 	INTO mapErrors
			SELECT	' +  CAST(@intJobsID AS varchar) + ', ' + 
					CAST(@imapErrorCodesID AS varchar) + ', 
					tn.[RecordID], 
					''ProductsID'', 
					''' + @vcTableName + ''', 
					Null, 
					''' + @varErrorType + ''', 
					' + CAST(@intInternalReview AS varchar) + ', 
					' + CAST(@intExternalReview AS varchar) + '
			FROM	' + @vcTableName + '	AS tn
					INNER JOIN #tEC				AS t	ON	t.[mapJobsID]	=	tn.[mapJobsID]
														AND	t.[SSN]			=	tn.[SSN]
														AND	t.[ProductsID]	=	tn.[ProductsID]
			WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
			'

		IF @intPrintOnly = 1
			PRINT @vcSQL
		ELSE
			EXEC(@vcSQL)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 4

				GOTO ERRORHANDLER
			END
			
		
		SET @iLoop =  @iLoop + 1
	END 


DROP TABLE #tEC


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem deleting #tEC table. Loop #' + CAST(@iLoop AS varchar)
			WHEN 2 THEN 'Error! There was a problem executing insert statement.' + char(10) + @vcSQL
			WHEN 3 THEN 'Error! There was a problem executing update statement.' + char(10) + @vcSQL
			WHEN 4 THEN 'Error! There was a problem executing insert statement.' + char(10) + @vcSQL
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
