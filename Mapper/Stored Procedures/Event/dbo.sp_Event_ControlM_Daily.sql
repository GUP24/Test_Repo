CREATE PROCEDURE stage.sp_Event_ControlM_Daily    
(   
	@intClientID int, 
	@intJobID    int,
	@intEventID	 int
)    
    
AS
    
/******************************************************************    
Purpose :	This Proc wil clear the WaitingOnEvent flag for jobs in 
			mapJobsQueue for the mapEventID passed in. Clearing the
			WaitingOnEvent flag will trigger the job scheduler to 
			run the jobs. 		
    
Authors	:	Jeremy Gannaway		03/02/2013
    
History	:	Jeremy Gannaway		06/30/2013
			-Modified SQL statement that is set in mapFileCreator 
			table to be shorter in length
  
Notes	:	This proc can be used for event jobs that are triggered 
			from daily Control-M jobs that pass in the order (cycle)
			date.
*******************************************************************/    
SET NOCOUNT ON

DECLARE @intError			int    
DECLARE @varMessage			varchar(2000)    
DECLARE @varSPName			varchar(100)    
DECLARE @varLogMsg			varchar(255)    
DECLARE	@vcRegValue			varchar(255)

DECLARE @intJobRunLogID		int  
DECLARE @intTmpCount		int

DECLARE @vcCurrentCycle		varchar(20)
DECLARE @dtCurrentCycle		datetime

SET @varSPName = 'sp_Event_ControlM_Daily'    

BEGIN TRY

/******************************************************************  
  Get the CurrentJobRunLogID Value   
*******************************************************************/  

SET  @varLogMsg = 'Get the CurrentJobRunLogID Value'    

EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'CurrentJobRunLogID',  
							@vcRegValue OUTPUT  

SET @intJobRunLogID = CONVERT(int, @vcRegValue)

IF (@intJobRunLogID IS NULL)
BEGIN
	RAISERROR('Can not find CurrentJobRunLogID in the JobRegistry!', 16, 1) 
	RETURN
END

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
    
/******************************************************************  
  Get the CurrentBatchCycle Value   
*******************************************************************/  

SET  @varLogMsg = 'Get the CurrentBatchCycle Value' 

SELECT @intTmpCount = COUNT(*)
FROM EventParametersLog
WHERE mapJobID = @intJobID
	AND mapJobRunLogID = @intJobRunLogID

IF (@intTmpCount > 1)
BEGIN
	SET @varMessage = 'There is more than one entry in the EventParametersLog table for mapJobRunLogID ' 
						+ CONVERT(VARCHAR, @intJobRunLogID) + '!'
	RAISERROR(@varMessage, 16, 1)  
	RETURN 
END
ELSE IF (@intTmpCount = 0)
BEGIN
	SET @varMessage = 'No parameters where found in the EventParametersLog table for mapJobRunLogID ' 
						+ CONVERT(VARCHAR, @intJobRunLogID) + '!'
	RAISERROR(@varMessage, 16, 1)  
	RETURN 
END

UPDATE E
SET mapEventID = @intEventID
FROM EventParametersLog E
WHERE mapJobID = @intJobID
	AND mapJobRunLogID = @intJobRunLogID

SELECT @vcCurrentCycle = Parm3
FROM EventParametersLog
WHERE mapJobID = @intJobID
	AND mapJobRunLogID = @intJobRunLogID

IF (@vcCurrentCycle IS NULL)
BEGIN
	RAISERROR('No CycleDate (Parm3) found in the EventParametersLog table!', 16, 1)  
	RETURN 
END

SET @dtCurrentCycle = CONVERT(DATETIME, @vcCurrentCycle, 12)

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
    
/******************************************************************  
  Update the CurrentBatchCycle Value   
*******************************************************************/   

SET  @varLogMsg = 'Update the CurrentBatchCycle Value' 

UPDATE Reg
SET Value = CONVERT(varchar, @dtCurrentCycle, 101),
	DataChangeDate = GETDATE(),
	AuditLogonID = 'sp_Event_ControlM_Daily'
FROM mapJobsRegistry Reg
WHERE mapJobsID = @intJobID
	AND KeyValue = 'CurrentBatchCycle'

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
    
/******************************************************************  
  Get mapJobsQueueIDs That Will Be Modified
*******************************************************************/   
  
SET  @varLogMsg = 'Get mapJobsQueueIDs That Will Be Modified'  

SELECT DISTINCT mapJobsQueueID INTO #tmpIDs
FROM mapJobsQueue
WHERE WaitingOnEvent = 1
	AND mapEventID = @intEventID
	AND DATEDIFF(dd, @dtCurrentCycle, CONVERT(DATETIME, ScheduledDate)) = 1

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
  
/******************************************************************  
  Update mapFileCreator SQLStatement
  
  Create SQL query that selects the jobs that will have the 
  WaitingOnEvent flag cleared. Then insert into the SQLStatement 
  column in mapFileCreator. This will create a file containing the 
  jobs that were affected.
*******************************************************************/   

SET  @varLogMsg = 'Update mapFileCreator SQLStatement'    

DECLARE @sql VARCHAR(8000), @sqlQueueIds VARCHAR(8000)

SELECT @sql = 
'SELECT mjq.mapJobsID as JobID, mj.JobName, mjq.ScheduledDate, mjq.ScheduledTime
FROM mapJobsQueue mjq
	INNER JOIN mapJobs mj
		ON mjq.mapJobsID = mj.mapJobsID
WHERE mjq.mapJobsQueueID IN (@sqlQueueIds)'

SELECT @sqlQueueIds = COALESCE(@sqlQueueIds+',' ,'') + CONVERT(varchar, mapJobsQueueID)
FROM #tmpIDs

SET @sql = REPLACE(@sql, '@sqlQueueIds', ISNULL(@sqlQueueIds,'-1'))

UPDATE mfc
SET SqlStatement = @sql
FROM mapFileCreator mfc
WHERE mapJobsID = @intJobID
	AND ProcessOrder = 1

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    

/******************************************************************  
  Clear WaitingOnEvent Flag  
*******************************************************************/   
  
SET  @varLogMsg = 'Clear WaitingOnEvent Flag'   
  
UPDATE mjq
SET WaitingOnEvent = 0,
	DataChangeDate = GETDATE(),
	AuditLogonID = 'sp_Event_ControlM_Daily'
FROM mapJobsQueue mjq
	INNER JOIN #tmpIDs t
		ON mjq.mapJobsQueueID = t.mapJobsQueueID

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    

DROP TABLE #tmpIDs
      
END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
