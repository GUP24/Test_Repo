
Create procedure [dbo].[MEM_LuDetailTypeSelectAllBySystem]
	@SystemID int
as

select * 
from dbo.MEM_LuDetailType 
where DetailTypeID in (Select Distinct DetailTypeID from MEM_ViewExceptionDetail where SystemID = @SystemID)



go
dba.stagetodbo
go
