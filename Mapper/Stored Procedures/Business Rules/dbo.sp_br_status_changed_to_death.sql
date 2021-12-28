SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_status_changed_to_death    Script Date: 4/5/2002 10:25:31 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_status_changed_to_death]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_status_changed_to_death]
GO

CREATE procedure [dbo].[sp_br_status_changed_to_death]
	@iEmployersId 		int, 
	@iJobId 		int,
	@vcTableName		varchar(50),
	@vcColumnName	varchar(50),
	@varErrorType 		char(1) = Null,
	@intInternalReview 	int = Null,
	@intExternalReview 	int = Null

/******************************************************************
Purpose :   	This stored procedure will apply the business rule for 3.0
		regarding data which employee status is death.
			
		It will flag the column of the table with value of '1' 
		if the data did not meet the business rule requirement.
		
Inputs  :   	EmployersID
		JobID
		Table Name	BAFFInEmployees
		Column Name	PersonStatusID
		
Returns :   None

History:
			Richard W Collins		Fixed issue with ambiguous column name mapJobsID
*******************************************************************/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @iErrNo		int
DECLARE @iCurrentDatabase 	int
DECLARE @iServerAddressesID	int
DECLARE @intmapErrorCodesID int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt	char(1)

DECLARE @vcServerName 	varchar(255)
DECLARE @vcDatabaseName 	varchar(255)
DECLARE @vcUserName 	varchar(255)
DECLARE @vcPassword 	varchar(255)

DECLARE @vcSQL 		varchar(8000)
DECLARE @vcMsg		varchar(1000)

-- Get the Linked Server Information from mapJobs and mapServerAddresses
EXEC sp_Util_AddLinkServer  @iJobID, DEFAULT, @vcServerName OUTPUT, @vcDatabaseName OUTPUT, @iCurrentDatabase OUTPUT, @iServerAddressesID OUTPUT

-- To Death From Active
SET @vcSQL = 'UPDATE ' + @vcTableName + char(13)
SET @vcSQL = @vcSQL + 'SET ErrorFlag = 1' + char(13)
SET @vcSQL = @vcSQL + 'WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)' + char(13)
SET @vcSQL = @vcSQL + 'AND RecordID IN (SELECT e.RecordID' + char(13)

-- Get all employees with death status
IF @iCurrentDatabase = 0
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [' + @vcServerName + '].[' + @vcDatabaseName + '].[dbo].[Persons] AS p'+ char(13)
	END
ELSE
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [dbo].[PersonsCampus] AS p'+ char(13)
	END

SET @vcSQL = @vcSQL + 'ON e.SSN = p.SSN' + char(13)
SET @vcSQL = @vcSQL + 'WHERE e.mapJobsID = ' + CONVERT(varchar(20), @iJobID) + char(13)
SET @vcSQL = @vcSQL + 'AND e.ErrorFlag IS NULL' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') != p.eePersonStatusID' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') = 2' + char(13)
SET @vcSQL = @vcSQL + 'AND p.eePersonStatusID NOT IN (7, 14)' + char(13)
SET @vcSQL = @vcSQL + 'AND p.DeathDate IS NOT NULL' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(smalldatetime, e.DeathDate) <= p.HireDate)'

-- PRINT @vcSQL
EXEC(@vcSQL)
-- PRINT ''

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

FROM 		mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_br_status_changed_to_death_1'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

-- To Death From Active
SET @vcSQL = 'INSERT INTO mapErrors' + char(13)
SET @vcSQL = @vcSQL + 'SELECT ' + CONVERT(VARCHAR(20), @iJobID) + ', ' + CONVERT(VARCHAR(20), @intmapErrorCodesID) + ', e.RecordID, ''' + @vcColumnName + ''', ''' + @vcTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + char(13)

-- Get all employees with Death status
IF @iCurrentDatabase = 0
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [' + @vcServerName + '].[' + @vcDatabaseName + '].[dbo].[Persons] AS p'+ char(13)
	END
