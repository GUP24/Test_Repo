SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_dep_product    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_dep_product]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_dep_product]
GO

CREATE PROCEDURE [dbo].[sp_ec_dep_product]
	@intEmpID 			int,
	@intJobsID 			int,
	@varTableName 		VARCHAR(50),
	@varColName 		VARCHAR(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

/******************************************************************
Purpose :	This Proc will perform edit checks on products for 
			dependent coverage

Authors	:	

History:	Gopala				09/21/2007		Modified TD #2521
								Modified logic to use JOINS instead of
								nested SQL statements for improved performance

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Orion_M01 95, 938
*******************************************************************/


SET NOCOUNT ON

DECLARE @intmapErrorCodesID int
DECLARE @iErrNo		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @iRecordID		int
DECLARE @iDependentsID	int
DECLARE @iProductsID		int

DECLARE @cErrorTypeDflt	char(1)

DECLARE @varSelect 		Varchar(1000)
DECLARE @vcMsg 		Varchar(1000)
DECLARE @intLogLoadID as int 

/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT


--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_dep_product'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

-- Get all dependent coverage information
/*
SET @varSelect = '
DECLARE Dependent_Cursor CURSOR FOR
SELECT 	abdc.RecordID, abdc.DependentsID, abdc.ProductsID 
FROM 	' + @varTableName + ' AS abdc
WHERE 	abdc.mapJobsID = ' + CONVERT(varchar(10), @intJobsID) + '
AND		abdc.ErrorFlag IS NULL
AND		abdc.RecordID NOT IN
(
SELECT 	dc.RecordID
FROM	BAFFInEmployeeCoverage AS ec 
		-- HTB 07/19/2002 CODECHANGE
		-- Added this join to eliminate the Orphan records
		INNER JOIN BAFFInEmployees AS e
			ON e.SSN = ec.SSN	
		INNER JOIN BAFFInDependents AS d 
			ON ec.SSN = d.EmployeeSSN
		INNER JOIN ' + @varTableName + ' AS dc 
			ON d.DependentsID = dc.DependentsID
			AND ec.ProductsID = dc.ProductsID
			AND ec.OptionsID = dc.OptionsID

WHERE 	ec.mapJobsID = ' + CONVERT(varchar(10), @intJobsID) + '

UNION

SELECT 	e.RecordID
FROM	maperrors as e
WHERE	e.mapJobsID = ' + CONVERT(varchar(10), @intJobsID) + '
AND		e.mapErrorCodesID = 1032
)
'
	
-- PRINT (@varSelect)
EXEC(@varSelect)
*/
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

SET @varStoredProc = 'sp_ec_dep_product'
SET @varLogMsg = 'Starting Cursor'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  
  		
DECLARE Dependent_Cursor CURSOR FAST_FORWARD 
FOR
SELECT 	abdc.RecordID, abdc.DependentsID, abdc.ProductsID 
FROM 	BAFFInDependentCoverage AS abdc 
	LEFT JOIN 
		(BAFFInEmployeeCoverage AS ec 
		INNER JOIN BAFFInEmployees AS e
			ON e.SSN = ec.SSN	
		INNER JOIN BAFFInDependents AS d 
			ON ec.SSN = d.EmployeeSSN
		)	ON d.DependentsID = abdc.DependentsID
			AND ec.ProductsID = abdc.ProductsID
			AND ec.OptionsID = abdc.OptionsID
WHERE 	abdc.mapJobsID = @intJobsID
AND		abdc.ErrorFlag IS NULL
AND	EC.RecordID IS NULL


OPEN Dependent_Cursor

FETCH NEXT FROM Dependent_Cursor INTO @iRecordID, @iDependentsID, @iProductsID

WHILE @@FETCH_STATUS = 0

BEGIN

	
	SET @varLogMsg = 'Cursor Table = ' + @varTableName + ', DependentsID = ' + Cast(@iDependentsID as varchar)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  

/* TD #2521
	SET @varSelect = '
		UPDATE 	' + @varTableName + '
		SET 	ErrorFlag = 1
		WHERE 	(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
		AND 	RecordID = ' + CONVERT(varchar(10), @iRecordID) + '
		AND 	ProductsID NOT IN
				(
				SELECT 	DISTINCT(ec.ProductsID)
				FROM	BAFFInEmployeeCoverage AS ec
						INNER JOIN BAFFInDependents AS d 
							ON ec.SSN = d.EmployeeSSN
						INNER JOIN BAFFInDependentCoverage AS dc 
							ON d.DependentsID = dc.DependentsID
							AND ec.ProductsID = dc.ProductsID
							AND ec.OptionsID = dc.OptionsID
				WHERE 	ec.mapJobsID = ' + CONVERT(varchar(10), @intJobsID) + '
				AND		d.DependentsID = ' + CONVERT(varchar(10), @iDependentsID) + '
				)'

	-- PRINT (@varSelect)
	-- SELECT 'RecordID'  = CONVERT(varchar(10), @iRecordID)
	EXEC(@varSelect)
*/

	UPDATE 	dc
			SET 	ErrorFlag = 1
	FROM BAFFInDependentCoverage dc
			INNER JOIN BAFFInDependents AS d 
				ON dc.DependentsID = d.DependentsID
				AND	d.DependentsID = @iDependentsID
			LEFT JOIN BAFFInEmployeeCoverage AS ec 
				ON 	ec.SSN 	= d.EmployeeSSN
				AND ec.ProductsID = dc.ProductsID
				AND ec.OptionsID = dc.OptionsID
			WHERE 	dc.RecordID = @iRecordID
			AND 	ec.ProductsID is null


	SET @varLogMsg = 'Completed Update for DependentsID = ' + Cast(@iDependentsID as varchar)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  

	IF @@ERROR != 0
		BEGIN
			SET @iErrNo = 1

			GOTO ERRORHANDLER
		END

/* TD #2521
	SELECT @varSelect = '
		INSERT 	INTO mapErrors
		SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(10), @intmapErrorCodesID) + ', ' + CONVERT(varchar(10), @iRecordID) + ', ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview)
		FROM 	' + @varTableName + '
		WHERE 	RecordID = ' + CONVERT(varchar(10), @iRecordID) + '
		AND 	ProductsID NOT IN
				(
				SELECT 	DISTINCT(ec.ProductsID)
				FROM	BAFFInEmployeeCoverage AS ec
						INNER JOIN BAFFInDependents AS d ON ec.SSN = d.EmployeeSSN
						INNER JOIN BAFFInDependentCoverage AS dc on d.DependentsID = dc.DependentsID
							AND ec.ProductsID = dc.ProductsID
							AND ec.OptionsID = dc.OptionsID
				WHERE 	ec.mapJobsID = ' + CONVERT(varchar(10), @intJobsID) + '
				AND		d.DependentsID = ' + CONVERT(varchar(10), @iDependentsID) + '
				)'
	
	-- PRINT (@varSelect)
	EXEC(@varSelect)
*/	

	INSERT 	INTO mapErrors
	SELECT 	CONVERT(VARCHAR(20),@intJobsID) , CONVERT(VARCHAR(10), @intmapErrorCodesID) , CONVERT(varchar(10), @iRecordID)  ,@varColName , @varTableName , Null,
				@varErrorType , CONVERT(varchar(10), @intInternalReview) , CONVERT(varchar(10), @intExternalReview)
   	FROM BAFFInDependentCoverage dc
			INNER JOIN BAFFInDependents AS d 
				ON dc.DependentsID = d.DependentsID
				AND	d.DependentsID = @iDependentsID
			LEFT JOIN BAFFInEmployeeCoverage AS ec 
				ON 	ec.SSN 	= d.EmployeeSSN
				AND ec.ProductsID = dc.ProductsID
				AND ec.OptionsID = dc.OptionsID
			WHERE 	dc.RecordID = @iRecordID
			AND 	ec.ProductsID is null

	SET @varLogMsg = 'Completed Insert into mapErrors for DependentsID = ' + Cast(@iDependentsID as varchar)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

	IF @@ERROR != 0
		BEGIN
			SET @iErrNo = 2

			GOTO ERRORHANDLER
		END


	FETCH NEXT FROM Dependent_Cursor INTO @iRecordID, @iDependentsID, @iProductsID
END

CLOSE Dependent_Cursor
DEALLOCATE Dependent_Cursor

RETURN

ERRORHANDLER:
	CLOSE Dependent_Cursor
	DEALLOCATE Dependent_Cursor

	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_dep_product :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_dep_product :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

