CREATE procedure [STAGE].[sp_get_Queue_Monitor_Jobs_To_Run]

AS

/******************************************************************
Purpose :	This Proc will return all the active jobs that are queued
			on a queue monitor that is active and unpaused and not
			waiting on an event.
			
Authors :	Jeremy Gannaway		08/22/2011

History	:	Jeremy Gannaway		01/12/2012
			-Modified to not return jobs where WaitingOnEvent is true.
			
			Jeremy Gannaway		05/01/2013
			-Limited the amount of jobs that are pulled back. This was 
			prompted by the large number of jobs scheduled very close
			together when SI Reports run.  This prevents the 
			JobQueueMonitorService from keeping a large number of jobs
			in memory and looping through them unnecessarily.
			
			  -> WHERE r <= MaxConcurrentJobs
			
			Jeremy Gannaway		07/20/2013
			-Added Hold column to WHERE clause

exec  sp_get_Queue_Monitor_Jobs_To_Run
*******************************************************************/

SELECT *
FROM
(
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
		mq.JobTriggerStatus,
		mq.JobRunningStatus,
		mq.JobFailureStatus,
		mq.MaxConcurrentJobs,
		ROW_NUMBER() Over (PARTITION BY JobTriggerStatus ORDER BY CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime)) as r
	FROM mapJobsQueue AS mjq
		INNER JOIN mapJobs AS mj
			ON mj.mapJobsID = mjq.mapJobsID
		INNER JOIN mapQueueMonitor mq
			ON mq.JobTriggerStatus = mjq.Status
	WHERE mj.ActiveJob = 1
		AND mq.Active = 1
		AND mq.Paused = 0
		AND mjq.Hold = 0
		AND ISNULL(mjq.WaitingOnEvent, 0) = 0	
		AND ISDATE(mjq.ScheduledDate) = 1
		AND ISDATE(mjq.ScheduledTime) = 1
		AND CONVERT(datetime, mjq.ScheduledDate) + CONVERT(datetime, mjq.ScheduledTime) <= GetDate()
) x
WHERE r <= MaxConcurrentJobs
ORDER BY ScheduledDate

RETURN

GO

EXEC DBA.StageToDBO

GO