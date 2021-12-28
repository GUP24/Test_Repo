CREATE PROCEDURE stage.sp_get_Custom_Schedule_Dates

AS

/******************************************************************
Purpose : This Proc will return data from the mapJobsSendDate table

Inputs	:

Returns	:

Authors	: Jeremy Gannaway  12/11/2012

History	:

Notes	:

*******************************************************************/

SELECT mapJobsSendDateID, TablesID, CONVERT(DateTime, SendDate) as SendDate, SendFlag
FROM mapJobsSendDate     
ORDER BY CONVERT(DateTime, SendDate)

RETURN

GO

EXEC DBA.StageToDbo

GO
