CREATE proc [stage].[sp_create_HistoryTable]
(
	@varTable varchar(200),
	@varSchema varchar(20) = 'dbo',
	@bitPrintSql bit = 0
)

as

set nocount on

declare @varSqlTable varchar(max)
declare @varColumnDefs varchar(max)
declare @tab char(1) = char(9)
declare @crlf char(1) = char(13) + char(10)

set @varSqlTable = 'create table [$schema$].[$tablename$] ( $columns$ )'

select * into #tmp
from 
(
	select ordinal_position as pos,
		'[' + column_name + '] ' + 
		data_type +
		case data_type
			when 'sql_variant' then ''
			when 'text' then ''
			when 'ntext' then ''
			when 'decimal' then '(' + cast(numeric_precision as varchar) + ', ' + cast(numeric_scale as varchar) + ')'
			when 'numeric' then '(' + cast(numeric_precision as varchar) + ', ' + cast(numeric_scale as varchar) + ')'
			else coalesce('('+case when character_maximum_length = -1 then 'max' else cast(character_maximum_length as varchar) end +')','') 
		end + ' ' +
		case 
			when column_name in('DataChangeDate','AuditLogonID') then 'not'
			when is_nullable = 'No' then 'not' 
			else '' 
		end + ' null ' +
		case
			when column_default is not null and column_default not like '%create%'
			then 'default ' + column_default 
			else '' 
		end as columndef
	from information_schema.columns
	where table_name = @varTable
	union all
	select (select max(ordinal_position) + 1 from information_schema.columns where table_name = @varTable), 
		'[ActionFlag] char(1) not null'
) x

select @varColumnDefs = coalesce(@varColumnDefs+',' + @crlf ,'') + @tab + columndef
from #tmp
order by pos

set @varColumnDefs = @crlf + @varColumnDefs
set @varTable = @varTable + 'History'

set @varSqlTable = replace(@varSqlTable, '$schema$', @varSchema)
set @varSqlTable = replace(@varSqlTable, '$tablename$', @varTable)
set @varSqlTable = replace(@varSqlTable, '$columns$', @varColumnDefs)

if (@bitPrintSql = 1)
	print @varSqlTable
else
begin
	if exists (select * from sys.objects where object_id = object_id(@varSchema + '.' + @varTable) and type in (N'U'))
	begin
		exec ('drop table ' + @varSchema + '.' + @varTable)
	end
	
	exec (@varSqlTable)
end	

GO

EXEC DBA.STageToDBO

GO