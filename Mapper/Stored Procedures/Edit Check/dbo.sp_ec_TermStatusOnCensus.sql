create procedure stage.sp_ec_TermStatusOnCensus
								(
								@intEmployersID 	as  int, 
								@intJobsID 			as int,
								@varErrorType 		as char(1) = Null,
								@intInternalReview 	as int = Null,
								@intExternalReview 	as int = Null
								)



AS


/******************************************************************
Purpose :	This Proc will check to see if the monthly cost is correct

Inputs  :   intEmployersID	- employer id
			intJobsID		- job id
			
Returns :   None

Authors	:	Chris Richards	2/25/2003		Created

History:	Chris Richards	2/25/2003		Created

Notes:		

Sample:

DECLARE	@intEmployersID int
DECLARE	@intJobsID 		int
DECLARE	@vcTableName 	varchar(100)

SET @intEmployersID = 49
SET @intJobsID 		= 12
SET @vcTableName 	= 'BAFFInEmployeeCoverage'

EXEC 	sp_ec_FSA_GoalAmount @intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@vcSQL			varchar(8000)

DECLARE @imapErrorCodesID 		int
DECLARE @iInternalReviewDflt	 int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

SELECT  @imapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_TermStatusOnCensus'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

/******************************************************
--Create a Temp Table to hold the RecordID's
******************************************************/
CREATE TABLE #tmp
	(RecordID int)
	

/******************************************************
--Fill the Table that meet the Criteria
******************************************************/
INSERT INTO #tmp
SELECT	RecordID
FROM	BAFFInEmployees
WHERE	mapJobsID = @intJobsID
AND		(
			(PersonStatusID = '1') 
		OR 	(PersonStatusID = 'T')
		)

/********************************************
--Error Out the Records the met the Criteria
********************************************/
UPDATE	E
SET		ErrorFlag = 1
FROM	BAFFInEmployees AS E
		INNER JOIN #tmp T  ON E.RecordID = T.RecordID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END



/********************************************
--Insert the Errored Out the Records into the Error Table
********************************************/
INSERT INTO mapErrors
SELECT	@intJobsID,
		@imapErrorCodesID, 
		T.RecordID, 
		'PersonStatusID',
		'BAFFInEmployees', 
		Null, 
		@varErrorType,
		@intInternalReview,
		@intExternalReview
FROM	#tmp T


/********************************************
--Drop the Temp Table
********************************************/
DROP TABLE #tmp


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem executing update statement.' + char(10) + @vcSQL
			WHEN 1 THEN 'Error! There was a problem executing insert statement.' + char(10) + @vcSQL
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN



go
dba.stagetodbo
go
