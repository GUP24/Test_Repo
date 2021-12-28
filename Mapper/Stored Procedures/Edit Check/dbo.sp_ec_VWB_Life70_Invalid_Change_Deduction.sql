SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_VWB_Life70_Invalid_Change_Deduction]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_VWB_Life70_Invalid_Change_Deduction]
GO

CREATE procedure [dbo].[sp_ec_VWB_Life70_Invalid_Change_Deduction]
	(	
		@intJobsId 						int,
		@varTableName 					varchar(255),
		@varErrorType 					char(1) = Null,
		@intInternalReview 				int = Null,
		@intExternalReview 				int = Null,
		@intPrintSQLOnly				int = 0
	)
	
/******************************************************************
Purpose :   This will check to see if a Change deduction is not already in 
			Campus or is present but Opted Out
		
Inputs  :   EmployersID
			JobID
			The DataInVWBLife70 Table
		
Returns :   None

Author	:	Richard W Collins	06/13/2006		TD #1365 (BAEDI) and ITG #38250

History	:

Notes	:		

Sample	:

DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@vcTableName 		varchar(100)

SET @intEmployersID 	= xxx
SET @intJobsID 			= xxx
SET @vcTableName 		= 'DataInVWBLife70'


EXEC 	sp_ec_VWB_Life70_Invalid_Change_Deduction @intEmployersID, @intJobsID, @vcTableName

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


-- Determine NY mode
SELECT 	@intNextYearMode = NextYearMode
FROM	mapJobsPrefs
WHERE	[mapJobsID] = @intJobsId


--Set Coverage Table based on NY Flag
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_VWB_Life70_Invalid_Change_Deduction'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

/**********************************************************
	 Error Out if Coverage Does not exist or is Opted Out
***********************************************************/

SET @varSelect = 	
	'
	UPDATE tn
	SET 	ErrorFlag = ' + Cast(@intmapErrorCodesID as varchar) + '
	FROM 	' + @varTableName + ' AS tn
			LEFT JOIN BAFFInEmployeeCoverage EC 
				ON	EC.[mapJobsID] 	= tn.[mapJobsID]
				AND EC.[SSN] 		= tn.[SocialSecurityNumber]
				AND EC.[ProductsID]	= tn.[ProductTypePlanCode]
			LEFT JOIN PersonsCampus PC
				ON	PC.[mapJobsID] = tn.[mapJobsID]
				AND	PC.[SSN] = EC.[SSN]
			LEFT JOIN ' + @varCoverageTableName + ' PCC
				ON	PCC.[mapJobsID] = PC.[mapJobsID]
				AND	PCC.[PersonsID] = PC.[PersonsID]
				AND PCC.[ProductsID] = EC.[ProductsID]
			LEFT JOIN	camProducts PROD
				ON	PROD.[EmployersID] = PCC.[EmployersID]
				AND	PROD.[ProductsID] = PCC.[ProductsID]
			LEFT JOIN	camOptions OPT
				ON	OPT.[EmployersID] = PROD.[EmployersID]
				AND OPT.[ProductsID] = PROD.[ProductsID]
				AND	OPT.[OptionsID] = PCC.[OptionsID]
				
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		tn.[TransactionType] = ''C''
	AND		(PCC.[PersonsCoverageID] IS NULL OR OPT.OptOutFlag = 1)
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
	SELECT 	' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', tn.RecordID, ''ProductTypePlanCode'', ''' + @varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @varTableName + ' AS tn
			LEFT JOIN BAFFInEmployeeCoverage EC 
				ON	EC.[mapJobsID] 	= tn.[mapJobsID]
				AND EC.[SSN] 		= tn.[SocialSecurityNumber]
				AND EC.[ProductsID]	= tn.[ProductTypePlanCode]
			LEFT JOIN PersonsCampus PC
				ON	PC.[mapJobsID] = tn.[mapJobsID]
				AND	PC.[SSN] = EC.[SSN]
			LEFT JOIN ' + @varCoverageTableName + ' PCC
				ON	PCC.[mapJobsID] = PC.[mapJobsID]
				AND	PCC.[PersonsID] = PC.[PersonsID]
				AND PCC.[ProductsID] = EC.[ProductsID]
			LEFT JOIN	camProducts PROD
				ON	PROD.[EmployersID] = PCC.[EmployersID]
				AND	PROD.[ProductsID] = PCC.[ProductsID]
			LEFT JOIN	camOptions OPT
				ON	OPT.[EmployersID] = PROD.[EmployersID]
				AND OPT.[ProductsID] = PROD.[ProductsID]
				AND	OPT.[OptionsID] = PCC.[OptionsID]
				
	WHERE 	tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '
	AND		tn.[TransactionType] = ''C''
	AND		(PCC.[PersonsCoverageID] IS NULL OR OPT.OptOutFlag = 1)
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
			WHEN 1 THEN 'sp_ec_VWB_Life70_Invalid_Change_Deduction :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_VWB_Life70_Invalid_Change_Deduction :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN










GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


