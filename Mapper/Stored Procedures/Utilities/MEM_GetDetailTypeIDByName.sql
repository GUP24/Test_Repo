


CREATE FUNCTION [dbo].[MEM_GetDetailTypeIDByName]
(
@DetailName varchar(100)
)
RETURNS int
AS  

BEGIN 
	DECLARE	@iDetailTypeID int

	SELECT @iDetailTypeID = isnull(MAX(DetailTypeID),-1) from MEM_luDetailType where DetailName = @DetailName
	
	RETURN ( @iDetailTypeID )
END 






go
dba.stagetodbo
go
