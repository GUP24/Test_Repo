CREATE PROCEDURE stage.sp_get_mapJobsState
					(
					@intStatus int = 0
					)
AS

SET NOCOUNT ON

SELECT 
	CASE WHEN [ConfigValue] = 0 THEN 'Job Scheduler PAUSED' ELSE 'Job Scheduler ACTIVE' END
FROM
	mapJobsSchedulerConfig
WHERE
	[ConfigName] = 'Active'

SELECT
	me.EmployerName + ' [' + Cast(me.mapEmployersID as varchar) + '] ' as Employer,
	mj.JobName + ' [' + Cast(mj.mapJobsID as varchar) + '] ' as Job,	
	mjq.ScheduledDate,
	mjq.ScheduledTime,
	mjf.Description as Frequency,
	'Currently Running' as Status,
	mjq.ReSchedule,
	mj.Direction,
	ms.ServerName as Source,
	ms.DisplayName as SourceDesc,
	ms.DatabaseName as SourceDB,
	ms2.ServerName as Dest,
	ms2.DisplayName as DestDesc,
	ms2.DatabaseName as DestDB
FROM	mapJobsQueue mjq
INNER JOIN mapEmployers me on mjq.mapEmployersID = me.mapEmployersID
INNER JOIN mapJobs mj on mjq.mapJobsID = mj.mapJobsID
INNER JOIN mapJobsFrequencyType mjf on mjq.mapJobsFrequencyTypeID = mjf.mapJobsFrequencyTypeID
INNER JOIN mapServerAddresses ms on mj.SourceServerAddressID = ms.mapServerAddressesID
INNER JOIN mapServerAddresses ms2 on mj.DestServerAddressID = ms2.mapServerAddressesID
Where 	Status = 5
AND	mj.ActiveJob = 1
Order By Cast(ScheduledDate as datetime) ASC, cast(ScheduledTime as datetime) ASC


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
	ms2.DatabaseName as DestDB
FROM	mapJobsQueue mjq
INNER JOIN mapEmployers me on mjq.mapEmployersID = me.mapEmployersID
INNER JOIN mapJobs mj on mjq.mapJobsID = mj.mapJobsID
INNER JOIN mapJobsFrequencyType mjf on mjq.mapJobsFrequencyTypeID = mjf.mapJobsFrequencyTypeID
INNER JOIN mapServerAddresses ms on mj.SourceServerAddressID = ms.mapServerAddressesID
INNER JOIN mapServerAddresses ms2 on mj.DestServerAddressID = ms2.mapServerAddressesID
WHERE Status = 1
AND	mj.ActiveJob = 1
Order By Cast(ScheduledDate as datetime) ASC, cast(ScheduledTime as datetime) ASC

if (@intStatus <> 0)
BEGIN

SELECT	
	me.EmployerName + ' [' + Cast(me.mapEmployersID as varchar) + '] ' as Employer,
	mj.JobName + ' [' + Cast(mj.mapJobsID as varchar) + '] ' as Job,	
	mjq.ScheduledDate,
	mjq.ScheduledTime,
	mjf.Description as Frequency,
	mjq.Status as Status,
	mjq.ReSchedule,
	mj.Direction,
	ms.ServerName as Source,
	ms.DisplayName as SourceDesc,
	ms.DatabaseName as SourceDB,
	ms2.ServerName as Dest,
	ms2.DisplayName as DestDesc,
	ms2.DatabaseName as DestDB
FROM	mapJobsQueue mjq
INNER JOIN mapEmployers me on mjq.mapEmployersID = me.mapEmployersID
INNER JOIN mapJobs mj on mjq.mapJobsID = mj.mapJobsID
INNER JOIN mapJobsFrequencyType mjf on mjq.mapJobsFrequencyTypeID = mjf.mapJobsFrequencyTypeID
INNER JOIN mapServerAddresses ms on mj.SourceServerAddressID = ms.mapServerAddressesID
INNER JOIN mapServerAddresses ms2 on mj.DestServerAddressID = ms2.mapServerAddressesID
WHERE Status = @intStatus
AND	mj.ActiveJob = 1
Order By Cast(ScheduledDate as datetime) ASC, cast(ScheduledTime as datetime) ASC

END

SET NOCOUNT OFF




go
dba.stagetodbo
go
