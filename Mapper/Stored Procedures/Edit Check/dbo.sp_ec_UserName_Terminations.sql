CREATE PROCEDURE stage.sp_ec_UserName_Terminations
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
Purpose :	This Proc will check to see if an employer sent a username for a new employee
			that already exists in the Logon table. This sp is very similar to 
			sp_ec_UserName except it checks to see if Termination Date is present. If Term
			date is present for new hires, the username field edit is ignored. 

Inputs  :   intEmployersID	- employer id
			intJobsID		- job id
			vcTableName		- table name
		
Returns :   None

Authors	:	Gopala			01/11/2008

History:	Gopala			01/11/2008		Created

			Gopala			07/22/2008		Removed linked server code

Notes:		

Sample:

DECLARE	@intEmployersID int
DECLARE	@intJobsID 		int

SET @intEmployersID 	= xxx
SET @intJobsID 			= xxx
SET @vcTableName 		= 'BAFFInEmployees'

EXEC 	sp_ec_UserName_Terminations @intEmployersID, @intJobsID, @vcTableName
*******************************************************************/

SET NOCOUNT ON


DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@vcSQL					varchar(8000)

DECLARE @imapErrorCodesID 		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @DB_Inc 				varchar(20)
DECLARE @vcServer 				varchar(50)
DECLARE @vcDB 					varchar(50)

DECLARE @SQL varchar(1000)
DECLARE @SQL1 nvarchar(1000)
DECLARE @paramdef nvarchar(1000)


/*
DECLARE @intEmployersID 	as int, 
		@intJobsID 			as int,
		@vcTableName		as varchar(100),
		@varErrorType 		as char(1),
		@intInternalReview 	as int,
		@intExternalReview 	as int

SELECT	@intEmployersID 	=	xxx, 
		@intJobsID 			=	xxx,
		@vcTableName		=	'BAFFInEmployees',
		@varErrorType 		= Null,
		@intInternalReview 	= Null,
		@intExternalReview 	= Null
*/

/*
SELECT	@vcServer 	= 	ServerName,
		@vcDB		=	DataBaseName
FROM	mapServerAddresses AS SA
		INNER JOIN mapJobs AS J	ON	J.[mapJobsID]	= 	@intJobsID
WHERE	SA.[mapServerAddressesID]	=	J.[DestServerAddressID]

		
Set @SQL =  '
			Select 	@DB_Inc = IncCampusDatabaseName 
			from 	[' + @vcServer + '].[' + @vcDB + '].[dbo].[eeDatabaseName]
			'

Set @SQL1 = N'' + ltrim(@SQL)+''

Set @paramdef = N' @DB_Inc varchar(20) OutPut'

-- select @SQL1
Exec sp_executesql @SQL1, @paramdef, @DB_Inc Output
*/

SELECT  @imapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'Invalid_UserName_And_Or_Password'

SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


SET @vcSQL = 
	'
	UPDATE 	tn
	SET 	[ErrorFlag] = ' + CAST(@imapErrorCodesID AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			LEFT JOIN [' + @vcServer + '].[' + @vcDB + '].[dbo].[Persons]	AS P	ON 	P.[SSN]			=	tn.[SSN]	
			INNER JOIN [' + @vcServer + '].[' + @DB_Inc + '].[dbo].[Logon]	AS L	ON 	L.[UserName]	=	tn.[InitialUserName]
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		tn.[InitialUserName] IS NOT NULL
	AND 	tn.[TerminationDate] IS NULL
	AND		(
				tn.[ERRORFLAG] = 0 OR 
				tn.[ERRORFLAG] IS NULL
			)
	AND		P.[PersonsID] IS NULL						-- New person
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
			CAST(@imapErrorCodesID AS varchar) + ', 
			tn.[RecordID], 
			''InitialUserName'', 
			''' + @vcTableName + ''', 
			Null, 
			''' + @varErrorType + ''', 
			' + CAST(@intInternalReview AS varchar) + ', 
			' + CAST(@intExternalReview AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			LEFT JOIN [' + @vcServer + '].[' + @vcDB + '].[dbo].[Persons]	AS P	ON 	P.[SSN]			=	tn.[SSN]	
			INNER JOIN [' + @vcServer + '].[' + @DB_Inc + '].[dbo].[Logon]	AS L	ON 	L.[UserName]	=	tn.[InitialUserName]
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		tn.[InitialUserName] IS NOT NULL
	AND 	tn.[TerminationDate] IS NULL
	AND		P.[PersonsID] IS NULL						-- New person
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
