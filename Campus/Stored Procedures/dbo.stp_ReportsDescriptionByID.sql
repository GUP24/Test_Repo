/******************************************************************************************
PROCEDURE NAME:	stp_ReportsDescriptionByID
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  -----------	------------------------------------------------------------
5/28/2009	Carlis		Add BatchFlag 
********************************************************************************************/
CREATE PROCEDURE stage.stp_ReportsDescriptionByID
	@intReportsID	INT,
	@intEmployersID	INT

AS

SET NOCOUNT ON

SELECT 	RD.*, Reports.ReportFileName, Reports.BatchFlag
FROM 	Reports 
		INNER JOIN ReportsDescriptions RD ON Reports.ReportsID = RD.ReportsID
WHERE	RD.ReportsID = @intReportsID
		AND RD.EmployersID = @intEmployersID