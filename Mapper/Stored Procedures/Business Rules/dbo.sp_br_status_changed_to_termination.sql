SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_status_changed_to_termination    Script Date: 4/5/2002 10:25:31 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_status_changed_to_termination]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_status_changed_to_termination]
GO

CREATE procedure [dbo].[sp_br_status_changed_to_termination]
	(
		@iEmployersId 		int, 
		@iJobId 			int,
		@vcTableName		varchar(50),
		@vcColumnName		varchar(50),
		@varErrorType 		char(1) = Null,
		@intInternalReview 	int = Null,
		@intExternalReview 	int = Null,
		@iPrintOnly			int = 0
	)

/******************************************************************
Purpose :   This stored procedure will apply the business rule for 3.0
			regarding data which employee status is terminated.
			
			It will flag the column of the table with value of '1' 
			if the data did not meet the business rule requirement.
		
Inputs  :   EmployersID
			JobID
			Table Name	BAFFInEmployees
			Column Name	PersonStatusID
		
Returns :   None

Note	:	Thuy Bui			01/10/2006	TD #926, clean up

			Richard W Collins	01/10/2006	TD #926, removed linked server code
*******************************************************************/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @iErrNo					int
DECLARE @iCurrentDatabase 		int
DECLARE @iServerAddressesID		int
DECLARE @intmapErrorCodesID 	int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE @vcServerName 			varchar(255)
DECLARE @vcDatabaseName 		varchar(255)

DECLARE @vcSQL 					varchar(8000)
DECLARE @vcMsg					varchar(1000)

/*
DECLARE @iEmployersId 		int, 
		@iJobId 			int,
		@vcTableName		varchar(50),
		@vcColumnName		varchar(50),
		@varErrorType 		char(1),
		@intInternalReview 	int,
		@intExternalReview 	int,
		@iPrintOnly			int

SELECT	@iEmployersId 		=	xxx, 
		@iJobId 			=	xxx,
		@vcTableName		=	'BAFFInEmployees',
		@vcColumnName		=	'PersonStatusID',
		@varErrorType 		=	NULL,
		@intInternalReview 	=	NULL,
		@intExternalReview 	=	NULL,
		@iPrintOnly			=	1
*/


--Error Logging 
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_br_status_changed_to_termination_1'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


-- To Termination From Active
SET @vcSQL = 
	'
	UPDATE 	' + @vcTableName + '
	SET 	ErrorFlag = ' + CAST(@intmapErrorCodesID AS varchar) + '
	'

SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [dbo].[PersonsCampus] p '


SET @vcSQL = @vcSQL + 
	'
				ON e.SSN = p.SSN
			INNER JOIN [dbo].[mapfn_ValidBAFFEmployeeDates](' + CONVERT(varchar, @iJobId) + ') AS fn  
    			ON fn.[RecordID] = e.[RecordID]
	WHERE 	e.mapJobsID = ' + CONVERT(varchar(20), @iJobId) + '
	AND 	e.ErrorFlag IS NULL
	AND 	CONVERT(int, e.' + @vcColumnName + ') != p.eePersonStatusID
	AND 	CONVERT(int, e.' + @vcColumnName + ') IN (1, 5, 6, 13, 15)				-- 1 == Termination, 5 == Layoff, 6 == Terminated COBRA, 13 == Terminate w/ Severance, 15 == Terminated w/ Pay
	AND 	p.eePersonStatusID NOT IN (7, 12, 13, 14)								-- 7 == Active COBRA, 12 == Retired Surviving Spouse,  13 == Terminate w/ Severance, 14 == Active
	AND 	p.TerminationDate IS NOT NULL
	AND 	CONVERT(smalldatetime, e.TerminationDate) <= p.HireDate
	'

IF @iPrintOnly = 1
	PRINT @vcSQL
