SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportsDescriptionsDetails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ReportsDescriptionsDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ReportsDescriptionsDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_ReportsDescriptionsDetails    Script Date: 05/01/2002 3:08:19 PM ******/
CREATE Procedure stp_S_ReportsDescriptionsDetails
	@ReportsID int,
	@CNFServerInfoID int,
	@EmployersID int = 0
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of Reports Details

	Modification Date	: 12/12/2002
	Modified By		: Yogesh P
	Description		: This Procedure has been modified to return the General Reports List
**/

/** Test Variable Definition
Declare @ReportsID int
Declare @CNFServerInfoID int
Declare @EmployersID int
Set @EmployersID = 6
Set @ReportsID = 40
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2800)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @EmployersID is NOT NULL and @EmployersID > 0
			Set @cmd = 'Select rd.ReportsID,rd.EmployersID,rd.ReportName,r.ReportName as SysReportName,r.ReportFileName,r.ReportDefaultDescription as SysReportDescription,
			r.DefaultReportPageTitle as SysReportPageTitle,r.ReportSpecificEmployerID,rd.GroupEmployerID,ge.GroupEmployerName,
			rd.ReportPageTitle,rd.ReportDescription,rd.EmployerKey,rd.AuditLogonID,rd.DataChangeDate,
			Case r.ReportGenericSpecificFlag When 0 then Case r.GroupEmployerFlag When 0 then 0 When 1 then 2 End
			When 1 then 1 End AS CustomFlag,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 	where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
			where CNFLogonID = rd.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.ReportsDescriptions rd
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.Reports r ON r.ReportsID = rd.ReportsID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.GroupEmployer ge ON rd.GroupEmployerID = ge.GroupEmployerID Where rd.ReportsID = '+ltrim(@ReportsID)+'
			and ((rd.EmployersID = 0 and rd.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers WHere EmployersID = '+ltrim(@EmployersID)+')) OR
			(rd.EmployersID = '+ltrim(@EmployersID)+' and rd.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers WHere EmployersID = '+ltrim(@EmployersID)+')))'
	Else
		Set @cmd = 'Select r.ReportsID,SysReportName = NULL,r.ReportName,r.ReportFileName,r.ReportDefaultDescription as ReportDescription,
			r.DefaultReportPageTitle as ReportPageTitle,r.ReportSpecificEmployerID,GroupEmployerID = NULL,GroupEmployerName = NULL,
			SysReportPageTitle = NULL,SysReportDescription = NULL,EmployerKey = NULL,r.AuditLogonID,r.DataChangeDate,
			CustomFlag = 0,EmployersID = NULL,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 	where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
			where CNFLogonID = r.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.Reports r Where ReportsID = '+ltrim(@ReportsID)
		

	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ReportsDescriptionsDetails to configuser
GO
 
