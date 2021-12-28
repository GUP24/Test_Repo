SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_dependentaddress    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_dependentaddress]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_dependentaddress]
GO

CREATE PROCEDURE [dbo].[sp_ec_dependentaddress]
	@intJobsID 		int,
	@varTableName 	varchar(50),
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

DECLARE @varSelect 		varchar(1000)
DECLARE @vcMsg		varchar(1000)

-- Address field is blank
SELECT @varSelect = 	'UPDATE '+ @varTableName + '
 		    	SET ErrorFlag = 1
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND RecordID IN (SELECT RecordID FROM ' + @varTableName + '
		    			WHERE mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
					AND ((Address IS NULL) 
		    			OR (LTRIM(Address) = ''''))
					AND (CONVERT(int, SameAddressAsPerson) = 0))'
-- PRINT (@varSelect)
EXEC(@varSelect)

IF @@ERROR !=0 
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_dependentaddress_1'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = '	INSERT INTO mapErrors
			SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''Address'', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
			FROM ' + @varTableName + '
		    	WHERE mapJobsID = ' + CONVERT(varchar(20), @intJobsID) + '
			AND ((Address IS NULL) 
    			OR (LTRIM(Address) = ''''))
			AND (CONVERT(int, SameAddressAsPerson) = 0)'

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

-- City field is blank
SELECT @varSelect = 	'UPDATE '+ @varTableName + '
 		    	SET ErrorFlag = 1
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND RecordID IN (SELECT RecordID FROM ' + @varTableName + '
		    			WHERE ((City IS NULL) 
		    			OR (LTRIM(City) = ''''))
					AND (CONVERT(int, SameAddressAsPerson) = 0))'
-- PRINT (@varSelect)
EXEC(@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 		mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_dependentaddress_2'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = '	INSERT INTO mapErrors
			SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''City'', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
			FROM ' + @varTableName + '
    			WHERE ((City IS NULL) 
    			OR (LTRIM(City) = ''''))
			AND (CONVERT(int, SameAddressAsPerson) = 0)'

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 4

		GOTO ERRORHANDLER
	END

-- City field is blank
SELECT @varSelect = 	'UPDATE '+ @varTableName + '
 		    	SET ErrorFlag = 1
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND RecordID IN (SELECT RecordID FROM ' + @varTableName + '
		    			WHERE ((State IS NULL) 
		    			OR (LTRIM(State) = ''''))
					AND (CONVERT(int, SameAddressAsPerson) = 0))'
-- PRINT (@varSelect)
EXEC(@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 5

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 		mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_dependentaddress_3'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = '	INSERT INTO mapErrors
			SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''State'', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
			FROM ' + @varTableName + '
    			WHERE ((State IS NULL) 
    			OR (LTRIM(State) = ''''))
			AND (CONVERT(int, SameAddressAsPerson) = 0)'

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 6

		GOTO ERRORHANDLER
	END

-- Zip field is blank
SELECT @varSelect = 	'UPDATE '+ @varTableName + '
 		    	SET ErrorFlag = 1
 		    	WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
 		    	AND RecordID IN (SELECT RecordID FROM ' + @varTableName + '
		    			WHERE ((Zip IS NULL) 
		    			OR (LTRIM(Zip) = ''''))
					AND (CONVERT(int, SameAddressAsPerson) = 0))'
-- PRINT(@varSelect)
EXEC(@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 7

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 		mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_dependentaddress_4'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT @varSelect = '	INSERT INTO mapErrors
			SELECT ' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''Zip'', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
			FROM ' + @varTableName + '
    			WHERE ((Zip IS NULL) 
    			OR (LTRIM(Zip) = ''''))
			AND (CONVERT(int, SameAddressAsPerson) = 0)'

-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR !=0 
	BEGIN
		SET @iErrNo = 8

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_dependentaddress :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_dependentaddress :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect

			WHEN 3 THEN 'sp_ec_dependentaddress :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 4 THEN 'sp_ec_dependentaddress :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect

			WHEN 5 THEN 'sp_ec_dependentaddress :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 6 THEN 'sp_ec_dependentaddress :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect

			WHEN 7 THEN 'sp_ec_dependentaddress :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 8 THEN 'sp_ec_dependentaddress :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

