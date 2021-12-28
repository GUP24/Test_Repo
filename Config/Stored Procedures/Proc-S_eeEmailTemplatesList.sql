SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeEmailTemplatesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeEmailTemplatesList]
GO

Create Procedure stp_S_eeEmailTemplatesList
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/9/2003
	Created By		: Yogesh 
	Description		: This procedure returns a lise of System defined email templates that can be customized

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @CNFServerInfoID int
Set @CNFServerInfoID =1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select eeet.eeEmailTemplateID,eeet.Subject as SysSubject,eeet.eeEmailTypesID,eety.EmailTypeDescription
		from '+ltrim(@CampDBName)+'.dbo.eeEmailTemplates eeet INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEmailTypes eety
		ON eeet.eeEmailTypesID = eety.eeEmailTypesID Order By eeet.Subject '
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_eeEmailTemplatesList to configuser
GO