ELSE
	EXEC(@vcSQL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END


-- To Termination
SET @vcSQL = 
	'
	INSERT 	INTO mapErrors
	SELECT 	' + CONVERT(VARCHAR(20), @iJobID) + ', ' + CONVERT(VARCHAR(20), @intmapErrorCodesID) + ', e.RecordID, ''' + @vcColumnName + ''', ''' + @vcTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	'

SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [dbo].[PersonsCampus] p	'


SET @vcSQL = @vcSQL + 
	'
				ON e.SSN = p.SSN
			INNER JOIN [dbo].[mapfn_ValidBAFFEmployeeDates](' + CONVERT(varchar, @iJobId) + ') AS fn  
    			ON fn.[RecordID] = e.[RecordID]				
	WHERE 	e.mapJobsID = ' + CONVERT(varchar(20), @iJobID) + '
	AND 	CONVERT(int, e.' + @vcColumnName + ') != p.eePersonStatusID
	AND 	CONVERT(int, e.' + @vcColumnName + ') IN (1, 5, 6, 13, 15)				-- 1 == Termination, 5 == Layoff, 6 == Terminated COBRA, 13 == Terminate w/ Severance, 15 == Terminated w/ Pay
	AND 	p.eePersonStatusID NOT IN (7, 12, 13, 14)								-- 7 == Active COBRA, 12 == Retired Surviving Spouse,  13 == Terminate w/ Severance, 14 == Active
	AND 	p.TerminationDate IS NOT NULL
	AND 	ISDATE(p.TerminationDate) = 1
	AND 	CONVERT(smalldatetime, e.TerminationDate) <= p.HireDate
	'

IF @iPrintOnly = 1
	PRINT @vcSQL
ELSE
	EXEC(@vcSQL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_br_status_changed_to_termination_2'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))


-- To Termination From Leave Of Absence
SET @vcSQL = 
	'
	UPDATE 	' + @vcTableName + '
	SET 	ErrorFlag = ' + CAST(@intmapErrorCodesID AS varchar) + '
	'

SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [dbo].[PersonsCampus] p	'
	

SET @vcSQL = @vcSQL + 
	'
				ON e.SSN = p.SSN
			INNER JOIN [dbo].[mapfn_ValidBAFFEmployeeDates](' + CONVERT(varchar, @iJobId) + ') AS fn  
    			ON fn.[RecordID] = e.[RecordID]
	WHERE 	e.mapJobsID = ' + CONVERT(varchar(20), @iJobID) + '
	AND 	e.ErrorFlag IS NULL
	AND 	CONVERT(int, e.' + @vcColumnName + ') != p.eePersonStatusID
	AND 	CONVERT(int, e.' + @vcColumnName + ') IN (1, 5, 6, 13, 15)				-- 1 == Termination, 5 == Layoff, 6 == Terminated COBRA, 13 == Terminate w/ Severance, 15 == Terminated w/ Pay
	AND 	p.eePersonStatusID NOT IN (4, 10)										-- 4, 10 == LOA
	AND 	p.TerminationDate IS NOT NULL
	AND 	ISDATE(p.TerminationDate) = 1
	AND 	CONVERT(smalldatetime, e.TerminationDate) <= p.LeaveOfAbsenceDate
	'

IF @iPrintOnly = 1
	PRINT @vcSQL
ELSE
	EXEC(@vcSQL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END

-- To Termination
SET @vcSQL = 
	'
	INSERT 	INTO mapErrors
	SELECT 	' + CONVERT(VARCHAR(20), @iJobID) + ', ' + CONVERT(VARCHAR(20), @intmapErrorCodesID) + ', e.RecordID, ''' + @vcColumnName + ''', ''' + @vcTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
	'

SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [dbo].[PersonsCampus] p	'
	

SET @vcSQL = @vcSQL + 
	'
				ON e.SSN = p.SSN
			INNER JOIN [dbo].[mapfn_ValidBAFFEmployeeDates](' + CONVERT(varchar, @iJobId) + ') AS fn  
    			ON fn.[RecordID] = e.[RecordID]
	WHERE 	e.mapJobsID = ' + CONVERT(varchar(20), @iJobID) + '
	AND 	CONVERT(int, e.' + @vcColumnName + ') != p.eePersonStatusID
	AND 	CONVERT(int, e.' + @vcColumnName + ') IN (1, 5, 6, 13, 15)				-- 1 == Termination, 5 == Layoff, 6 == Terminated COBRA, 13 == Terminate w/ Severance, 15 == Terminated w/ Pay
	AND 	p.eePersonStatusID NOT IN (4, 10)										-- 4, 10 == LOA
	AND 	p.TerminationDate IS NOT NULL
	AND 	ISDATE(p.TerminationDate) = 1
	AND 	CONVERT(smalldatetime, e.TerminationDate) <= p.LeaveOfAbsenceDate
	'

IF @iPrintOnly = 1
	PRINT @vcSQL
ELSE
	EXEC(@vcSQL)

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 4

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_br_status_changed_to_termination from Active :: Cannot update value using SQL statement ' + char(13) + @vcSQL

			WHEN 2 THEN 'sp_br_status_changed_to_termination from Active :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSQL

			WHEN 3 THEN 'sp_br_status_changed_to_termination from Leave of Absence :: Cannot update value using SQL statement ' + char(13) + @vcSQL

			WHEN 4 THEN 'sp_br_status_changed_to_termination from Leave of Absence :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSQL
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

