SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_U_CNFUserInfo    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_CNFUserInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_CNFUserInfo]
GO


/****** Object:  Stored Procedure dbo.stp_U_CNFUserInfo    Script Date: 05/01/2002 3:09:17 PM ******/

Create Procedure dbo.stp_U_CNFUserInfo
	@CNFUserInfoID int,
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
	@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:4/7/2002
	Created By		: Yogesh P
	Description		: This procedure updates the UserInformation

	Modification Date	Modified By	Description	
	1/20/04			Subhash		#5783 ability to change the config passwords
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

Set @CNFUserInfoID = 6
Set @CNFFirstName = "Tested"
Set @CNFLastName = "Config"
Set @CNFLogonID = 6
Set @CNFUserName = "tconfig"
Set @CNFPassword = "tested"
Set @CNFClientUserFlag = 0
Set @CNFGroupID = 1
Set @CNFLogonRolesID = 6
Set @CNFRolesID = 3
Set @AuditLogonID = 3333

End Test Variable Definition **/


Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @TransactionName varchar(50)
Declare @FirstLogon tinyint

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @TransactionName = object_name(@@ProcID)
Set @FirstLogon = 1

If (ltrim(@CNFPassword) <> "" OR @CNFPassword IS NOT NULL)
begin

	If (Select pwdcompare(@CNFPassword, CNFePassword,0) From CNF_Logon Where CNFLogonID = ltrim(@CNFLogonID)) = 1
	begin
		Set @ReturnCode = 3
		return
	end
	Set @FirstLogon = 0
end	

BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	BEGIN TRANSACTION @TransactionName
	
		Set @cmd = 'Update CNF_UserInfo	Set	CNFFirstName = "'+ltrim(@CNFFirstName)+'",
		CNFMiddleName = '+isnull('"'+ltrim(@CNFMiddleName)+'"',@Str1)+',CNFLastName = "'+ltrim(@CNFLastName)+'",
		CNFEmail = '+isnull('"'+ltrim(@CNFEmail)+'"',@Str1)+',CNFTerminationDate = '+isnull('"'+ltrim(@CNFTerminationDate)+'"',@Str1)+',
		AuditLogonID  = '+ltrim(@AuditLogonID)+'		Where	CNFUserInfoID = '+ltrim(@CNFUserInfoID)
--			Print @cmd
		Exec (@cmd)

		If @@Error != 0 OR @@RowCount <= 0
			GOTO RollbackTransaction
		If (@cmd is Null) OR (@cmd = "")
			GOTO RollbackTransaction
			
		If @CNFRolesID = 4
			Set @CNFClientUserFlag = 1
		Else
			Set @CNFClientUserFlag = 0


		Set @cmd = 'Update CNF_Logon	Set	CNFClientUserFlag = '+isnull(ltrim(str(@CNFClientUserFlag)),0)+',
			CNFGroupID = '+ltrim(@CNFGroupID)+',	CNFUserName = "'+ltrim(@CNFUserName)+'",	
			CNFFirstLogon = '+ltrim(@FirstLogon)+',	AuditLogonID = '+ltrim(@AuditLogonID)+' 
			Where CNFLogonID = '+ltrim(@CNFLogonID)
		
--			Print @cmd
		Exec (@cmd)

		If @@Error != 0 OR @@RowCount <= 0
			GOTO RollbackTransaction
		If (@cmd is Null) OR (@cmd = "")
			GOTO RollbackTransaction

		If (ltrim(@CNFPassword) <> "" OR @CNFPassword IS NOT NULL) --#5783, SD
		begin
			Update CNF_Logon Set CNFePassword = convert(varbinary(255),pwdencrypt(@CNFPassword))
			Where CNFLogonID = @CNFLogonID
		end	


		Set @cmd = 'Update CNF_LogonRoles	Set	CNFRolesID = '+ltrim(@CNFRolesID)+',
		AuditLogonID = '+ltrim(@AuditLogonID)+'	Where CNFLogonRolesID = '+ltrim(@CNFLogonRolesID)
--			Print @cmd
		Exec (@cmd)

		If @@Error != 0 OR @@RowCount <= 0
			GOTO RollbackTransaction
		If (@cmd is Null) OR (@cmd = "")
			GOTO RollbackTransaction

		GOTO CommitandComplete
	
RollBackTransaction:
	If @@Trancount > 0
		ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	If @@Trancount > 0
		COMMIT TRANSACTION @TransactionName
	Set @ReturnCode = 0
	ReturnResult:
	SET XACT_ABORT OFF
--	Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

