SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_EmployerEmail]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_EmployerEmail]
GO

Create Procedure stp_M_EmployerEmail
	@EmailTemplatesID int = NULL,
	@EmployersID int,
	@eeEmailTypesID int,
	@Subject varchar(50) = NULL,
	@ccRecipients varchar(255)  =Null,
	@bccRecipients varchar(255) = Null,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/14/2003
	Created By		: Yogesh
	Description		: This Procedure inserts\updates email configuration for the client

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare	@EmailTemplatesID int 
Declare	@EmployersID int
Declare	@eeEmailTemplatesID int
Declare	@Subject varchar(50) 
Declare	@ccRecipients varchar(255) 
Declare	@bccRecipients varchar(255)
Declare	@MainReminderDay int  
Declare	@EmailTestFlag tinyint 
Declare	@EmployerKey varhcar(30)
Declare	@AuditLogonID int
Declare	@CNFServerInfoID int

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @Str1 varchar(10)

Set @Str1 = 'Null'

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @CampDBName is not null and len(@CampDBName ) > 0
		BEGIN

			/** If Subject not provided then the default subject is assigned to the field **/	
			If @Subject is NULL or len(@Subject) = 0
				BEGIN
					Set @cmd1 = N''+' Select @Subject = Subject from '+ltrim(@CampDBName)+'.dbo.eeEmailTypes Where eeEmailTypesID = '+ltrim(@eeEmailTypesID)
					Set @paramdef = N' @Subject varchar(50) Output '
					Exec sp_executesql @cmd1,@paramdef,@Subject Output
				END

				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.EmailTemplates
				Set	Subject = "'+ltrim(@Subject)+'",ccRecipients = '+isnull('"'+ltrim(@ccRecipients)+'"',@Str1)+', 
				bccRecipients =  '+isnull('"'+ltrim(@bccRecipients)+'"',@Str1)+',EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
				AuditLogonID = '+ltrim(@AuditLogonID)+'	Where	EmailTemplateID = '+ltrim(@EmailTemplatesID)

			Exec (@cmd)

			If @@Error != 0
				GOTO RollbackTransaction

			GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

RollbackTransaction:
	Set @ReturnCode = 1
	GOTO ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
ReturnResult:	
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_M_EmployerEmail to configuser
GO
