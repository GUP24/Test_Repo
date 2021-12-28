CREATE procedure [Stage].sp_get_mapJobsLog		@mapJobsID	int,
							@RunDate	varchar(20) = Null

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		03/25/2004
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Get records from sp_get_mapJobsLog table.
**
** MODIFICATION HISTORY:
*/

If @RunDate Is Null
	Begin
	SELECT		*
	FROM		mapJobsLog
	WHERE		mapJobsID = @mapJobsID
	ORDER BY	RunID, ProcessOrder
	End
Else
	Begin
	SELECT		*
	FROM		mapJobsLog
	WHERE		mapJobsID = @mapJobsID
	And		DataChangeDate between @RunDate + ' 00:00:00' and @RunDate + ' 23:59:59' 
	ORDER BY	RunID, ProcessOrder
	End
END
GO
EXEC dba.StageToDBO
GO