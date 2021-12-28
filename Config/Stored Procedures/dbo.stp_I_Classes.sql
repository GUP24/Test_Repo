SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_Classes    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_Classes]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_Classes]
GO
/****** Object:  Stored Procedure dbo.stp_I_Classes    Script Date: 05/01/2002 3:06:55 PM ******/
Create Procedure stp_I_Classes
	@eeClassID int,
	@EmployersID int,
	@ClassName varchar(50),
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By			: Yogesh P
	Description			: This Class inserts a record in the Classes table

	Modification Date	:
	Modified By			:
	Description			:
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Set @Str1 = 'Null'
Set @ReturnCode = 1

Declare @ClassCount int

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
		/* Checks whether there is already a class with the same name for the Employer*/
		
			Set @cmd1 = N''+' Select @ClassCount = count(*) from '+ltrim(@CampDBName)+'.dbo.Classes Where ClassName = "'+ltrim(@ClassName)+'" and EmployersID = '+ltrim(@EmployersID)
			Set @paramdef = N' @ClassCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@ClassCount Output
			
			If @ClassCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
				
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.Classes
						(eeClassID,EmployersID,ClassName,EmployerKey,AuditLogonID)
						Values	('+ltrim(@eeClassID)+','+ltrim(@EmployersID)+',"'+ltrim(@ClassName)+'",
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
Grant Execute on stp_I_Classes to configuser
GO
 


