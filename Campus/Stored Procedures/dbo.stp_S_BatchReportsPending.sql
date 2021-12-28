CREATE PROCEDURE stage.stp_S_BatchReportsPending

AS

/********************************************************************************
FOR:			stp_S_BatchReportsPending
DATE CREATED:	5/21/2009
AUTHOR: 		Carlis Knight
PURPOSE:		Get reports that are pending batch processing

DATE		MODIFIED BY	DESCRIPTION
***********************************************************************************/

SET NOCOUNT ON

SELECT	* 
FROM	CampusReportsLog 
WHERE	BatchReportStatus = 1
