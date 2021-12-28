CREATE procedure [Stage].sp_SetEditChecksOnly	@mapJobsID int,
							@mapJobsQueueID int,
							@DisableFTPStep Bit

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		4/1/2004
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Get set the Process order for edit checks only and store the original state.
**
** MODIFICATION HISTORY:	
*/

Declare @ProcessStep int

insert	into	mapProcessOrderHold
select	mapProcessOrderID, @mapJobsQueueID, ActiveProcess
from	mapProcessOrder
where	mapJobsID=@mapJobsID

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

if @DisableFTPStep=1
	Begin
		update	mapProcessOrder
		set	ActiveProcess=0
		where	mapJobsID=@mapJobsID
		and	mapFunctionsID In (17, 19, 24, 25, 29)
	End
END
GO
EXEC dba.StageToDBO
GO