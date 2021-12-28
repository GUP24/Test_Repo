SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmailCustomTextList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmailCustomTextList]
GO

Create Procedure stp_S_EmailCustomTextList
	@EmailTemplateID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/15/2003
	Created By		: Yogesh
	Description		: This Procedure reutrns the list of Messages that are configured for the Email

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

Declare @EmailTemplateID int
Declare @EmployersID int
Declare @CNFServerInfoID int 
Set @EmailTemplateID = 
Set @EmployersID  = 
Set @CNFServerInfoID = 

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = ' Select EmailText from '+ltrim(@CampDBName)+'.dbo.EmailTemplateText where EmailTemplateID = '+ltrim(@EmailTemplateID)+'
	  Order By OrderNum '
	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_EmailCustomTextList to configuser
GO
