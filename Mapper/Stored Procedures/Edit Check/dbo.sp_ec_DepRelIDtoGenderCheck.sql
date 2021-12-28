CREATE PROCEDURE stage.sp_ec_DepRelIDtoGenderCheck
											@intEmployersID 	as int, 
											@imapJobsID 			as int,
											@vcTableName		as varchar(100),
											@varErrorType 		as char(1) = Null,
											@intInternalReview 	as int = Null,
											@intExternalReview 	as int = Null,
											@intPrintSQLOnly    as int = 0

AS

/******************************************************************
Purpose :   This will check to see if Dependent's relationID (Mother, brother, aunt..)
			matches their Gender.

Inputs  :   Job ID				@intmapJobsID 
			
		
Returns :   None

Authors :	Jason Carden			Created		06/15/2005
*******************************************************************/

SET NOCOUNT ON

DECLARE @imapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int
DECLARE @intError				int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSPName				varchar(255)
DECLARE @varMessage				varchar(8000)
DECLARE @varSQL 				varchar(8000)
DECLARE @iFieldCount int
DECLARE @intmapEmployersID int
/****** For testing only: *********/
--DECLARE	@intEmployersID		as int
--DECLARE 	@imapJobsID 			as int
--DECLARE 	@intPrintSQLOnly 	as int
--DECLARE	@vcTableName		varchar(255)
--DECLARE	@varErrorType		as char(1)
--DECLARE 	@intInternalReview  as int
--DECLARE 	@intExternalReview  as int
--SET 		@intEmployersID		= xxx
--SET 		@imapJobsID 			= xxx
--SET 		@intPrintSQLOnly	= 1
--SET		@vcTableName		= ''
--SET		@varErrorType		= NULL
--SET 		@intInternalReview  = NULL
--SET	 	@intExternalReview  = NULL


--Error Logging 
SELECT	@imapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_DepRelIDtoGenderCheck'

--find dependent whose gender does not match their DependentRelationID and error out

SET @varSQL = 
	'UPDATE tn
	SET 	ErrorFlag = ' + CAST(@imapErrorCodesID AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
			WHERE tn.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
			AND	tn.mapJobsID = ' + CAST(@imapJobsID AS varchar) + '
			AND	(tn.ErrorFlag = 0 OR tn.ErrorFlag IS NULL)
			AND	(
					(tn.Gender = 2 -- female
						AND tn.DependentRelationID IN (''3'',''12'',''15'',''17'',''18'',''20'',''22'',''33'',''48'',''58'',''60'',''62'',''64'',''66'',''68'',''69'',''74'',''83'',''89'',''91''))
				OR
					(tn.Gender = 1 -- male
						AND tn.DependentRelationID IN (''4'',''11'',''14'',''16'',''19'',''21'',''23'',''34'',''49'',''50'',''57'',''59'',''61'',''63'',''65'',''70'',''73'',''85'',''88'',''90''))
				)
	'

if @intPrintSQLOnly = 1
	print @varSQL
else
	exec (@varSQL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSQL = 
	'
			INSERT 	INTO mapErrors
			SELECT	' +  CAST(@imapJobsID AS varchar) + ', ' + 
					CAST(@imapErrorCodesID AS varchar) + ', 
					RecordID, 
					''OrgField' + CAST(@iFieldCount AS char(1)) + 'ID'', 
					''' + @vcTableName + ''', 
					Null, 
					''' + @varErrorType + ''', ' + 
					CAST(@intInternalReview AS varchar) + ', ' + 
					CAST(@intExternalReview AS varchar) + '
			FROM	' + @vcTableName + ' AS tn
			INNER JOIN camEmployers AS ce 	ON 	ce.[EmployerKey] = ''' + CAST(@intmapEmployersID AS varchar) + '''
													AND	ce.[OrgField' + CAST(@iFieldCount AS char(1)) + 'Label] IS NOT NULL
			WHERE 	tn.[mapJobsID] = ' + CAST(@imapJobsID AS varchar) + '
			AND 	tn.[OrgField' + CAST(@iFieldCount AS char(1)) + 'ID] IS NULL'
			

if @intPrintSQLOnly = 1
	print @varSQL
else
	exec (@varSQL)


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
			WHEN 1 THEN 'Error executing Dynamic SQL to update ' + @vcTableName + '.'
			WHEN 2 THEN 'Error executing Dynamic SQL to update maperror table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
