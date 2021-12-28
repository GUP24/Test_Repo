create procedure stage.Util_CopyArchiveHistoryTableFromFMLProductionToRT @TableName varchar(1000), @mapJobID int as

declare @SelectColumnNamesExcludingIdentityColumns varchar(max)
declare @SelectProductionSQL varchar(max)
declare @SelectRTSQL varchar(max)
declare @DeleteRTSQL varchar(max)
declare @InsertRTSQL varchar(max)
declare @SelectTempProductionWithNewRunLogIDsSQL varchar(max)
declare @SelectTempRTSQL varchar(max)
declare @CreateRunLogIDsTable varchar(max)
declare @InsertIntoRunLogIDsTable varchar(max)
declare @DeleteRTJobLog varchar(max)
declare @InsertRTJobLog varchar(max)

select @SelectColumnNamesExcludingIdentityColumns = coalesce(@SelectColumnNamesExcludingIdentityColumns + ', ', '') 
	+ COLUMN_NAME
from information_schema.columns
where table_name = @TableName
and columnproperty(object_id(table_schema+'.'+table_name),column_name,'IsIdentity') != 1

select @SelectProductionSQL = '
select ' + @SelectColumnNamesExcludingIdentityColumns 
	+ ' from mapperp.dbo.' + @TableName + ' where mapjobid = ' + convert(varchar,@mapjobid) + '
and maploaddate >= convert(varchar(10),getdate(),112)'

select @DeleteRTSQL = '
delete from mapper_rt.dbo.' + @TableName + ' where mapjobid = ' + convert(varchar,@mapjobid) + '
and maploaddate >= convert(varchar(10),getdate(),112)'

select @InsertRTSQL = '
insert into mapper_rt.dbo.' + @TableName + ' 
select ' + @SelectColumnNamesExcludingIdentityColumns + ' 
from #RTTable
'



declare @sql varchar(max) = '

begin transaction


select top 0 *
into #RTTable from mapperp.[dbo].' + @TableName + ' 
where mapjobid = ' + convert(varchar,@mapJobID) + '

' + @DeleteRTSQL + '

insert into #RTTable 
' + @SelectProductionSQL + '

' + @InsertRTSQL + ' 

drop table #RTTable

commit transaction

'


print @sql

go

dba.stagetodbo

go

