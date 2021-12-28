CREATE procedure stage.sp_get_mapJobsRunPrefs	@mapJobsID int,
							@mapJobsQueueID int

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		4/1/2004
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Get jobs run prefs.
**
** MODIFICATION HISTORY:	
*/

select	*
from	mapJobsRunPrefs
where	mapJobsID = @mapJobsID
and	mapJobsQueueID = @mapJobsQueueID

END


go
dba.stagetodbo
go
