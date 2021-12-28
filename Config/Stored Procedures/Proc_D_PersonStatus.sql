SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].stp_D_EmployerPersonStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_EmployerPersonStatus]
GO
Create Procedure stp_D_EmployerPersonStatus
	@EmployersID int,
	@eePersonStatusID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/17/2002
	Created By		: Yogesh P
	Description		: This Procedure deletes the EmployerPersonStatus in the configuration tables

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@EmployersID int
DECLARE	@eePersonStatusID int
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int

Set @EmployersID = 10
Set @eePersonStatusID = 2
Set @AuditLogonID = 3
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @RowCount int
Declare @SysStatus int

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd1 = N''+' Select @RowCount  =  count(*) from '+ltrim(@CampDBName)+'.dbo.Persons Where eePersonStatusID = '+ltrim(@eePersonStatusID)+' and 
						EmployersID = '+ltrim(@EmployersID)+''
			Set @paramdef = N' @RowCount int Output '
			Exec sp_executesql @cmd1,@paramdef, @RowCount Output

			Set @paramdef = ""
			Set @cmd1 = ""
			
			Set @cmd1 = N''+' Select @SysStatus =  PersonStatusTypeFlag from '+ltrim(@CampDBName)+'.dbo.eePersonStatus Where 
												eePersonStatusID = '+ltrim(@eePersonStatusID)+''
			Set @paramdef = N' @SysStatus int Output '
			Exec sp_executesql @cmd1,@paramdef,@SysStatus Output
			
			If @RowCount = 0 and @SysStatus !=  0 
				BEGIN
					Set @cmd = 'Delete from  '+ltrim(@CampDBName)+'.dbo.EmployerPersonStatus Where
							eePersonStatusID = '+ltrim(@eePersonStatusID)+' and EmployersID = '+ltrim(@EmployersID)
					Exec (@cmd)

					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
				
					Goto CommitandComplete
				END
			Else
				BEGIN
					Set @ReturnCode = 3
					GOTO ReturnResult
				END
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
	GOTO ReturnResult

ReturnResult:
END	

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

