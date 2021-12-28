create procedure stage.sp_auto_CheckJob
      (
       @intJobID      	as int,
       @bitReturnData	as bit,
       @bitPrintDebug   as bit = 0
      )
AS


/******************************************************************
Purpose : This Procedure will run the JobID through the Mapper job check
	  rules engine to populate the mapJobCheck table with any rules violation
	  findings.


Inputs  : intJobID 		- 	Mapper Job ID to be checked
	  bitReturnData 	-	Set to 1 for a result set of all rules violated	
	  bitPrintDebug 	-	Set to 1 for Print DEBUG progress output
	
Returns : None

Authors : Richard W Collins	Feb-27-2014
	  QC #190117
	
History	:
*******************************************************************/



/*

DECLARE  	@intJobID      	int
DECLARE		@bitReturnData		bit
DECLARE		@bitPrintDebug		bit

SET 		@intJobID 		= 3336
SET 		@bitReturnData 		= 1
SET 		@bitPrintDebug 		= 1

*/

SET NOCOUNT ON

DECLARE @intRecordID as int
DECLARE @intInterfaceTypeID as int
DECLARE @intMaxRecordID as int
DECLARE @nvarSQL as nvarchar(MAX)
DECLARE @nvarSQLExec as nvarchar(MAX)
DECLARE @varErrMsg as varchar(MAX)
DECLARE @varErrTable as varchar(255)
DECLARE @intRuleID as int
DECLARE @Exists bit
DECLARE @bErrorOnExists bit
DECLARE @varSPName as varchar(255)
DECLARE @varMessage as varchar(255)
DECLARE @bitNoRuleViolations as bit
DECLARE @intJobOKRuleID as int

-- Flag as no job check rules violations
SET @bitNoRuleViolations = 1
-- Record count for while loop
SET @intRecordID = 1
-- Rule ID for Job Checks being OK
SET @intJobOKRuleID = -1

BEGIN TRY

-- Retrieve Interface Type ID for filtering
-- Job Check Rules based on a subset of jobs
SELECT @intInterfaceTypeID = ISNULL(mapInterfaceTypeID,-1)
FROM mapJobs
WHERE mapJobsID = @intJobID

-- Create temp table to hold all rules to be checked
CREATE TABLE #t
(
	RecordID int identity(1,1),
	mapJobCheckRuleID int,
	mapJobID int NULL,
	mapInterfaceTypeID int NULL,
	JobCheckSQL nvarchar(MAX) NULL,
	JobCheckMessage varchar (255) NULL,
	JobTableName varchar(255) NULL,
	ErrorOnSQLReturnRows bit NULL,
	ActiveRule bit NULL
)

-- Load all Applicable rules into temp rules table
-- based on job and interface type
INSERT INTO #t (mapJobCheckRuleID, mapJobID, mapInterfaceTypeID, JobCheckSQL, JobCheckMessage, JobTableName, ErrorOnSQLReturnRows, ActiveRule)
SELECT mapJobCheckRuleID, mapJobID, mapInterfaceTypeID, JobCheckSQL,  JobCheckMessage, JobTableName, ErrorOnSQLReturnRows, ActiveRule
FROM mapJobCheckRules
WHERE  ActiveRule = 1 and (mapJobID = @intJobID OR mapJobID = -1)
AND (mapInterfaceTypeID = @intInterfaceTypeID OR mapInterfaceTypeID = -1)

-- Set counter maximum for while loop
SELECT @intMaxRecordID = MAX(RecordID) from #t

-- Remove all previous rule check violations from the
-- mapJobChecks table
DELETE FROM mapJobChecks WHERE mapJobID = @intJobID

-- Loop through each rule
WHILE (@intRecordID <= @intMaxRecordID)
BEGIN
	-- Determine SQL to execute (including SP)
	SELECT @nvarSQL = JobCheckSQL FROM #t WHERE RecordID = @intRecordID
	
	-- Replace variables in SQL string
	SET @nvarSQL = REPLACE(@nvarSQL,'@intJobID',CAST(@intJobID as varchar))
	SET @nvarSQL = REPLACE(@nvarSQL,'@intInterfaceTypeID',CAST(@intInterfaceTypeID as varchar))
	
	-- Check to see if we are executing a SP or SQL
	IF(SUBSTRING(@nvarSQL,1,4) != 'EXEC' )
	BEGIN
	
	  -- SQL rule check
	  -- Run SQL and determine if any rows are returned via the @Exists bit variable
	  SET @nvarSQLExec =  N'SET @Exists = CASE WHEN EXISTS(' + @nvarSQL + N') THEN 1 ELSE 0 END'
	
	  -- DEBUG PRINT
	  IF(@bitPrintDebug = 1)
	  BEGIN
 	    PRINT @nvarSQLExec
	  END
	
	  -- Return @Exists based on SQL execution results
	  EXEC sp_executesql @nvarSQLExec,N'@Exists bit OUTPUT',@Exists = @Exists OUTPUT
	END
	ELSE
	BEGIN
	
	  -- Execution of SP
	  SET @nvarSQLExec =  @nvarSQL
	
	  -- DEBUG PRINT
	  IF(@bitPrintDebug = 1)
	  BEGIN
	    PRINT @nvarSQLExec
	  END
	
	  -- Return @Exists based on SP execution results
	  EXEC sp_executesql @nvarSQLExec,N'@Exists bit OUTPUT',@Exists = @Exists OUTPUT
	END
	
	-- Determine if a row return existing is an ERROR (Rule Violation)
	-- OR if a row NOT returning is an ERROR (Rule Violation)
	SELECT @bErrorOnExists = ErrorOnSQLReturnRows
        FROM #t WHERE RecordID = @intRecordID

	-- If rule violation occurs load rule ID into Job Check table for this
	-- Job to be used as a reporting tool
	IF(@Exists = @bErrorOnExists)
	BEGIN
	
	  SET @bitNoRuleViolations = 0
	
	  SELECT @varErrMsg = JobCheckMessage,
	         @varErrTable = JobTableName,
	         @intRuleID = mapJobCheckRuleID
          FROM #t WHERE RecordID = @intRecordID

          INSERT INTO mapJobChecks (mapJobCheckRuleID,mapJobID,AuditLogonID)
          SELECT @intRuleID, @intJobID, CURRENT_USER

            -- DEBUG PRINT
 	  IF(@bitPrintDebug = 1)
	  BEGIN
	    PRINT ('Table:' + @varErrTable + ' - Message: ' + @varErrMsg)
	  END
	
	END
	
	-- Increment to next rule
	SET @intRecordID = @intRecordID + 1
	
END

-- If there were no rule violations then insert Job OK record into mapJobChecks table
IF(@bitNoRuleViolations = 1)
BEGIN
	INSERT INTO mapJobChecks (mapJobCheckRuleID,mapJobID,AuditLogonID)
	SELECT @intJobOKRuleID, @intJobID, CURRENT_USER
END

-- Return a result set of all rules violated if the @bitReturnData is set to 1
IF(@bitReturnData = 1)
BEGIN
	SELECT mjc.mapJobCheckRuleID, JobTableName, JobCheckMessage,DataChangeDate,AuditLogonID
	FROM mapJobChecks mjc
	INNER JOIN mapJobCheckRules mjcr
		ON mjcr.mapJobCheckRuleID = mjc.mapJobCheckRuleID
	WHERE mjc.mapJobID = @intJobID
END

DROP TABLE #t

END TRY

BEGIN CATCH
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION

	RAISERROR(@varMessage, 16, 1)

END CATCH

IF @@TRANCOUNT > 0
	COMMIT TRANSACTION;

go
dba.stagetodbo
go
