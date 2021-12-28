SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_IllogicalDateCondition_BegDate_ChangeDate    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_IllogicalDateCondition_CoverageChangeDate_CoverageCostChangeDate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_IllogicalDateCondition_CoverageChangeDate_CoverageCostChangeDate]
GO

CREATE procedure [dbo].[sp_ec_IllogicalDateCondition_CoverageChangeDate_CoverageCostChangeDate]
	@intJobsId 						int,
	@varTableName 					varchar(255),
	@varErrorType 					char(1) = Null,
	@intInternalReview 				int = Null,
	@intExternalReview 				int = Null,
	@intPrintSQLOnly 				int = 0
						
/******************************************************************
Purpose :   This will check to see if the CoverageChangeDate is <= CoverageCostChangeDate
			
		
Inputs  :   EmployersID
			JobID
			The Table to be affected
			
		
Returns :   None

Author	:	Richard W Collins	07/26/2005

History : 	Richard W Collins	08/29/2005	
			Fixed bug with Update BAFF Table where update was restricted by Error Flag	

Notes	:		

Sample	:

DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@vcTableName 		varchar(100)
DECLARE	@vcTableName		as varchar(100)
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int

SET @intEmployersID 	= xxx
SET @intJobsID 			= xxx
SET @vcTableName 		= 'BAFFInEmployeeCoverage'
SET @varErrorType 		= Null
SET @intInternalReview 	= Null
SET @intExternalReview 	= Null

EXEC 	sp_ec_IllogicalDateCondition_CoverageChangeDate_CoverageCostChangeDate @intEmployersID, @intJobsID, @vcTableName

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

/*
DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@vcTableName 		varchar(100)
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int

SET @intEmployersID 	= xxx
SET @intJobsID 			= xxx
SET @vcTableName 		= 'BAFFInEmployeeCoverage'
SET @varErrorType 		= Null
SET @intInternalReview 	= Null
SET @intExternalReview 	= Null
*/

SELECT  @intmapErrorCodesID 		= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_IllogicalDateCondition_CoverageChangeDate_CoverageCostChangeDate'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


SET @varSelect = 	
	'
	UPDATE  tn
	SET 	tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM 	' + @varTableName + ' AS tn
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		Cast(ISNULL(tn.[CoverageChangeDate], '''') as datetime)  > Cast(ISNULL(tn.[CoverageCostChangeDate], '''') as datetime)
	'
	
IF(@intPrintSQLOnly = 1)
	PRINT @varSelect
ELSE
	EXEC(@varSelect)

	
IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1
		GOTO ERRORHANDLER
	END


SET @varSelect = 	
	'
	INSERT INTO mapErrors
	SELECT 	' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''CoverageChangeDate'', ''' + @varTableName + ''', Null, 
			''' + @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + ' AS tn
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		tn.[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	AND		Cast(ISNULL(tn.[CoverageChangeDate], '''') as datetime)  > Cast(ISNULL(tn.[CoverageCostChangeDate], '''') as datetime)
	'
		
IF(@intPrintSQLOnly = 1)
	PRINT @varSelect
ELSE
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
			WHEN 1 THEN 'sp_ec_IllogicalDateCondition_CoverageChangeDate_CoverageCostChangeDate :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_IllogicalDateCondition_CoverageChangeDate_CoverageCostChangeDate :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN










GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

