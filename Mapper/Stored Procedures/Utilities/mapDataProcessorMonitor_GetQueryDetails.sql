create procedure stage.mapDataProcessorMonitor_GetQueryDetails @intJobsID int, @BeginID int, @EndID int as

--declare @BeginID int = 5461978
--declare @EndID int = 5462004
--declare @intJobsID int = 5686

;with cte as
(
select mapDataProcessorMonitor.mapDataProcessorMonitorID , convert(varchar(max), mapDataProcessorMonitor.DataProcessorDetails) as QueryDetails
from mapDataProcessorMonitor
where @intJobsID = @intJobsID
and mapDataProcessorMonitorID = @BeginID

union all

select mapDataProcessorMonitor.mapDataProcessorMonitorID, convert(varchar(max),cte.QueryDetails + mapDataProcessorMonitor.DataProcessorDetails) as QueryDetails
from mapDataProcessorMonitor
	inner join cte
		on mapDataProcessorMonitor.mapDataProcessorMonitorID = cte.mapDataProcessorMonitorID + 1
where @intJobsID = @intJobsID
and mapDataProcessorMonitor.mapDataProcessorMonitorID <= @EndID


)

select QueryDetails
from cte
where mapDataProcessorMonitorID = @EndID


go
dba.stagetodbo
go
