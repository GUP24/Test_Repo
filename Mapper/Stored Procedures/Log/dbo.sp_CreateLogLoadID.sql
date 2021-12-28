CREATE procedure [STAGE].[sp_CreateLogLoadID]
(
	@JobId    int,
	@FileName   varchar(255),
	@FileSize   NUMERIC(9),
	@FileDateTime  smalldatetime
)

/******************************************************************
Purpose :   This is called when the load process begins.
   It will
   2.  Logs the information into mapFileLoadLog
   3.  Returns the LoadID that is created from the insert

Inputs  :   JobID
   The name of the file that is loaded
   The Size of the file that is loaded
   The File Date/Time that is being loaded
   The Table where the file is being loaded

Returns :   LoadID = mapFileLoadLogID generated from insert

History:

01/24 G Finn - Add Log Id to Job Registry (QC# 151758)

	Jeremy Gannaway			08/12/2012 (QC# 164803)
	-Added a call to sp_insert_mapFileLoadLog 

*******************************************************************/

AS

Declare @LoadDateTime  smalldatetime
Declare @LoadId   int
DECLARE @sql_stmt   nvarchar(500)


DECLARE @intError   int
DECLARE @varMessage   varchar(2000)
DECLARE @varSPName   varchar(100)
DECLARE @varLogMsg   varchar(255)
DECLARE @vcRegValue   varchar(255)
DECLARE @intClientID int

SET  @varSPName = 'sp_DataIO_Get_JobRunLogID'

SET NOCOUNT ON

SELECT @LoadDateTime = GETDATE()

EXEC sp_insert_mapFileLoadLog @JobId, @FileName, @FileSize, @FileDateTime, @LoadDateTime, @LoadId output

SELECT @intClientID= (SELECT mapEmployersId FROM  mapJobs WHERE mapJobsID=@JobId)

-- Store the new JobRunLogID value in the CurrentJobRunLogID registry key
EXEC sp_mapGetDBRegValue @intClientID,
       @JobId,
       'CurrentJobRunLogID',
       @vcRegValue OUTPUT

IF(@vcRegValue IS NOT NULL)
 BEGIN
  SET @varLogMsg = 'Update the CurrentJobRunLogID registry key with the new JobRunLogID value'

  UPDATE mapJobsRegistry
  SET  Value    = @LoadId,
    DataChangeDate  = GetDate(),
    AuditLogonID  = 'MCC'
  WHERE mapJobsID   = @JobId
   AND KeyValue   = 'CurrentJobRunLogID'

  EXEC sp_dp_LogDataProcessorState @JobId, @LoadId, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
 END
ELSE
 BEGIN
  SET @varLogMsg = 'Insert the CurrentJobRunLogID registry key and the new JobRunLogID value'

  INSERT INTO mapJobsRegistry
    (mapEmployersID, mapJobsID, KeyValue, Value, DataChangeDate, AuditLogonID)
  SELECT @intClientID, @JobId, 'CurrentJobRunLogID', @LoadId, GetDate(), 'MCC'

  EXEC sp_dp_LogDataProcessorState @JobId, @LoadId, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
 END

--Keep this around for the VB Code
SELECT @LoadId

RETURN @LoadID

GO

EXEC DBA.StageToDBO

GO