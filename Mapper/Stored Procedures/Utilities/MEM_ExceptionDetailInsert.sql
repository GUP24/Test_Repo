

CREATE procedure [dbo].[MEM_ExceptionDetailInsert]
	@ExceptionID int,
	@DetailID int,
	@DetailTypeID int,
	@DetailData varchar(2000),
	@SetID int
as

insert into MEM_ExceptionDetail (ExceptionID, DetailID, DetailTypeID, DetailData, SetID) 
	values (@ExceptionID, @DetailID, @DetailTypeID, @DetailData, @SetID)


go
dba.stagetodbo
go
