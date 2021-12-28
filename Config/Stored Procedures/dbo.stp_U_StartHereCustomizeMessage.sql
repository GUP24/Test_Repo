SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_StartHereCustomizeMessage    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_StartHereCustomizeMessage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_StartHereCustomizeMessage]
GO
/****** Object:  Stored Procedure dbo.stp_U_StartHereCustomizeMessage    Script Date: 05/01/2002 3:09:18 PM ******/
CREATE Procedure stp_U_StartHereCustomizeMessage
	@CustomizeMessageID int,
	@EmployersID int,
	@eeStartHereMessageID int,
	@CustomizeMessage varchar(500) = NULL,
	@EmployerKey varchar(30) = NULL,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/30/2002
	Created By			: Yogesh P
	Description			: This Procedure updates the Customize Messages for the Employer

	Modification Date	:
	Modified By			:
	Description			:
**/

/** Test Variable Definition
DECLARE	@CustomizeMessageID int
DECLARE	@EmployersID int
DECLARE	@eeStartHereMessageID int
DECLARE	@CustomizeMessage varchar(200) 
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int 

Set @CustomizeMessageID = 9
Set @EmployersID = 2
Set @eeStartHereMessageID = 1
Set @CustomizeMessage = "Tested"
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1


End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If (@CustomizeMessage is NULL) OR (@CustomizeMessage = "")
				BEGIN
					Set @cmd1 =N''+'Select @CustomizeMessage = DefaultMessage from '+ltrim(@CampDBName)+'.dbo.eeStartHereMessage
							Where eeStartHereMessageID = '+ltrim(@eeStartHereMessageID)
					Set @paramdef = N' @CustomizeMessaage varchar(200) Output '
					Exec sp_executesql @cmd1, @paramdef, @CustomizeMessage Output

					Set @cmd = ""	
					Set @paramdef = ""
					Set @cmd = ""
				END

			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.StartHereCustomizeMessage
			Set	CustomizeMessage = "'+ltrim(@CustomizeMessage)+'",EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
			AuditLogonID = '+ltrim(@AuditLogonID)+'	Where	CustomizeMessageID = '+ltrim(@CustomizeMessageID)+' 
			and EmployersID = '+ltrim(@EmployersID)+' and eeStartHereMessageID = '+ltrim(@eeStartHereMessageID)
			Exec (@cmd)
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
				
			GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

RollBackTransaction:
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
ReturnResult:
--	Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

