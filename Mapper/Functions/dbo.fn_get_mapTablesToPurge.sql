IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[fn_get_mapTablesToPurge]') AND type in (N'FN', N'IF', N'TF', N'FS', N'FT'))
DROP FUNCTION [dbo].[fn_get_mapTablesToPurge]
GO

Create Function dbo.fn_get_mapTablesToPurge
(
	@intJobID int	 
)
Returns
@tableNames Table
(
	mapTablesId int,
	TableName varchar(100),
	CustomTablesDefined bit
)
As
Begin

	Insert Into @tableNames (mapTablesId, TableName, CustomTablesDefined)
	Select Distinct mapTablesId, TableName, 0
	From mapTables mt (nolock)
	Inner Join information_schema.TABLES C  (nolock)
		On C.Table_name = mt.TableName
	Where	TableName Like 'DATAIO%'
		or	mapTableTypeID = 15
	Order By TableName

	Return
End
GO

