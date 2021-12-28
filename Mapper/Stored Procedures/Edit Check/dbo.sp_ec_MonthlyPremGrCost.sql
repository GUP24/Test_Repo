CREATE PROCEDURE stage.sp_ec_MonthlyPremGrCost
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@varErrorType 		as char(1) = Null,
								@intInternalReview 	as int = Null,
								@intExternalReview 	as int = Null
								)

AS


/******************************************************************
Purpose :	This Proc will check to see if the monthly Primium is correct

Inputs  :   intEmployersID	- employer id
			intJobsID		- job id
		
Returns :   None

Authors	:	Christopher Richards	8/4/2003	Created

History:	Christopher Richards	8/4/2003	Created

Notes:		

Sample:

DECLARE	@intEmployersID int
DECLARE	@intJobsID 		int
DECLARE	@vcTableName 	varchar(100)

SET @intEmployersID = 49
SET @intJobsID 		= 12
SET @vcTableName 	= 'BAFFInEmployeeCoverage'

exec 	sp_ec_MonthlyPremGrCost @intEmployersID, @intJobsID, @vcTableName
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_MonthlyPremGrCost'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


/*
	Get the Record ID's that match the criteria
*/
SELECT	RecordID
INTO	#tmpEC
FROM	BAFFInEmployeeCoverage
WHERE	mapJobsID = @intJobsID
AND		CAST(ISNULL(MonthlyPremium,0) as float) <
			(
				CAST(ISNULL(MonthlyCost,0) as float) +
				CAST(ISNULL(MonthlyCostPosttax,0) as float)
			)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/*
	Update the Error Flags
*/

UPDATE	EC
SET		ErrorFlag = 1
FROM	BAFFInEmployeeCoverage EC
		INNER JOIN #tmpEC T
			ON EC.RecordID = T.RecordID
WHERE	EC.mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END

/*
	Insert the Error's into the Error Table
*/
INSERT INTO mapErrors
SELECT	@intJobsID,
		@imapErrorCodesID,
		T.RecordID,
		'MonthlyPremium',
		'BAFFInEmployeeCoverage',
		NULL,
		@varErrorType,
		@intInternalReview,
		@intExternalReview
FROM	#tmpEC T

DROP TABLE #tmpEC

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem Querying the data'
			WHEN 2 THEN 'Error! There was a problem Updating the Errors'
			WHEN 3 THEN 'Error! There was a problem Inserting the Errors into mapErrors'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
