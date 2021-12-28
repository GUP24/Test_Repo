CREATE PROCEDURE stage.sp_ec_SOM_M02
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		Created		02/09/2006

History:	Thuy Bui		04/17/2006	Do not join w/ OptionsID for EC & CP records

Notes:		

Sample:

exec 	sp_ec_SOM_M02 86, 836
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @imapErrorCodesID 		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE	@varErrorType 			as char(1)
DECLARE	@intInternalReview 		as int
DECLARE	@intExternalReview 		as int

DECLARE	@intEncounteredError	as int

DECLARE	@intEM					as int
DECLARE	@intEC					as int
DECLARE	@intPEC					as int
DECLARE	@intDE					as int
DECLARE	@intDC					as int
DECLARE	@intBP					as int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 86
	SET @intJobsID 				= 836
*/

SET	@intEncounteredError = 0


--	Queue the "SOM M02 BAFF Error Data - [OUT] - [839]" job
DECLARE @vcErrorReportBAFFJobID		AS varchar(255)
DECLARE @iErrorReportBAFFJobID		AS int

EXEC sp_mapGetDBRegValue 	@intEmployersID, @intJobsID, 'ErrorReportBAFFJobID',  	@vcErrorReportBAFFJobID OUTPUT
SET	@iErrorReportBAFFJobID = CAST(ISNULL(@vcErrorReportBAFFJobID, '0') AS int)


IF @iErrorReportBAFFJobID = 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/************************************************************
		Propagate EM error to dependent records
************************************************************/
SELECT	@intEM = COUNT(*)
FROM	BAFFInEmployees
WHERE	[mapJobsID] = @intJObsID
AND		[ErrorFlag] IS NOT NULL


IF @intEM > 0
	BEGIN
		IF @intEncounteredError = 0 SET @intEncounteredError = 1

		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS EC ON	EC.[mapJobsID]	=	EM.[mapJobsID]
														AND	EC.[SSN]		=	EM.[SSN]
														AND	EC.[ErrorFlag]	IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInPendingEmployeeCoverage AS EC 	ON	EC.[mapJobsID]	=	EM.[mapJobsID]
																AND	EC.[SSN]		=	EM.[SSN]
																AND	EC.[ErrorFlag]	IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS EC 	ON	EC.[mapJobsID]		=	EM.[mapJobsID]
													AND	EC.[EmployeeSSN]	=	EM.[SSN]
													AND	EC.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	DC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS PC		ON 	PC.[mapJobsID] 	= 	EM.[mapJobsID]
															AND	PC.[SSN] 		= 	EM.[SSN]
				INNER JOIN BAFFInDependentCoverage AS DC	ON 	DC.[mapJobsID] 	= 	PC.[mapJobsID]
															AND	DC.[PersonsID] 	= 	PC.[PersonsID]
															AND	DC.[ProductsID] = 	PC.[ProductsID]
															AND	DC.[OptionsID] 	= 	PC.[OptionsID]
															AND	DC.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	BP
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	EM.[mapJobsID]
																AND	D.[EmployeeSSN] 	= 	EM.[SSN]
				INNER JOIN BAFFInBeneficiaryPercentage AS BP	ON 	BP.[mapJobsID] 		= 	D.[mapJobsID]
																AND	BP.[DependentsID] 	= 	D.[DependentsID]
																AND	BP.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] 	= 	@intJobsID
		AND		EM.[ErrorFlag] IS NOT NULL
	END
	

/************************************************************
		Propagate EC error to dependent records
************************************************************/
SELECT	@intEC = COUNT(*)
FROM	BAFFInEmployeeCoverage
WHERE	[mapJobsID] = @intJObsID
AND		[ErrorFlag] IS NOT NULL


IF @intEC > 0
	BEGIN
		IF @intEncounteredError = 0 SET @intEncounteredError = 1

		UPDATE	EM
		SET		[ErrorFlag]	=	EC.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS EC ON	EC.[mapJobsID]	=	EM.[mapJobsID]
														AND	EC.[SSN]		=	EM.[SSN]
														AND	EC.[ErrorFlag]	IS 	NOT NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NULL


		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInPendingEmployeeCoverage AS EC 	ON	EC.[mapJobsID]	=	EM.[mapJobsID]
																AND	EC.[SSN]		=	EM.[SSN]
																AND	EC.[ErrorFlag]	IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS EC 	ON	EC.[mapJobsID]		=	EM.[mapJobsID]
													AND	EC.[EmployeeSSN]	=	EM.[SSN]
													AND	EC.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	DC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS PC		ON 	PC.[mapJobsID] 	= 	EM.[mapJobsID]
															AND	PC.[SSN] 		= 	EM.[SSN]
				INNER JOIN BAFFInDependentCoverage AS DC	ON 	DC.[mapJobsID] 	= 	PC.[mapJobsID]
															AND	DC.[PersonsID] 	= 	PC.[PersonsID]
															AND	DC.[ProductsID] = 	PC.[ProductsID]
															AND	DC.[OptionsID] 	= 	PC.[OptionsID]
															AND	DC.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	BP
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	EM.[mapJobsID]
																AND	D.[EmployeeSSN] 	= 	EM.[SSN]
				INNER JOIN BAFFInBeneficiaryPercentage AS BP	ON 	BP.[mapJobsID] 		= 	D.[mapJobsID]
																AND	BP.[DependentsID] 	= 	D.[DependentsID]
																AND	BP.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] 	= 	@intJobsID
		AND		EM.[ErrorFlag] IS NOT NULL
	END
	

