

create procedure stage.[Sys_DeltaObjectLog_GetRoutineScript] @ObjectOwner varchar(100), @ObjectName varchar(1000) as

SELECT OBJECT_DEFINITION(OBJECT_ID(@ObjectName))


GO


dba.stagetodbo

go
