/****** Object:  Stored Procedure dbo.sp_ec_MoreThanOneSpouse    Script Date: 2002-05-24 5:38:02 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_MoreThanOneSpouse]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_MoreThanOneSpouse]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_MoreThanOneSpouse    Script Date: 2002-05-24 5:38:02 PM ******/
CREATE PROCEDURE [dbo].[sp_ec_MoreThanOneSpouse]
	@intmapEmployersID 	int,
	@intmapJobsID 		int,
	@varTableName 		varchar(50),
	@varColName 		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

/*
** PRODUCTION DATE:
**
** CREATION DATE:			08/23/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				To check if an employee has more than one spouse
**
** MODIFICATION HISTORY:	08/23/2002		HTB		CREATED
*/

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt	char(1)
DECLARE @varSelect 		varchar(8000)
DECLARE @vcMsg 			varchar(1000)


SET @varSelect = 	
	'UPDATE tn
	SET 	ErrorFlag = 1 
	FROM	' + @varTableName + ' AS tn
	WHERE 	tn.mapEmployersID = ' + CAST(@intmapEmployersID AS varchar) + '
	AND		tn.mapJobsID = ' + CAST(@intmapJobsID AS varchar) + '
	AND		((tn.ERRORFLAG = 0) OR (tn.ERRORFLAG IS NULL))
	AND		tn.' + @varColName + ' IN
	(
	SELECT	D.' + @varColName + '
	FROM	BAFFINEmployees AS E
			INNER JOIN BAFFINDependents AS D
				ON D.EmployeeSSN = E.SSN
	WHERE	CAST(D.DependentRelationID AS int) = 2		-- Spouse
	GROUP BY
			D.EmployeeSSN,
			D.DependentRelationID

	HAVING	COUNT(d.DependentRelationID) > 1
	)
	AND 	CAST(tn.DependentRelationID AS int) = 2				-- Spouse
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

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_MoreThanOneSpouse'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

SET @varSelect = 
	'INSERT INTO 	mapErrors 
	SELECT 	' + CAST(@intmapJobsID AS varchar) + ', ' + 
			CAST(@intmapErrorCodesID AS varchar) + 
			', RecordID, ''DependentRelationID'', ''' + 
			@varTableName + ''', Null, ''' +
			@varErrorType + ''', ' + 
			CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	' + @varTableName + ' AS tn
	WHERE 	tn.mapEmployersID = ' + CAST(@intmapEmployersID AS varchar) + '
	AND		tn.mapJobsID = ' + CAST(@intmapJobsID AS varchar) + '
	AND		tn.' + @varColName + ' IN
	(
	SELECT	D.' + @varColName + '
	FROM	BAFFINEmployees AS E
			INNER JOIN BAFFINDependents AS D
				ON D.EmployeeSSN = E.SSN
	WHERE	CAST(D.DependentRelationID AS int) = 2		-- Spouse
	GROUP BY
			D.EmployeeSSN,
			D.DependentRelationID

	HAVING	COUNT(d.DependentRelationID) > 1
	)
	AND 	CAST(tn.DependentRelationID AS int) = 2				-- Spouse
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

