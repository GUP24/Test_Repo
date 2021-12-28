CREATE PROCEDURE stage.sp_insert_mapBAFileMoverErrorLog
(
	@vcFileName VARCHAR(255),
	@vcSourcePath VARCHAR(1000),
	@vcDestinationPath VARCHAR(1000),
	@vcError VARCHAR(1000)
)
AS

/****************************************************************************** 
Purpose :	This Proc will insert a record into the mapBAFileMoverErrorLog table
Inputs	:	
Returns	:	None
Created	:	07/29/2014
History	:	

exec sp_Insert_mapBAFileMoverErrorLog
******************************************************************************/ 

INSERT INTO mapBAFileMoverErrorLog
(
	 FileName
	,SourcePath
	,DestinationPath
	,Error
	,DataChangeDate
)
SELECT
	 @vcFileName
	,@vcSourcePath
	,@vcDestinationPath
	,@vcError
	,GETDATE()

RETURN
	
GO

EXEC DBA.StageToDbo

GO