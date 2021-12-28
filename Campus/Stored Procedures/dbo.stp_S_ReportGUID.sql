CREATE PROCEDURE STAGE.stp_S_ReportGUID
	@intReportsID int

AS
/********************************************************************************
FOR:		stp_S_ReportGUID
CAMPUS VERSION: 6.6
DATE CREATED:	[06/3/2005]
AUTHOR: 	Carlis Knight
PURPOSE:	Return the GUID for Crystal Reports processing

DATE		MODIFIED BY	DESCRIPTION
7/14/2008	Carlis		Adding AltReportGUID
***********************************************************************************/

SET NOCOUNT ON

If (SELECT db_name()) = 'Campus' and (SELECT @@SERVICENAME) = 'TIERA'
	SELECT	ReportGUID
	FROM	Reports
	WHERE	ReportsID = @intReportsID
Else
	SELECT	AltReportGUID
	FROM	Reports
	WHERE	ReportsID = @intReportsID