/************************************************************
		Propagate PEC error to dependent records
************************************************************/
SELECT	@intPEC = COUNT(*)
FROM	BAFFInPendingEmployeeCoverage
WHERE	[mapJobsID] = @intJObsID
AND		[ErrorFlag] IS NOT NULL


IF @intPEC > 0
	BEGIN
		IF @intEncounteredError = 0 SET @intEncounteredError = 1

		UPDATE	EM
		SET		[ErrorFlag]	=	EC.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInPendingEmployeeCoverage AS EC 	ON	EC.[mapJobsID]	=	EM.[mapJobsID]
																AND	EC.[SSN]		=	EM.[SSN]
																AND	EC.[ErrorFlag]	IS 	NOT NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NULL


		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS EC 	ON	EC.[mapJobsID]	=	EM.[mapJobsID]
															AND	EC.[SSN]		=	EM.[SSN]
															AND	EC.[ErrorFlag]	IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS EC 	ON	EC.[mapJobsID]		=	EM.[mapJobsID]
													AND	EC.[EmployeeSSN]	=	EM.[SSN]
													AND	EC.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	DC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS PC		ON 	PC.[mapJobsID] 	= 	EM.[mapJobsID]
															AND	PC.[SSN] 		= 	EM.[SSN]
				INNER JOIN BAFFInDependentCoverage AS DC	ON 	DC.[mapJobsID] 	= 	PC.[mapJobsID]
															AND	DC.[PersonsID] 	= 	PC.[PersonsID]
															AND	DC.[ProductsID] = 	PC.[ProductsID]
															AND	DC.[OptionsID] 	= 	PC.[OptionsID]
															AND	DC.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	BP
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	EM.[mapJobsID]
																AND	D.[EmployeeSSN] 	= 	EM.[SSN]
				INNER JOIN BAFFInBeneficiaryPercentage AS BP	ON 	BP.[mapJobsID] 		= 	D.[mapJobsID]
																AND	BP.[DependentsID] 	= 	D.[DependentsID]
																AND	BP.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] 	= 	@intJobsID
		AND		EM.[ErrorFlag] IS NOT NULL
	END
	

/************************************************************
		Propagate DE error to dependent records
************************************************************/
SELECT	@intDE = COUNT(*)
FROM	BAFFInDependents
WHERE	[mapJobsID] = @intJObsID
AND		[ErrorFlag] IS NOT NULL


IF @intDE > 0
	BEGIN
		IF @intEncounteredError = 0 SET @intEncounteredError = 1

		/*
		UPDATE	EM
		SET		[ErrorFlag]	=	EC.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS EC 	ON	EC.[mapJobsID]		=	EM.[mapJobsID]
													AND	EC.[EmployeeSSN]	=	EM.[SSN]
													AND	EC.[ErrorFlag]		IS 	NOT NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NULL


		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS EC 	ON	EC.[mapJobsID]	=	EM.[mapJobsID]
															AND	EC.[SSN]		=	EM.[SSN]
															AND	EC.[ErrorFlag]	IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInPendingEmployeeCoverage AS EC 	ON	EC.[mapJobsID]	=	EM.[mapJobsID]
																AND	EC.[SSN]		=	EM.[SSN]
																AND	EC.[ErrorFlag]	IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	DC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS PC		ON 	PC.[mapJobsID] 	= 	EM.[mapJobsID]
															AND	PC.[SSN] 		= 	EM.[SSN]
				INNER JOIN BAFFInDependentCoverage AS DC	ON 	DC.[mapJobsID] 	= 	PC.[mapJobsID]
															AND	DC.[PersonsID] 	= 	PC.[PersonsID]
															AND	DC.[ProductsID] = 	PC.[ProductsID]
															AND	DC.[OptionsID] 	= 	PC.[OptionsID]
															AND	DC.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	BP
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	EM.[mapJobsID]
																AND	D.[EmployeeSSN] 	= 	EM.[SSN]
				INNER JOIN BAFFInBeneficiaryPercentage AS BP	ON 	BP.[mapJobsID] 		= 	D.[mapJobsID]
																AND	BP.[DependentsID] 	= 	D.[DependentsID]
																AND	BP.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] 	= 	@intJobsID
		AND		EM.[ErrorFlag] IS NOT NULL
		*/


		UPDATE	BP
		SET		[ErrorFlag]	=	D.[ErrorFlag]
		FROM	BAFFInDependents AS D
				INNER JOIN BAFFInBeneficiaryPercentage AS BP	ON 	BP.[mapJobsID] 		= 	D.[mapJobsID]
																AND	BP.[DependentsID] 	= 	D.[DependentsID]
																AND	BP.[ErrorFlag]		IS 	NULL
		WHERE	D.[mapJobsID] 	= 	@intJobsID
		AND		D.[ErrorFlag] IS NOT NULL
	END
	

