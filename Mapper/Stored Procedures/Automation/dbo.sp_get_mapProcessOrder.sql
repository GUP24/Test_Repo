CREATE procedure [Stage].sp_get_mapProcessOrder
		@mapJobsID	int
as
BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		03/17/2002
** AUTHOR: 			Steven Cudd
** PURPOSE: 			The Process Order for a Job.
**
** MODIFICATION HISTORY:	
**
*/

	SELECT		*
	FROM		mapProcessOrder AS mpo
			INNER JOIN mapFunctions AS mf ON mpo.mapFunctionsID = mf.mapFunctionsID
	WHERE		mpo.mapJobsID = @mapJobsID
	ORDER BY	ProcessOrder

END
GO
EXEC dba.StageToDBO
GO