SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_DataExtractDescription]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_DataExtractDescription]
GO

CREATE Procedure dbo.stp_U_DataExtractDescription
	@DataExtractsID int = NULL,
	@EmployersID int = 0,
	@DataExtractName varchar(100),
	@AuditLogonID int,
	@CNFServerInfoID int,
	@DataExtractDescription varchar(1000),
	@ReturnCode int Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:	5/20/2004
	Created By		: 	Carlis Knight
	Description		: 	This Procedure updates the DataExtractDescription table.

	Modification Date	:
	Modified By		:
	Description		:
**/


Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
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
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.DataExtractDescription
				Set	dataExtractName = "'+ltrim(@DataExtractName)+'",	
					description = "'+ltrim(@DataExtractDescription)+'",
					auditLogonID = '+ltrim(@AuditLogonID)+'
				Where	dataExtractsID = '+ltrim(@DataExtractsID)+' and 
					employersID = '+ltrim(@EmployersID)
				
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
Grant Execute on stp_U_DataExtractDescription to configuser
GO
 
