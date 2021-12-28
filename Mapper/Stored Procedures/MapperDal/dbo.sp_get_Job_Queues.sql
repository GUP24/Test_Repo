CREATE procedure [STAGE].[sp_get_Job_Queues]

AS      

/******************************************************************      
Purpose :	This Proc will return all active job queues
			
Authors :	Jeremy Gannaway		04/24/2012

History	:   Jeremy Gannaway		12/02/2013		QC# 191540
			-Remove hardcoded Main and Plane Queues

exec sp_get_Job_Queues
*******************************************************************/      

SELECT Name, JobTriggerStatus, JobFailureStatus, JobRunningStatus, MaxConcurrentJobs, ~Paused as Active
FROM mapQueueMonitor
WHERE Active = 1
ORDER BY JobTriggerStatus

RETURN  
  
GO

EXEC DBA.StageToDBO

GO
