
CREATE PROCEDURE [dbo].[GetAlltblRowsSize] (
  @dbname sysname = null
)
AS
  DECLARE @execstr nvarchar(255)
  SET NOCOUNT ON
  IF @dbname IS NULL SELECT @dbname = DB_NAME()
  SELECT @execstr = 'EXEC ' + @dbname + '..sp_MSforeachtable @command1="sp_spaceused ''?''"'
  EXEC(@execstr)

go
dba.stagetodbo
go
