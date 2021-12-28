SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_isdate_century    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_isdate_century]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_isdate_century]
GO

CREATE PROCEDURE [dbo].[sp_ec_isdate_century]
	@iJobID 			int,
	@vcTableName 		VARCHAR(30),
    @vcColName 			VARCHAR(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

/******************************************************************
Purpose :   This procedure validate if the field value meet the smalldatetime criteria as describe
			in the book on line.
			Use smalldatetime to store dates in the range from January 1, 1900 through June 6, 2079 (requires 4 bytes of storage per value).

Inputs  :	@iJobID			Job ID
			@vvcTableName	Table where the data reside
			@vcColName		Field Name
			

Returns :   None

Authors :	Hung Bui		Created		08/27/2001
			Hung Bui		Modified	Added logic to check the date lower bound
			Thuy Bui		01/31/2005	Cleaned up
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo					int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @vcSelect 			as 	Varchar(1000)
DECLARE @vcMsg 				as 	Varchar(1000)


/*
DECLARE @iJobID 			int,
		@vcTableName 		VARCHAR(30),
	    @vcColName 			VARCHAR(50),
		@varErrorType 		char(1),
		@intInternalReview 	int,
		@intExternalReview 	int

SELECT	@iJobID 			= xx,
		@vcTableName 		= '',
	    @vcColName 			= '',
		@varErrorType 		= Null,
		@intInternalReview 	= Null,
		@intExternalReview 	= Null
*/


--Error Logging 
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_isdate'


SET @varErrorType 		= 	ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


SET @vcSelect = 
	'
	UPDATE 	tn
	SET 	[ErrorFlag] = ' + CAST(@intmapErrorCodesID AS varchar) + '  
	FROM 	' + @vcTableName + ' AS tn
	WHERE 	[mapJobsID] = ' + CAST(@iJobID AS varchar) + '
	AND		(
				ERRORFLAG = 0 OR 
				ERRORFLAG IS NULL
			)
	AND 	(
					(ISDATE(ISNULL([' + @vcColName + '], ''1/1/1900'')) = 0)
				OR 	(DATEPART(year, [' + @vcColName + ']) < 1900)
				OR 	(DATEPART(year, [' + @vcColName + ']) > 2078)
				OR 	(LEN([' + @vcColName + ']) < 10)
			)
	'		-- smalldatetime time field cannot be larger than June 6, 2079
				

-- PRINT (@vcSelect)
EXEC(@vcSelect)


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END


SELECT @vcSelect = 	
	'
	INSERT 	INTO mapErrors
	SELECT 	' +  CONVERT(VARCHAR(20), @iJobID) + ', ' + CONVERT(VARCHAR(20), @intmapErrorCodesID) + ', RecordID, ''' + @vcColName + ''', ''' + @vcTableName + ''', Null, ''' +
			@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	FROM 	' + @vcTableName + '
	WHERE 	[mapJobsID] = ' + CONVERT(varchar(20), @iJobID) + '
	AND 	(
					(ISDATE(ISNULL([' + @vcColName + '], ''1/1/1900'')) = 0)
				OR 	(DATEPART(year, [' + @vcColName + ']) < 1900)
				OR 	(DATEPART(year, [' + @vcColName + ']) > 2078)
				OR 	(LEN([' + @vcColName + ']) < 10)
			)
	'			-- smalldatetime time field cannot be larger than June 6, 2079


-- PRINT (@vcSelect)
EXEC(@vcSelect)


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_isdate_century :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSelect

			WHEN 2 THEN 'sp_ec_isdate_century :: Cannot insert into mapErrors using SQL statement ' + char(13) + @vcSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

