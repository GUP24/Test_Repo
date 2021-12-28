CREATE procedure [STAGE].[sp_get_Queued_Jobs]        
(
	@intLookBackMinutes int = 10080,
	@intLookForwardMinutes int = 60,
	@intJobID int = NULL
)
AS      
      
/******************************************************************      
Purpose :	This Proc will return all active jobs that are queued including
			jobs that haven't finished/started up to @intLookBackMinutes
			in the past (default is 7 days)
			
Authors :	Jeremy Gannaway		04/23/2012

History	:

	Jeremy Gannaway		07/20/2013
	-Added Hold column to WHERE clause
	
	Jeremy Gannaway		10/29/2013
	-Modified default for @intLookBackMinutes to 7 days
	
	Jeremy Gannaway		12/02/2013		QC# 191540
	-Removed hardcoded values for Main and Plane Queues

exec sp_get_Queued_Jobs
*******************************************************************/      

IF(@intJobID IS NULL)
BEGIN
	SELECT 		
		jq.Name as QueueName, 
		mj.JobName, 
		mjq.mapJobsID as JobId,
		jq.JobTriggerStatus,
		CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime) as ScheduledDate,
		ft.Description as Frequency,
		mjq.ReSchedule as Reschedule,
		mjq.AuditLogonID as LogonID,
		CASE mjq.Status
			WHEN jq.JobTriggerStatus THEN 'Starts in ' + CONVERT(varchar, DATEDIFF(Minute, GETDATE(), CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime))) + ' min'
			WHEN jq.JobRunningStatus THEN 'Running' 
		END as Status,
		DATEDIFF(Minute, GETDATE(), CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime)) as StartsInMins,
		CASE mjq.Status
			WHEN jq.JobRunningStatus THEN CONVERT(BIT, 1)
			ELSE CONVERT(BIT, 0)
		END as Running
	FROM mapJobsQueue AS mjq      
		INNER JOIN mapJobs AS mj     
			ON mj.mapJobsID = mjq.mapJobsID
		INNER JOIN (SELECT Name, JobTriggerStatus, JobFailureStatus, JobRunningStatus, MaxConcurrentJobs, ~Paused as Active
					FROM mapQueueMonitor
					WHERE Active = 1) jq
			ON mjq.Status IN (jq.JobRunningStatus, jq.JobTriggerStatus)
		INNER JOIN mapJobsFrequencyType ft
			ON mjq.mapJobsFrequencyTypeID = ft.mapJobsFrequencyTypeID
	WHERE mj.ActiveJob = 1		
		AND DATEDIFF(Minute, GETDATE(), CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime)) BETWEEN -1*@intLookBackMinutes AND @intLookForwardMinutes
		AND mjq.Hold = 0
	ORDER BY CASE WHEN mjq.Status = jq.JobRunningStatus THEN 0 ELSE 1 END, StartsInMins, JobTriggerStatus
END
ELSE
BEGIN
	SELECT 		
		jq.Name as QueueName, 
		mj.JobName, 
		mjq.mapJobsID as JobId,
		jq.JobTriggerStatus,
		CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime) as ScheduledDate,
		ft.Description as Frequency,
		mjq.ReSchedule as Reschedule,
		mjq.AuditLogonID as LogonID,
		CASE mjq.Status
			WHEN jq.JobTriggerStatus THEN 'Starts in ' + CONVERT(varchar, DATEDIFF(Minute, GETDATE(), CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime))) + ' min'
			WHEN jq.JobRunningStatus THEN 'Running' 
		END as Status,
		DATEDIFF(Minute, GETDATE(), CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime)) as StartsInMins,
		CASE mjq.Status
			WHEN jq.JobRunningStatus THEN CONVERT(BIT, 1)
			ELSE CONVERT(BIT, 0)
		END as Running
	FROM mapJobsQueue AS mjq      
		INNER JOIN mapJobs AS mj     
			ON mj.mapJobsID = mjq.mapJobsID
		INNER JOIN (SELECT Name, JobTriggerStatus, JobFailureStatus, JobRunningStatus, MaxConcurrentJobs, ~Paused as Active
					FROM mapQueueMonitor
					WHERE Active = 1) jq
			ON mjq.Status IN (jq.JobRunningStatus, jq.JobTriggerStatus)
		INNER JOIN mapJobsFrequencyType ft
			ON mjq.mapJobsFrequencyTypeID = ft.mapJobsFrequencyTypeID
	WHERE mj.ActiveJob = 1		
		AND DATEDIFF(Minute, GETDATE(), CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime)) BETWEEN -1*@intLookBackMinutes AND @intLookForwardMinutes
		AND mjq.mapJobsID = @intJobID
		AND mjq.Hold = 0
	ORDER BY CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime)
END

RETURN  
  
GO

EXEC DBA.StageToDBO

GO 
