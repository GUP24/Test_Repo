CREATE procedure [Stage].sp_ResetEditChecksOnly	@mapJobsID int,
							@mapJobsQueueID int

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		4/1/2004
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Restore the process order to it's original state.
**
** MODIFICATION HISTORY:
*/

update	po
set	po.ActiveProcess=poh.OriginalValue
from	mapProcessOrder po inner join mapProcessOrderHold poh on po.mapProcessOrderID=poh.mapProcessOrderID
where	po.mapJobsID=@mapJobsID

delete
from	mapProcessOrderHold
where	mapJobsQueueID=@mapJobsQueueID

END
GO
EXEC dba.StageToDBO
GO