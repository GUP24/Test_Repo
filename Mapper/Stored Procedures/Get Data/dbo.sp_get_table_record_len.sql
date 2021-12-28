CREATE PROCEDURE  stage.sp_get_table_record_len
	@vcTableName		varchar(30)

AS

SET NOCOUNT ON

DECLARE @iRecLen	int

SELECT	@iRecLen = SUM(ff.Length)
FROM		mapTables t
	inner join mapFieldFormats ff
		on t.mapTablesID = ff.mapTablesID
WHERE	t.TableName = 'BAFFInEmployees'

RETURN @iRecLen

go
dba.stagetodbo
go
