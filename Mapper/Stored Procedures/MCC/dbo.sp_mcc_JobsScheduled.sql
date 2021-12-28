if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[sp_mcc_JobsScheduled]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_mcc_JobsScheduled]
GO

CREATE PROCEDURE [dbo].[sp_mcc_JobsScheduled]

AS

SET NOCOUNT ON


SELECT	
	me.EmployerName + ' [' + Cast(me.mapEmployersID as varchar) + '] ' as Employer,
	mj.JobName + ' [' + Cast(mj.mapJobsID as varchar) + '] ' as Job,	
	mjq.ScheduledDate,
	mjq.ScheduledTime,
	mjf.Description as Frequency,
	'Queued' as Status,
	mjq.ReSchedule,
	mj.Direction,
	ms.ServerName as Source,
	ms.DisplayName as SourceDesc,
	ms.DatabaseName as SourceDB,
	ms2.ServerName as Dest,
	ms2.DisplayName as DestDesc,
	ms2.DatabaseName as DestDB,
	mj.mapJobsID
FROM	mapJobsQueue mjq
INNER JOIN mapEmployers me on mjq.mapEmployersID = me.mapEmployersID
INNER JOIN mapJobs mj on mjq.mapJobsID = mj.mapJobsID
INNER JOIN mapJobsFrequencyType mjf on mjq.mapJobsFrequencyTypeID = mjf.mapJobsFrequencyTypeID
INNER JOIN mapServerAddresses ms on mj.SourceServerAddressID = ms.mapServerAddressesID
INNER JOIN mapServerAddresses ms2 on mj.DestServerAddressID = ms2.mapServerAddressesID
WHERE Status = 1
AND	mj.ActiveJob = 1
Order By Cast(ScheduledDate as datetime) ASC, cast(ScheduledTime as datetime) ASC,
     mjq.[mapEmployersID]  ASC


SET NOCOUNT OFF

GO



