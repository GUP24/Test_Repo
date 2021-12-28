CREATE PROCEDURE stage.sp_insert_Custom_Schedule_Table
(
	@Description varchar(50)
)
AS

/******************************************************************
Purpose : This Proc will insert a new row into mapScheduleTables

Inputs	: @Description - Description of the schedule table

Returns	: The TablesID that was inserted

Authors	: Jeremy Gannaway  12/15/2012

History	:

Notes	:

*******************************************************************/

DECLARE @intTablesID int = (SELECT MAX(TablesID) + 1 FROM mapScheduleTables)

INSERT INTO mapScheduleTables (TablesID, Description)
SELECT @intTablesID, @Description

SELECT @intTablesID

RETURN

GO

EXEC DBA.StageToDbo

GO
