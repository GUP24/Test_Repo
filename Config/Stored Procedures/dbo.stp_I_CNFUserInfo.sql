SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_CNFUserInfo    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_CNFUserInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_CNFUserInfo]
GO


/****** Object:  Stored Procedure dbo.stp_I_CNFUserInfo    Script Date: 05/01/2002 3:06:56 PM ******/

Create Procedure stp_I_CNFUserInfo
	@CNFUserInfoID int = NULL,
	@CNFFirstName varchar(50),
	@CNFLastName varchar(50),
	@CNFMiddleName varchar(50) = NULL,
	@CNFEmail varchar(50) = NULL,
	@CNFTerminationDate  smalldatetime = NULL,
	@CNFLogonID int = NULL,
	@CNFUserName varchar(50),
	@CNFClientUserFlag tinyint = 0,
	@CNFGroupID int,
	@CNFPassword varchar(50),
	@CNFLogonRolesID int  = NULL,
	@CNFRolesID int,
	@AuditLogonID int,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/7/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts data in the CNF_UserInfo table

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare	@CNFUserInfoID int 
Declare	@CNFFirstName varchar(50)
Declare	@CNFLastName varchar(50)
Declare	@CNFMiddleName varchar(50)
Declare	@CNFEmail varchar(50) 
Declare	@CNFTerminationDate  smalldatetime
Declare	@CNFLogonID int 
Declare	@CNFUserName varchar(50)
Declare	@CNFClientUserFlag tinyint
Declare	@CNFGroupID int
Declare	@CNFPassword varchar(50)
Declare	@CNFLogonRolesID int  
Declare	@CNFRolesID int
Declare	@AuditLogonID int
Declare	@ReturnCode int 
Declare	@NewID int 

Set @CNFFirstName = "Tester"
Set @CNFLastName = "Config"
Set @CNFUserName = "tconfig"
Set @CNFPassword = "tested"
Set @CNFClientUserFlag = 0
Set @CNFGroupID = 1
Set @CNFRolesID = 4
Set @AuditLogonID = 3333

End Test Variable Definition **/
Declare @cmd varchar(500)
Declare @Str1 varchar(50)
Declare @NewUserInfoID int
Declare @NewLogonID int
Declare @Password varbinary(255)
Declare @TransactionName varchar(50)

Set @Str1 = 'Null'
Set @TransactionName = object_name(@@ProcID)

BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	Select @NewUserInfoID = isnull(max(CNFUserInfoID),0) + 1 from CNF_UserInfo

--	Select @NewUserInfoID
	If Not Exists (Select * from CNF_Logon Where CNFUserName = ltrim(@CNFUserName))
		BEGIN
			BEGIN TRANSACTION @TransactionName
		
			Set @cmd = 'Insert into CNF_UserInfo(CNFUserInfoID,CNFFirstName,CNFMiddleName,
			CNFLastName,CNFEmail,CNFTerminationDate,AuditLogonID)	Values('+ltrim(@NewUserInfoID)+',
			"'+ltrim(@CNFFirstName)+'",'+isnull('"'+ltrim(@CNFMiddleName)+'"',@Str1)+',"'+ltrim(@CNFLastName)+'",
			'+isnull('"'+ltrim(@CNFEmail)+'"',@Str1)+','+isnull('"'+ltrim(@CNFTerminationDate)+'"',@Str1)+','+ltrim(@AuditLogonID)+')'

--				print @cmd
			Exec (@cmd)
			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

				Set @cmd = ""

				Select @NewLogonID = isnull(max(CNFLogonID),0) + 1 from CNF_Logon

				If @CNFRolesID = 4
					Set @CNFClientUserFlag = 1
				Else
					Set @CNFClientUserFlag = 0

				Set @cmd = 'Insert into CNF_Logon(CNFLogonID,CNFUserName,CNFUserInfoID,CNFClientUserFlag,
				CNFGroupID,CNFFirstLogon,AuditLogonID)	Values('+ltrim(@NewLogonID)+',"'+ltrim(@CNFUserName)+'",
				'+ltrim(@NewUserInfoID)+','+isnull(ltrim(str(@CNFClientUserFlag)),0)+','+ltrim(@CNFGroupID)+',0,	'+ltrim(@AuditLogonID)+')'
--				print @cmd
				Exec (@cmd)
				If @@Error != 0  OR @@RowCount <= 0 
					GOTO RollbackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction

				Set @cmd = ""

				Update CNF_Logon
					Set CNFePassword = convert(varbinary(255),pwdencrypt(@CNFPassword))
				Where CNFLogonID = ltrim(@NewLogonID)

				Set @cmd = 'Insert into CNF_LogonRoles(CNFLogonRolesID,CNFLogonID,CNFRolesID,AuditLogonID)
				Select isnull(max(CNFLogonRolesID),0) + 1,'+ltrim(@NewLogonID)+',	'+ltrim(@CNFRolesID)+','+ltrim(@AuditLogonID)+' 
				from CNF_LogonRoles '
--				print @cmd
				Exec (@cmd)
				If @@Error != 0  OR @@RowCount <= 0 
					GOTO RollbackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction

				Set @cmd = ""

				GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
		END

RollBackTransaction:
	if @@Trancount > 0
		ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	if @@Trancount > 0
		COMMIT TRANSACTION @TransactionName
	Set @ReturnCode = 0
	Set @NewID = @NewLogonID
ReturnResult:
	SET XACT_ABORT OFF
--	Select @ReturnCode
--	Select @NewID
END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

