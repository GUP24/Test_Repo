/****** Object:  Stored Procedure dbo.sp_ec_Null_Email ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_Null_Email]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_Null_Email]
GO


CREATE PROCEDURE [dbo].[sp_ec_Null_Email]
	@intJobID 			int,
	@vcTableName 		VARCHAR(30),
    @vcColName 			VARCHAR(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null,
	@iPrintOnly			int = 0


AS


/******************************************************************
Purpose :	For New Hires:  If null email in H01, error out the new record.
			For Existing EEs:  If null email in H01, use email currently in Campus.

Inputs  :   JobID
			TableName
			ColName
		
Returns :   None

Authors	:	Bobby Viall			06/29/2007		TD #2351

History:	Richard W Collins	08/07/2007		TD #2351 (BAEDI)
			Added code to insert into mapErrors table.

Notes:		

*******************************************************************/

SET NOCOUNT ON

DECLARE @intmapErrorCodesID		int
DECLARE @iErrNo					int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @vcSelect 				varchar(1000)
DECLARE @vcMsg					varchar(1000)


/*
DECLARE	@intJobID 			int,
		@vcTableName 		VARCHAR(30),
		@vcColName 			VARCHAR(50),
		@varErrorType 		char(1),
		@intInternalReview 	int,
		@intExternalReview 	int,
		@iPrintOnly			int

SELECT	@intJobID 			=	xxx,
		@vcTableName 		=	'BAFFInEmployees',
		@vcColName 			=	'Email',
		@varErrorType 		= 	NULL,
		@intInternalReview 	=	NULL,
		@intExternalReview 	=	NULL,
		@iPrintOnly			=	1
*/


--Error Logging 
SELECT	@intmapErrorCodesID 	= 	[mapErrorCodesID],
		@cErrorTypeDflt 		= 	[ErrorTypeDefault],
		@iInternalReviewDflt 	= 	[InternalReviewDefault],
		@iExternalReviewDflt 	= 	[ExternalReviewDefault]
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim([StoredProcedure]))) = 'sp_ec_Null_Email'

SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


UPDATE	BAFFEM
SET		[ErrorFlag]	= @intmapErrorCodesID
FROM 	BAFFInEmployees AS BAFFEM
	LEFT OUTER JOIN PersonsCampus AS P
		ON 	BAFFEM.[mapJobsID] 	= 	P.[mapJobsID]
		AND	BAFFEM.[SSN] 		= 	P.[SSN]
WHERE	BAFFEM.[mapJobsID] 	= @intJobID
	AND	BAFFEM.[Email]	IS NULL  
	AND P.[PersonsID] 	IS NULL  


IF @@ERROR != 0 
	BEGIN
		SET @iErrNo = 1
		GOTO ERRORHANDLER
	END
	

INSERT  INTO mapErrors  
SELECT  @intJobID,  @intmapErrorCodesID, RecordID, @vcColName, @vcTableName, Null, @varErrorType,
		@intInternalReview, @intExternalReview
FROM 	BAFFInEmployees AS BAFFEM
			LEFT OUTER JOIN PersonsCampus AS P
				ON 	BAFFEM.[mapJobsID] 	= 	P.[mapJobsID]
				AND	BAFFEM.[SSN] 		= 	P.[SSN]
WHERE	BAFFEM.[mapJobsID] 	= @intJobID
AND		BAFFEM.[Email]	IS NULL  
AND 	P.[PersonsID] 	IS NULL  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET @iErrNo = 2  
  GOTO ERRORHANDLER  
 END  	
	

RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_Null_Email :: Cannot update ErrorFlag using SQL statement '
			WHEN 2 THEN 'sp_ec_Null_Email :: Cannot insert Error record into mapErrors '
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO

