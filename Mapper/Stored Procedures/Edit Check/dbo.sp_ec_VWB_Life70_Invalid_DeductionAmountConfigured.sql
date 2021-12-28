SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_VWB_Life70_Invalid_DeductionAmountConfigured]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_VWB_Life70_Invalid_DeductionAmountConfigured]
GO

CREATE procedure [dbo].[sp_ec_VWB_Life70_Invalid_DeductionAmountConfigured]
	(	
		@intJobsId 						int,
		@varTableName 					varchar(255),
		@varErrorType 					char(1) = Null,
		@intInternalReview 				int = Null,
		@intExternalReview 				int = Null,
		@intPrintSQLOnly				int = 0
	)
	
/******************************************************************
Purpose :   This will check to see if the DeductionAmount passed in the
			Life70 file is one of the allowable amounts configured in the 
		
Inputs  :   EmployersID
			JobID
			The DataInVWBLife70 Table
		
Returns :   None

Author	:	Richard W Collins	02/20/2007		TD #2165 (BAEDI) and ITG #48162

History	:

Notes	:		

Sample	:

DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@vcTableName 		varchar(100)

SET @intEmployersID 	= xxx
SET @intJobsID 			= xxx
SET @vcTableName 		= 'DataInVWBLife70'


EXEC 	sp_ec_VWB_Life70_Invalid_DeductionAmountConfigured @intEmployersID, @intJobsID, @vcTableName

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
DECLARE @intPrintSQLOnly	as int

SET @intEmployersID 	= xxx
SET @intJobsID 			= xxx
SET @vcTableName 		= 'DataInVWBLife70'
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



--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_VWB_Life70_Invalid_DeductionAmountConfigured'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


SET @varSelect = 	
	'
	UPDATE tn
	SET 	ErrorFlag = ' + Cast(@intmapErrorCodesID as varchar) + '
	FROM 	' + @varTableName + ' AS tn
	INNER JOIN carVWBConfiguredDeductions c
			ON 		c.[mapJobsID] 		= 	tn.[mapJobsID]
			AND		c.[ProductBAFFCode]	=	tn.[ProductBAFFCode]
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND	Cast(tn.[DeductionAmount] as decimal(18,2)) != 0.00
	AND tn.[RecordID] NOT IN
	(
		select RecordID
		from DataInVWBLife70 tn
		INNER JOIN carVWBConfiguredDeductions c
			ON 		c.[mapJobsID] 		= 	tn.[mapJobsID]
			AND		c.[ProductBAFFCode]	=	tn.[ProductBAFFCode]
			AND c.[Deduction] = Cast(Cast(tn.[DeductionAmount] as decimal(18,2)) / 100 as decimal(18,2)) 
	)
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
	SELECT 	Distinct ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''DeductionAmt'', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + ' AS tn
	INNER JOIN carVWBConfiguredDeductions c
			ON 		c.[mapJobsID] 		= 	tn.[mapJobsID]
			AND		c.[ProductBAFFCode]	=	tn.[ProductBAFFCode]
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND	Cast(tn.[DeductionAmount] as decimal(18,2)) != 0.00
	AND tn.[RecordID] NOT IN
	(
		select RecordID
		from DataInVWBLife70 tn
		INNER JOIN carVWBConfiguredDeductions c
			ON 		c.[mapJobsID] 		= 	tn.[mapJobsID]
			AND		c.[ProductBAFFCode]	=	tn.[ProductBAFFCode]
			AND c.[Deduction] = Cast(Cast(tn.[DeductionAmount] as decimal(18,2)) / 100 as decimal(18,2)) 
	)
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
			WHEN 1 THEN 'sp_ec_VWB_Life70_Invalid_DeductionAmountConfigured :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_VWB_Life70_Invalid_DeductionAmountConfigured :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN










GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