ELSE
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [dbo].[PersonsCampus] AS p'+ char(13)
	END

SET @vcSQL = @vcSQL + 'ON e.SSN = p.SSN' + char(13)
SET @vcSQL = @vcSQL + 'WHERE e.mapJobsID = ' + CONVERT(varchar(20), @iJobID) + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') != p.eePersonStatusID' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') = 2' + char(13)
SET @vcSQL = @vcSQL + 'AND p.eePersonStatusID NOT IN (7, 14)' + char(13)
SET @vcSQL = @vcSQL + 'AND p.DeathDate IS NOT NULL' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(smalldatetime, e.DeathDate) <= p.HireDate'

-- PRINT @vcSQL
EXEC(@vcSQL)
-- PRINT ''

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END

-- To Death From Leave Of Absence
SET @vcSQL = 'UPDATE ' + @vcTableName + char(13)
SET @vcSQL = @vcSQL + 'SET ErrorFlag = 1' + char(13)
SET @vcSQL = @vcSQL + 'WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)' + char(13)
SET @vcSQL = @vcSQL + 'AND RecordID IN (SELECT e.RecordID' + char(13)

-- Get all employees with Death status
IF @iCurrentDatabase = 0
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [' + @vcServerName + '].[' + @vcDatabaseName + '].[dbo].[Persons] AS p'+ char(13)
	END
ELSE
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [dbo].[PersonsCampus] AS p'+ char(13)
	END

SET @vcSQL = @vcSQL + 'ON e.SSN = p.SSN' + char(13)
SET @vcSQL = @vcSQL + 'WHERE e.mapJobsID = ' + CONVERT(varchar(20), @iJobID) + char(13)
SET @vcSQL = @vcSQL + 'AND e.ErrorFlag IS NULL' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') != p.eePersonStatusID' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') = 2' + char(13)
SET @vcSQL = @vcSQL + 'AND p.eePersonStatusID NOT IN (4, 10)' + char(13)
SET @vcSQL = @vcSQL + 'AND p.DeathDate IS NOT NULL' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(smalldatetime, e.DeathDate) <= p.LeaveOfAbsenceDate)'

-- PRINT @vcSQL
EXEC(@vcSQL)
-- PRINT ''

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 3

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 		mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_br_status_changed_to_Death_2'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

-- To Death from Leave of Absence
SET @vcSQL = 'INSERT INTO mapErrors' + char(13)
SET @vcSQL = @vcSQL + 'SELECT ' + CONVERT(VARCHAR(20), @iJobID) + ', ' + CONVERT(VARCHAR(20), @intmapErrorCodesID) + ', e.RecordID, ''' + @vcColumnName + ''', ''' + @vcTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + char(13)

-- Get all employees with Death status
IF @iCurrentDatabase = 0
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [' + @vcServerName + '].[' + @vcDatabaseName + '].[dbo].[Persons] AS p'+ char(13)
	END
ELSE
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [dbo].[PersonsCampus] AS p'+ char(13)
	END

SET @vcSQL = @vcSQL + 'ON e.SSN = p.SSN' + char(13)
SET @vcSQL = @vcSQL + 'WHERE e.mapJobsID = ' + CONVERT(varchar(20), @iJobID) + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') != p.eePersonStatusID' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') = 2' + char(13)
SET @vcSQL = @vcSQL + 'AND p.eePersonStatusID NOT IN (4, 10)' + char(13)
SET @vcSQL = @vcSQL + 'AND p.DeathDate IS NOT NULL' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(smalldatetime, e.DeathDate) <= p.LeaveOfAbsenceDate'

-- PRINT @vcSQL
EXEC(@vcSQL)
-- PRINT ''

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 4

		GOTO ERRORHANDLER
	END

-- To Death From Retirement
SET @vcSQL = 'UPDATE ' + @vcTableName + char(13)
SET @vcSQL = @vcSQL + 'SET ErrorFlag = 1' + char(13)
SET @vcSQL = @vcSQL + 'WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)' + char(13)

