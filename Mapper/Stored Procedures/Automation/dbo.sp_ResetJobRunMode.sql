CREATE procedure stage.sp_ResetJobRunMode		@mapJobsID int,
							@mapJobsQueueID int

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		4/26/2004
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Reset job run mode.
**
** MODIFICATION HISTORY:
*/

Declare @Direction varchar(8)

update	mjp
set	mjp.NextYearMode=mjrp.ExistingNextYearMode,
	mjp.TestMode=mjrp.ExistingTestMode
from	mapJobsPrefs mjp inner join mapJobsRunPrefs mjrp on mjp.mapJobsID = mjrp.mapJobsID
where	mjp.mapJobsID=@mapJobsID

select	@Direction=Direction
from	mapJobs
where	mapJobsID=@mapJobsID

if @Direction='IN'
	Begin
		update	mj
		set	DestServerAddressID=mjrp.ExistingServerAddress
		from	mapJobs mj inner join mapJobsRunPrefs mjrp on mj.mapJobsID = mjrp.mapJobsID
		where	mj.mapJobsID=@mapJobsID
	End
else
	Begin
		update	mj
		set	SourceServerAddressID=mjrp.ExistingServerAddress
		from	mapJobs mj inner join mapJobsRunPrefs mjrp on mj.mapJobsID = mjrp.mapJobsID
		where	mj.mapJobsID=@mapJobsID
	End

exec sp_ResetEditChecksOnly @mapJobsID, @mapJobsQueueID

END

go
dba.stagetodbo
go
