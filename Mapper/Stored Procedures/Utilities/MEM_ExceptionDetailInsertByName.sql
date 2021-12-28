



CREATE procedure [dbo].[MEM_ExceptionDetailInsertByName]

	@ExceptionID int
	,@DetailID int 
	,@DetailName varchar(100)
	,@DetailData varchar(500)
	,@SetID int = -1

as

declare @_DetailName varchar(100)
		,@_DetailTypeID as int
		

select @_DetailName = LTRIM(RTRIM(@DetailName))

select @_DetailTypeID = dbo.MEM_GetDetailTypeIDByName(@_DetailName)

if @_DetailTypeID = -1
begin

	exec dbo.MEM_luDetailTypeInsertByName @_DetailName
	select @_DetailTypeID = dbo.MEM_GetDetailTypeIDByName(@_DetailName)
	
end

exec dbo.MEM_ExceptionDetailInsert @ExceptionID, @DetailID, @_DetailTypeID, @DetailData, @SetID




go
dba.stagetodbo
go
