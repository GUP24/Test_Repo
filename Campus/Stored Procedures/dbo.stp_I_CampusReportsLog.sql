CREATE PROCEDURE stage.stp_I_CampusReportsLog
	@intReportsID int, 
	@intAdministrationID int, 
	@intEmployersID int, 
	@strParameters varchar(4000),
	@intBatchReportStatus int = 0,
	@intDatabaseFlag int = 0,
	@strReportFile varchar(125) = null

AS

/********************************************************************************
FOR:		stp_I_CampusReportsLog
VERSION: 1.0
DATE CREATED:	11/8/2005
AUTHOR: 	Carlis Knight
PURPOSE:	Log entry for Campus Reports

DATE		MODIFIED BY	DESCRIPTION
5/21/2009	Carlis		Added columns for batch reporting
***********************************************************************************/

SET NOCOUNT ON

INSERT	INTO CampusReportsLog (ReportsID, AdministrationID, EmployersID, Parameters, BatchReportStatus, DatabaseFlag, ReportFile)
VALUES	(@intReportsID, @intAdministrationID, @intEmployersID, @strParameters, @intBatchReportStatus, @intDatabaseFlag, @strReportFile)