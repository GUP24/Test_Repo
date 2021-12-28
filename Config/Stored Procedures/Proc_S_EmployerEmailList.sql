SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployerEmailList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployerEmailList]
GO

Create Procedure stp_S_EmployerEmailList
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/9/2003
	Created By		: Yogesh P
	Description		: This procedure returns the list of Emails configured for the client

	Modification Date	: 1/16/2003
	Modified By		: Yogesh
	Description		: This procedure returns a list of emails configured for the Client
	
	Modification Date	: 3/3/2003
	Modified By		: Yogesh
	Description		: This stored procedure has been modified to remove references to the
	eeEmailTemplates table as it no longer exists in the Campus Database.
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	/** 3/3/2003 START
	Set @cmd =  ' Select et.EmailTemplateID,ety.EmailTypeDescription as SysEmailName  from '+ltrim(@CampDBName)+'.dbo.EmailTemplates et
	INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEmailTemplates eet ON et.eeEmailTemplatesID = eet.eeEmailTemplateID
	INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEmailTypes ety ON eet.eeEmailTypesID = ety.eeEmailTypesID
	Where et.EmployersID = '+ltrim(@EmployersID)+' Order By et.EmailTemplateID '
	**/
	
	Set @cmd = ' Select et.EmailTemplateID,ety.EmailTypeDescription as SysEmailName  from '+ltrim(@CampDBName)+'.dbo.EmailTemplates et
	INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEmailTypes ety ON et.eeEmailTypesID = ety.eeEmailTypesID	and et.EmployersID = '+ltrim(@EmployersID)+' 
	Order By ety.EmailTypeDescription '
	/** 3/3/2003 END **/
	
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_EmployerEmailList to configuser
GO
