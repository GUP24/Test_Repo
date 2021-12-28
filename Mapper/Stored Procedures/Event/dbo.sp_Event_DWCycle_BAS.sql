CREATE PROCEDURE stage.sp_Event_DWCycle_BAS    
(   
	@intClientID int, 
	@intJobID    int    
)    
    
AS    
    
/******************************************************************    
Purpose :	This Proc wil clear the WaitingOnEvent flag for jobs in 
			mapJobsQueue that have a mapEventID = 2 (BAS Cycle). 
			This will trigger the job scheduler to run the jobs. 		
    
Authors	:	Jeremy Gannaway  01/14/2012
    
History	:	
  
Notes	:	This BAS Cycle Schedule is Sunday-Saturday. Jobs 
			scheduled to run on BAS CycleDate plus 1 day are clear 
			to run.
			
			For Example, when the 1/13/2012 BAS Cycle completes, jobs 
			scheduled on 1/14/2012 are clear to run.    
*******************************************************************/    
    
DECLARE @intError			int    
DECLARE @varMessage			varchar(2000)    
DECLARE @varSPName			varchar(100)    
DECLARE @varLogMsg			varchar(255)    
DECLARE	@vcRegValue			varchar(255)

DECLARE @intJobRunLogID		int  
DECLARE @intTmpCount		int
DECLARE @intEventID			int

DECLARE @vcCurrentCycle		varchar(20)
DECLARE @dtCurrentCycle		datetime

SET @varSPName = 'sp_Event_DWCycle_BAS'    
SET @intEventId = 2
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
    
IF @@ERROR != 0     
  GOTO ERRORHANDLER

/******************************************************************  
  Update the CurrentBatchCycle Value   
*******************************************************************/   

SET  @varLogMsg = 'Update the CurrentBatchCycle Value' 

UPDATE Reg
SET Value = CONVERT(varchar, @dtCurrentCycle, 101),
	DataChangeDate = GETDATE(),
	AuditLogonID = 'sp_Event_DWCycle_BAS'
FROM mapJobsRegistry Reg
WHERE mapJobsID = @intJobID
	AND KeyValue = 'CurrentBatchCycle'

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
    
IF @@ERROR != 0     
  GOTO ERRORHANDLER   

/******************************************************************  
  Get mapJobsQueueIDs That Will Be Modified
*******************************************************************/   
  
SET  @varLogMsg = 'Get mapJobsQueueIDs That Will Be Modified'  

CREATE TABLE #tmpIDs (mapJobsQueueID int NOT NULL)

INSERT INTO #tmpIDs (mapJobsQueueID)
SELECT mapJobsQueueID
FROM mapJobsQueue mjq
WHERE WaitingOnEvent = 1
	AND mapEventID = @intEventID
	AND DATEDIFF(dd, @dtCurrentCycle, CONVERT(DATETIME, ScheduledDate)) = 1

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
    
IF @@ERROR != 0     
  GOTO ERRORHANDLER
  
/******************************************************************  
  Update mapFileCreator SQLStatement
  
  Create SQL query that selects the jobs that will have the 
  WaitingOnEvent flag cleared. Then insert into the SQLStatement 
  column in mapFileCreator. This will create a file containing the 
  jobs that were affected.
*******************************************************************/   
  
SET  @varLogMsg = 'Update mapFileCreator SQLStatement'    

DECLARE @sqlHeader VARCHAR(200), @sql VARCHAR(8000)
SET @sqlHeader = 'SELECT ''JobID'',''JobName'',''ScheduledDate'',''ScheduledTime'';'

SELECT @sql = COALESCE(@sql + CHAR(13) + CHAR(10) + ' UNION ' + CHAR(13) + CHAR(10), '') 
	+ 'SELECT '''
	+ CONVERT(VARCHAR, mj.mapJobsID) + ''' , ''' 
	+ mj.JobName + ''' , ''' 
	+ mjq.ScheduledDate + ''' , ''' 
	+ mjq.ScheduledTime + ''' ' 
FROM mapJobsQueue mjq
	INNER JOIN #tmpIDs t
		ON mjq.mapJobsQueueID = t.mapJobsQueueID
	INNER JOIN mapJobs mj
		ON mjq.mapJobsID = mj.mapJobsID

IF (@sql IS NOT NULL) 
	SET @sql = @sqlHeader + CHAR(13) + CHAR(10) + CHAR(13) + CHAR(10) + @sql
ELSE
	SET @sql = @sqlHeader

UPDATE mfc
SET SqlStatement = @sql
FROM mapFileCreator mfc
WHERE mapJobsID = @intJobID
	AND ProcessOrder = 1

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
    
IF @@ERROR != 0     
  GOTO ERRORHANDLER
  
/******************************************************************  
  Clear WaitingOnEvent Flag  
*******************************************************************/   
  
SET  @varLogMsg = 'Clear WaitingOnEvent Flag'   
  
UPDATE mjq
SET WaitingOnEvent = 0,
	DataChangeDate = GETDATE(),
	AuditLogonID = 'sp_Event_DWCycle_BAS'
FROM mapJobsQueue mjq
	INNER JOIN #tmpIDs t
		ON mjq.mapJobsQueueID = t.mapJobsQueueID

DROP TABLE #tmpIDs
    
EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
    
IF @@ERROR != 0     
  GOTO ERRORHANDLER
      
RETURN
    
ERRORHANDLER:    
	 --Get the SP Name    
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	    
	 -- Store the Error Message in the var    
	 SET @varMessage = 'Error - There was a problem with ' + @varLogMsg + '.' 
	    
	 --This will Raise the Error with the SP Name :: Error Message Set Above    
	 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
	 RAISERROR(@varMessage, 16, 1)    
	    
	 RETURN    

go
dba.stagetodbo
go
