SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_dup_dep    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_dup_dep]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_dup_dep]
GO


CREATE PROCEDURE [dbo].[sp_ec_dup_dep]
	@iJobID 			int,
	@vcTableName 		varchar(30),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID		int
DECLARE @iErrNo		 			int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt	char(1)

DECLARE @vcSelect 		varchar(1000)
DECLARE @vcMsg		varchar(1000)


SELECT @vcSelect = 	
			'UPDATE 	' + @vcTableName + '
			SET 		ErrorFlag = 1
 		    WHERE 		mapJobsID = ' + CAST(@iJobID AS VARCHAR) + '
 		    AND			(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    AND 		EmployeeSSN IN 
 		    	(SELECT EmployeeSSN
				FROM 	' + @vcTableName + '
 		    	WHERE 	mapJobsID = ' + CAST(@iJobID AS VARCHAR) + '
 		    	GROUP BY
 		    			EmployeeSSN, FirstName, LastName, DateOfBirth
 		    	HAVING	COUNT(*) > 1)'
 		    	
 		    		
PRINT (@vcSelect)
-- EXEC (@vcSelect)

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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_dup_dep'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @vcSelect = 
			'INSERT 	INTO mapErrors
			SELECT 		' +  CAST(@iJobID AS VARCHAR) + ', ' + CAST(@intmapErrorCodesID AS VARCHAR) + 
						', RecordID, EmployeeSSN, ''' + @vcTableName + ''', Null, ''' + 
						@varErrorType + ''', ' + CAST(@intInternalReview AS VARCHAR) + ', ' + 
						CAST(@intExternalReview AS VARCHAR) + '
			FROM 		' + @vcTableName + '
 		    WHERE 		mapJobsID = ' + CAST(@iJobID AS VARCHAR) + '
 		    AND			(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    AND 		EmployeeSSN IN 
 		    	(SELECT EmployeeSSN
				FROM 	' + @vcTableName + '
 		    	WHERE 	mapJobsID = ' + CAST(@iJobID AS VARCHAR) + '
 		    	GROUP BY
 		    			EmployeeSSN, FirstName, LastName, DateOfBirth
 		    	HAVING	COUNT(*) > 1)'

PRINT (@vcSelect)
-- EXEC (@vcSelect)

IF @@ERROR != 0 
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_dup_dep :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSelect

			WHEN 2 THEN 'sp_ec_dup_dep :: Cannot insert into mapErrors using SQL statement ' + char(13) + @vcSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN













GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

