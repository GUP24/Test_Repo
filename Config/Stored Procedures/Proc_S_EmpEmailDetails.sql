SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmpEmailDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmpEmailDetails]
GO

Create Procedure stp_S_EmpEmailDetails
	@EmailTemplatesID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/15/2003
	Created By		: Yogesh
	Description		: This procedure returns the details of a specific configured Email

	Modification Date	: 1/16/2003
	Modified By		: Yogesh
	Description		: This Procedure does not return the original set of fields. This list has been modified 
**/

/** Test Variable Definition
Declare  @EmailTemplateID int
Declare @EmployersID  int
Declare @CNFServerInfoID int

Set @EmailTemplateID = 12
Set @EmployersID = 4
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd =' Select et.EmailTemplateID,et.EmployersID,et.eeEmailTypesID,ety.EmailTypeDescription,
	 et.Subject,ety.Subject as SysSubject,et.ccRecipients,et.bccRecipients,et.DataChangeDate,
	 et.AuditLogonID,et.EmployerKey,
	 Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmailTemplateText Where EmailTemplateID = '+ltrim(@EmailTemplatesID)+')
	 When 0 Then 0 Else 1 End as CustomTextFlag,
	 (Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u INNER JOIN CNF_Logon l 
	 ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = et.AuditLogonID) as LastLogonName
	 from '+ltrim(@CampDBName)+'.dbo.EmailTemplates et  INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEmailTypes ety 
	 ON et.eeEmailTypesID = ety.eeEmailTypesID Where et.EmailTemplateID = '+ltrim(@EmailTemplatesID)

	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_EmpEmailDetails to configuser
GO
