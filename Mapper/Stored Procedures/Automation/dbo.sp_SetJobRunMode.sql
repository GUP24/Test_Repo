CREATE procedure stage.sp_SetJobRunMode	@mapJobsID int,
						@mapJobsQueueID int,
						@DisableFTPStep Bit,
						@EditChecksOnly Bit

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		4/26/2004
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Get the Job Run Mode (edit checks or prod)
**
** MODIFICATION HISTORY:
*/

Declare @ProcessStep int

insert	into	mapProcessOrderHold
select	mapProcessOrderID, @mapJobsQueueID, ActiveProcess
from	mapProcessOrder
where	mapJobsID=@mapJobsID

if @EditChecksOnly=1
	Begin
		select	@ProcessStep=ProcessOrder
		from	mapProcessOrder
		where	mapJobsID=@mapJobsID
		and	mapFunctionsID = 2
		and	ProcessDescription LIKE '%edit checks%'

		update	mapProcessOrder
		set	ActiveProcess=0
		where	ProcessOrder>@ProcessStep
		and	mapJobsID=@mapJobsID
		and	mapFunctionsID Not In (5, 6)
	End
Else
	Begin
		select	@ProcessStep=Min(ProcessOrder)
		from	mapProcessOrder
		where	mapJobsID=@mapJobsID
		and	mapFunctionsID in (17, 19, 24, 25, 29)

		update	mapProcessOrder
		set	ActiveProcess=0
		where	ProcessOrder>=@ProcessStep
		and	mapJobsID=@mapJobsID
	End
if @DisableFTPStep=1
	Begin
		update	mapProcessOrder
		set	ActiveProcess=0
		where	mapJobsID=@mapJobsID
		and	mapFunctionsID In (17, 19, 24, 25, 29)
	End
END


go
dba.stagetodbo
go
