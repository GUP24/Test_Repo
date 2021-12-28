/****** Object:  Stored Procedure dbo.sp_ec_codecheck_DependentRelationID    Script Date: 2002-05-24 5:38:02 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_codecheck_DependentRelationID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_codecheck_DependentRelationID]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_codecheck_DependentRelationID    Script Date: 2002-05-24 5:38:02 PM ******/
CREATE PROCEDURE [dbo].[sp_ec_codecheck_DependentRelationID]
	@intmapEmployersID 	int,
	@intmapJobsID 		int,
	@varTableName 		varchar(50),
	@varColName 		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

/******************************************************************
Purpose :   

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Christopher Richards	Created
			Hung Bui				Modified	12/04/2002
									User camEmployerDependentRelation instead of 
									cameeDependentRelation
*******************************************************************/

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)

SET @varSelect = 	
	'
	UPDATE tn
	SET 	ErrorFlag = 1 
	FROM	(' + @varTableName + ' AS tn
			INNER JOIN camEmployers AS ce 
				ON ce.EmployerKey = CAST(tn.mapEmployersID AS varchar))
			LEFT JOIN camEmployerDependentRelation AS dr
				ON CAST(dr.eeDependentRelationID AS varchar) = tn.' + @varColName + '
	WHERE 	tn.mapEmployersID = ' + CAST(@intmapEmployersID AS varchar) + '
	AND		tn.mapJobsID = ' + CAST(@intmapJobsID AS varchar) + '
	AND		((tn.ERRORFLAG = 0) OR (tn.ERRORFLAG IS NULL))
	AND		(dr.eeDependentRelationID IS NULL)
	'

-- PRINT (@varSelect)
EXEC(@varSelect)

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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_codecheck'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 
	'
	INSERT INTO mapErrors 
	SELECT 	' + CAST(@intmapJobsID AS varchar) + ', ' + 
			CAST(@intmapErrorCodesID AS varchar) + 
			', RecordID, ''' + 
			@varColName + ''', ''' + 
			@varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	(' + @varTableName + ' AS tn
			INNER JOIN camEmployers AS ce 
				ON ce.EmployerKey = CAST(tn.mapEmployersID AS varchar))
			LEFT JOIN camEmployerDependentRelation AS dr
				ON CAST(dr.eeDependentRelationID AS varchar) = tn.' + @varColName + '
	WHERE 	tn.mapEmployersID = ' + CAST(@intmapEmployersID AS varchar) + '
	AND		tn.mapJobsID = ' + CAST(@intmapJobsID AS varchar) + '
	AND		(dr.eeDependentRelationID IS NULL)
	'

-- PRINT @varSelect
EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_codecheck :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_codecheck :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN








GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

