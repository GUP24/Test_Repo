

CREATE procedure [dbo].[sp_ec_DC_WO_EC]
	@intJobsId 			int,
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null,
	@intPrintSQLOnly 	int = 0
						
/******************************************************************
Purpose :   This edit check will verify 
			
		
Inputs  :   EmployersID
			JobID
			The Table to be affected
			
		
Returns :   None

Author	:	Thuy Bui		04/17/2006	Created

History : 	

Notes	:	

Sample	:

DECLARE	@intJobsID 			int
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int

SET @intJobsID 			= xxx
SET @varErrorType 		= Null
SET @intInternalReview 	= Null
SET @intExternalReview 	= Null

EXEC 	sp_ec_DC_WO_EC @intEmployersID, @intJobsID, @vcTableName
*******************************************************************/

AS

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)

SET NOCOUNT ON

/*
DECLARE	@intJobsID 			int
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int
DECLARE	@intPrintSQLOnly	as int

SET 	@intJobsID 			= 838
SET 	@varErrorType 		= Null
SET 	@intInternalReview 	= Null
SET 	@intExternalReview 	= Null
SET 	@intPrintSQLOnly 	= 1
*/


/*************************************************************************
		Warning Error #91. 
		Cannot select a dependent coverage w/o selecting an employee coverage first
*************************************************************************/
SELECT  @intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_DC_WO_EC'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


/*************************************************************************
		Employee that opted out of Employee coverage in Campus
*************************************************************************/
create table #tBadID
	(
		SSN	char(11)
	)
	

INSERT	INTO #tBadID

SELECT	P.[SSN]
FROM	PersonsCampus AS P
		INNER JOIN PersonCoverageCampus AS PC	ON	PC.[mapJobsID]		=	P.[mapJobsID]
											AND	PC.[EmployersID]	=	P.[EmployersID]
											AND	PC.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	1
WHERE	P.[mapJobsID] = @intJobsID


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END
	

INSERT	INTO #tBadID

SELECT	tn.[SSN]
FROM	BAFFInEmployeeCoverage AS tn	
		INNER JOIN camEmployers AS E	ON	E.[EmployerKey]		=	CAST(tn.[mapEmployersID] AS varchar)
		INNER JOIN camProducts AS PROD	ON	PROD.[EmployersID]	=	E.[EmployersID]
										AND	PROD.[ProductsID]	=	tn.[ProductsID]
										AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions AS OPT	ON	OPT.[EmployersID]	=	E.[EmployersID]
										AND	OPT.[ProductsID]	=	tn.[ProductsID]
										AND	OPT.[OptionsID]		=	tn.[OptionsID]
										AND	OPT.[OptOutFlag]	=	1
		LEFT JOIN #tBadID AS t			ON	t.[SSN]				=	tn.[SSN]
WHERE	tn.[mapJobsID] = @intJobsID
AND		tn.[SSN] IS NULL


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END
	

INSERT 	INTO mapErrors

SELECT	@intJobsID,
		@intmapErrorCodesID,
		tn.[RecordID], 
		'ProductsID', 
		'BAFFInEmployeeCoverage', 
		Null, 
		@varErrorType, 
		@intInternalReview, 
		@intExternalReview
FROM	BAFFInEmployeeCoverage AS tn
		INNER JOIN camEmployers AS E		ON	E.[EmployerKey]		=	CAST(tn.[mapEmployersID] AS varchar)
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	E.[EmployersID]
											AND	PROD.[ProductsID]	=	tn.[ProductsID]
											AND	PROD.[EmployerKey]	IN	('16', '18')
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	E.[EmployersID]
											AND	OPT.[ProductsID]	=	tn.[ProductsID]
											AND	OPT.[OptionsID]		=	tn.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
		INNER JOIN #tBadID AS t				ON	t.[SSN]				= 	tn.[SSN]
WHERE 	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END
	

DROP TABLE #tBadID


RETURN


ERRORHANDLER:
	DROP TABLE #tBadID
	
	
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_DC_WO_EC :: Error inserting data into  #tBadID.'

			WHEN 2 THEN 'sp_ec_DC_WO_EC :: Error inserting data into mapErrors.'
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN
	
	


go
dba.stagetodbo
go
