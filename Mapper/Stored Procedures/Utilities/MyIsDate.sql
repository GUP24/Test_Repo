CREATE FUNCTION [dbo].[MyIsDate] (@varDate varchar(500))  
RETURNS int AS  
BEGIN 
DECLARE @ret  int

IF ISDATE(@varDate) = 1
	set @ret = 1
ELSE
	set @ret = 0

RETURN @ret
END

go
dba.stagetodbo
go
