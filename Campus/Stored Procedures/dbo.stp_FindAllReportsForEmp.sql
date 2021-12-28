if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_FindAllReportsForEmp]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_FindAllReportsForEmp]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Report Management
CAMPUS VERSION: 4.5
DATE CREATED:	07/01/2002
AUTHOR: 	Subash
DESCRIPTION 	Will return all report admin can manage based on Employers or 
		group employers
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
********************************************************************************/

CREATE PROCEDURE dbo.stp_FindAllReportsForEmp

(
	@intAdmin Int,
	@intEmployersID Int,
	@intGroupEmployerID Int,
	@intGroupEmpFlag int
)
WITH ENCRYPTION
AS

Declare @strSQL varchar(2000)

Set @strSQL = "SELECT ReportsDescriptions.ReportName, ReportsDescriptions.ReportsID, CASE WHEN ReportsDescriptions.ReportsID IN " +
		"(SELECT ReportsDescAdministrator.ReportsID " +
     		"FROM ReportsDescAdministrator " +
     		"WHERE  AdministrationID = " + Str(@intAdmin) + " AND " +
		"EmployersID = " + Str(@intEmployersID) +
		") THEN '1' ELSE '0' END AS HaveAccess " + 
		"FROM ReportsDescriptions " +   			
		"INNER JOIN Reports on ReportsDescriptions.ReportsId = Reports.ReportsID " +  			
		"Where ReportsDescriptions.EmployersID = " + Str(@intEmployersID) + " and " +
		"Reports.GroupEmployerflag = " + str(@intGroupEmpFlag) + " and " +
		"ReportsDescriptions.GroupEmployerID = " + str(@intGroupEmployerID) 
exec (@StrSQL)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_FindAllReportsForEmp]  TO [eeCampus]
GO
