CREATE PROCEDURE stage.sp_dp_GetLoadLogID
(
	@intEmployersID      as int,
	@intJobsID        as int,
	@intLoadLogID      as int OUTPUT
)

AS

/******************************************************************
Purpose : This Proc will return the mapFileLoadLogID for a given job to be used in the DataProcessor.NET object

Inputs  :   EmployersID
   JobID

Returns :   None

Authors : Richard W Collins  Created  04/25/2006

History: Richard W Collins  Modified 07/27/2006 TD #922 (BAEDI) and ITG #39198
   Added current date to LoadDateTime to indicate the start of a
   of a Job run.

   Richard W Collins  Modified 02/16/2007 TD #2151 (BAEDI) and ITG #48162
   Added code to use current max file load log ID for INBOUND jobs.
   This is due to the fact that the BALoad Object generates the mapFileLoadLogID


   Gaye Finn 11/24/2011 (QC# 134161 - Added functionality to Add Log Id to Job Registry)
   
   Jeremy Gannaway		08/12/2012 (QC# 164803)
	-Added a call to sp_insert_mapFileLoadLog 

Notes:

Sample:

DECLARE  @intEmployersID      int
DECLARE  @intJobsID       int
DECLARE  @intLoadLogID      int


SET   @intEmployersID  = 131
SET   @intJobsID   = 1322

exec  [sp_dp_GetLoadLogID]  @intEmployersID,
        @intJobsID,
        @intLoadLogID OUTPUT


PRINT (@intLoadLogID)


*******************************************************************/

DECLARE @intError       int
DECLARE @varMessage       varchar(255)
DECLARE @varSPName       varchar(50)
DECLARE @varCampusEmployerOverride    varchar(10)
DECLARE @varConsolidateAppCvgNotApproved  varchar(10)
DECLARE @varConsolidateTermed    varchar(10)
DECLARE @intJobType       int
DECLARE @vcRegValue   varchar(255)
DECLARE @varLogMsg   varchar(255)
/********************************************
DECLARE  @intEmployersID      int
DECLARE  @intJobsID       int
DECLARE  @intLoadLogID      int

SET   @intEmployersID  = xx
SET   @intJobsID   = xx
*********************************************/

SELECT @intJobType = [mapJobsTypeID]
FROM mapJobs
WHERE [mapJobsID] = @intJobsID

--INBOUND JOBS Are 50-99 inclusive
-- These jobs should already have a mapFileLoadLog
-- associated with them
IF(@intJobType >= 50 AND @intJobType <=99)
BEGIN
 --Get the MaxID
 SELECT  @intLoadLogID = ISNULL(Max(MapFileLoadLogId),0)
 FROM  MapFileLoadLog
 WHERE mapJobsID = @intJobsID
END
ELSE
BEGIN
 DECLARE @currDate DATETIME = GetDate()
 EXEC sp_insert_mapFileLoadLog @intJobsID, NULL, NULL, NULL, @currDate, @intLoadLogID output
END

 -- Store the new JobRunLogID value in the CurrentJobRunLogID registry key
EXEC sp_mapGetDBRegValue @intEmployersID,
       @intJobsID,
       'CurrentJobRunLogID',
       @vcRegValue OUTPUT

IF(@vcRegValue IS NOT NULL)
 BEGIN
  SET @varLogMsg = 'Update the CurrentJobRunLogID registry key with the new JobRunLogID value'

  UPDATE mapJobsRegistry
  SET  Value    = @intLoadLogID,
    DataChangeDate  = GetDate(),
    AuditLogonID  = 'MCC'
  WHERE mapJobsID   = @intJobsID
   AND KeyValue   = 'CurrentJobRunLogID'

  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLoadLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
 END
ELSE
 BEGIN
  SET @varLogMsg = 'Insert the CurrentJobRunLogID registry key and the new JobRunLogID value'

  INSERT INTO mapJobsRegistry
    (mapEmployersID, mapJobsID, KeyValue, Value, DataChangeDate, AuditLogonID)
  SELECT @intEmployersID, @intJobsID, 'CurrentJobRunLogID', @intLoadLogID, GetDate(), 'MCC'

  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLoadLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
 END

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

RETURN

ERRORHANDLER:
 --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



 -- Store the Error Message in the var
 SELECT @varMessage =
  CASE @intError
   WHEN 1 THEN 'Error There was a Problem getting the mapFileLoadLogID for Job ' + CAST(@intJobsID as varchar)
  END

 --This will Raise the Error with the SP Name :: Error Message Set Above
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
 RAISERROR(@varMessage, 16, 1)

 RETURN

go
dba.stagetodbo
go
