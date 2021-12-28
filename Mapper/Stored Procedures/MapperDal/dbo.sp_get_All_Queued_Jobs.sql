CREATE procedure [STAGE].[sp_get_All_Queued_Jobs]        

AS      
      
/******************************************************************      
Purpose :	This Proc will return all active jobs that are queued
			
Authors :	Jeremy Gannaway		11/12/2012

History	:   Jeremy Gannaway		07/20/2013
			-Added Hold to WHERE clause
			
			Jeremy Gannaway		12/02/2013		QC# 191540
			-Removed hardcoded values for main and plane queues

exec sp_get_All_Queued_Jobs
*******************************************************************/      

SELECT   
 mj.mapJobsID,
 '[' + B.mapBusinessAreaShortName + '] ' + me.EmployerName + ' [' + CONVERT(varchar, me.mapEmployersID) + ']' as Employer,  
 '[' + I.mapInterfaceTypeName + '] ' + mj.JobName + ' [' + CONVERT(varchar, mj.mapJobsID) + ']' as Job,   
 convert(date, mjq.ScheduledDate) as ScheduledDate,  
 convert(time, mjq.ScheduledTime) as ScheduledTime,  
 mjf.Description as Frequency,  
 mjq.ReSchedule,  
 CASE WHEN ISNULL(mjq.WaitingOnEvent, 0) = 1 THEN evt.Description END as WaitingOnEvent,
 --mj.Direction,  
 --ms.ServerName as Source,  
 --ms.DisplayName as SourceDesc,  
 --ms.DatabaseName as SourceDB,  
 --ms2.ServerName as Dest,  
 --ms2.DisplayName as DestDesc,  
 --ms2.DatabaseName as DestDB,   
 qs.Name as QueueName,
 qs.JobTriggerStatus as QID  
FROM mapJobsQueue mjq  
	INNER JOIN mapEmployers me 
		on mjq.mapEmployersID = me.mapEmployersID  	
	INNER JOIN mapJobs mj 
		on mjq.mapJobsID = mj.mapJobsID  
	INNER JOIN mapJobsFrequencyType mjf 
		on mjq.mapJobsFrequencyTypeID = mjf.mapJobsFrequencyTypeID  
	INNER JOIN mapServerAddresses ms 
		on mj.SourceServerAddressID = ms.mapServerAddressesID  
	INNER JOIN mapServerAddresses ms2 
		on mj.DestServerAddressID = ms2.mapServerAddressesID  
	INNER JOIN (SELECT Name, JobTriggerStatus
				FROM mapQueueMonitor  
				WHERE Active = 1) qs
		ON mjq.Status = qs.JobTriggerStatus
	LEFT JOIN mapInterfaceTypes I  
		ON ISNULL(mj.mapInterfaceTypeID, -1) = I.mapInterfaceTypeID  
	LEFT JOIN mapBusinessAreas B  
		ON I.mapBusinessAreaID= B.mapBusinessAreaID  
	LEFT JOIN mapEvent evt
		ON mjq.mapEventID = evt.mapEventID		
WHERE mj.ActiveJob = 1
	AND mjq.Hold = 0
ORDER BY CAST(ScheduledDate AS DateTime) ASC, CAST(ScheduledTime as DateTime) ASC,  
     mjq.[mapEmployersID]  ASC  

RETURN  
  
GO

EXEC DBA.StageToDBO

GO 
