CREATE procedure [Stage].sp_update_mapJobsRunPrefs(	@intmapJobsRunPrefsID	int,
							@intmapJobsQueueID	int
)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		3/30/2004
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Update a record into the mapJobsRunPrefs table.
**
** MODIFICATION HISTORY
**
*/

update	mapJobsRunPrefs
set	mapJobsQueueID = @intmapJobsQueueID
where	mapJobsRunPrefsID = @intmapJobsRunPrefsID

END
GO
EXEC dba.StageToDBO
GO

