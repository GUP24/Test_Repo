CREATE procedure [STAGE].[sp_get_Queue_Monitor_Jobs_Scheduled_To_Run]        
(
	@intMinutesInFuture int	
)
AS      
      
/******************************************************************      
Purpose :	This Proc will return all active jobs that are scheduled
			@intMinutesInFuture            
Authors :	Jeremy Gannaway		08/22/2011      
History:       

exec  sp_get_Queue_Monitor_Jobs_To_Run       
*******************************************************************/      
      
SELECT    
	mjq.mapJobsQueueID,  
	mjq.mapEmployersID,  
	mjq.mapJobsID,  
	CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime) as ScheduledDate,   
	mjq.mapJobsFrequencyTypeID,  
	mjq.Status,  
	mjq.ReSchedule,  
	mjq.TablesID,
	mj.JobName,  
	mj.Direction,
	DateDiff(Minute, GetDate(), CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime)) as StartsIn
FROM mapJobsQueue AS mjq      
	INNER JOIN mapJobs AS mj     
		ON mj.mapJobsID = mjq.mapJobsID
	INNER JOIN mapQueueMonitor mq
		ON mq.JobTriggerStatus = mjq.Status
WHERE mj.ActiveJob = 1  
	AND mq.Active = 1
	AND CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime) >= DateAdd(MINUTE, @intMinutesInFuture, GetDate())
ORDER BY      
	4
  
RETURN  
  
GO

EXEC DBA.StageToDBO

GO 