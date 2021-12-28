CREATE PROCEDURE  stage.eeMapper.[sp_GetArchivedRunDate] (@intJobsID int)


AS

/*
declare @intJobsID int
select 	@intJobsID = 260
*/

set nocount on

declare @arch varchar(255),
	@sql varchar(8000)

-- Create temp table to hold mapFileLoadLogID's.
create table #temp (mapFileLoadLogID int)

-- Create cursor for Archive table names.
declare csr cursor fast_forward for
	SELECT 	DISTINCT ArchiveTableName
	FROM 	mapTables MT
	JOIN mapFieldFormats MFF 	
		ON MT.mapTablesID = MFF.mapTablesID
	WHERE 	mapFileFormatsID in
	(
		SELECT 	mapFileFormatsID
		FROM 	mapJobsFileFormats
		WHERE 	mapJobsID = @intJobsID
		AND 	[Active]=1
	)
	
-- Loop through cursor and collect mapFileLoadLogID's.
open csr
fetch next from csr into @arch
while @@fetch_status=0
begin
	if @arch is not null 
	begin
		set @sql = 'insert into #temp
				select distinct mapFileLoadLogID from ' + @arch + '
				where mapJobsID = ' + cast(@intJobsID as varchar) + '
				and mapFileLoadLogID not in (select * from #temp) '
		--print @sql
		exec (@sql)
	end
	fetch next from csr into @arch
end
close csr
deallocate csr

-- Select Final Results.
select mapFileLoadLogID, 'RunDate' = max(datachangedate)
from mapJobsLog 
where mapJobsID = @intJobsID
and mapFileLoadLogID in 
	(select * from #temp)
group by mapFileLoadLogID

drop table #temp



go
dba.stagetodbo
go
