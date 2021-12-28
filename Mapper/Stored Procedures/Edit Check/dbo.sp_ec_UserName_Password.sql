CREATE PROCEDURE stage.sp_ec_UserName_Password
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int,
		@vcTableName		as varchar(100),
		@varErrorType 		as char(1) = Null,
		@intInternalReview 	as int = Null,
		@intExternalReview 	as int = Null
	)

AS


/******************************************************************
Purpose :	This Proc will check to see if an employer send UserName and Password

Inputs  :   intEmployersID	- employer id
			intJobsID		- job id
			vcTableName		- table name
		
Returns :   None

Authors	:	Hung Bui		09/12/2002

History:	Hung Bui		09/12/2002		Created

Notes:		Thuy Bui		01/28/2005		Modified to use 50

			Thuy Bui		05/27/2006		Only check if camEmployers.CensusLoadUserFlag = 1

Sample:

DECLARE	@intEmployersID int
DECLARE	@intJobsID 		int
DECLARE	@vcTableName 	varchar(100)

SET @intEmployersID = nnn
SET @intJobsID 		= nnn
SET @vcTableName 	= 'BAFFInEmployeeCoverage'

EXEC 	sp_ec_UserName_Password @intEmployersID, @intJobsID, @vcTableName
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@vcSQL			varchar(8000)

DECLARE @imapErrorCodesID 		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int
DECLARE @iCensusLoadUserFlag	int

DECLARE @cErrorTypeDflt			char(1)

SELECT  @imapErrorCodesID 		= mapErrorCodesID,
		@cErrorTypeDflt 		= ErrorTypeDefault,
		@iInternalReviewDflt 	= InternalReviewDefault,
		@iExternalReviewDflt 	= ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_UserName_Password'

SET @varErrorType 		= ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SELECT	@iCensusLoadUserFlag = E.[CensusLoadUserFlag]
FROM	camEmployers AS E
WHERE	E.[EmployerKey] = CAST(@intEmployersID AS varchar)

IF @iCensusLoadUserFlag = 0 RETURN

SET @vcSQL = 
	'
	UPDATE 	tn
	SET 	[ErrorFlag] = ' + CAST(@imapErrorCodesID AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN Persons50 	AS P	ON 	P.[SSN] 	= 	tn.[SSN]
	WHERE 	tn.[mapJobsID] 	= 	' + CAST(@intJobsID AS varchar) + '
	AND		ISNULL(tn.[ERRORFLAG], ''0'') =	0
	AND		P.[CampusPersonsID] IS NULL							-- New person
	AND		(
				(tn.[InitialUserName] IS NULL) OR				-- InitialUserName cannot be null
				(tn.[InitialPassword] IS NULL)					-- InitialPassword cannot be null
			)
	'
	
	
-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


SET @vcSQL = 
	'
	INSERT 	INTO mapErrors
	SELECT	' +  CAST(@intJobsID AS varchar) + ', ' + 
			CAST(@imapErrorCodesID AS varchar) + 
			', tn.[RecordID], ''SSN'', ''' + 
			@vcTableName + ''', Null, ''' + 
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			INNER JOIN Persons50 	AS P	ON 	P.[SSN] 	= 	tn.[SSN]
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		P.[CampusPersonsID] IS NULL							-- New person
	AND		(
				(tn.[InitialUserName] IS NULL) OR				-- InitialUserName cannot be null
				(tn.[InitialPassword] IS NULL)					-- InitialPassword cannot be null
			)
	'

-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem executing update statement.' + char(10) + @vcSQL
			WHEN 2 THEN 'Error! There was a problem executing insert statement.' + char(10) + @vcSQL
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
