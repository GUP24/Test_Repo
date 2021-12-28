CREATE PROCEDURE  stage.sp_get_mapFieldConfig
	@intConfigID	int,
	@vcTableName	varchar(30)

/******************************************************************
Purpose :   This stored procedure will return all rows from mapFieldConfig for a ConfigID

Inputs  :		@intConfigID	configuration id

Returns :   	record set

Authors :	Hung Bui	Created		07/30/2001
*******************************************************************/

AS

SET NOCOUNT ON

SELECT 	*

FROM		mapFieldConfig

WHERE	ConfigID = @intConfigID
AND		TableName = @vcTableName

RETURN


go
dba.stagetodbo
go