/************************************************************
		Propagate DC error to dependent records
************************************************************/
SELECT	@intDC = COUNT(*)
FROM	BAFFInDependentCoverage
WHERE	[mapJobsID] = @intJObsID
AND		[ErrorFlag] IS NOT NULL


IF @intDC > 0
	BEGIN
		IF @intEncounteredError = 0 SET @intEncounteredError = 1

		/*
		UPDATE	EM
		SET		[ErrorFlag]	=	DC.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS PC		ON 	PC.[mapJobsID] 	= 	EM.[mapJobsID]
															AND	PC.[SSN] 		= 	EM.[SSN]
				INNER JOIN BAFFInDependentCoverage AS DC	ON 	DC.[mapJobsID] 	= 	PC.[mapJobsID]
															AND	DC.[PersonsID] 	= 	PC.[PersonsID]
															AND	DC.[ProductsID] = 	PC.[ProductsID]
															AND	DC.[OptionsID] 	= 	PC.[OptionsID]
															AND	DC.[ErrorFlag]		IS 	NOT NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NULL


		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS EC 	ON	EC.[mapJobsID]	=	EM.[mapJobsID]
															AND	EC.[SSN]		=	EM.[SSN]
															AND	EC.[ErrorFlag]	IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInPendingEmployeeCoverage AS EC 	ON	EC.[mapJobsID]	=	EM.[mapJobsID]
																AND	EC.[SSN]		=	EM.[SSN]
																AND	EC.[ErrorFlag]	IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	PC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS PC	ON 	PC.[mapJobsID] 		= 	EM.[mapJobsID]
													AND	PC.[EmployeeSSN] 	= 	EM.[SSN]
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	BP
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	EM.[mapJobsID]
																AND	D.[EmployeeSSN] 	= 	EM.[SSN]
				INNER JOIN BAFFInBeneficiaryPercentage AS BP	ON 	BP.[mapJobsID] 		= 	D.[mapJobsID]
																AND	BP.[DependentsID] 	= 	D.[DependentsID]
																AND	BP.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] 	= 	@intJobsID
		AND		EM.[ErrorFlag] IS NOT NULL
		*/


		UPDATE	BP
		SET		[ErrorFlag]	=	DC.[ErrorFlag]
		FROM	BAFFInDependentCoverage AS DC	
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	DC.[mapJobsID]
																AND	D.[DependentsID] 	= 	DC.[DependentsID]
				INNER JOIN BAFFInBeneficiaryPercentage AS BP	ON 	BP.[mapJobsID] 		= 	D.[mapJobsID]
																AND	BP.[DependentsID] 	= 	D.[DependentsID]
																AND	BP.[ErrorFlag]		IS 	NULL
		WHERE	DC.[mapJobsID] = @intJObsID
		AND		DC.[ErrorFlag] IS NOT NULL
	END
	

/************************************************************
		Propagate BP error to dependent records
************************************************************/
SELECT	@intBP = COUNT(*)
FROM	BAFFInBeneficiaryPercentage
WHERE	[mapJobsID] = @intJObsID
AND		[ErrorFlag] IS NOT NULL


IF @intBP > 0
	BEGIN
		IF @intEncounteredError = 0 SET @intEncounteredError = 1

		UPDATE	EM
		SET		[ErrorFlag]	=	BP.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	EM.[mapJobsID]
																AND	D.[EmployeeSSN] 	= 	EM.[SSN]
				INNER JOIN BAFFInBeneficiaryPercentage AS BP	ON 	BP.[mapJobsID] 		= 	D.[mapJobsID]
																AND	BP.[DependentsID] 	= 	D.[DependentsID]
																AND	BP.[ErrorFlag]		IS 	NOT NULL
		WHERE	EM.[mapJobsID] 	= 	@intJobsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	EM
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS EC 	ON	EC.[mapJobsID]	=	EM.[mapJobsID]
															AND	EC.[SSN]		=	EM.[SSN]
															AND	EC.[ErrorFlag]	IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	EC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInPendingEmployeeCoverage AS EC 	ON	EC.[mapJobsID]	=	EM.[mapJobsID]
																AND	EC.[SSN]		=	EM.[SSN]
																AND	EC.[ErrorFlag]	IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	PC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInDependents AS PC	ON 	PC.[mapJobsID] 		= 	EM.[mapJobsID]
													AND	PC.[EmployeeSSN] 	= 	EM.[SSN]
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL


		UPDATE	DC
		SET		[ErrorFlag]	=	EM.[ErrorFlag]
		FROM	BAFFInEmployees AS EM
				INNER JOIN BAFFInEmployeeCoverage AS PC		ON 	PC.[mapJobsID] 	= 	EM.[mapJobsID]
															AND	PC.[SSN] 		= 	EM.[SSN]
				INNER JOIN BAFFInDependentCoverage AS DC	ON 	DC.[mapJobsID] 	= 	PC.[mapJobsID]
															AND	DC.[PersonsID] 	= 	PC.[PersonsID]
															AND	DC.[ProductsID] = 	PC.[ProductsID]
															AND	DC.[OptionsID] 	= 	PC.[OptionsID]
															AND	DC.[ErrorFlag]		IS 	NULL
		WHERE	EM.[mapJobsID] = @intJObsID
		AND		EM.[ErrorFlag] IS NOT NULL
	END
	

