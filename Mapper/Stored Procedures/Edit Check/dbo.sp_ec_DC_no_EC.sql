SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_DC_no_EC    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_DC_no_EC]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_DC_no_EC]
GO




CREATE PROCEDURE [dbo].[sp_ec_DC_no_EC]
	@intEmployersID 			int,
	@intJobsID 					int,
	@varEmpCovgTableName 		varchar(50),
	@varEmpCovgProdIDColName 	varchar(50),
	@varEmpCovgOptIDColName 	varchar(50),
	@varSSNColName				varchar(50),
	@varDependentsTableName		varchar(50),
	@varDepCovgTableName		varchar(50),
	@varDepIDColName 			varchar(50),
	@varDepCovgProdIDColName 	varchar(50),
	@varDepCovgOptIDColName 	varchar(50),
	@varEmpSSNColName			varchar(50),
	@varErrorType 				char(1) = Null,
	@intInternalReview 			int = Null,
	@intExternalReview 			int = Null

AS

/******************************************************************
Purpose :   This stored procedure will check for orphan dependent coverage records -- that is records
			that are without corresponding employee coverage records.

Inputs  :   EmployersID
			JobID
			BAFFInEmployeeCoverage
			ProductsID
			OptionsID
			SSN
			BAFFInDependents
			BAFFInDependentCoverage
			DependentsID
			ProductsID
			OptionsID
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
DECLARE @cSep 					char(1)

SET @cSep = '|'

SET @varSelect = 
	'
	UPDATE 	DC
	SET 	ErrorFlag = 1 
	FROM	' + @varDepCovgTableName + ' AS DC
			INNER JOIN ' + @varDependentsTableName + ' AS D
				ON D.' + @varDepIDColName + ' = DC.' + @varDepIDColName + '
			LEFT JOIN ' + @varEmpCovgTableName + ' AS EC
				ON EC.' + @varSSNColName + ' = D.' + @varEmpSSNColName + '
				AND EC.' + @varEmpCovgProdIDColName + ' = DC.' + @varDepCovgProdIDColName + '
				AND EC.' + @varEmpCovgOptIDColName + ' = DC.' + @varDepCovgOptIDColName + '
	WHERE 	DC.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
	AND  	DC.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
	AND		(DC.ERRORFLAG = 0 OR DC.ERRORFLAG IS NULL)
	AND		(
			EC.' + @varEmpCovgProdIDColName + ' IS NULL OR
			EC.' + @varDepCovgOptIDColName + ' IS NULL
			)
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_DC_no_EC'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 
	'
	INSERT 	INTO DataOrphanRecord 
	SELECT 	mapJobsID = ' +  CAST(@intJobsID AS varchar) + ', 
			TableRecordID = DC.RecordID, 
			RecordType = ''DC'', 
			SSN = Null, 
			DependentsID = DC.DependentsID
	FROM	' + @varDepCovgTableName + ' AS DC
			INNER JOIN ' + @varDependentsTableName + ' AS D
				ON D.' + @varDepIDColName + ' = DC.' + @varDepIDColName + '
			LEFT JOIN ' + @varEmpCovgTableName + ' AS EC
				ON EC.' + @varSSNColName + ' = D.' + @varEmpSSNColName + '
				AND EC.' + @varEmpCovgProdIDColName + ' = DC.' + @varDepCovgProdIDColName + '
				AND EC.' + @varEmpCovgOptIDColName + ' = DC.' + @varDepCovgOptIDColName + '
	WHERE 	DC.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
	AND  	DC.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
	AND		(
			EC.' + @varEmpCovgProdIDColName + ' IS NULL OR
			EC.' + @varDepCovgOptIDColName + ' IS NULL
			)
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
			Null, ''' +
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	' + @varDepCovgTableName + ' AS DC
			INNER JOIN DataOrphanRecord DOR
				ON DOR.TableRecordID = DC.RecordID
				AND DOR.mapJobsID = DC.mapJobsID
				AND DOR.RecordType = DC.RecordType
	WHERE 	DC.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
	AND  	DC.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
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
			WHEN 1 THEN 'sp_ec_DC_no_EC :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_DC_no_EC :: Cannot insert into DataOrphanRecord using SQL statement ' + char(13) + @varSelect

			WHEN 3 THEN 'sp_ec_DC_no_EC :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN















GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

