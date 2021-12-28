CREATE PROCEDURE stage.[Sys_ObjectLog_RetrieveScript]
	@ObjectId INT
AS
	SELECT 
		Script
	FROM 
		Sys_ObjectLog
	WHERE     
    ObjectId = @ObjectId

GO
dba.stagetodbo
go
