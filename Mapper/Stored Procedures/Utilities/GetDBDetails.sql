CREATE PROCEDURE stage.GetDBDetails 

AS
BEGIN
set nocount on


/********************************************************************************************************************
Date		:	12/8/15
Author		:	Huse
Description	:	Used by Reports97

MODIFICATION – HISTORY
Date		Change Request	Developer		Description
								
*********************************************************************************************************************/
--------------------------------------------------------------
SELECT DISTINCT DbServer,DbName from dbo.Sys_ObjectLog 

END

go
dba.stagetodbo
go
