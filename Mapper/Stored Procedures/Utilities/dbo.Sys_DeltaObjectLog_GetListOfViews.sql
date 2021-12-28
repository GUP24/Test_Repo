create procedure stage.[Sys_DeltaObjectLog_GetListOfViews] as

select TABLE_SCHEMA as ObjectOwner, TABLE_NAME as ObjectName
From Information_Schema.TABLES
where TABLE_TYPE = 'VIEW'


GO


dba.stagetodbo

go
