CREATE procedure [STAGE].[sp_get_Queued_Instances]        
(
	@intJobID int
)
AS      
      
/******************************************************************      
Purpose :	This Proc will return all instances of pending job runs
			for a specific job
			
Authors :	Jeremy Gannaway		06/09/2012

History	:  

	Jeremy Gannaway		07/20/2013
	-Added Hold column
	
	Jeremy Gannaway		12/02/2013		QC# 191540
	-Removed hardcoded statuses of 1 and 10
exec sp_get_Queued_Instances 1680
*******************************************************************/      

SELECT [mapJobsQueueID]
      ,[mapEmployersID]
      ,[mapJobsID]
      ,CONVERT(DATETIME, [ScheduledDate]) as [ScheduledDate]
      ,CONVERT(DATETIME, [ScheduledTime]) as [ScheduledTime]
      ,[mapJobsFrequencyTypeID]
      ,[Status]
      ,[ReSchedule]
      ,[TablesID]
      ,[Hold]
      ,[WaitingOnEvent]
      ,[mapEventID]      
      ,[DataChangeDate]
      ,[AuditLogonID]      
FROM mapJobsQueue
WHERE mapJobsID = @intJobID
	AND Status IN 
		(SELECT JobTriggerStatus FROM mapQueueMonitor WHERE Active = 1)

RETURN  
  
GO

EXEC DBA.StageToDBO

GO 
