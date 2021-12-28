CREATE PROCEDURE stage.stp_S_BatchReportsPendingDelete

AS

/********************************************************************************
FOR:			stp_S_BatchReportsPendingDelete
DATE CREATED:	6/9/2009
AUTHOR: 		Carlis Knight
PURPOSE:		Get reports that are pending delete of the physical file

DATE		MODIFIED BY	DESCRIPTION
***********************************************************************************/

SET NOCOUNT ON

SELECT	* 
FROM	CampusReportsLog 
WHERE	BatchReportStatus = 3
		and len(ReportFile) > 0
