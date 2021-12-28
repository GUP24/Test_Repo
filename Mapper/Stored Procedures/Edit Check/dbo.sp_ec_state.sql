SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_state    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_state]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_state]
GO

CREATE PROCEDURE [dbo].[sp_ec_state]
	@intEmployersID 	int,
	@intJobsID 			int,
	@varTableName 		VARCHAR(50),
	@varColName 		VARCHAR(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

/*
** PRODUCTION DATE:
**
** CREATION DATE:			??/??/????
** AUTHOR: 					Hung Bui
** PURPOSE: 				Check valid code for state field
**
** MODIFICATION HISTORY:	??/??/????		HTB		CREATED
**							08/13/2004		TNB		Added code for BAFFInDependents table
**
*/


SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	as int
DECLARE @iErrNo					as int
DECLARE @iInternalReviewDflt	as int
DECLARE @iExternalReviewDflt	as int

DECLARE @cErrorTypeDflt			as char(1)

DECLARE @varSelect 				as Varchar(1000)
DECLARE @vcMsg					as Varchar(1000)


IF @varTableName = 'BAFFInDependents'
	BEGIN
		SELECT @varSelect = 	
			'
			UPDATE 	tn
			SET 	[ErrorFlag] = 1
			FROM	' + @varTableName + ' AS tn
					LEFT JOIN [camState] AS S
						ON	S.[State]		=	tn.[' + @varColName + ']
						AND	S.[mapJobId]	=	tn.[mapJobsId]
			WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
			AND		(tn.[ERRORFLAG] = 0 OR tn.[ERRORFLAG] IS NULL)
			AND		tn.[SameAddressAsPerson] != 1
			AND		S.[State]	IS NULL
			'
	END
ELSE
	BEGIN
		SELECT @varSelect = 	
			'
			UPDATE 	tn
			SET 	[ErrorFlag] = 1
			FROM	' + @varTableName + ' AS tn
					LEFT JOIN [camState] AS S
						ON	S.[State]		=	tn.[' + @varColName + ']
						AND	S.[mapJobId]	=	tn.[mapJobsId]
			WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
			AND		(tn.[ERRORFLAG] = 0 OR tn.[ERRORFLAG] IS NULL)
			AND		S.[State]	IS NULL
			'
	END
	
-- PRINT (@varSelect)
EXEC (@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END


--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_state'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


IF @varTableName = 'BAFFInDependents'
	BEGIN
		SELECT 	@varSelect = 
				'	
				INSERT 	INTO mapErrors
				SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
						@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
				FROM	' + @varTableName + ' AS tn
						LEFT JOIN [camState] AS S
							ON	S.[State]		=	tn.[' + @varColName + ']
							AND	S.[mapJobId]	=	tn.[mapJobsId]
				WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
				AND		tn.[SameAddressAsPerson] != 1
				AND		S.[State]	IS NULL
				'
	END
ELSE
	BEGIN
		SELECT 	@varSelect = 
				'	
				INSERT 	INTO mapErrors
				SELECT 	' +  CONVERT(VARCHAR(20),@intJobsID) + ', ' + CONVERT(VARCHAR(20),@intmapErrorCodesID) + ', RecordID, ''' + @varColName + ''', ''' + @varTableName + ''', Null, ''' +
						@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
				FROM	' + @varTableName + ' AS tn
						LEFT JOIN [camState] AS S
							ON	S.[State]		=	tn.[' + @varColName + ']
							AND	S.[mapJobId]	=	tn.[mapJobsId]
				WHERE 	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
				AND		S.[State]	IS NULL
				'
	END
	
-- PRINT (@varSelect)
EXEC (@varSelect)


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_state :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_state :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
