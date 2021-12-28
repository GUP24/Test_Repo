
create procedure stage.[Sys_DeltaObjectLog_GetListOfProcedures] as

Select SPECIFIC_SCHEMA as ObjectOwner, SPECIFIC_NAME as ObjectName
From Information_Schema.Routines isr
WHERE ROUTINE_TYPE = 'PROCEDURE'
and SPECIFIC_SCHEMA != 'dba'
and ObjectProperty (Object_Id (ISR.ROUTINE_NAME), 'IsMSShipped') = 0 and
        (
            select 
                major_id 
            from 
                sys.extended_properties 
            where 
                major_id = object_id(ISR.ROUTINE_NAME) and 
                minor_id = 0 and 
                class = 1 and 
                name = N'microsoft_database_tools_support'
        ) is null

GO


dba.stagetodbo

go
