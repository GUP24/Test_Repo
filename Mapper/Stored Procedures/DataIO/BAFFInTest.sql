CREATE FUNCTION [dbo].[BAFFInTest] ()
RETURNS Table AS  
 

RETURN SELECT	*
FROM		BAFFInEmployees
WHERE	FirstName like 'ro%'


go
dba.stagetodbo
go
