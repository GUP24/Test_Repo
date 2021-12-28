create procedure stage.[Sys_DeltaObjectLog_GetListOfTables] as

select TABLE_SCHEMA as ObjectOwner, TABLE_NAME as ObjectName
From Information_Schema.TABLES
where TABLE_TYPE = 'BASE TABLE'


GO


dba.stagetodbo

go
