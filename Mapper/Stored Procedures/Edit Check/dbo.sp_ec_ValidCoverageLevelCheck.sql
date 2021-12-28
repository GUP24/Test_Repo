CREATE PROCEDURE stage.sp_ec_ValidCoverageLevelCheck
	@intEmployersID 				int,
	@intJobsID 						int,
	@chrErrorType 					char(1) = Null,
	@intInternalReview 				int = Null,
	@intExternalReview 				int = Null

/******************************************************************
Purpose :   This Proc will Error out Coverage Level Mismatches

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		10/11/2002

			Thuy Bui					11/30/2004	Per conversation with Yogesh, products of type 2 & 4
													should not have any coverage levels value.
															
Notes:		
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @cErrorTypeDflt					char(1)
DECLARE @varSelect 						varchar(8000)
DECLARE @vcMsg 							varchar(1000)

DECLARE @intmapErrorCodesID 			int
DECLARE @iErrNo 						int
DECLARE @iInternalReviewDflt			int
DECLARE @iExternalReviewDflt			int

/*
	DECLARE @intEmployersID		int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 51
	SET 	@intJobsID 			= 14
*/


/*****************************************************
****	Set the Const for the Proc *******************
*****************************************************/
CREATE TABLE #tmp
	(
		RecordID	int
	)
	

INSERT INTO #tmp
SELECT	DISTINCT EC.RecordID
FROM	BAFFInEmployeeCoverage EC
		INNER JOIN camOptions OPT 					ON 	EC.OptionsID 		= OPT.OptionsID
		INNER JOIN camOptionsCoverageLevels OCL_OPT ON 	EC.OptionsID 		= OCL_OPT.OptionsID
		LEFT JOIN camOptionsCoverageLevels OCL 		ON 	OPT.OptionsID 		= OCL.OptionsID
													AND	EC.CoverageLevelsID = OCL.eeCoverageLevelsID
WHERE	EC.mapJobsID = @intJobsID
AND		OPT.OptOutFlag = 0
AND		OCL.eeCoverageLevelsID IS NULL


INSERT INTO #tmp
SELECT	DISTINCT EC.[RecordID]
FROM	BAFFInEmployeeCoverage EC
		INNER JOIN camProducts PROD ON 	PROD.[ProductsID] 		= 	EC.[ProductsID]
									AND PROD.[eeProductTypeID] 	NOT IN (2, 4)
WHERE	EC.[mapJobsID] = @intJobsID
AND		ISNULL(EC.[CoverageLevelsID], 0) > 0
AND		EC.[RecordID] NOT IN
(
	SELECT	[RecordID]
	FROM	#tmp
)


/****************************************************8
Insert the Errors into the Error Table
******************************************************/
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_ValidCoverageLevelCheck'
	
SET @chrErrorType = ISNULL(@chrErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))
	

INSERT INTO mapErrors
SELECT DISTINCT
		@intJobsID,
		@intmapErrorCodesID,
		T.RecordID,
		'ProductsID',
		'BAFFInEmployeeCoverage',
		NULL,
		@chrErrorType,
		@intInternalReview,
		@intExternalReview
FROM	#tmp T


IF @@ERROR != 0
	BEGIN
		SET 	@iErrNo = 2
		GOTO 	ERRORHANDLER
	END
	

/****************************************************8
Update the Errors in the EC Table
******************************************************/
UPDATE	EC
SET		ErrorFlag = @intmapErrorCodesID
FROM	BAFFInEmployeeCoverage EC
		INNER JOIN #tmp T ON EC.RecordID = T.RecordID
WHERE	ErrorFlag IS NULL


IF @@ERROR != 0
	BEGIN
		SET 	@iErrNo = 1
		GOTO 	ERRORHANDLER
	END
	

DROP TABLE #tmp
		

RETURN

	
ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_ValidCoverageLevelCheck :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_ValidCoverageLevelCheck :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN




go
dba.stagetodbo
go
