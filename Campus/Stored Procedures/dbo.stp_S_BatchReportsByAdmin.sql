CREATE PROCEDURE stage.stp_S_BatchReportsByAdmin
	@AdministrationID int,
	@ReportsID int,
	@EmployersID int

AS

/********************************************************************************
FOR:			stp_S_BatchReportsByAdmin
DATE CREATED:	5/21/2009
AUTHOR: 		Carlis Knight
PURPOSE:		Get reports that are batched

DATE		MODIFIED BY	DESCRIPTION
3/19/2010	Carlis		Added EmployersID parameter
***********************************************************************************/

SET NOCOUNT ON

SELECT	COALESCE(ReportName,DataExtractName) AS ReportName, rl.* 
FROM	CampusReportsLog rl
		LEFT OUTER JOIN ReportsDescriptions rd ON rl.ReportsID = rd.ReportsID AND rl.EmployersID = rd.EmployersID
		LEFT OUTER JOIN DataExtractDescription ded ON rl.ReportsID = ded.DataExtractsID AND rl.EmployersID = ded.EmployersID
WHERE	AdministrationID = @AdministrationID
		AND rl.ReportsID = @ReportsID
		AND BatchReportStatus IN (1,2,4)
		AND RunDate > dateadd(mm,-1,getdate())
		AND rl.EmployersID = @EmployersID
ORDER BY RunDate DESC