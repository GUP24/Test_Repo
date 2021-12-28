create procedure stage.sp_auto_CheckJob_All
      (
       		@bitActiveOnly		as	bit,
       		@bitReturnData		as 	bit = 0,
       		@bitPrintDebug   	as 	bit = 0
      )

AS


/******************************************************************
Purpose : This Procedure will run the sp_auto_CheckJob through all active Mapper Jobs

	  The process will use a new rpt_JobCheckResults table to hold the results in order to
	  allow the Mapper job File Creator to query the report table instead of having issues
	  with temp tables in the output stored procedure.


Inputs  : bitActiveOnly 	- 	Set to 1 to run rules engine on only active jobs.
	  bitReturnData		-	Set to 1 to return a recordset of all Job Check Violations
	  bitPrintDebug		-	Set to 1 to PRINT the DEBUG statements
	
Returns : None

Authors : Richard W Collins	Mar-3-2014
	  QC #190117
	
History	:
*******************************************************************/



/*

DECLARE  	@bitActiveOnly      	bit
DECLARE 	@bitReturnData		bit

SET 		@bitActiveOnly 	= 1
SET 		@bitReturnData 	= 1

*/

SET NOCOUNT ON

DECLARE @intRecordID as int
DECLARE @intMaxRecordID as int
DECLARE @intRuleID as int
DECLARE @varSPName as varchar(255)
DECLARE @varMessage as varchar(255)
DECLARE @intJobID as int
DECLARE @varChkMsg as varchar(255)

BEGIN TRY


CREATE TABLE #t2
(
	RecordID int identity(1,1),
	mapJobID int NULL
)



IF(@bitActiveOnly = 1)
BEGIN
	INSERT INTO #t2 (mapJobID)
	SELECT mapJobsID
	FROM mapJobs
	WHERE  ActiveJob = 1
	ORDER BY mapJobsID ASC
END
ELSE
BEGIN
	INSERT INTO #t2 (mapJobID)
	SELECT  mapJobsID
	FROM mapJobs
	ORDER BY mapJobsID ASC
END
SELECT @intMaxRecordID = MAX(RecordID) from #t2

SET @intRecordID = 1



DELETE mjc
FROM mapJobChecks mjc
     INNER JOIN #t2 t
	ON t.mapJobID = mjc.mapjobID

WHILE (@intRecordID <= @intMaxRecordID)
BEGIN

	SELECT @intJobID = mapJobID
	FROM #t2 t
	WHERE t.RecordID = @intRecordID
	
	SET @varChkMsg = '--------- Checks on Job #' + CAST(@intJobID as varchar) + ' ---------'
	
	IF(@bitPrintDebug = 1)
	BEGIN
	  PRINT @varChkMsg
	END

	EXEC sp_auto_CheckJob @intJobID, 0
	
	SET @intRecordID = @intRecordID + 1
	
END


DELETE FROM rpt_JobCheckResults

INSERT INTO rpt_JobCheckResults(mapJobID,JobName,mapJobCheckRuleID,JobTableName,JobCheckMessage,DataChangeDate)
SELECT mjc.mapJobID, mj.JobName,mjc.mapJobCheckRuleID, JobTableName, JobCheckMessage,DataChangeDate
from mapJobChecks mjc
	inner join mapJobCheckRules mjcr
		on mjcr.mapJobCheckRuleID = mjc.mapJobCheckRuleID
	inner join #t2 t
		on t.mapJobID = mjc.mapJobID
	inner join mapJobs mj
		on mj.mapJobsID = mjc.mapJobID
ORDER BY mjc.mapJobID, mjc.mapJobCheckRuleID


IF(@bitReturnData = 1)
BEGIN
  SELECT mjc.mapJobID, mj.JobName,mjc.mapJobCheckRuleID, JobTableName, JobCheckMessage,DataChangeDate
  from mapJobChecks mjc
	inner join mapJobCheckRules mjcr
		on mjcr.mapJobCheckRuleID = mjc.mapJobCheckRuleID
	inner join #t2 t
		on t.mapJobID = mjc.mapJobID
	inner join mapJobs mj
		on mj.mapJobsID = mjc.mapJobID
  ORDER BY mjc.mapJobID, mjc.mapJobCheckRuleID
END

DROP TABLE #t2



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
