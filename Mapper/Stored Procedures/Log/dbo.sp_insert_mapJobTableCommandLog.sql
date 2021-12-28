CREATE procedure [STAGE].[sp_insert_mapJobTableCommandLog]
(
	@intJobID int,
	@intJobRunLogID int,
	@varSqlCommand varchar(20),
	@varSqlCommandSource varchar(250),	
	@varTableName varchar(200),	
	@intRecordsAffected int,
	@dtCommandStartTime datetime,
	@dtCommandEndTime datetime,	
	@varDescription varchar(250) = NULL
)
AS      

/****************************************************************************** 
Purpose :	This Proc will insert a record into the mapJobTableCommandLog table
Inputs	:	
Returns	:	None
Created	:	06/06/2014
History	:	

exec sp_insert_mapJobTableCommandLog
******************************************************************************/      
/*
INSERT INTO mapJobTableCommandLog
(
	mapJobID, 
	mapJobRunLogID,
	LogDescription,
	SqlCommand, 
	SqlCommandSource, 
	TableName, 
	RecordsAffected, 
	CommandStartTime, 
	CommandEndTime
)
SELECT 
	@intJobID,
	ISNULL(@intJobRunLogID, -1),
	@varDescription,
	@varSqlCommand,
	@varSqlCommandSource,
	@varTableName,
	@intRecordsAffected,
	@dtCommandStartTime,
	@dtCommandEndTime
*/

RETURN  
  
GO

EXEC DBA.StageToDBO

GO
