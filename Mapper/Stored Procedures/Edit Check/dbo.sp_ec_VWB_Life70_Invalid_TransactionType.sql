SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_VWB_Life70_Invalid_TransactionType]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_VWB_Life70_Invalid_TransactionType]
GO

CREATE procedure [dbo].[sp_ec_VWB_Life70_Invalid_TransactionType]
	(	
		@intJobsId 						int,
		@varTableName 					varchar(255),
		@varErrorType 					char(1) = Null,
		@intInternalReview 				int = Null,
		@intExternalReview 				int = Null,
		@intPrintSQLOnly				int = 0
	)
	
/******************************************************************
Purpose :   This will check to see if the TransactionType passed in the
			Life70 file is valid (must be A, C or D)
		
Inputs  :   EmployersID
			JobID
			The DataInVWBLife70 Table
		
Returns :   None

Author	:	Richard W Collins	10/18/2006		TD #1365 (BAEDI) and ITG #43410

History	:	Richard W Collins	11/07/2006		TD #1365 (BAEDI) and ITG #44941
			Allow L as a Transaction Type

Notes	:		

Sample	:

DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@vcTableName 		varchar(100)

SET @intEmployersID 	= xxx
SET @intJobsID 			= xxx
SET @vcTableName 		= 'DataInVWBLife70'


EXEC 	sp_ec_VWB_Life70_Invalid_TransactionType @intEmployersID, @intJobsID, @vcTableName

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
DECLARE	@varTableName 		varchar(100)
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int
DECLARE @intPrintSQLOnly	as int

SET @intEmployersID 	= xxx
SET @intJobsID 			= xxx
SET @varTableName 		= 'DataInVWBLife70'
SET @varErrorType 		= Null
SET @intInternalReview 	= Null
SET @intExternalReview 	= Null
SET @intPrintSQLOnly	= 1
*/

DECLARE @intNextYearMode 		int
DECLARE @varCoverageTableName	varchar(50)

SELECT 	@intNextYearMode = NextYearMode
FROM	mapJobsPrefs
WHERE	[mapJobsID] = @intJobsId

IF(@intNextYearMode = 1)
	SET @varCoverageTableName = 'NextYearPersonCoverageCampus'
ELSE
	SET @varCoverageTableName = 'PersonCoverageCampus'

--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_VWB_Life70_Invalid_TransactionType'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


SET @varSelect = 	
	'
	UPDATE tn
	SET 	ErrorFlag = ' + Cast(@intmapErrorCodesID as varchar) + '
	FROM 	' + @varTableName + ' AS tn
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		(ISNULL(tn.[TransactionType],'''') NOT IN (''C'',''A'',''D'', ''L''))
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
	SELECT 	' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''TransactionType'', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + ' AS tn
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		(ISNULL(tn.[TransactionType],'''') NOT IN (''C'',''A'',''D'', ''L''))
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
			WHEN 1 THEN 'sp_ec_VWB_Life70_Invalid_TransactionType :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_VWB_Life70_Invalid_TransactionType :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN










GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

