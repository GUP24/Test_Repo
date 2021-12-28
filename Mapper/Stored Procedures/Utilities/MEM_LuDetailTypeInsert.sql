
Create procedure [dbo].[MEM_LuDetailTypeInsert]
	@DetailTypeID int,
	@DetailName varchar(100)
as

Insert into dbo.MEM_luDetailType (DetailTypeID, DetailName) values (@DetailTypeID, @DetailName)

go
dba.stagetodbo
go
