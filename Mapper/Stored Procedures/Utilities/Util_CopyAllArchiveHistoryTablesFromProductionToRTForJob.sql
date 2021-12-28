create procedure stage.Util_CopyAllArchiveHistoryTablesFromProductionToRTForJob @mapJobID int as

set nocount on

DECLARE ArchiveHistoryTableCursor CURSOR
READ_ONLY
FOR 
select distinct mt.HistoryTableName
from mapJobsFileFormats jobsFileFormats
	inner join mapfileformats fileFormats
		on jobsFileFormats.mapFileFormatsID = fileFormats.mapFileFormatsID
	inner join mapFieldFormats fieldFormats
		on fieldFormats.mapFileFormatsID = fileFormats.mapFileFormatsID
	inner join mapTables mt
		on fieldFormats.mapTablesID = mt.mapTablesID
where jobsFileFormats.mapJobsID = @mapJobID
and mt.HistoryTableName is not null

DECLARE @HistoryTableName varchar(1000)
OPEN ArchiveHistoryTableCursor

FETCH NEXT FROM ArchiveHistoryTableCursor INTO @HistoryTableName
WHILE (@@fetch_status <> -1)
BEGIN
	IF (@@fetch_status <> -2)
	BEGIN
		exec dbo.Util_CopyArchiveHistoryTableFromProductionToRT @HistoryTableName, @mapJobID
	END
	FETCH NEXT FROM ArchiveHistoryTableCursor INTO @HistoryTableName
END

CLOSE ArchiveHistoryTableCursor
DEALLOCATE ArchiveHistoryTableCursor


go

dba.stagetodbo

go





