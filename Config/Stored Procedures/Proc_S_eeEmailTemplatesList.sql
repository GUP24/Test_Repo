SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmailTemplatesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmailTemplatesList]
GO

Create Procedure stp_S_EmailTemplatesList
	@EmployersID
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
	Description		: This Procedure returns the list of Emails that are available in the System and whether they are configued for the Employer
**/

/** Test Variable Definition
Declare @CNFServerInfoID int
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = ' Select eet.eeEmailTemplateID,ety.EmailTypeDescription,et.EmailTemplateID,et.EmailTestFlag,
	Case isnull(et.EmployersID,0) When 0 Then 0 Else 1 End as IsConfigured
	from '+ltrim(@CampDBName)+'.dbo.eeEmailTemplates eet INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEmailTypes ety
	ON eet.eeEmailTypesID = ety.eeEmailTypesID 
	LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.EmailTemplates et ON et.eeEmailTemplatesID  = eet.eeEmailTemplateID
	and et.EmployersID  = '+ltrim(@EmployersID)+'	Order By eet.eeEmailTemplateID'

	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_EmailTemplatesList to configuser
GO
