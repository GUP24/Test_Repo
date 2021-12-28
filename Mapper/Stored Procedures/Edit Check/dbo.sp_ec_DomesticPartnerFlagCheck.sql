CREATE PROCEDURE stage.sp_ec_DomesticPartnerFlagCheck
											@intEmployersID 	as int, 
											@intJobsID 			as int,
											@vcTableName		as varchar(100),
											@varErrorType 		as char(1) = Null,
											@intInternalReview 	as int = Null,
											@intExternalReview 	as int = Null,
											@intPrintSQLOnly    as int = 0

AS

/******************************************************************
Purpose :   This will check for any records flagged as domestic partners
			whose employer does not allow for domestic partner relationships

Inputs  :   Job ID				@intmapJobsID 
			
		
Returns :   None

Authors :	Jason Carden			Created		06/15/2005
*******************************************************************/

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int
DECLARE @intError				int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSPName				varchar(255)
DECLARE @varMessage				varchar(8000)
DECLARE @varSQL 				varchar(8000)

DECLARE @iDPF					int

/****** For testing only: *********/
--DECLARE	@intEmployersID		as int
--DECLARE 	@intJobsID 			as int
--DECLARE 	@intPrintSQLOnly 	as int
--DECLARE	@vcTableName		varchar(255)
--DECLARE	@varErrorType		as char(1)
--DECLARE 	@intInternalReview  as int
--DECLARE 	@intExternalReview  as int
--SET 		@intEmployersID		= xxx
--SET 		@intJobsID 			= xxx
--SET 		@intPrintSQLOnly	= 1
--SET		@vcTableName		= ''
--SET		@varErrorType		= NULL
--SET 		@intInternalReview  = NULL
--SET	 	@intExternalReview  = NULL

--Error Logging 
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_DomesticPartnerFlagCheck'

--Get DomesticPartnerFlag to compare against DependentRelationID
SELECT @iDPF = DomesticPartnerFlag
FROM camEmployers
WHERE EmployersID = @intEmployersID

/*
  Find records whose:
	DomesticPartnerFlag = 0(does not allow domestic partner) and DependentRelationID = 8 (domestic partner)
	DomesticPartnerFlag = 1(allow domestic partner with same sex) and DependentRelationID = 8 (domestic partner)
		and Employee gender != Domestic Partner gender
*/

SET @varSQL = 
	'UPDATE tn
	SET 	ErrorFlag = ' + CAST(@intmapErrorCodesID AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
		INNER JOIN BaffInEmployees BIE ON BIE.SSN = tn.EmployeeSSN
	WHERE 	tn.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
	AND		tn.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND		(tn.ErrorFlag = 0 OR tn.ErrorFlag IS NULL)
	AND		' + cast(@iDPF as varchar) + ' = 0 
	AND 	tn.DependentRelationID = ''8'''
	
	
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
	'INSERT INTO mapErrors
	SELECT	' +  CAST(@intJobsID AS varchar) + ', ' + CAST(@intmapErrorCodesID AS varchar) + ', 
	tn.RecordID, ''DependentRelationID'', ''' + @vcTableName + ''' , NULL, ''' + ISNULL(@varErrorType,'') + ''',
	' + CAST(ISNULL(@intInternalReview,'') AS varchar) + ', ' + CAST(ISNULL(@intExternalReview,'') AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
		INNER JOIN BaffInEmployees BIE ON BIE.SSN = tn.EmployeeSSN
	WHERE 	tn.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
	AND		tn.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
	AND		' + cast(@iDPF as varchar) + ' = 0 
	AND 	tn.DependentRelationID = ''8'''
	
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
			WHEN 1 THEN 'Error updating ' + @vcTableName + '.'
			WHEN 1 THEN 'Error updating mapErrors.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
