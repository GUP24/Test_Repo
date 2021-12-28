CREATE procedure stage.sp_ec_IllogicalDateCondition_CovCostDate_ChangeDate
	@intJobsId 						int,
	@varTableName 					varchar(255),
	@varBeginOrChangeDateFieldName 	varchar(255),
	@varEndDateFieldName 			varchar(255),
	@varErrorType 					char(1) = Null,
	@intInternalReview 				int = Null,
	@intExternalReview 				int = Null
						
/******************************************************************
Purpose :   This will check to see if the Begin / Change Date is 
			Later then the End Date.
		
Inputs  :   EmployersID
			JobID
			The Table to be affected
			The Begin / Change Date in the Record
			The End Date in the Record
		
Returns :   None

Author	:	Hung Bui	06/24/2002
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
	UPDATE tn
	SET 	ErrorFlag = 1
	FROM 	' + @varTableName + ' AS tn
	WHERE 	[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		(([ERRORFLAG] = 0) OR ([ERRORFLAG] IS NULL))
	AND		[' + @varEndDateFieldName + '] IS NOT NULL
	AND		[' + @varBeginOrChangeDateFieldName + '] IS NOT NULL
	AND		(	
				ISDATE([' + @varEndDateFieldName + ']) = 1
				AND ISDATE([' + @varBeginOrChangeDateFieldName + ']) = 1
				AND CAST(ISNULL([' + @varEndDateFieldName + '], '''') as datetime) < CAST(ISNULL([' + @varBeginOrChangeDateFieldName + '], '''') as datetime)
			)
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_IllogicalDateCondition_CovCostDate_ChangeDate'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 	
	'
	INSERT INTO mapErrors
	SELECT 	' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''' + @varEndDateFieldName + ''', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + ' AS tn
	WHERE 	[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		[' + @varEndDateFieldName + '] IS NOT NULL
	AND		[' + @varBeginOrChangeDateFieldName + '] IS NOT NULL
	AND		(	
				ISDATE([' + @varEndDateFieldName + ']) = 1
				AND ISDATE([' + @varBeginOrChangeDateFieldName + ']) = 1
				AND CAST(ISNULL([' + @varEndDateFieldName + '], '''') as datetime) < CAST(ISNULL([' + @varBeginOrChangeDateFieldName + '], '''') as datetime)
			)
	'
		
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
			WHEN 1 THEN 'sp_ec_IllogicalDateCondition_CovCostDate_ChangeDate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_IllogicalDateCondition_CovCostDate_ChangeDate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN











go
dba.stagetodbo
go
