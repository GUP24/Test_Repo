SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_codecheck_dependentrelationid_precept    Script Date: 4/5/2002 10:25:38 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_codecheck_dependentrelationid_precept]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_codecheck_dependentrelationid_precept]
GO




CREATE PROCEDURE [dbo].[sp_ec_codecheck_dependentrelationid_precept]
	@intEmployersID 	int,
	@intJobsID 			int,
	@varTableName 		varchar(50),
	@varColName 		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)

SET @varSelect = 'UPDATE ' + @varTableName + '
				SET errorflag =
					case 
						when IsBeneficiary = ''1'' then		-- Beneficiary
							case 
								when ' + @varColName + ' in (''1'', ''2'', ''3'', ''4'', ''22'', ''23'', ''24'', ''25'') then null
								else ''1''
							end
						when IsBeneficiary in (''2'', ''3'') then	-- Dependent or Both
							case 
								when ' + @varColName + ' in (''1'', ''2'', ''8'', ''24'', ''25'', ''27'', ''39'', ''40'', ''41'', ''42'') then null
								else ''1''
							end
						else ''1''					-- Invalid code
					end
 		    	WHERE 	mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
				AND  	mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
 		    	AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)'

-- PRINT (@varSelect)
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_codecheck_dependentrelationid_precept'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 'INSERT INTO 	mapErrors 
			SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
					@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
			FROM 	' + @varTableName + '
			WHERE  	' + @varColName + ' IS NOT NULL
			AND 	mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
			AND  	mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
			AND 	(case 
						when IsBeneficiary = ''1'' then		-- Beneficiary
							case 
								when DependentRelationID in (''1'', ''2'', ''3'', ''4'', ''22'', ''23'', ''24'', ''25'') then null
								else ''1''
							end
						when IsBeneficiary in (''2'', ''3'') then	-- Dependent or Both
							case 
								when DependentRelationID in (''1'', ''2'', ''8'', ''24'', ''25'', ''27'', ''39'', ''40'', ''41'', ''42'') then null
								else ''1''
							end
						else ''1''					-- Invalid code
					end) = ''1'''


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
			WHEN 1 THEN 'sp_ec_codecheck_dependentrelationid_precept :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_codecheck_dependentrelationid_precept :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN















GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

