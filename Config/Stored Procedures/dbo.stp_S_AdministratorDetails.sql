SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_AdministratorDetails    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AdministratorDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AdministratorDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_AdministratorDetails    Script Date: 05/01/2002 3:08:16 PM ******/
Create Procedure stp_S_AdministratorDetails
	@AdministrationID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/5/2002
	Created By			: Yogesh P
	Description			: This Procedure returns the details of an Administrator

	Modification Date	: 7/1/2002
	Modified By			: Yogesh P
	Description			: This modification is for Configure 4.5 compliance
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1200)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd = 'Select a.AdministrationID,a.eeAdminRoleGroupID,eeadrg.AdminRoleGroupName,
		a.LogonID,a.UserName,a.FirstName,a.MiddleName,a.LastName,a.Email,a.TerminationDate,a.EnrollmentRecordChangeFlag,
		a.EmployerKey,a.AuditLogonID,a.DataChangeDate,a.AgentMasterKey,a.GroupEmployerID,ge.GroupEmployerName,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
					where CNFLogonID = a.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.Administration a  INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeAdminRoleGroup eeadrg
				ON a.eeAdminRoleGroupID = eeadrg.eeAdminRoleGroupID
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.GroupEmployer ge ON a.GroupEmployerID = ge.GroupEmployerID
				where a.AdministrationID = '+ltrim(@AdministrationID)
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_AdministratorDetails to configuser
GO
 

