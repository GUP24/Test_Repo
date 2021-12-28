SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_M_BasicEmailConfig    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_BasicEmailConfig]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_BasicEmailConfig]
GO


/****** Object:  Stored Procedure dbo.stp_M_BasicEmailConfig    Script Date: 05/01/2002 3:10:10 PM ******/

--Creation Date: 	2/28/2002
--Created By:	Yevgeniy Belov
--Description:	modifies (inserts, updates, deletes) records in EmailTo table based on the passed flags

--Modified By:		Yevgeniy Belov
--Modification Date:	6/12/2002
--Description:		changed RETURN value to an OUTPUT param

--Modified By:		Yogesh
--Modification Date:	1/15/2003
--Description:		This Procedure now handles only the basic email configuration


--Modified By:		Yogesh
--Modification Date:	3/3/2003
--Description:		This Procedure has been modified to remove the references of eeEmailTemplates table as it
-- no longer exists in the Campus database.Also the Delete Code has got an additional delete of 
-- EmailTemplateParameters that handles the Parameters related to the specific Email Configuration

/************************************************************************************************************/


CREATE PROCEDURE [dbo].[stp_M_BasicEmailConfig] 
	@EmailTemplateID int = NULL,
	@EmployersID int,
	@eeEmailTypesID int,
	@EmailTestFlag tinyint = 0,
	@MailReminderDay int = 0,
	@AuditLogonID int,
	@IsConfigured tinyint = 0,
	@CNFServerInfoID int,
	@ReturnCode int Output


WITH ENCRYPTION
AS

DECLARE @CampDBName varchar(50)
DECLARE @cmd varchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @EmailCount int 
Declare @Subject varchar(50)

BEGIN
	SET NOCOUNT ON

	EXEC stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If (@CampDBName IS NULL)
		 BEGIN
			  SET @ReturnCode = 1
			  GOTO ReturnResult
		 END

		If (@EmailTemplateID is NULL OR @EmailTemplateID = 0) and @IsConfigured = 2
			BEGIN
				/** Checks whether this email is already configured for the client **/
				Set @cmd1 = N''+' Select @EmailCount= count(*) from '+ltrim(@CampDBName)+'.dbo.EmailTemplates Where eeEmailTypesID = '+ltrim(@eeEmailTypesID)+' and EmployersID = '+ltrim(@EmployersID)
				Set @paramdef = N' @EmailCount int Output '
				Exec sp_executesql @cmd1,@paramdef,@EmailCount Output

				If @EmailCount  > 0
					BEGIN
						Set @ReturnCode = 2
						GOTO ReturnResult
					END

				/** Generates a new EmailTemplateID for the to be inserted record **/					
				Set @cmd1 = N''+' Select @EmailTemplateID = isnull(max(EmailTemplateID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.EmailTemplates'
				Set @paramdef = N' @EmailTemplateID int Output '
				Exec sp_executesql @cmd1,@paramdef,@EmailTemplateID Output
				
				Set @cmd1 = N''+' Select @Subject = Subject from '+ltrim(@CampDBName)+'.dbo.eeEmailTypes Where eeEmailTypesID = '+ltrim(@eeEmailTypesID)
				Set @paramdef = N' @Subject varchar(50) Output '
				Exec sp_executesql @cmd1,@paramdef,@Subject Output
			END


	IF (@IsConfigured  = 2) 
		SET @cmd = 'INSERT INTO '+ltrim(@CampDBName)+'.dbo.EmailTemplates (EmailTemplateID, EmployersID,Subject,MailReminderDay, EmailTestFlag, AuditLogonID,eeEmailTypesID)' +
				' VALUES ('+ltrim(@EmailTemplateID)+','+ltrim(@EmployersID)+', "'+ltrim(@Subject)+'",'+isnull(ltrim(str(@MailReminderDay)),0)+','+isnull(ltrim(str(@EmailTestFlag)),0)+','+ltrim(@AuditLogonID)+','+ltrim(@eeEmailTypesID)+')'
	ELSE IF (@IsConfigured = 3)
		SET @cmd = 'UPDATE '+ltrim(@CampDBName)+'.dbo.EmailTemplates' +
		' Set MailReminderDay = '+isnull(ltrim(str(@MailReminderDay)),0)+', EmailTestFlag = '+isnull(ltrim(str(@EmailTestFlag)),0)+',
		 AuditLogonID = '+ltrim(@AuditLogonID)+'	 WHERE EmailTemplateID = '+ltrim(@EmailTemplateID)+' and EmployersID = '+ltrim(@EmployersID)
	ELSE IF (@IsConfigured = 4)
		BEGIN
			BEGIN TRANSACTION Delete_Email
			
			Set @cmd = ' If Exists( Select * from '+ltrim(@CampDBName)+'.dbo.EmailTemplateParameters Where EmailTemplateID = '+ltrim(@EmailTemplateID)+')
			Delete from '+ltrim(@CampDBNAme)+'.dbo.EmailTemplateParameters Where EmailTemplateID = '+ltrim(@EmailTemplateID)

			Exec (@cmd)

			If @@Error != 0
				GOTO RollbackTransaction

			Set @cmd = ' If Exists (Select * from '+ltrim(@CampDBName)+'.dbo.EmailTemplateText Where EmailTemplateID = '+ltrim(@EmailTemplateID)+')
			 Delete from '+ltrim(@CampDBName)+'.dbo.EmailTemplateText  Where EmailTemplateID = '+ltrim(@EmailTemplateID)

			Exec (@cmd)

			If @@Error != 0
				GOTO RollbackTransaction

			Set @cmd = 'DELETE FROM '+ltrim(@CampDBName)+'.dbo.EmailTemplates' +
					' WHERE EmailTemplateID = '+ltrim(@EmailTemplateID)+' and EmployersID = '+ltrim(@EmployersID)
		END 
	Else 
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END
	
	EXEC (@cmd)
	
	IF (@@ERROR <> 0)
		GOTO RollbackTransaction
		
	GOTO CommitandComplete
	
RollbackTransaction:
	If @@Trancount > 0
		Rollback Transaction Delete_Email
	Set @ReturnCode = 1
	GOTO ReturnResult
CommitandComplete:
	If @@TranCount > 0
		Commit Transaction Delete_Email
	Set @ReturnCode = 0
ReturnResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_M_BasicEmailConfig  to configuser
GO
 

