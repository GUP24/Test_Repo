CREATE procedure stage.sp_ec_IllogicalDateCondition_EC_DC_CoverageChangeDate
	@intJobsId 			int,
	@varTableName 		varchar(255),
	@varDateFieldName 	varchar(255),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null
						
/******************************************************************
Purpose :   This will check to see if the DC CoverageBeginDate is >= EC CoverageBeginDate.
		
Inputs  :   EmployersID
			JobID
			The Table to be affected
			The Begin / Change Date in the Record
			The End Date in the Record
		
Returns :   None

Author	:	Thuy Bui	04/28/2004
*******************************************************************/

AS

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)

SET NOCOUNT ON

SET @varSelect = 	
	'
	UPDATE 	DC
	SET 	ErrorFlag = 1
	FROM	BAFFInEmployeeCoverage AS EC
			INNER JOIN BAFFInDependents AS DE
				ON 	DE.[mapJobsID] 		= 	EC.[mapJobsID]
				AND	DE.[EmployeeSSN]	=	EC.[SSN]
			INNER JOIN ' + @varTableName + ' AS DC
				ON 	DC.[mapJobsID] 		= 	DE.[mapJobsID]
				AND	DC.[DependentsID]	=	DE.[DependentsID]
				AND	DC.[ProductsID]		=	EC.[ProductsID]
				AND	DC.[OptionsID]		=	EC.[OptionsID]
				AND	(
						CAST(DC.[' + @varDateFieldName + '] AS datetime)	<	CAST(EC.[' + @varDateFieldName + '] AS datetime)
					)
	WHERE 	EC.[mapJobsID] = ' + CAST(@intJobsId AS varchar) + '
	AND		((DC.[ERRORFLAG] = 0) OR (DC.[ERRORFLAG] IS NULL))
	'
		
-- PRINT @varSelect
EXEC(@varSelect)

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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_IllogicalDateCondition_EC_DC_CoverageChangeDate'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 	
	'
	INSERT 	INTO mapErrors
	SELECT 	' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', DC.[RecordID], ''' + @varDateFieldName + ''', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM	BAFFInEmployeeCoverage AS EC
			INNER JOIN BAFFInDependents AS DE
				ON 	DE.[mapJobsID] 		= 	EC.[mapJobsID]
				AND	DE.[EmployeeSSN]	=	EC.[SSN]
			INNER JOIN BAFFInDependentCoverage AS DC
				ON 	DC.[mapJobsID] 		= 	DE.[mapJobsID]
				AND	DC.[DependentsID]	=	DE.[DependentsID]
				AND	DC.[ProductsID]		=	EC.[ProductsID]
				AND	DC.[OptionsID]		=	EC.[OptionsID]
				AND	(
						CAST(DC.[CoverageBeginDate] AS datetime)	<	CAST(EC.[CoverageBeginDate] AS datetime)
					)
	WHERE 	EC.[mapJobsID] = ' + CAST(@intJobsId AS varchar)
	
-- PRINT @varSelect
EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_IllogicalDateCondition_EC_DC_CoverageChangeDate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_IllogicalDateCondition_EC_DC_CoverageChangeDate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN











go
dba.stagetodbo
go
