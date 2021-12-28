CREATE PROCEDURE stage.sp_ec_ClassChange_Term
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
Purpose :	This Proc will check to see if an employer send class change for a terminated employee

Inputs  :   intEmployersID	- employer id
			intJobsID		- job id
			vcTableName		- table name
		
Returns :   None

Authors	:	Thuy Bui		01/28/2005

History:	Thuy Bui		01/28/2005		Created

			Thuy Bui		05/09/2005		Employer that configured EmployerPersonStatus.ManageByAdminFlag = 1
											is allow to change person status for terminated people

Notes:		

Sample:

DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@vcTableName 		varchar(100)
DECLARE	@vcTableName		as varchar(100)
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int

SET @intEmployersID 	= xxx
SET @intJobsID 			= xxx
SET @vcTableName 		= 'BAFFInEmployees'
SET @varErrorType 		= Null
SET @intInternalReview 	= Null
SET @intExternalReview 	= Null

EXEC 	sp_ec_ClassChange_Term @intEmployersID, @intJobsID, @vcTableName
*******************************************************************/

SET NOCOUNT ON


/*
DECLARE	@intEmployersID 	int
DECLARE	@intJobsID 			int
DECLARE	@vcTableName 		varchar(100)
DECLARE	@varErrorType 		as char(1)
DECLARE	@intInternalReview 	as int
DECLARE	@intExternalReview 	as int

SET @intEmployersID 	= xxx
SET @intJobsID 			= xxx
SET @vcTableName 		= 'BAFFInEmployees'
SET @varErrorType 		= Null
SET @intInternalReview 	= Null
SET @intExternalReview 	= Null
*/

DECLARE @vcRegValue	varchar(255)

EXEC sp_mapGetDBRegValue	@intEmployersID, @intJobsID, 'AllowClassChangeForTerm',  @vcRegValue OUTPUT

SET	@vcRegValue = ISNULL(@vcRegValue, '0')


IF @vcRegValue = '1' RETURN


DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@vcSQL					varchar(8000)

DECLARE @imapErrorCodesID 		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

-- DECLARE @varLSPrefix			varchar(500)


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
/*
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


Declare @SQL 				varchar(1000)
Declare @SQL1 				nvarchar(1000)
Declare @paramdef 			nvarchar(1000)
Declare @NManageByAdminFlag int

Set @SQL =  
	'
	SELECT 	@NManageByAdminFlag 	= 	eps.[ManageByAdminFlag]
	FROM	' + @varLSPrefix + '[EmployerPersonStatus] AS eps
			INNER JOIN ' + @varLSPrefix + '[Employers] AS e	ON	e.[EmployerKey] 	= 	''' + CAST(@intEmployersID AS varchar) + '''
															AND	e.[EmployersID]		=	eps.[EmployersID]
	WHERE	eps.[eePersonStatusID]	=	1
	'

Set @SQL1 = N'' + ltrim(@SQL)+''

Set @paramdef = N' @NManageByAdminFlag int OutPut'

-- select @SQL1
Exec sp_executesql @SQL1, @paramdef, @NManageByAdminFlag Output


IF @NManageByAdminFlag = 1 RETURN
*/


SELECT  @imapErrorCodesID 		= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_ClassChange_Term'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @vcSQL = 
	'
	UPDATE 	tn
	SET 	[ErrorFlag] = ' + CAST(@imapErrorCodesID AS varchar) + '
	FROM	' + @vcTableName + ' 		AS tn
			INNER JOIN camEmployers 	AS ce	ON 	ce.[EmployerKey] 		= 	CAST(tn.[mapEmployersID] AS varchar)
			INNER JOIN Persons50 		AS P	ON 	P.[mapJobsID] 			= 	tn.[mapJobsID]
												AND	P.[SSN] 				= 	tn.[SSN]
												AND	P.[CampusPersonsID]		IS 	NOT NULL					-- Existing person
			INNER JOIN PersonsCampus	AS PC	ON 	PC.[mapJobsID]			=	P.[mapJobsID]
												AND	PC.[SSN] 				= 	P.[SSN]
												AND	PC.[eeClassID]			!=	P.[eeClassID]				-- Class Change
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		ISNULL(P.[ChangeFlag], '''') != ''R''								--	Rehire
	AND		(
				tn.[ERRORFLAG] = 0 OR 
				tn.[ERRORFLAG] IS NULL
			)
	AND		(
					P.[eePersonStatusID]	IN 	(1, 6, 5, 13, 15, 16)		-- 	Termination Status
				OR	PC.[eePersonStatusID]	IN 	(1, 6, 5, 13, 15, 16)		-- 	Termination Status
			)
	'
	
	
-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


SET @vcSQL = 
	'
	UPDATE 	P
	SET 	[ChangeFlag] = ''E''
	FROM	Persons50 AS P	
			INNER JOIN PersonsCampus	AS PC	ON 	PC.[mapJobsID]			=	P.[mapJobsID]
												AND	PC.[SSN] 				= 	P.[SSN]
												AND	PC.[eeClassID]			!=	P.[eeClassID]				-- Class Change
	WHERE 	P.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		P.[CampusPersonsID]		IS 	NOT NULL							-- 	Existing person
	AND		ISNULL(P.[ChangeFlag], '''') != ''R''							--	Rehire
	AND		(
					P.[eePersonStatusID]	IN 	(1, 6, 5, 13, 15, 16)		-- 	Termination Status
				OR	PC.[eePersonStatusID]	IN 	(1, 6, 5, 13, 15, 16)		-- 	Termination Status
			)
	'
	
	
-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


SET @vcSQL = 
	'
	INSERT 	INTO mapErrors
	SELECT	' +  CAST(@intJobsID AS varchar) + ', ' + 
			CAST(@imapErrorCodesID AS varchar) + ', 
			tn.[RecordID], 
			''ClassID'', 
			''' + @vcTableName + ''', 
			Null, 
			''' + @varErrorType + ''', 
			' + CAST(@intInternalReview AS varchar) + ', 
			' + CAST(@intExternalReview AS varchar) + '
	FROM	' + @vcTableName + ' 		AS tn
			INNER JOIN camEmployers 	AS ce	ON 	ce.[EmployerKey] 		= 	CAST(tn.[mapEmployersID] AS varchar)
			INNER JOIN Persons50 		AS P	ON 	P.[mapJobsID] 			= 	tn.[mapJobsID]
												AND	P.[SSN] 				= 	tn.[SSN]
												AND	P.[CampusPersonsID]		IS 	NOT NULL					-- Existing person
			INNER JOIN PersonsCampus	AS PC	ON 	PC.[mapJobsID]			=	P.[mapJobsID]
												AND	PC.[SSN] 				= 	P.[SSN]
												AND	PC.[eeClassID]			!=	P.[eeClassID]				-- Class Change
	WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		ISNULL(P.[ChangeFlag], '''') != ''R''							--	Rehire
	AND		(
					P.[eePersonStatusID]	IN 	(1, 6, 5, 13, 15, 16)		-- 	Termination Status
				OR	PC.[eePersonStatusID]	IN 	(1, 6, 5, 13, 15, 16)		-- 	Termination Status
			)
	'

-- PRINT @vcSQL
EXEC(@vcSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem Get the Linked Server Info.'
			WHEN 2 THEN 'Error! There was a problem executing update statement.' + char(10) + @vcSQL
			WHEN 3 THEN 'Error! There was a problem executing update statement.' + char(10) + @vcSQL
			WHEN 4 THEN 'Error! There was a problem executing insert statement.' + char(10) + @vcSQL
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
