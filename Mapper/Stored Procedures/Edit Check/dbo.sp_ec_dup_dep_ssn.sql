SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_dup_dep_ssn    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_dup_dep_ssn]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_dup_dep_ssn]
GO

CREATE PROCEDURE [dbo].[sp_ec_dup_dep_ssn]
	@iJobID 		int,
	@vcTableName 	varchar(30),
	@vcEmpSSN		varchar(11),
	@vcSSN		varchar(11),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID	int
DECLARE @iErrNo		 int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt	char(1)

DECLARE @vcSelect 		varchar(1000)
DECLARE @vcMsg		varchar(1000)

SELECT @vcSelect = 	'UPDATE '+ @vcTableName + '
			SET ErrorFlag = 1
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND RecordID IN (SELECT RecordID 
					FROM ' + @vcTableName + '
 		    			WHERE ' + @vcEmpSSN + ' IN (SELECT DISTINCT(' + @vcEmpSSN + ')	
									FROM ' + @vcTableName + '
 		    							WHERE ' + @vcSSN + ' IS NOT NULL
									AND mapJobsID = ' + CONVERT(varchar(10), @iJobID) + '
 		    							GROUP BY ' + @vcEmpSSN + ', ' + @vcSSN + '
 		    							HAVING COUNT(' + @vcSSN + ') > 1)
					AND ' + @vcSSN + ' IN (SELECT DISTINCT(' + @vcSSN + ')	
									FROM ' + @vcTableName + '
 		    							WHERE ' + @vcSSN + ' IS NOT NULL
									AND mapJobsID = ' + CONVERT(varchar(10), @iJobID) + '
 		    							GROUP BY ' + @vcEmpSSN + ', ' + @vcSSN + '
 		    							HAVING COUNT(' + @vcSSN + ') > 1))'
 		    		
-- PRINT (@vcSelect)
EXEC (@vcSelect)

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

FROM 		mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_dup_dep_ssn'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @vcSelect = 'INSERT INTO mapErrors
			SELECT ' +  CONVERT(varchar(20),@iJobID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', RecordID, ''' + @vcSSN + ''', ''' + @vcTableName + ''', Null, ''' + 
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
			FROM ' + @vcTableName + '
    			WHERE ' + @vcEmpSSN + ' IN (SELECT DISTINCT(' + @vcEmpSSN + ')	
							FROM ' + @vcTableName + '
    							WHERE ' + @vcSSN + ' IS NOT NULL
							AND mapJobsID = ' + CONVERT(varchar(10), @iJobID) + '
    							GROUP BY ' + @vcEmpSSN + ', ' + @vcSSN + '
    							HAVING COUNT(' + @vcSSN + ') > 1)
			AND ' + @vcSSN + ' IN (SELECT DISTINCT(' + @vcSSN + ')	
						FROM ' + @vcTableName + '
						WHERE ' + @vcSSN + ' IS NOT NULL
						AND mapJobsID = ' + CONVERT(varchar(10), @iJobID) + '
 		    				GROUP BY ' + @vcEmpSSN + ', ' + @vcSSN + '
 		    				HAVING COUNT(' + @vcSSN + ') > 1)'

-- PRINT (@vcSelect)
EXEC (@vcSelect)

IF @@ERROR != 0 
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_dup_dep_ssn :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSelect

			WHEN 2 THEN 'sp_ec_dup_dep_ssn :: Cannot insert into mapErrors using SQL statement ' + char(13) + @vcSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN












GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