SET @vcSQL = @vcSQL + 'AND RecordID IN (SELECT e.RecordID' + char(13)

-- Get all employees with Death status
IF @iCurrentDatabase = 0
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [' + @vcServerName + '].[' + @vcDatabaseName + '].[dbo].[Persons] AS p'+ char(13)
	END
ELSE
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [dbo].[PersonsCampus] AS p'+ char(13)
	END

SET @vcSQL = @vcSQL + 'ON e.SSN = p.SSN' + char(13)
SET @vcSQL = @vcSQL + 'WHERE e.mapJobsID = ' + CONVERT(varchar(20), @iJobID) + char(13)
SET @vcSQL = @vcSQL + 'AND e.ErrorFlag IS NULL' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') != p.eePersonStatusID' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') = 2' + char(13)
SET @vcSQL = @vcSQL + 'AND p.eePersonStatusID NOT IN (3, 9)' + char(13)
SET @vcSQL = @vcSQL + 'AND p.DeathDate IS NOT NULL' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(smalldatetime, e.DeathDate) <= p.RetirementDate)'

-- PRINT @vcSQL
EXEC(@vcSQL)
-- PRINT ''

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 5

		GOTO ERRORHANDLER
	END

--Error Logging 
SELECT	@intmapErrorCodesID = mapErrorCodesID,
		@cErrorTypeDflt = ErrorTypeDefault,
		@iInternalReviewDflt = InternalReviewDefault,
		@iExternalReviewDflt = ExternalReviewDefault

FROM 		mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_br_status_changed_to_Death_3'

SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

-- To Death from Leave of Absence
SET @vcSQL = 'INSERT INTO mapErrors' + char(13)
SET @vcSQL = @vcSQL + 'SELECT ' + CONVERT(VARCHAR(20), @iJobID) + ', ' + CONVERT(VARCHAR(20), @intmapErrorCodesID) + ', e.RecordID, ''' + @vcColumnName + ''', ''' + @vcTableName + ''', Null, ''' +
				@varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + char(13)

-- Get all employees with Death status
IF @iCurrentDatabase = 0
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [' + @vcServerName + '].[' + @vcDatabaseName + '].[dbo].[Persons] AS p'+ char(13)
	END
ELSE
	BEGIN
		SET @vcSQL = @vcSQL + 'FROM ' + @vcTableName + ' AS e INNER JOIN [dbo].[PersonsCampus] AS p'+ char(13)
	END

SET @vcSQL = @vcSQL + 'ON e.SSN = p.SSN' + char(13)
SET @vcSQL = @vcSQL + 'WHERE e.mapJobsID = ' + CONVERT(varchar(20), @iJobID) + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') != p.eePersonStatusID' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(int, e.' + @vcColumnName + ') = 2' + char(13)
SET @vcSQL = @vcSQL + 'AND p.eePersonStatusID NOT IN (3, 9)' + char(13)
SET @vcSQL = @vcSQL + 'AND p.DeathDate IS NOT NULL' + char(13)
SET @vcSQL = @vcSQL + 'AND CONVERT(smalldatetime, e.DeathDate) <= p.RetirementDate'

-- PRINT @vcSQL
EXEC(@vcSQL)
-- PRINT ''

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 6

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_br_status_changed_to_Death from Active :: Cannot update value using SQL statement ' + char(13) + @vcSQL

			WHEN 2 THEN 'sp_br_status_changed_to_Death from Active :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSQL

			WHEN 3 THEN 'sp_br_status_changed_to_Death from Leave of Absence :: Cannot update value using SQL statement ' + char(13) + @vcSQL

			WHEN 4 THEN 'sp_br_status_changed_to_Death from Leave of Absence :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSQL

			WHEN 5 THEN 'sp_br_status_changed_to_Death from Retirement :: Cannot update value using SQL statement ' + char(13) + @vcSQL

			WHEN 6 THEN 'sp_br_status_changed_to_Death from Retirement :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSQL
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

