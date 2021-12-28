create PROCEDURE stage.[sp_get_Job_StopAndStartTimes]
(
	@intJobID int ,
	@intJobLogID int ,
	@StartDateTime datetime output ,
	@EndDateTime datetime output
)
AS

/******************************************************************
Purpose : This Proc will return start and end datetime's for a specific job and JobLogID.

Inputs	:

Returns	:

Authors	: Larry Huse 1/13/2016

History	:

Notes	:

*******************************************************************/

select @StartDateTime = min(DataChangeDate)
	,@EndDateTime = max(DataChangeDate)
from mapJobsLog
where mapJobsID = @intJobID
and mapFileLoadLogID = @intJobLogID


go
dba.stagetodbo
go
