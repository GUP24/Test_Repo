SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmailTemplatesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmailTemplatesList]
GO

Create Procedure stp_S_EmailTemplatesList
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/14/2003
	Created By		: Yogesh 
	Description		: This Procedure returna a list of System defined email templates

	Modification Date	: 1/15/2003
	Modified By		: Yogesh
	Description		: This Procedure returns the list of Emails that are available in the System and whether they are configured for the Employer
	
	Modification Date	: 1/16/2003
	Modified By		: Yogesh
	Description		:  This procedure returns the MailReminderDay and a flag that indicates whether MailReminderDay can be configured for this Mail

	Modification Date	: 3/3/2003
	Modified By		: Yogesh
	Description		:	This Procedure has been modified to handle the new data model of Email Configuration
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @CNFServerInfoID int
Set @EmployersID = 4
Set @CNFServerInfoID  = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1200)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
/** 3/3/2003 START
	Set @cmd = ' Select eet.eeEmailTemplateID,ety.EmailTypeDescription as SysEmailName,et.EmailTemplateID,et.EmailTestFlag,
	Case isnull(et.EmployersID,0) When 0 Then 0 Else 1 End as IsConfigured,et.EmployersID,et.AuditLogonID,
	et.MailReminderDay,Case ety.eeEmailTypesID When 6 Then 1 When 7 Then 1 When 8 Then 1 Else 0 End as MailReminderFlag
	from '+ltrim(@CampDBName)+'.dbo.eeEmailTemplates eet INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEmailTypes ety
	ON eet.eeEmailTypesID = ety.eeEmailTypesID 
	LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.EmailTemplates et ON et.eeEmailTemplatesID  = eet.eeEmailTemplateID
	and et.EmployersID  = '+ltrim(@EmployersID)+'	Order By eet.eeEmailTemplateID'
**/

 Set @cmd = ' Select eety.eeEmailTypesID,eety.EmailTypeDescription as SysEmailName,et.EmailTemplateID,et.EmailTestFlag,
 Case isnull(et.EmployersID,0) When 0 Then 0 Else 1 End as IsConfigured,et.EmployersID,et.AuditLogonID,
	et.MailReminderDay,Case eety.eeEmailTypesID When 6 Then 1 When 7 Then 1 When 8 Then 1 Else 0 End as MailReminderFlag
	from '+ltrim(@CampDBName)+'.dbo.eeEmailTypes eety LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.EmailTemplates et 
	ON eety.eeEmailTypesID = et.eeEmailTypesID and et.EmployersID = '+ltrim(@EmployersID)+'
	Where eety.EmailTypeFlag != 1 Order By eety.EmailTypeDescription '
/** 3/3/2003 END **/	
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_EmailTemplatesList to configuser
GO
