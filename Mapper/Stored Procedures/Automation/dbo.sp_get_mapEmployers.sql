CREATE procedure [Stage].sp_get_mapEmployers

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		03/23/2002
** AUTHOR: 			Steven Cudd
** PURPOSE: 			Get a list of employers.
**
** MODIFICATION HISTORY:	
**
*/

	SELECT		*
	FROM		mapEmployers
	ORDER BY	EmployerName

END
GO
EXEC dba.StageToDBO
GO
