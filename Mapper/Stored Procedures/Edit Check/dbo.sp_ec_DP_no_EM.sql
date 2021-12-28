SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_DP_no_EM    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_DP_no_EM]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_DP_no_EM]
GO



CREATE PROCEDURE [dbo].[sp_ec_DP_no_EM]
	@intEmployersID 		int,
	@intJobsID 				int,
	@varEmployeesTableName 	varchar(50),
	@varDependentsTableName	varchar(50),
	@varEmpSSNColName 		varchar(50),
	@varDepEmpSSNColName 	varchar(50),
	@varErrorType 			char(1) = Null,
	@intInternalReview 		int = Null,
	@intExternalReview 		int = Null

AS

/******************************************************************
Purpose :   This stored procedure will check for orphan dependent records -- that is records
			that are without corresponding employee records.

Inputs  :   EmployersID
			JobID
			BAFFInEmployees
			BAFFInDependents
			SSN
			EmployeeSSN
		
Returns :   None

Authors	:	Hung Bui		01/07/2002

History:	Hung Bui		01/07/2002		Created	
			Hung Bui		07/19/2002		Modified
											Added code to show orphan records on the report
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
	UPDATE 	D
	SET 	ErrorFlag = 1 
	FROM 	' + @varDependentsTableName + ' AS D
			LEFT JOIN ' + @varEmployeesTableName + ' AS E
				ON E.' + @varEmpSSNColName + ' = D.' + @varDepEmpSSNColName + '
	WHERE 	D.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
	AND  	D.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
	AND		(D.ERRORFLAG = 0 OR D.ERRORFLAG IS NULL)
	AND		E.' + @varEmpSSNColName + ' IS NULL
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_DP_no_EM'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 
	'
	INSERT 	INTO DataOrphanRecord 
	SELECT 	mapJobsID = ' +  CAST(@intJobsID AS varchar) + ', 
			TableRecordID = D.RecordID, 
			RecordType = ''DE'', 
			SSN = Null, 
			DependentsID = D.DependentsID
	FROM 	' + @varDependentsTableName + ' AS D
			LEFT JOIN ' + @varEmployeesTableName + ' AS E
				ON E.' + @varEmpSSNColName + ' = D.' + @varDepEmpSSNColName + '
	WHERE 	D.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
	AND  	D.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
	AND		E.' + @varEmpSSNColName + ' IS NULL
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
			''DependentsID'', 
			''DataOrphanRecord'', 
			Null, 
			''' + @varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM 	' + @varDependentsTableName + ' AS D
			INNER JOIN DataOrphanRecord DOR
				ON DOR.TableRecordID = D.RecordID
				AND DOR.mapJobsID = D.mapJobsID
				AND DOR.RecordType = D.RecordType
	WHERE 	D.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
	AND  	D.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
	'

-- PRINT @varSelect
EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END


RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_DP_no_EM :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_DP_no_EM :: Cannot insert into DataOrphanRecord using SQL statement ' + char(13) + @varSelect

			WHEN 3 THEN 'sp_ec_DP_no_EM :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN















GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

