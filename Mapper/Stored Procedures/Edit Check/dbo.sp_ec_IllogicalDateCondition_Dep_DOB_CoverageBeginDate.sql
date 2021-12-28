SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_IllogicalDateCondition_Dep_DOB_CoverageBeginDate    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_IllogicalDateCondition_Dep_DOB_CoverageBeginDate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_IllogicalDateCondition_Dep_DOB_CoverageBeginDate]
GO

CREATE procedure [dbo].[sp_ec_IllogicalDateCondition_Dep_DOB_CoverageBeginDate]
	@intJobsId 						int,
	@varTableNameDep 				varchar(255),
	@varTableNameDepCov 			varchar(255),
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

Author	:	Hung Bui	09/03/2003		Created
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
	SET 	[ErrorFlag] = 1
	FROM 	' + @varTableNameDep + ' AS DE
			INNER JOIN ' + @varTableNameDepCov + ' AS DC
				ON DC.[DependentsID] = DE.[DependentsID]
	WHERE 	DC.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		((DC.[ERRORFLAG] = 0) OR (DC.[ERRORFLAG] IS NULL))
	AND		DC.[' + @varEndDateFieldName + '] IS NOT NULL
	AND		DE.[' + @varBeginOrChangeDateFieldName + '] IS NOT NULL
	AND		(	
				ISDATE(DC.[' + @varEndDateFieldName + ']) = 1
				AND ISDATE(DE.[' + @varBeginOrChangeDateFieldName + ']) = 1
				AND CAST(ISNULL(DC.[' + @varEndDateFieldName + '], '''') as datetime) < CAST(ISNULL(DE.[' + @varBeginOrChangeDateFieldName + '], '''') as datetime)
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_IllogicalDateCondition_Dep_DOB_CoverageBeginDate'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 	
	'
	INSERT INTO mapErrors
	SELECT 	' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', DC.[RecordID], ''' + @varEndDateFieldName + ''', ''' + @varTableNameDepCov + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableNameDep + ' AS DE
			INNER JOIN ' + @varTableNameDepCov + ' AS DC
				ON DC.[DependentsID] = DE.[DependentsID]
	WHERE 	DC.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		DC.[' + @varEndDateFieldName + '] IS NOT NULL
	AND		DE.[' + @varBeginOrChangeDateFieldName + '] IS NOT NULL
	AND		(	
				ISDATE(DC.[' + @varEndDateFieldName + ']) = 1
				AND ISDATE(DE.[' + @varBeginOrChangeDateFieldName + ']) = 1
				AND CAST(ISNULL(DC.[' + @varEndDateFieldName + '], '''') as datetime) < CAST(ISNULL(DE.[' + @varBeginOrChangeDateFieldName + '], '''') as datetime)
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
			WHEN 1 THEN 'sp_ec_IllogicalDateCondition_Dep_DOB_CoverageBeginDate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_IllogicalDateCondition_Dep_DOB_CoverageBeginDate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN










GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

