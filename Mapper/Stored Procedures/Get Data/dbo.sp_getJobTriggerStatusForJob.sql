create procedure stage.sp_getJobTriggerStatusForJob @intJobsID int as

set nocount on

select i.JobTriggerStatus
from mapjobs j
	inner join mapInterfaceTypes i
		on j.mapInterfaceTypeID = i.mapInterfaceTypeID
where j.mapJobsID = @intJobsID

go

dba.stagetodbo
go



