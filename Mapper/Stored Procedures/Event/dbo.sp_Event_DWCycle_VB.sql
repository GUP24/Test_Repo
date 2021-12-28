CREATE PROCEDURE stage.sp_Event_DWCycle_VB    
(   
	@intClientID int, 
	@intJobID    int    
)    
    
AS    
    
/******************************************************************    
Purpose :	This Proc wil clear the WaitingOnEvent flag for jobs in 
			mapJobsQueue that have a mapEventID = 1 (VB Cycle). 
			This will trigger the job scheduler to run the jobs. 		
    
Authors	:	Jeremy Gannaway		01/14/2012		QC# 153138
    
History	:	Jeremy Gannaway		07/20/2012		
			-Explicitly listed columns for mapJobsQueue insert
			
			Jeremy Gannaway		03/25/2013
			-Modified to handle a Monday-Saturday cycle schedule
  
Notes	:	The VB Cycle Schedule is Monday-Saturday. Jobs scheduled 
			to run on VB CycleDate plus 1 day are clear to run. Jobs
			scheduled to run on Monday are clear to run	after the 
			Saturday cycle.
			
			*********** Special Handling For Daily Jobs ***********
			Because there is no Sunday cycle, we must modify the 
			jobs queue for daily jobs after the Saturday cycle: 
			
			-Set the reschedule flag for the Sunday run to 
			 false so we don't automatically schedule for Monday.
			 We don't want a Monday run scheduled with 
			 WaitingOnEvent set to true because it will never
			 get cleared since there's no Sunday cycle.
			-Insert a row for Monday with reschedule flag set to 
			 true, but WaitingOnEvent set to false. This will
			 allow the job to run and get rescheduled for Tuesday
			 automatically with WaitingOnEvent set to true.
			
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

SET @varSPName = 'sp_Event_DWCycle_VB'    
SET @intEventID = 1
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
	AuditLogonID = 'sp_Event_DWCycle_VB'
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

CREATE TABLE #tmpIDs
(
	mapJobsQueueID int NOT NULL,
	mapJobsFrequencyTypeID int NOT NULL
)

INSERT INTO #tmpIDs (mapJobsQueueID, mapJobsFrequencyTypeID)
SELECT mapJobsQueueID, mapJobsFrequencyTypeID
FROM mapJobsQueue mjq
WHERE WaitingOnEvent = 1
	AND mapEventID = @intEventID
	AND DATEDIFF(dd, @dtCurrentCycle, CONVERT(DATETIME, ScheduledDate)) = 1

--Get Monday jobs if it's the Saturday cycle
INSERT INTO #tmpIDs (mapJobsQueueID, mapJobsFrequencyTypeID)
SELECT mapJobsQueueID, mapJobsFrequencyTypeID
FROM mapJobsQueue mjq
WHERE WaitingOnEvent = 1
	AND mapEventID = @intEventID
	AND DATENAME(dw, @dtCurrentCycle) = 'Saturday'
	AND DATEDIFF(dd, @dtCurrentCycle, CONVERT(DATETIME, ScheduledDate)) = 2
	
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

--Include special handling jobs that will be scheduled on Monday
SELECT @sql = COALESCE(@sql + CHAR(13) + CHAR(10) + ' UNION ' + CHAR(13) + CHAR(10), '') 
	+ 'SELECT '''
	+ CONVERT(VARCHAR, mj.mapJobsID) + ''' , ''' 
	+ mj.JobName + ''' , ''' 
	+ CONVERT(VARCHAR, DATEADD(dd, 1, CONVERT(DATETIME, ScheduledDate)), 101) + ''' , ''' 
	+ mjq.ScheduledTime + ''' ' 
FROM mapJobsQueue mjq
	INNER JOIN #tmpIDs t
		ON mjq.mapJobsQueueID = t.mapJobsQueueID
	INNER JOIN mapJobs mj
		ON mjq.mapJobsID = mj.mapJobsID
WHERE DATENAME(dw, @dtCurrentCycle) = 'Saturday'	
	AND DATENAME(dw, CONVERT(DATETIME, mjq.ScheduledDate)) = 'Sunday'
	AND t.mapJobsFrequencyTypeID = 2
	AND mjq.Reschedule = 1
	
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
  Special Handling for Daily Jobs  
*******************************************************************/   
  
SET  @varLogMsg = 'Special Handling for Daily Jobs'   

IF ((SELECT COUNT(*) FROM #tmpIDs WHERE mapJobsFrequencyTypeID = 2) > 0
		AND
	 DATENAME(dw, @dtCurrentCycle) = 'Saturday')
BEGIN	
	--Schedule Monday runs with rescheduling on and WaitingOnEvent off
	INSERT INTO mapJobsQueue 
	(
		mapEmployersID, 
		mapJobsID, 
		ScheduledDate, 
		ScheduledTime, 
		mapJobsFrequencyTypeID, 
		Status, 
		Reschedule, 
		TablesID, 
		WaitingOnEvent, 
		mapEventID, 
		DataChangeDate, 
		AuditLogonID
	)
	SELECT 
		 mapemployersid																--mapEmployersID
		,mapJobsID																	--mapJobsID
		,CONVERT(VARCHAR, DATEADD(dd, 1, CONVERT(DATETIME, ScheduledDate)), 101)	--ScheduledDate
		,mjq.ScheduledTime															--ScheduledTime
		,2																			--Frequency
		,mjq.Status																	--Status
		,1																			--reschedule
		,mjq.TablesID																--tablesid
		,0																			--WaitingOnEvent
		,@intEventID																--mapEventID
		,GETDATE()																	--DataChangeDate
		,'sp_Event_DWCycle_VB'															--AuditLogonID		
	FROM mapJobsQueue mjq 
		INNER JOIN #tmpIDs t
			ON mjq.mapJobsQueueID = t.mapJobsQueueID
	WHERE t.mapJobsFrequencyTypeID = 2
		AND mjq.Reschedule = 1
		AND DATENAME(dw, CONVERT(DATETIME, mjq.ScheduledDate)) = 'Sunday'	
		
	--Disable rescheduling for Sunday runs
	UPDATE mjq
	SET Reschedule = 0,
		DataChangeDate = GETDATE(),
		AuditLogonID = 'sp_Event_DWCycle_VB'
	FROM mapJobsQueue mjq 
		INNER JOIN #tmpIDs t
			ON mjq.mapJobsQueueID = t.mapJobsQueueID
	WHERE t.mapJobsFrequencyTypeID = 2
		AND mjq.Reschedule = 1
		AND DATENAME(dw, CONVERT(DATETIME, mjq.ScheduledDate)) = 'Sunday'
END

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
	AuditLogonID = 'sp_Event_DWCycle_VB'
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
