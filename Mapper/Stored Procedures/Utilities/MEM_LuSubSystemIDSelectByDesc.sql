



CREATE procedure [dbo].[MEM_LuSubSystemIDSelectByDesc]

	@SystemID int,	
	@SubSystemDesc varchar(150)	

as

BEGIN

select SubSystemID from [dbo].[MEM_luSubSystem]
where SystemID = @SystemID and SubSystemDesc = @SubSystemDesc;

END



go
dba.stagetodbo
go
