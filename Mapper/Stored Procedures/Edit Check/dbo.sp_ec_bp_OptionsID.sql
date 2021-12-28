SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_IllogicalDateCondition_BegDate_ChangeDate    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_bp_OptionsID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_bp_OptionsID]
GO

CREATE procedure [dbo].[sp_ec_bp_OptionsID]
	@intJobsID 						int,
	@varTableName					varchar(100),
	@varErrorType 					char(1) = Null,
	@intInternalReview 				int = Null,
	@intExternalReview 				int = Null,
	@intPrintSQLOnly 				int = 0
						
/******************************************************************
Purpose :   This will check to see if the OptionsID BAFF Code is invalid 
			
			
		
Inputs  :   JobID
			The Table to be affected
			
		
Returns :   None

Author	:	Richard W Collins	08/24/2007	TD #2473 (BAEDI) AND ITG #62383

History : 	

Notes	:		

Sample	:

DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@varTableName 		varchar(100)
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int

SET @intEmployersID 		= xxx
SET @intJobsID 				= xxx
SET @varTableName 			= 'BAFFInBeneficiaryPercentage'
SET @varErrorType 			= Null
SET @intInternalReview 		= Null
SET @intExternalReview 		= Null

EXEC 	sp_ec_bp_OptionsID  @intJobsID, @vcTableName, @varErrorType, @intInternalReview, @intExternalReview, 1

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

SET @intEmployersID 		= xxx
SET @intJobsID 				= xxx
SET @varTableName 			= 'BAFFInBeneficiaryPercentage'
SET @varErrorType 			= Null
SET @intInternalReview 		= Null
SET @intExternalReview 		= Null
SET @intPrintSQLOnly		= 1
*/

SELECT  @intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_bp_OptionsID'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 
'
UPDATE	BP
SET		[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
FROM	' + @varTableName + ' as BP
		INNER JOIN camEmployers AS ce 
			ON 		ce.[EmployerKey]	=	CAST(BP.[mapEmployersID] as varchar)
		INNER JOIN	camProducts PROD
			ON		PROD.[EmployersID]	=	ce.[EmployersID]
			AND		PROD.[ProductsID]	=	BP.[ProductsID]
		LEFT JOIN	camOptions OPT
			ON		OPT.[EmployersID]	=	ce.[EmployersID]
			AND		OPT.[ProductsID]	=	PROD.[ProductsID]
			AND		OPT.[OptionsID]		=	BP.[OptionsID]
WHERE 	BP.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
AND		OPT.[OptionsID] IS NULL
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
	SELECT 	' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', BP.RecordID, ''OptionsID'', ''' + @varTableName + ''', Null, 
			''' + @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM	' + @varTableName + ' as BP
			INNER JOIN camEmployers AS ce 
				ON 		ce.[EmployerKey]	=	CAST(BP.[mapEmployersID] as varchar)
			INNER JOIN	camProducts PROD
				ON		PROD.[EmployersID]	=	ce.[EmployersID]
				AND		PROD.[ProductsID]	=	BP.[ProductsID]
			LEFT JOIN	camOptions OPT
				ON		OPT.[EmployersID]	=	ce.[EmployersID]
				AND		OPT.[ProductsID]	=	PROD.[ProductsID]
				AND		OPT.[OptionsID]		=	BP.[OptionsID]
	WHERE 	BP.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		OPT.[OptionsID] IS NULL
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
			WHEN 1 THEN 'sp_ec_bp_OptionsID :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_bp_OptionsID :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN










GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

