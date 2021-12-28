CREATE PROCEDURE stage.sp_get_Schedule_Tables

AS

/******************************************************************
Purpose : This Proc will return data from the mapScheduleTables table

Inputs	:

Returns	:

Authors	: Jeremy Gannaway  12/16/2012

History	:

Notes	:

*******************************************************************/

SELECT *
FROM (	SELECT *
		FROM mapScheduleTables

		UNION

		SELECT -99, ' ' ) t
ORDER BY Description

RETURN

GO

EXEC DBA.StageToDbo

GO
