SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeEmailText]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeEmailText]
GO

Create Procedure stp_S_eeEmailText
	@EmailTemplateID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/9/2003
	Created By		: Yogesh 
	Description		: This procedure returns the text of the Email

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @eeEmailTemplateID int
Declare @CNFServerInfoID int
Set @eeEmailTemplateID = 1
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)


BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = ' Select EmailText  from '+ltrim(@CampDBName)+'.dbo.eeEmailTemplateText eett
	INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmailTemplates et ON et.eeEmailTypesID = eett.eeEmailTypesID
	Where et.EmailTemplateID= '+ltrim(@EmailTemplateID)+' Order By OrderNum '

	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_eeEmailText to configuser
GO
