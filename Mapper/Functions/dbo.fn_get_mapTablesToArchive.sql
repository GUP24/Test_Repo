IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[fn_get_mapTablesToArchive]') AND type in (N'FN', N'IF', N'TF', N'FS', N'FT'))
DROP FUNCTION [dbo].[fn_get_mapTablesToArchive]
GO

Create Function dbo.fn_get_mapTablesToArchive
(
	@intJobID int	 
)
Returns
@tables Table
(
	-- Add the column definitions for the TABLE variable here
	mapTablesId INT, 
	TableName varchar(100), 
	ArchiveTableName varchar(100), 
	HistoryTableName varchar(100),
	TermedChangedFlag char(5),
	CustomTablesDefined bit
)
As
Begin
	Insert Into @tables (mapTablesId, TableName, ArchiveTableName, HistoryTableName, TermedChangedFlag, CustomTablesDefined)

	Select Distinct mt.mapTablesId, mt.TableName, mt.ArchiveTableName, mt.HistoryTableName, mjtc.TermedChangedFlag, 0
	From mapTables mt                                
	Inner Join information_schema.TABLES C
		On C.Table_name = mt.TableName
	Left JOIN mapJobsTrackChanges mjtc
		On	mt.mapTablesId = mjtc.mapTablesID 
		And	mjtc.mapJobsId = @intJobID
	Where	TableName LIKE 'DATAIO%'
		And	TableName NOT LIKE 'DataIO834%'
		And	TableName NOT LIKE 'DataIOESO%'
	Order By TableName

	Return
End
Go