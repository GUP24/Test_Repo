CREATE PROCEDURE stage.sp_get_Stored_Procedure_Definition
(
	@varSpName varchar(255)
)

AS

/**********************************************************************
Purpose : This Proc will return the definition of the sp name passed in

Inputs	:

Returns	:

Authors	: Jeremy Gannaway	08/24/2014

History	:

Notes	:

**********************************************************************/

SELECT OBJECT_DEFINITION(OBJECT_ID(@varSpName))

RETURN

GO

EXEC DBA.StageToDbo

GO