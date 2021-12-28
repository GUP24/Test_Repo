SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_EmployerPersonStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
Drop procedure [dbo].[stp_I_EmployerPersonStatus]
GO
Create Procedure stp_I_EmployerPersonStatus
	@EmployersID int,
	@eePersonStatusID int,
	@PersonStatusName varchar(50) = Null,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@DisableLogonFlag tinyint = 0,
	@ManageByAdminFlag tinyint = 0,
	@ReceiveEmailFlag tinyint  = 0,
	@ReceiveDefaultFlag tinyint = 0,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/17/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts a Person Status for the Employer

	Modification Date	: 1/8/2003
	Modified By		: Yogesh P
	Description		: New fields added to the table for Version 5.0.Added DisableLogonFlag and ManageByAdminFlag
	
	Modification Date	: 1/9/2003
	Modified By		: Yogesh P
	Description		: New fields added to the table for Version 5.0. Added ReceiveEmailFlag and ReceiveDefaultFlag
	
**/

/** The Return Code definitions are as follows
	-1 --- No Operation performed
	0 -- Success
	1 -- Failure
**/
/** Test Variable Definition
DECLARE	@EmployersID int
DECLARE	@eePersonStatusID int
DECLARE	@PersonStatusName varchar(50) 
DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int

Set @EmployersID = 10
Set @eePersonStatusID = 1
Set @AuditLogonID = 3
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
				/**The PersonStatusName is not Configurable. This code will be executed at all times. For Future use we have enabled this feature**/
				If @PersonStatusName = "" OR @PersonStatusName is NULL
					BEGIN
						Set @cmd1 = N''+' Select @PersonStatusName =  Description from '+ltrim(@CampDBName)+'.dbo.eePersonStatus 
												Where eePersonStatusID = '+ltrim(@eePersonStatusID)+''
						Set @paramdef = N' @PersonStatusName varchar(50) Output '
						Exec sp_executesql @cmd1, @paramdef, @PersonStatusName Output
					END

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.EmployerPersonStatus
			(eePersonStatusID,EmployersID,PersonStatusName,DisableLogonFlag,ManageByAdminFlag,
			ReceiveEmailFlag,ReceiveDefaultFlag,EmployerKey,AuditLogonID)
			Values('+ltrim(@eePersonStatusID)+','+ltrim(@EmployersID)+',"'+ltrim(@PersonStatusName)+'",
			'+isnull(ltrim(str(@DisableLogonFlag)),0)+','+isnull(ltrim(str(@ManageByAdminFlag)),0)+',
			'+isnull(ltrim(str(@ReceiveEmailFlag)),0)+','+isnull(ltrim(str(@ReceiveDefaultFlag)),0)+',
			'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
			Exec (@cmd)

			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
				
			Goto CommitandComplete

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
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_EmployerPersonStatus to configuser
GO
 

