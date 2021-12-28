
create procedure [dbo].[MEM_ExceptionInsert]

	@SystemID int,
	@SubSystemID int,
	@OriginalDate datetime,
	@ExceptionID int output

as

BEGIN

insert into dbo.MEM_Exception (SystemID, SubSystemID, OriginalDate) 
	values (@SystemID, @SubSystemID, @OriginalDate)

select @ExceptionID = @@IDENTITY

END

go
dba.stagetodbo
go
