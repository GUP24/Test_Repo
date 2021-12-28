create procedure stage.sp_insert_mapLogChanges 	(
													@intmapEmployersID		AS  int,
													@intmapJobsID			AS int,
													@intmapFileLoadLogID	AS int,
													@intTableID				AS int,
													@vcTableName			AS varchar(100),
													@vcFieldName			AS varchar(100),
													@vcCurrentFieldValue	AS varchar(255),
													@vcNewFieldValue		AS varchar(255)
													)
													


as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		05/16/2002
** AUTHOR: 				Hung Bui
** PURPOSE: 			To insert a record into mapLogChanges table
**
** MODIFICATION HISTORY
**
*/

set nocount on

INSERT	INTO mapLogChanges(mapEmployersID, mapJobsID, mapFileLoadLogID, TableID, TableName, FieldName, CurrentFieldValue, NewFieldValue)
VALUES(@intmapEmployersID, @intmapJobsID, @intmapFileLoadLogID, @intTableID, @vcTableName, @vcFieldName, @vcCurrentFieldValue, @vcNewFieldValue)

END


go
dba.stagetodbo
go
