SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_Classes    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_Classes]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_Classes]
GO
/****** Object:  Stored Procedure dbo.stp_U_Classes    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stp_U_Classes
	@eeClassID int,
	@EmployersID int,
	@ClassName varchar(50),
	@EmployerKey varchar(30) = NULL,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By			: Yogesh P
	Description			: This Procedure updates an existing record in the Database

	Modification Date	:
	Modified By			:
	Description			:
**/

/** Test Variable Definition
Declare	@eeClassID int
Declare	@EmployersID int
Declare	@ClassName varchar(50)
Declare	@EmployerKey varchar(30)
Declare	@AuditLogonID int
Declare	@CNFServerInfoID int
Declare	@ReturnCode int 

Set @eeCLassID = 24
Set @EmployersID= 17
Set @ClassName = 'New Class Name'
Set @CNFServerInfoID = 1
Set @AuditLogonID = 3333


End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @ClassCount int
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
		/* Checks whether there is already a class with the same name for the Employer*/
			Set @cmd1 = N''+' Select @ClassCount = count(*) from '+ltrim(@CampDBName)+'.dbo.Classes Where ClassName = "'+ltrim(@ClassName)+'" and eeClassID != '+ltrim(@eeClassID)+' and EmployersID = '+ltrim(@EmployersID)
			Set @paramdef = N' @ClassCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@ClassCount Output
			
			If @ClassCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
				
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.Classes
			Set	ClassName = "'+ltrim(@ClassName)+'",EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
			AuditLogonID = '+ltrim(@AuditLogonID)+'	Where	EmployersID = '+ltrim(@EmployersID)+' and eeClassID = '+ltrim(@eeClassID)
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
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_U_Classes to configuser
GO
 

