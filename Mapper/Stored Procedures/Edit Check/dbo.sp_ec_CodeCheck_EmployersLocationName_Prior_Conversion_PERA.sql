
CREATE PROCEDURE [stage].[sp_ec_CodeCheck_EmployersLocationName_Prior_Conversion_PERA]
	@intmapEmployersID 	int,
	@intmapJobsID 		int,
	@varTableName 		varchar(50),
	@varColName 		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

/******************************************************************
Purpose :   This store procedure is use to load a standard BAFF Demograpic changes inbound data

Inputs  :   EmployersID
			JobID
			Table Name
			Column Name
		
Returns :   None

Authors	:	Bobby Viall		2012-11-09

History	:	
			
Notes	:
*******************************************************************/

SET NOCOUNT ON


DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)


--	Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_codecheck'


SET @varErrorType 		= ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


SET @varSelect = 	
	'
	UPDATE 	tn
	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM	(' + @varTableName + ' AS tn
			INNER JOIN camEmployers AS ce 			
				ON 	ce.[EmployerKey] 	= 	''' + CAST(@intmapEmployersID AS varchar) + ''')
			LEFT JOIN camEmployersLocation AS el 	
				ON 	el.[EmployersID] 	= 	ce.[EmployersID]
				AND	CAST(el.[EmployerKey] AS varchar) 	= 	tn.[' + @varColName + ']
	WHERE 	tn.[mapJobsID] = ' + CAST(@intmapJobsID AS varchar) + '
	AND		(
				(tn.ERRORFLAG = 0) OR 
				(tn.ERRORFLAG IS NULL)
			)
	AND		(el.[EmployerKey] IS NULL)
	'

-- PRINT (@varSelect)
EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END

SET @varSelect = 
	'
	INSERT 	INTO mapErrors 
	SELECT 	' + CAST(@intmapJobsID AS varchar) + ', ' + 
			CAST(@intmapErrorCodesID AS varchar) + 
			', RecordID, ''' + 
			@varColName + ''', ''' + 
			@varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	(' + @varTableName + ' AS tn
			INNER JOIN camEmployers AS ce 			
				ON 	ce.[EmployerKey] 	= 	''' + CAST(@intmapEmployersID AS varchar) + ''')
			LEFT JOIN camEmployersLocation AS el 	
				ON 	el.[EmployersID] 	= 	ce.[EmployersID]
				AND CAST(el.[EmployerKey] AS varchar)  =  tn.[' + @varColName + '] 
	WHERE 	tn.[mapJobsID] = ' + CAST(@intmapJobsID AS varchar) + '
	AND		(el.[EmployerKey] IS NULL)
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
			WHEN 1 THEN 'sp_ec_codecheck :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect
			WHEN 2 THEN 'sp_ec_codecheck :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO


EXEC	dba.StageToDbo

GO

