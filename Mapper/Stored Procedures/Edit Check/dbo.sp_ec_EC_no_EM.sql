SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_EC_no_EM    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_EC_no_EM]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_EC_no_EM]
GO



CREATE PROCEDURE [dbo].[sp_ec_EC_no_EM]
	@intEmployersID 	int,
	@intJobsID 			int,
	@varEmployeesTableName 	varchar(50),
	@varEmpCovgTableName	varchar(50),
	@varColName 		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

/******************************************************************
Purpose :   This stored procedure will check for orphan employee coverage records -- that is records
			that are without corresponding employee records.

Inputs  :   EmployersID
			JobID
			BAFFInEmployees
			BAFFInEmployeeCoverage
			PersonsID
		
Returns :   None

Authors	:	Hung Bui		01/07/2002

History:	Hung Bui		01/07/2002		Created	
			Hung Bui		10/10/2002		Modified
											Changed code to use LEFT JOIN
*******************************************************************/

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)

SET @varSelect = 
	'
	UPDATE 	EC
	SET 	ErrorFlag = 1 
	FROM	' + @varEmpCovgTableName + ' AS EC
			LEFT JOIN ' + @varEmployeesTableName + ' AS E
				ON E.' + @varColName + ' = EC.' + @varColName + '
	WHERE 	EC.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
	AND  	EC.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
	AND		(EC.ERRORFLAG = 0 OR EC.ERRORFLAG IS NULL)
	AND		E.' + @varColName + ' IS NULL
	'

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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_EC_no_EM'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 
	'
	INSERT 	INTO DataOrphanRecord
	SELECT 	mapJobsID = ' +  CAST(@intJobsID AS varchar) + ', 
			TableRecordID = EC.RecordID, 
			RecordType = ''EC'', 
			SSN = EC.SSN, 
			DependentsID = Null
	FROM	' + @varEmpCovgTableName + ' AS EC
			LEFT JOIN ' + @varEmployeesTableName + ' AS E
				ON E.' + @varColName + ' = EC.' + @varColName + '
	WHERE 	EC.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
	AND  	EC.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
	AND		E.' + @varColName + ' IS NULL
	'
	
-- PRINT @varSelect
EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END


SET @varSelect = 
	'
	INSERT 	INTO mapErrors 
	SELECT 	' +  CAST(@intJobsID AS varchar) + ', ' + 
			CAST(@intmapErrorCodesID AS varchar) + ', 
			DOR.RecordID, 
			''SSN'', 
			''DataOrphanRecord'', 
			Null, ''' +
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar(10)) + ', ' + 
			CAST(@intExternalReview AS varchar(10)) + '
	FROM	' + @varEmpCovgTableName + ' AS EC
			INNER JOIN DataOrphanRecord DOR
				ON DOR.TableRecordID = EC.RecordID
				AND DOR.mapJobsID = EC.mapJobsID
				AND DOR.RecordType = EC.RecordType
	WHERE 	EC.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
	AND  	EC.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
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
			WHEN 1 THEN 'sp_ec_EC_no_EM :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_EC_no_EM :: Cannot insert into DataOrphanRecord using SQL statement ' + char(13) + @varSelect

			WHEN 3 THEN 'sp_ec_EC_no_EM :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN












GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