/*
		If the employee does not already exist in Campus, or if the employee is terminated in Campus or in an 
		ineligible class (ClassID 50), then error out the entire set of records e.g. EM, EC, DE and BP.
*/
--	employee does not already exist in Campus
-- =============================================
-- Create temp table
-- =============================================
DECLARE	@iErrorCount	int


CREATE TABLE #tError
	(
		mapJobsID	int			NOT NULL,
		SSN			char(11)	NOT	NULL,
		ProductsID	int			NULL
	)


DELETE
FROM	#tError
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END
	
	
INSERT	INTO #tError
SELECT	DISTINCT
		PM.[mapJobsID],
		PM.[SSN],
		NULL
FROM	BAFFInEmployees AS PM
		LEFT JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]	=	PM.[mapJobsID]
										AND	PC.[SSN]		=	PM.[SSN]
WHERE	PM.[mapJobsID] 	= 	@intJobsID
AND		PC.[SSN] 		IS 	NULL			--	new employee


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END
	
	
SELECT	@iErrorCount = COUNT(*)
FROM	#tError


IF @iErrorCount > 0
	BEGIN
		IF @intEncounteredError = 0 SET @intEncounteredError = 1
		
		
		SELECT  @imapErrorCodesID 		= 	mapErrorCodesID,
				@cErrorTypeDflt 		= 	ErrorTypeDefault,
				@iInternalReviewDflt 	= 	InternalReviewDefault,
				@iExternalReviewDflt 	= 	ExternalReviewDefault
		FROM 	mapErrorCodes
		WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_employee_does_not_exist'

		SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
		SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
		SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 3

				GOTO ERRORHANDLER
			END


		--	stamp "employee does not already exist in Campus" error for records on BAFFInEmployees table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployees AS PC	ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
													AND	PC.[SSN] 		= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 4

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'SSN', 
				'BAFFInEmployees', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInEmployees AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 5

				GOTO ERRORHANDLER
			END


		--	stamp "employee does not already exist in Campus" error for records on BAFFInEmployeeCoverage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployeeCoverage AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
														AND	PC.[SSN] 			= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 6

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInEmployeeCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInEmployeeCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 7

				GOTO ERRORHANDLER
			END


		--	stamp "employee does not already exist in Campus" error for records on BAFFInDependents table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInDependents AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
													AND	PC.[EmployeeSSN] 	= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 8

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'DependentsID', 
				'BAFFInDependents', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInDependents AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9

				GOTO ERRORHANDLER
			END


		--	stamp "employee does not already exist in Campus" error for records on BAFFInDependentCoverage table
		UPDATE	DC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployeeCoverage AS PC		ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
															AND	PC.[SSN] 		= 	PM.[SSN]
				INNER JOIN BAFFInDependentCoverage AS DC	ON 	DC.[mapJobsID] 	= 	PC.[mapJobsID]
															AND	DC.[PersonsID] 	= 	PC.[PersonsID]
															AND	DC.[ProductsID] = 	PC.[ProductsID]
															AND	DC.[OptionsID] 	= 	PC.[OptionsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 43

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInDependentCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInDependentCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 44

				GOTO ERRORHANDLER
			END
			
			
		--	stamp "employee does not already exist in Campus" error for records on BAFFInBeneficiaryPercentage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	PM.[mapJobsID]
																AND	D.[EmployeeSSN] 	= 	PM.[SSN]
				INNER JOIN BAFFInBeneficiaryPercentage AS PC	ON 	PC.[mapJobsID] 		= 	D.[mapJobsID]
																AND	PC.[DependentsID] 	= 	D.[DependentsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'DependentsID', 
				'BAFFInBeneficiaryPercentage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInBeneficiaryPercentage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 11

				GOTO ERRORHANDLER
			END
END
	

DELETE
FROM	#tError
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 13

		GOTO ERRORHANDLER
	END


INSERT	INTO #tError

SELECT	DISTINCT
		PM.[mapJobsID],
		PM.[SSN],
		NULL
FROM	BAFFInEmployees AS PM
		INNER JOIN PersonsCampus AS PC	ON 	PC.[mapJobsID] 			= 	PM.[mapJobsID]
										AND	PC.[SSN] 				= 	PM.[SSN]
										AND	PC.[eePersonStatusID]	=	1
WHERE	PM.[mapJobsID] 	= 	@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 14

		GOTO ERRORHANDLER
	END


SELECT	@iErrorCount = COUNT(*)
FROM	#tError


IF @iErrorCount > 0
	BEGIN
		IF @intEncounteredError = 0 SET @intEncounteredError = 1
		
		
		SELECT  @imapErrorCodesID 		= 	mapErrorCodesID,
				@cErrorTypeDflt 		= 	ErrorTypeDefault,
				@iInternalReviewDflt 	= 	InternalReviewDefault,
				@iExternalReviewDflt 	= 	ExternalReviewDefault
		FROM 	mapErrorCodes
		WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_employee_terminated_in_campus'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 15

				GOTO ERRORHANDLER
			END


		SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
		SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
		SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


		--	stamp "Employee is terminated in Campus" error for records on BAFFInEmployees table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployees AS PC	ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
													AND	PC.[SSN] 		= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 16

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'SSN', 
				'BAFFInEmployees', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInEmployees AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 17

				GOTO ERRORHANDLER
			END


		--	stamp "Employee is terminated in Campus" error for records on BAFFInEmployeeCoverage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployeeCoverage AS PC	ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
														AND	PC.[SSN] 		= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 			= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 18

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInEmployeeCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInEmployeeCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 19

				GOTO ERRORHANDLER
			END


		--	stamp "Employee is terminated in Campus" error for records on BAFFInDependents table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInDependents AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
													AND	PC.[EmployeeSSN] 	= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'DependentsID', 
				'BAFFInDependents', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInDependents AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 21

				GOTO ERRORHANDLER
			END


		--	stamp "Employee is terminated in Campus" error for records on BAFFInDependentCoverage table
		UPDATE	DC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployeeCoverage AS PC		ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
															AND	PC.[SSN] 		= 	PM.[SSN]
				INNER JOIN BAFFInDependentCoverage AS DC	ON 	DC.[mapJobsID] 	= 	PC.[mapJobsID]
															AND	DC.[PersonsID] 	= 	PC.[PersonsID]
															AND	DC.[ProductsID] = 	PC.[ProductsID]
															AND	DC.[OptionsID] 	= 	PC.[OptionsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 43

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInDependentCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInDependentCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 44

				GOTO ERRORHANDLER
			END
			
			
		--	stamp "Employee is terminated in Campus" error for records on BAFFInBeneficiaryPercentage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	PM.[mapJobsID]
																AND	D.[EmployeeSSN] 	= 	PM.[SSN]
				INNER JOIN BAFFInBeneficiaryPercentage AS PC	ON 	PC.[mapJobsID] 		= 	D.[mapJobsID]
																AND	PC.[DependentsID] 	= 	D.[DependentsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 22

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'DependentsID', 
				'BAFFInBeneficiaryPercentage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInBeneficiaryPercentage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 23

				GOTO ERRORHANDLER
			END
	END
	

DELETE
FROM	#tError
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 25

		GOTO ERRORHANDLER
	END


INSERT	INTO #tError
SELECT	DISTINCT
		PM.[mapJobsID],
		PM.[SSN],
		NULL
FROM	BAFFInEmployees AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]		=	PM.[mapJobsID]
										AND	PC.[SSN]			=	PM.[SSN]
		INNER JOIN camClasses AS C		ON	C.[EmployersID]		=	PC.[EmployersID]
										AND	C.[eeClassID]		=	PM.[ClassID]
										AND	C.[EmployerKey]		=	'50'
WHERE	PM.[mapJobsID] 	= 	@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 26

		GOTO ERRORHANDLER
	END


SELECT	@iErrorCount = COUNT(*)
FROM	#tError


IF @iErrorCount > 0
	BEGIN
		IF @intEncounteredError = 0 SET @intEncounteredError = 1
		
		
		SELECT  @imapErrorCodesID 		= 	mapErrorCodesID,
				@cErrorTypeDflt 		= 	ErrorTypeDefault,
				@iInternalReviewDflt 	= 	InternalReviewDefault,
				@iExternalReviewDflt 	= 	ExternalReviewDefault
		FROM 	mapErrorCodes
		WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_employee_in_ineligible_class'

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 27

				GOTO ERRORHANDLER
			END


		SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
		SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
		SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


		--	stamp "Employee is in an ineligible class" error for records on BAFFInEmployees table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployees AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
													AND	PC.[SSN] 			= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 28

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'SSN', 
				'BAFFInEmployees', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInEmployees AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 29

				GOTO ERRORHANDLER
			END


		--	stamp "Employee is in an ineligible class" error for records on BAFFInEmployeeCoverage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployeeCoverage AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
														AND	PC.[SSN] 			= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 30

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInEmployeeCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInEmployeeCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 31

				GOTO ERRORHANDLER
			END


		--	stamp "Employee is in an ineligible class" error for records on BAFFInDependents table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInDependents AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
													AND	PC.[EmployeeSSN] 	= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 32

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'DependentsID', 
				'BAFFInDependents', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInDependents AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 33

				GOTO ERRORHANDLER
			END


		--	stamp "Employee is in an ineligible class" error for records on BAFFInDependentCoverage table
		UPDATE	DC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployeeCoverage AS PC		ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
															AND	PC.[SSN] 		= 	PM.[SSN]
				INNER JOIN BAFFInDependentCoverage AS DC	ON 	DC.[mapJobsID] 	= 	PC.[mapJobsID]
															AND	DC.[PersonsID] 	= 	PC.[PersonsID]
															AND	DC.[ProductsID] = 	PC.[ProductsID]
															AND	DC.[OptionsID] 	= 	PC.[OptionsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 43

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInDependentCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInDependentCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 44

				GOTO ERRORHANDLER
			END
			
			
		--	stamp "Employee is in an ineligible class" error for records on BAFFInBeneficiaryPercentage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	PM.[mapJobsID]
																AND	D.[EmployeeSSN] 	= 	PM.[SSN]
				INNER JOIN BAFFInBeneficiaryPercentage AS PC	ON 	PC.[mapJobsID] 		= 	D.[mapJobsID]
																AND	PC.[DependentsID] 	= 	D.[DependentsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 34

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'DependentsID', 
				'BAFFInBeneficiaryPercentage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInBeneficiaryPercentage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 35

				GOTO ERRORHANDLER
			END
	END
	

/*
		If the assignment date of any EC record is greater on the file than in Campus, then error out the set of EC 
		records.
*/
DELETE
FROM	#tError
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 37

		GOTO ERRORHANDLER
	END


INSERT	INTO #tError
SELECT	DISTINCT
		EC.[mapJobsID],
		EC.[SSN],
		EC.[ProductsID]
FROM	BAFFInEmployeeCoverage AS EC
		INNER JOIN PersonsCampus AS P						ON 	P.[mapJobsID] 		= 	EC.[mapJobsID]
															AND	P.[SSN] 			= 	EC.[SSN]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
															AND	PC.[EmployersID] 	= 	P.[EmployersID]
															AND	PC.[PersonsID] 		= 	P.[PersonsID]
															AND	PC.[ProductsID] 	= 	EC.[ProductsID]
															-- AND	PC.[OptionsID] 		= 	EC.[OptionsID]
															AND	CAST(PC.[AssignmentDate] AS datetime) < CAST(EC.[AssignmentDate] AS datetime)
WHERE	EC.[mapJobsID] 	= 	@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 38

		GOTO ERRORHANDLER
	END


SELECT	@iErrorCount = COUNT(*)
FROM	#tError


IF @iErrorCount > 0
	BEGIN
		IF @intEncounteredError = 0 SET @intEncounteredError = 1
		
		
		SELECT  @imapErrorCodesID 		= 	mapErrorCodesID,
				@cErrorTypeDflt 		= 	ErrorTypeDefault,
				@iInternalReviewDflt 	= 	InternalReviewDefault,
				@iExternalReviewDflt 	= 	ExternalReviewDefault
		FROM 	mapErrorCodes
		WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_employee_coverage_assignment_date'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 39

				GOTO ERRORHANDLER
			END


		SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
		SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
		SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 40

				GOTO ERRORHANDLER
			END


		--	stamp "Employee coverage assignment date" error for records on BAFFInEmployees table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployees AS PC	ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
													AND	PC.[SSN] 		= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 41

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'SSN', 
				'BAFFInEmployees', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInEmployeeCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 42

				GOTO ERRORHANDLER
			END
			
			
		--	stamp "Employee coverage assignment date" error for records on BAFFInEmployeeCoverage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployeeCoverage AS PC	ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
														AND	PC.[SSN] 		= 	PM.[SSN]
														AND	PC.[ProductsID]	=	PM.[ProductsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 41

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInEmployeeCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInEmployeeCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 42

				GOTO ERRORHANDLER
			END
			
			
		--	stamp "Employee coverage assignment date" error for records on BAFFInPendingEmployeeCoverage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInPendingEmployeeCoverage AS PC	ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
																AND	PC.[SSN] 		= 	PM.[SSN]
																AND	PC.[ProductsID]	=	PM.[ProductsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 51

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	DISTINCT
				@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInPendingEmployeeCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInPendingEmployeeCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 52

				GOTO ERRORHANDLER
			END
		
		
		--	stamp "Employee coverage assignment date" error for records on BAFFInDependents table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInDependents AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
													AND	PC.[EmployeeSSN] 	= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 32

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'DependentsID', 
				'BAFFInDependents', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInDependents AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 33

				GOTO ERRORHANDLER
			END


		--	stamp "Employee coverage assignment date" error for records on BAFFInDependentCoverage table
		UPDATE	DC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployeeCoverage AS PC		ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
															AND	PC.[SSN] 		= 	PM.[SSN]
				INNER JOIN BAFFInDependentCoverage AS DC	ON 	DC.[mapJobsID] 	= 	PC.[mapJobsID]
															AND	DC.[PersonsID] 	= 	PC.[PersonsID]
															AND	DC.[ProductsID] = 	PC.[ProductsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 43

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInDependentCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInDependentCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 44

				GOTO ERRORHANDLER
			END
			
			
		--	stamp "Employee coverage assignment date"  error for records on BAFFInBeneficiaryPercentage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	PM.[mapJobsID]
																AND	D.[EmployeeSSN] 	= 	PM.[SSN]
				INNER JOIN BAFFInBeneficiaryPercentage AS PC	ON 	PC.[mapJobsID] 		= 	D.[mapJobsID]
																AND	PC.[DependentsID] 	= 	D.[DependentsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 34

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'DependentsID', 
				'BAFFInBeneficiaryPercentage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInBeneficiaryPercentage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 35

				GOTO ERRORHANDLER
			END
	END
	

/*
		If the assignment date of any CP record is greater on the file than in Campus, then error out the set of CP
		records.
*/
DELETE
FROM	#tError
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 37

		GOTO ERRORHANDLER
	END


INSERT	INTO #tError
SELECT	DISTINCT
		PM.[mapJobsID],
		PM.[SSN],
		PM.[ProductsID]
FROM	BAFFInPendingEmployeeCoverage AS PM
		INNER JOIN PersonsCampus AS P						ON 	P.[mapJobsID] 		= 	PM.[mapJobsID]
															AND	P.[SSN] 			= 	PM.[SSN]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
															AND	PC.[EmployersID] 	= 	P.[EmployersID]
															AND	PC.[PersonsID] 		= 	P.[PersonsID]
															AND	PC.[ProductsID] 	= 	PM.[ProductsID]
															-- AND	PC.[OptionsID] 		= 	PM.[OptionsID]
															AND	CAST(PC.[AssignmentDate] AS datetime) < CAST(PM.[AssignmentDate] AS datetime)
WHERE	PM.[mapJobsID] 			= 	@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 38

		GOTO ERRORHANDLER
	END


SELECT	@iErrorCount = COUNT(*)
FROM	#tError


IF @iErrorCount > 0
	BEGIN
		IF @intEncounteredError = 0 SET @intEncounteredError = 1
		
		
		SELECT  @imapErrorCodesID 		= 	mapErrorCodesID,
				@cErrorTypeDflt 		= 	ErrorTypeDefault,
				@iInternalReviewDflt 	= 	InternalReviewDefault,
				@iExternalReviewDflt 	= 	ExternalReviewDefault
		FROM 	mapErrorCodes
		WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_employee_coverage_assignment_date'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 49

				GOTO ERRORHANDLER
			END


		SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
		SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
		SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 50

				GOTO ERRORHANDLER
			END


		--	stamp "Employee coverage assignment date" error for records on BAFFInEmployees table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployees AS PC	ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
													AND	PC.[SSN] 		= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 41

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'SSN', 
				'BAFFInEmployees', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInEmployeeCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 42

				GOTO ERRORHANDLER
			END
			
			
		--	stamp "Employee coverage assignment date" error for records on BAFFInEmployeeCoverage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployeeCoverage AS PC	ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
														AND	PC.[SSN] 		= 	PM.[SSN]
														AND	PC.[ProductsID]	=	PM.[ProductsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 41

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInEmployeeCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInEmployeeCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 42

				GOTO ERRORHANDLER
			END
			
			
		--	stamp "Employee coverage assignment date" error for records on BAFFInPendingEmployeeCoverage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInPendingEmployeeCoverage AS PC	ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
																AND	PC.[SSN] 		= 	PM.[SSN]
																AND	PC.[ProductsID]	=	PM.[ProductsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 51

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	DISTINCT
				@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInPendingEmployeeCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInPendingEmployeeCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 52

				GOTO ERRORHANDLER
			END
		
		
		--	stamp "Employee coverage assignment date" error for records on BAFFInDependents table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInDependents AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
													AND	PC.[EmployeeSSN] 	= 	PM.[SSN]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 32

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'DependentsID', 
				'BAFFInDependents', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInDependents AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 33

				GOTO ERRORHANDLER
			END


		--	stamp "Employee coverage assignment date" error for records on BAFFInDependentCoverage table
		UPDATE	DC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInEmployeeCoverage AS PC		ON 	PC.[mapJobsID] 	= 	PM.[mapJobsID]
															AND	PC.[SSN] 		= 	PM.[SSN]
				INNER JOIN BAFFInDependentCoverage AS DC	ON 	DC.[mapJobsID] 	= 	PC.[mapJobsID]
															AND	DC.[PersonsID] 	= 	PC.[PersonsID]
															AND	DC.[ProductsID] = 	PC.[ProductsID]
															AND	DC.[OptionsID] 	= 	PC.[OptionsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 43

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'ProductsID', 
				'BAFFInDependentCoverage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInDependentCoverage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 44

				GOTO ERRORHANDLER
			END
			
			
		--	stamp "Employee coverage assignment date"  error for records on BAFFInBeneficiaryPercentage table
		UPDATE	PC
		SET		[ErrorFlag] 	= 	@imapErrorCodesID
		FROM	#tError AS PM
				INNER JOIN BAFFInDependents AS D				ON 	D.[mapJobsID] 		= 	PM.[mapJobsID]
																AND	D.[EmployeeSSN] 	= 	PM.[SSN]
				INNER JOIN BAFFInBeneficiaryPercentage AS PC	ON 	PC.[mapJobsID] 		= 	D.[mapJobsID]
																AND	PC.[DependentsID] 	= 	D.[DependentsID]
		WHERE	PM.[mapJobsID] 	= 	@intJobsID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 34

				GOTO ERRORHANDLER
			END


		INSERT 	INTO mapErrors
		SELECT	@intJobsID,
				@imapErrorCodesID,
				tn.[RecordID], 
				'DependentsID', 
				'BAFFInBeneficiaryPercentage', 
				Null, 
				@varErrorType, 
				@intInternalReview, 
				@intExternalReview
		FROM	BAFFInBeneficiaryPercentage AS tn
		WHERE 	tn.[mapJobsID] = @intJobsID
		AND 	tn.[ErrorFlag] = @imapErrorCodesID


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 35

				GOTO ERRORHANDLER
			END
	END
	

DROP TABLE #tError


IF @intEncounteredError > 0
	BEGIN
		IF	@iErrorReportBAFFJobID > 0
			BEGIN
				/************************************************************
						Clean out old error data stored in the Archive tables
				************************************************************/
				DELETE
				FROM	ArchiveDataOutBAFFEmployees
				WHERE	mapJobsID = @iErrorReportBAFFJobID


				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1

						GOTO ERRORHANDLER
					END


				DELETE
				FROM	ArchiveDataOutBAFFEmployeeCoverage
				WHERE	mapJobsID = @iErrorReportBAFFJobID



				IF @@ERROR != 0 
					BEGIN
						SET @intError = 2

						GOTO ERRORHANDLER
					END


				DELETE
				FROM	ArchiveDataOutBAFFEmployeePendingCoverage
				WHERE	mapJobsID = @iErrorReportBAFFJobID


				IF @@ERROR != 0 
					BEGIN
						SET @intError = 3

						GOTO ERRORHANDLER
					END


				DELETE
				FROM	ArchiveDataOutBAFFDependents
				WHERE	mapJobsID = @iErrorReportBAFFJobID


				IF @@ERROR != 0 
					BEGIN
						SET @intError = 4

						GOTO ERRORHANDLER
					END


				DELETE
				FROM	ArchiveDataOutBAFFDependentCoverage
				WHERE	mapJobsID = @iErrorReportBAFFJobID


				IF @@ERROR != 0 
					BEGIN
						SET @intError = 5

						GOTO ERRORHANDLER
					END


				DELETE
				FROM	ArchiveDataOutBAFFBeneficiaryCoveragePercents
				WHERE	mapJobsID = @iErrorReportBAFFJobID


				IF @@ERROR != 0 
					BEGIN
						SET @intError = 6

						GOTO ERRORHANDLER
					END


				EXEC	sp_br_Archive_Error_Data	@intJobsIDFrom 		= 	@intJobsID,
													@intJobsIDTo		=	@iErrorReportBAFFJobID


				IF @@ERROR != 0 
					BEGIN
						SET @intError = 45

						GOTO ERRORHANDLER
					END


				IF NOT EXISTS
					(
						SELECT	*
						FROM	mapJobs
						WHERE	[mapJobsID] = @iErrorReportBAFFJobID
						AND		[ActiveJob] = 1
					)
					BEGIN
						SET @intError = 46

						GOTO ERRORHANDLER
					END
				ELSE
					BEGIN
						INSERT	INTO mapJobsQueue
								(
									mapEmployersID,
									mapJobsID,
									ScheduledDate,
									ScheduledTime,
									mapJobsFrequencyTypeID,
									Status,
									ReSchedule,
									TablesID
								)
								(
									SELECT	@intEmployersID,
											@iErrorReportBAFFJobID,
											CONVERT(varchar, GETDATE(), 101),
											CONVERT(varchar, GETDATE(), 108),
											10,
											1,
											0,
											0
								)


						IF @@ERROR != 0 
							BEGIN
								SET @intError = 47

								GOTO ERRORHANDLER
							END
					END
			END
		ELSE
			BEGIN
				SET @intError = 48

				GOTO ERRORHANDLER
			END
	END


RETURN


ERRORHANDLER:
	DROP TABLE #tError


	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE 
			WHEN @intError <= 52 THEN 'Error There was a Problem w/ Error code == ' + CAST(@intError AS varchar)
			ELSE 'Encountered an unknown error w/ Error code == ' + CAST(@intError AS varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
