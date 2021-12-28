create procedure stage.[Sys_DeltaObjectLog_GetListOfFunctions] as

Select SPECIFIC_SCHEMA as ObjectOwner, SPECIFIC_NAME as ObjectName, ROUTINE_DEFINITION
From Information_Schema.Routines
WHERE ROUTINE_TYPE = 'FUNCTION'


GO


dba.stagetodbo

go
