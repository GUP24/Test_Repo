SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_SubReportsList    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_SubReportsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_SubReportsList]
GO
/****** Object:  Stored Procedure dbo.stp_S_SubReportsList    Script Date: 05/01/2002 3:08:19 PM ******/
Create Procedure stp_S_SubReportsList
	@ReportsID int,
	@CNFServerInfoID int,
	@ParamID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: Yogesh P
	Description		: This Procedure a list of SubReports Defined for this Employer

	Modification Date	: 12/18/2002
	Modified By		: Yogesh P
	Description		: This Procedure does not join with ReportsDescriptions
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	
	If @ParamID  = 0  -- General Reports
	
	Set @cmd = 'Select sr.SubReportsID,sr.ReportsID,sr.SubReportName,sr.DataChangeDate,sr.AuditLogonID,
				r.ReportName,r.ReportDescription,sr.EmployerKey,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
			where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
			where CNFLogonID = sr.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.SubReports sr
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.Reports r On r.ReportsID = sr.ReportsID
			Where sr.ReportsID = '+ltrim(@ReportsID)+' Order By sr.DataChangeDate'
	Else If @ParamID = 1  -- Custom Reports
		Set @cmd = 'Select sr.SubReportsID,sr.ReportsID,sr.SubReportName,sr.DataChangeDate,sr.AuditLogonID,
		rd.ReportName,rd.ReportDescription,sr.EmployerKey,
		(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
		where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
		where CNFLogonID = sr.AuditlogonID)) as LastLogonName
		from '+ltrim(@CampDBName)+'.dbo.SubReports sr
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.ReportsDescriptions rd
		ON sr.ReportsID = rd.ReportsID 
		Where sr.ReportsID = '+ltrim(@ReportsID)+' Order By sr.DataChangeDate'
	
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

