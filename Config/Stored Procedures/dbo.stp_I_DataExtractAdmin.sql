SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_DataExtractAdmin]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_DataExtractAdmin]
GO

Create Procedure stp_I_DataExtractAdmin
	@AdministrationID int,
	@DataExtractsID int,
	@EmployersID int,	
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/9/2004
	Created By		: Carlis Knight
	Description		: This Procedure Inserts a record in the dataExtractAdmin table
	Modification Date	:
	Modified By		:
	Description		:
**/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)
Declare @AdminRowCount int
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd = ' Select @AdminRowCount = count(*) 
					From '+ltrim(@CampDBName)+'.dbo.dataExtractAdmin 
					Where DataExtractsID = '+ltrim(@DataExtractsID)+' and
					AdministrationID = '+ltrim(@AdministrationID)+' and EmployersID = '+ltrim(@EmployersID)
			
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @AdminRowCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @AdminRowCount Output

			If @AdminRowCount = 0
				BEGIN
					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.dataExtractAdmin
								(AdministrationID,dataExtractsID,EmployersID,AuditLogonID)
							Values('+ltrim(@AdministrationID)+','+ltrim(@DataExtractsID)+',
								'+ltrim(@EmployersID)+','+ltrim(@AuditLogonID)+' )'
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

