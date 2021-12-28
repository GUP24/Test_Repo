SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_Administration    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_Administration]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_Administration]
GO
/****** Object:  Stored Procedure dbo.stp_U_Administration    Script Date: 05/01/2002 3:09:17 PM ******/
CREATE Procedure stp_U_Administration
	@AdministrationID int,
	@GroupEmployerID int,	
	@eeAdminRoleGroupID int = 1,
	@LogonID int = NULL,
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
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/6/2002
	Created By			: Yogesh P
	Description			: This procedure updates information of an existing Administrator

	Modification Date	: 7/1/2002
	Modified By			: Yogesh P
	Description			: This procedure has been modified for 4.5 Compliance
**/

/** Test Variable Definition
DECLARE	@AdministrationID int 
DECLARE	@EmployersID int
DECLARE	@eeAdminRoleGroupID int
DECLARE	@LogonID int
DECLARE	@UserName varchar(50) 
DECLARE	@FirstName varchar(50) 
DECLARE	@LastName varchar(50)
DECLARE	@MiddleName varchar(50) 
DECLARE	@Email varchar(50)
DECLARE	@TerminationDate smalldatetime
DECLARE @EmployerKey varchar(30) 
DECLARE	@CNFServerInfoID int
DECLARE	@AuditLogonID int
DECLARE	@ReturnCode int
DECLARE	@NewID int 

Set @AdministrationID = 78
Set @EmployersID = 2
Set @eeAdminRoleGroupID = 2
Set @FirstName = "COnfigure-Tested"
Set @LastName = "Test"
Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @Email  = "test@t.com"

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @PreGroupEmployerID int, @PreRolesID int,@DeleteCode int
Declare @AdminLocDefnCode int
Declare @TransactionName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @TransactionName = object_name(@@ProcID)

BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			BEGIN TRANSACTION  @TransactionName
			
				Set @cmd1 = N''+' Select @PreGroupEmployerID = GroupEmployerID, @PreRolesID = eeAdminRoleGroupID from '+ltrim(@CampDBName)+'.dbo.Administration Where AdministrationID = '+ltrim(@AdministrationID)
				Set @paramdef = N' @PreGroupEmployerID int Output, @PreRolesID int Output '
				Exec sp_executesql @cmd1,@paramdef,@PreGroupEmployerID Output, @PreRolesID Output
						
				If @PreGroupEmployerID !=  @GroupEmployerID
						Exec stp_D_EmpLocationAdmin @AdministrationID,@CNFServerInfoID,@DeleteCode Output
				If (@PreRolesID = 4 and @eeAdminRoleGroupID IN (1,2,3) ) OR (@PreRolesID IN(1,2,3) and @eeAdminRoleGroupID = 4)
						Exec stp_D_EmpLocationAdmin @AdministrationID,@CNFServerInfoID,@DeleteCode Output
			
				If @DeleteCode > 0 
					GOTO RollbackTransaction
						
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.Administration
				Set	eeAdminRoleGroupID = '+ltrim(@eeAdminRoleGroupID)+',	FirstName = "'+ltrim(@FirstName)+'",
				LastName =  "'+ltrim(@LastName)+'",MiddleName = '+isnull('"'+ltrim(@MiddleName)+'"',@Str1)+',
				Email = '+isnull('"'+ltrim(@Email)+'"',@Str1)+',TerminationDate = '+isnull('"'+ltrim(convert(varchar(50),@TerminationDate))+'"',@Str1)+',
				GroupEmployerID = '+ltrim(@GroupEmployerID)+',EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
				EnrollmentRecordChangeFlag = '+isnull(ltrim(str(@EnrollmentRecordFlag)),0)+',AuditLogonID = '+ltrim(@AuditLogonID)+'
				Where	AdministrationID = '+ltrim(@AdministrationID)
--			print @cmd
			Exec (@cmd)
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

			If len(@AdminLocationString) > 0
						Exec stp_M_EmpLocationAdmin @AdminLocationString,@AdministrationID,@AuditLogonID,@CNFServerInfoID,@AdminLocDefnCode Output

			GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

RollBackTransaction:
If @@TranCount > 0
	ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
If @@TranCount > 0
	COMMIT TRANSACTION @TransactionName
If @AdminLocDefnCode != 0 
	Set @ReturnCode = 2
Else
	Set @ReturnCode = 0
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_U_Administration to configuser

 
