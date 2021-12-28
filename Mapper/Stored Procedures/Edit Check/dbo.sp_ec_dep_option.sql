CREATE PROCEDURE  stage.sp_ec_dep_option
	@intEmpID 		int,
	@intJobsID 		int,
	@varTableName 	VARCHAR(50),
	@varColName 		VARCHAR(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID int
DECLARE @iErrNo		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt	char(1)

DECLARE @varSelect 		Varchar(1000)
DECLARE @vcMsg 		Varchar(1000)


SELECT @varSelect = 	'UPDATE '+ @varTableName + '
 		    	SET ErrorFlag = 1
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND RecordID IN (SELECT 	dc.RecordID 
					FROM		BAFFInEmployeeCoverage AS pc 
								INNER JOIN BAFFInEmployees AS p ON p.SSN = pc.SSN
								INNER JOIN BAFFInDependents AS d ON pc.SSN = d.EmployeeSSN
								INNER JOIN ' + @varTableName + ' AS dc ON d.DependentsID = dc.DependentsID
									AND pc.ProductsID = dc.ProductsID
		    			WHERE pc.mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
					AND pc.' + @varColName + ' != dc.' + @varColName + ')'

-- PRINT (@varSelect)
EXEC (@varSelect)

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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_dep_option'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = '	INSERT INTO mapErrors
			SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', dc.RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
					FROM		BAFFInEmployeeCoverage AS pc 
								INNER JOIN BAFFInEmployees AS p ON p.SSN = pc.SSN
								INNER JOIN BAFFInDependents AS d ON pc.SSN = d.EmployeeSSN
								INNER JOIN ' + @varTableName + ' AS dc ON d.DependentsID = dc.DependentsID
									AND pc.ProductsID = dc.ProductsID
		    			WHERE pc.mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
					AND pc.' + @varColName + ' != dc.' + @varColName

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_dep_option :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_dep_option :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN












go
dba.stagetodbo
go
