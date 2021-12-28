CREATE PROCEDURE [dbo].[sp_ec_Invalid_ChrString_In_Field]
								(
									@intEmployersID 	as int, 
									@intJobsID 			as int,
									@vcTableName		as varchar(100),
									@vcFieldName		as varchar(100),
									@vcInvalid			as varchar(100),
									@vcReplace			as varchar(100),
									@intReplace			as int = 0,
									@varErrorType 		as char(1) = Null,
									@intInternalReview 	as int = Null,
									@intExternalReview 	as int = Null,  
									@intPrintSQLOnly    int = 0  
								)

AS


/******************************************************************
Purpose :	This Proc will check to see if a invalid string is present in a field field name
			for the given table.  If so raise the error OR replace the value

Inputs  :   intEmployersID	- employer id
			intJobsID		- job id
			vcTableName		- table name
		
Returns :   None

Authors	:	Richard W Collins	10/26/2006		TD #2573 (BAEDI) and ITG #67960
												

History:	
												Added Registry Key to allow skipping of edit check
			
Notes:		

Sample:

DECLARE	@intEmployersID int
DECLARE	@intJobsID 		int
DECLARE	@vcTableName 	varchar(100)
DECLARE	@vcFieldName 	varchar(100)
DECLARE	@vcInvalid 		varchar(100)
DECLARE @vcReplace		varchar(100)
DECLARE @intReplace		int


SET @intEmployersID = 49
SET @intJobsID 		= 12
SET @vcTableName 	= 'BAFFInEmployeeCoverage'
SET @vcFieldName	= 'PCPName1'
SET @vcInvalid		= ','
SET @vcReplace		= ''
SET @intReplace		= 0


exec 	sp_ec_Invalid_ChrString_In_Field 	@intEmployersID,
											@intJobsID,
											@vcTableName,
											@vcFieldName,
											@vcInvalid,
											@vcReplace,
											@intReplace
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
DECLARE @varEditOff	varchar(255)

/*
DECLARE @intEmployersID 	as int, 
		@intJobsID 			as int,
		@vcTableName		as varchar(100),
		@varErrorType 		as char(1),
		@intInternalReview 	as int,
		@intExternalReview 	as int
		
DECLARE	@vcFieldName 		as varchar(100)
DECLARE	@vcInvalid 			as varchar(100)
DECLARE @vcReplace			as varchar(100)		

SELECT	@intEmployersID 	= 35, 
		@intJobsID 			= 337,
		@vcTableName		= 'BAFFInEmployeeCoverage',
		@vcFieldName		= 'PCPName1',
		@vcInvalid			= ',',
		@vcReplace			= '',
		@intReplace			= 0
		
		
*/




IF(@intReplace = 0)
BEGIN


	SELECT  @imapErrorCodesID 		= mapErrorCodesID,
			@cErrorTypeDflt 		= ErrorTypeDefault,
			@iInternalReviewDflt 	= InternalReviewDefault,
			@iExternalReviewDflt 	= ExternalReviewDefault
	FROM 	mapErrorCodes
	WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_Invalid_ChrString_In_Field_Error'

	SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
	SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
	SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

	SET @vcSQL = 
	'
	UPDATE	tn
	SET		ErrorFlag = ' + CAST(@imapErrorCodesID AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
	WHERE	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		tn.[' + @vcFieldName + '] like ''%' + @vcInvalid + '%''
	'
	
	IF(@intPrintSQLOnly = 1)  
 		PRINT (@vcSQL)
	ELSE  
 		EXEC(@vcSQL)  



	SET @vcSQL = 
	'
	INSERT 	INTO mapErrors
	SELECT	' +  CAST(@intJobsID AS varchar) + ', ' + 
			CAST(@imapErrorCodesID AS varchar) + 
			', tn.RecordID, ''' + @vcFieldName + ''', ''' + 
			@vcTableName + ''', Null, ''' + 
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	' + @vcTableName + ' AS tn
	WHERE	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		tn.[' + @vcFieldName + '] like ''%' + @vcInvalid + '%''
	'	
	
	
	IF(@intPrintSQLOnly = 1)  
 		PRINT(@vcSQL)
	ELSE  
 		EXEC(@vcSQL)  


END
ELSE
BEGIN

	SET @vcSQL = 
	'
	UPDATE	tn
	SET		' + @vcFieldName + ' = REPLACE(' + @vcFieldName +',' + @vcInvalid + ',' + @vcReplace + ')
	FROM	' + @vcTableName + ' AS tn
	WHERE	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
	AND		tn.[' + @vcFieldName + '] like ''%' + @vcInvalid + '%''
	'
	
	IF(@intPrintSQLOnly = 1)  
 		PRINT (@vcSQL)
	ELSE  
 		EXEC(@vcSQL)  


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
			WHEN 3 THEN 'Error! There was a problem executing update statement.' + char(10) + @vcSQL
			WHEN 4 THEN 'Error! There was a problem executing insert statement.' + char(10) + @vcSQL
			WHEN 5 THEN 'Error! There was a problem executing update statement.' + char(10) + @vcSQL
			WHEN 6 THEN 'Error! There was a problem executing insert statement.' + char(10) + @vcSQL
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
