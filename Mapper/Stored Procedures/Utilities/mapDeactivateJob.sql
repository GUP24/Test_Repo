create procedure stage.mapDeactivateJob @intJobsID int as

set nocount on

delete
from mapJobsQueue
where mapjobsid = @intJobsID
and exists (select *
			from mapQueueMonitor
			where mapJobsQueue.Status = mapQueueMonitor.jobTriggerStatus)

update mapJobs
set ActiveJob = 0
where mapjobsid = @intJobsID

go

dba.stagetodbo
go

