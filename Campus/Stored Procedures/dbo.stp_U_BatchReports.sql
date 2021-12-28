CREATE PROCEDURE stage.stp_U_BatchReports
	@CampusReportsLogID int,
	@BatchReportStatus int,
	@ReportFile varchar(125) = null

AS

/********************************************************************************
FOR:			stp_U_BatchReports
DATE CREATED:	5/21/2009
AUTHOR: 		Carlis Knight
PURPOSE:		Update reports after batch processing

DATE		MODIFIED BY	DESCRIPTION
***********************************************************************************/

SET NOCOUNT ON

UPDATE	CampusReportsLog 
SET		BatchReportStatus = @BatchReportStatus,
		ReportFile = CASE WHEN @ReportFile IS NULL THEN ReportFile ELSE @ReportFile END
WHERE	CampusReportsLogID = @CampusReportsLogID