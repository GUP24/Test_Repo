




CREATE procedure [dbo].[MEM_LuDetailTypeInsertByName]
	@DetailName varchar(100)
as

if (dbo.MEM_GetDetailTypeIDByName(@DetailName) = -1)
begin

	declare @_NextID int

	select @_NextID = isnull(MAX(DetailTypeID),0) + 1 from MEM_luDetailType
	
	exec MEM_luDetailTypeInsert @_NextID, @DetailName

end





go
dba.stagetodbo
go
