SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_Administration    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_Administration]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_Administration]
GO
/****** Object:  Stored Procedure dbo.stp_I_Administration    Script Date: 05/01/2002 3:06:55 PM ******/
CREATE Procedure stp_I_Administration
	@AdministrationID int = NULL,
	@GroupEmployerID int,	
	@eeAdminRoleGroupID int = 1,
	@LogonID int =  NULL,
	@UserName varchar(50) = NULL,
	@FirstName varchar(50) ,
	@LastName varchar(50),
	@MiddleName varchar(50) = NULL,
	@Email varchar(50) = NULL,
	@TerminationDate smalldatetime = NULL,
	@EmployerKey varchar(30) = NULL,
	@CNFServerInfoID int,
	@AuditLogonID int,
	@AdminLocationString varchar(6000) = NULL,
	@AgentMasterKey varchar(50) = NULL,
	@EnrollmentRecordFlag tinyint = 0,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/6/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts a new record in the Administration table

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@AdministrationID int 
DECLARE	@GroupEmployerID int
DECLARE	@eeAdminRoleGroupID int
DECLARE	@LogonID int
DECLARE	@UserName varchar(50) 
DECLARE	@FirstName varchar(50) 
DECLARE	@LastName varchar(50)
DECLARE	@MiddleName varchar(50) 
DECLARE	@Email varchar(50)
DECLARE	@TerminationDate smalldatetime
DECLARE 	@EmployerKey varchar(30) 
DECLARE	@CNFServerInfoID int
DECLARE	@AuditLogonID int
DECLARE	@ReturnCode int
DECLARE	@NewID int 
DECLARE	@AdminLocationString varchar(2000)
DECLARE	@AgentMasterKey varchar(50) 

Set @GroupEmployerID = 1
Set @eeAdminRoleGroupID = 2
Set @FirstName = "Configure"
Set @LastName = "Administrator"
Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @Email  = "cnfg@ba.com"
--Set @AdminLocationStirnbg
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Error int
Declare @RowCount int
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @NewAdminID int
Declare @AdminLocDefnCode int
Declare @TransactionName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0
Set @TransactionName = object_name(@@ProcID)

Begin

	Set NOCOUNT ON
	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	Set @cmd1 = N''+'Select @NewAdminID = isnull(max(AdministrationID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.Administration'
	Set @paramdef = N' @NewAdminID int Output '
	Exec sp_executesql @cmd1, @paramdef, @NewAdminID Output

--	Select @NewAdminID
	If (@NewAdminID > 0)
		BEGIN
			BEGIN TRANSACTION @TransactionName
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.Administration
			(AdministrationID,eeAdminRoleGroupID,FirstName,LastName,
			MiddleName,Email,TerminationDate,GroupEmployerID,EnrollmentRecordChangeFlag,EmployerKey,AuditLogonID)
			Values	('+ltrim(@NewAdminID)+','+ltrim(@eeAdminRoleGroupID)+',
			"'+ltrim(@FirstName)+'","'+ltrim(@LastName)+'",'+isnull('"'+ltrim(@MiddleName)+'"',@Str1)+','+isnull('"'+ltrim(@Email)+'"',@Str1)+',
			'+isnull('"'+ltrim(convert(varchar(50),@TerminationDate))+'"',@Str1)+','+ltrim(@GroupEmployerID)+','+isnull(ltrim(str(@EnrollmentRecordFlag)),0)+',
			
			'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
--			print @cmd
			Exec (@cmd)
			If @@Error != 0 or @@Rowcount <= 0
				GOTO RollBackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

			If len(@AdminLocationString) > 0
						Exec stp_M_EmpLocationAdmin @AdminLocationString,@NewAdminID,@AuditLogonID,@CNFServerInfoID,@AdminLocDefnCode Output
				
			Goto CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END

RollBackTransaction:
If @@TranCount > 0
	ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
If @@TranCount > 0
	COMMIT TRANSACTION @TransactionName
	If @AdminLocDefnCode != 0
		Set @ReturnCode = 2 -- Identifies that the Location Link failed but the basic Admin Defn succeeded
	Else
		Set @ReturnCode = 0
	Set @NewID = @NewAdminID
ReturnResult:
END	
--Select @NewID
--Select @ReturnCode
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_Administration to configuser
GO
 

