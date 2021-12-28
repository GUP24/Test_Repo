/******************************************************************************************
PROCEDURE NAME:	stp_ReportNameAndIDForAdmin
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
07/08/2002		Subhash			New Paramerter '@intGroupEmpID' and '@intGroupEmpFlag' added
								and modified the query
9/10/2009		Carlis			Combining reports and dataextracts
********************************************************************************************/
CREATE PROCEDURE stage.[stp_ReportNameAndIDForAdmin]
(
	@intEmployersID	INT,
	@intAdminID	INT,
	@intGroupEmpID  int,
	@intGroupEmpFlag int
)

AS

if (@intGroupEmpFlag = 1)
	set @intEmployersID = 0

SELECT	DISTINCT R.CustomSetupPageName, R.CustomSetupPageFlag, RD.ReportsID, RD.ReportName 
INTO	#Reports
FROM	ReportsDescriptions RD 
		Inner Join ReportsDescAdministrator RDA On RDA.ReportsID = RD.ReportsID 
			And RDA.GroupEmployerID = RD.GroupEmployerID 
			And RDA.EmployersID = RD.EmployersID 
		Inner Join Reports R on RD.ReportsID = R.ReportsID
WHERE	RDA.AdministrationID = @intAdminID And RDA.GroupEmployerID = @intGroupEmpID And RDA.EmployersID = @intEmployersID

INSERT	INTO #Reports
SELECT	'DataExtract/index.aspx',1,d.DataExtractsID,d.DataExtractName
FROM	DataExtractDescription d
		INNER JOIN DataExtractAdmin a ON d.DataExtractsID = a.DataExtractsID AND d.EmployersID = a.EmployersID
WHERE	a.AdministrationID = @intAdminID AND a.EmployersID = @intEmployersID

SELECT * FROM #Reports
Order by ReportName
