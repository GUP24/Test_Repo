create procedure stage.Util_CopyArchiveHistoryTableFromProductionToRTWithNewJob @TableName varchar(1000), @OriginalMapJobID int, @NewMapJobID int as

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
	+ ' from mapperp.dbo.' + @TableName + ' where mapjobid = ' + convert(varchar,@OriginalMapJobID)
select @SelectRTSQL = '
select ' + @SelectColumnNamesExcludingIdentityColumns 
	+ ' from mapper_rt.dbo.' + @TableName + ' where mapjobid = ' + convert(varchar,@OriginalMapJobID)

select @DeleteRTSQL = '
delete from mapper_rt.dbo.' + @TableName + ' where mapjobid = ' + convert(varchar,@NewMapJobID)

select @InsertRTSQL = '
insert into mapper_rt.dbo.' + @TableName + ' 
select ' + @SelectColumnNamesExcludingIdentityColumns + ' 
from #RTTable
'


select @DeleteRTJobLog = '
delete
from mapper_rt.[dbo].[mapJobsLog]
where mapJobsID = ' + convert(varchar,@NewMapJobID) + '
and [mapFileLoadLogID] < 10000

'

select @InsertRTJobLog = '
INSERT INTO mapper_rt.[dbo].[mapJobsLog]
           ([mapJobsID]
           ,[RunID]
           ,[TestMode]
           ,[NextYearMode]
           ,[OutboundChangesOnly]
           ,[AuditMode]
           ,[SourceServerAddressID]
           ,[DestServerAddressID]
           ,[mapFileLoadLogID]
           ,[ProcessOrder]
           ,[mapFunctionsID]
           ,[ProcessDescription]
           ,[ErrorCode]
           ,[ErrorDescription]
           ,[Status]
           ,[TickCount]
           ,[DataChangeDate]
           ,[mapJobsQueueID])
SELECT ' + convert(varchar,@NewMapJobID) + '
      ,[RunID]
      ,[TestMode]
      ,[NextYearMode]
      ,[OutboundChangesOnly]
      ,[AuditMode]
      ,[SourceServerAddressID]
      ,[DestServerAddressID]
      ,#RunLogIDs.IdentityID
      ,[ProcessOrder]
      ,[mapFunctionsID]
      ,[ProcessDescription]
      ,[ErrorCode]
      ,[ErrorDescription]
      ,[Status]
      ,[TickCount]
      ,[DataChangeDate]
      ,[mapJobsQueueID]
  FROM mapperp.[dbo].[mapJobsLog]
	inner join #RunLogIDs
		on mapperp.[dbo].[mapJobsLog].[mapFileLoadLogID] = #RunLogIDs.mapJobRunLogID
  where mapjobsid = ' + convert(varchar,@OriginalMapJobID) + '
'


select @CreateRunLogIDsTable = '

create table #RunLogIDs
(
	IdentityID	int identity(1,1),
	mapJobRunLogID	int
)
'

select @InsertIntoRunLogIDsTable = '

insert into #RunLogIDs
select distinct mapFileLoadLogID
from mapperp.dbo.[mapJobsLog]
where mapjobsid = ' + convert(varchar,@OriginalMapJobID) + '
and mapFileLoadLogID is not null

union

select distinct mapJobRunLogID
from mapperp.dbo.ArchiveDataIOGenericFMLAHistory
where mapjobid = ' + convert(varchar,@OriginalMapJobID) + '
and mapJobRunLogID is not null

union

select distinct mapArchiveBeginLogID
from mapperp.dbo.ArchiveDataIOGenericFMLAHistory
where mapjobid = ' + convert(varchar,@OriginalMapJobID) + '
and mapArchiveBeginLogID is not null

union

select distinct mapArchiveEndLogID
from mapperp.dbo.ArchiveDataIOGenericFMLAHistory
where mapjobid = ' + convert(varchar,@OriginalMapJobID) + '
and mapArchiveEndLogID is not null

order by mapFileLoadLogID

create index ix_RunLogIDs_mapJobRunLogID on #RunLogIDs (mapJobRunLogID)
'

select @SelectTempProductionWithNewRunLogIDsSQL = '

select ' 
	+ replace(
		replace(
			replace(
				replace(
					replace(@SelectColumnNamesExcludingIdentityColumns, 'mapJobID',convert(varchar,@NewMapJobID))
				,'mapJobRunLogID','rCurrent.IdentityID')
			,'mapArchiveBeginLogID','rBegin.IdentityID')
		,'mapArchiveEndLogID','isnull(rEnd.IdentityID,-1)'),
	'mapArchiveDeleteLogID','rDelete.IdentityID') 
	
	+ ' from #ProductionTable  h
			left join #RunLogIDs rCurrent
				on h.mapJobRunLogID = rCurrent.mapJobRunLogID
			left join #RunLogIDs rBegin
				on h.mapArchiveBeginLogID = rBegin.mapJobRunLogID
			left join #RunLogIDs rEnd
				on h.mapArchiveEndLogID = rEnd.mapJobRunLogID
			left join #RunLogIDs rDelete
				on h.mapArchiveDeleteLogID = rDelete.mapJobRunLogID
			where h.mapjobid = ' + convert(varchar,@OriginalMapJobID) + '
			and h.mapJobRunLogID = @currentmapJobRunLogID
			'

select @SelectTempRTSQL = 'select ' + @SelectColumnNamesExcludingIdentityColumns + ' from #RTTable'



declare @sql varchar(max) = '

begin transaction

' + @CreateRunLogIDsTable + ' ' + @InsertIntoRunLogIDsTable + ' ' + @DeleteRTSQL + '

declare @IndexID int
declare @maxIndexID int
declare @currentmapJobRunLogID int

select *
into #ProductionTable from mapperp.[dbo].' + @TableName + ' 
where mapjobid = ' + convert(varchar,@OriginalMapJobID) + '

select top 0 *
into #RTTable from mapperp.[dbo].' + @TableName + ' 
where mapjobid = ' + convert(varchar,@OriginalMapJobID) + '

select *
from #RunLogIDs




select @indexID = 1

select @maxIndexID = max(IdentityID)
from #RunLogIDs


while @IndexID <= @maxIndexID
begin

	select @currentmapJobRunLogID = mapJobRunLogID
	from #RunLogIDs
	where IdentityID = @IndexID

	insert into #RTTable 
	' + @SelectTempProductionWithNewRunLogIDsSQL + '

	select @indexID = @indexID + 1
end

' + @InsertRTSQL + ' 

' + @DeleteRTJobLog + ' 

' + @InsertRTJobLog + ' 

--select count(*)
--from #ProductionTable



--select top 50 *
--from #RTTable

--select *
--from #RunLogIDs

drop table #ProductionTable
drop table #RTTable
drop table #RunLogIDs

commit transaction

'

--print @sql

exec (@sql)

go

dba.stagetodbo

go

