




CREATE FUNCTION [dbo].[MEM_GetNextDetailID]
(
@ExceptionID int
)
RETURNS int
AS  

BEGIN 
	DECLARE	@iDetailID int

	SELECT @iDetailID = isnull(MAX(DetailID),0) + 1 from MEM_ExceptionDetail where ExceptionID = @ExceptionID
	
	RETURN ( @iDetailID )
END 








go
dba.stagetodbo
go
