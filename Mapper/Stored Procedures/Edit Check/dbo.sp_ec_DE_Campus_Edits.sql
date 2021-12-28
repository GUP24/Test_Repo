SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_DC_no_DP    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_DE_Campus_Edits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_DE_Campus_Edits]
GO




CREATE PROCEDURE [STAGE].[sp_ec_DE_Campus_Edits]
	@intEmployersID 	int,
	@intJobsID 			int,
	@varDependentsTableName 	varchar(50),
	@varCampusPersonsTableName 	varchar(50),
	@varCampusDependentsTableName 	varchar(50),
	@varColName 		varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

AS

/******************************************************************
Purpose :   This stored procedure will validate error free DE records 
			against	Campus Dependents. 
			Edit checks done are:
			1. Check for Multiple Spouses/Domestic Partners

Inputs  :   EmployersID
			JobID
			BAFFInDependents
			DependentsID
		
Returns :   None

Authors	:	Gopala								06/12/2008

History:	
*******************************************************************/

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)


--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_DE_Campus_Edits'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

/******************************************************************
	Check DE against campus to see if a spouse/DP exist
*******************************************************************/

SET @varSelect = 
	'
	UPDATE 	DE
	SET 	ErrorFlag = ' + CAST(@intmapErrorCodesID AS VARCHAR) + ' 
	FROM	' + @varDependentsTableName + ' AS DE
			INNER JOIN ' + @varCampusPersonsTableName + ' AS CP
				ON	DE.[mapJobsID]	 = CP.[mapJobsID]
				AND DE.[EmployeeSSN] = CP.[SSN]
			INNER JOIN ' + @varCampusDependentsTableName + ' AS CD
				ON	DE.[mapJobsID]	= CD.[mapJobsID]
				AND CP.PersonsID =  CD.PersonsID
				AND DE.[EmployerKey] <> CD.[EmployerKey]
				AND CD.[eeDependentRelationID] IN (''2'',''8'')
	WHERE 	DE.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
	AND  	DE.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
	AND		(DE.ERRORFLAG = 0 OR DE.ERRORFLAG IS NULL)
	AND		DE.[EmployerKey] IS NOT NULL
	AND		DE.[DependentRelationID] IN (''2'',''8'')
	'
	
-- PRINT (@varSelect)
EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END



SET @varSelect = 
	'
	INSERT 	INTO mapErrors 
	SELECT 	' +  CAST(@intJobsID AS varchar) + ', ' + 
			CAST(@intmapErrorCodesID AS varchar) + 
			', DE.RecordID, ''DependentsID'', ' + '''' + @varDependentsTableName + '''' + ', Null, ''' +
			@varErrorType + 
			''', ' + CAST(@intInternalReview AS varchar) + ', ' + 
			CAST(@intExternalReview AS varchar) + '
	FROM	' + @varDependentsTableName + ' AS DE
			INNER JOIN ' + @varCampusPersonsTableName + ' AS CP
				ON	DE.[mapJobsID]	 = CP.[mapJobsID]
				AND DE.[EmployeeSSN] = CP.[SSN]
			INNER JOIN ' + @varCampusDependentsTableName + ' AS CD
				ON	DE.[mapJobsID]	= CD.[mapJobsID]
				AND CP.PersonsID =  CD.PersonsID
				AND DE.[EmployerKey] <> CD.[EmployerKey]
				AND CD.[eeDependentRelationID] IN (''2'',''8'')
	WHERE 	DE.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
	AND  	DE.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
	AND		DE.ERRORFLAG = ' + CAST(@intmapErrorCodesID AS VARCHAR) + '
	AND		DE.[EmployerKey] IS NOT NULL
	AND		DE.[DependentRelationID] IN (''2'',''8'')
	'

-- PRINT @varSelect
EXEC(@varSelect)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END


RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_DE_Campus_Edits :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_DE_Campus_Edits :: Cannot insert into DataOrphanRecord using SQL statement ' + char(13) + @varSelect

			WHEN 3 THEN 'sp_ec_DE_Campus_Edits :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

--EXEC DBA.StageToDBO
