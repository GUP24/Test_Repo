SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_DataExtracts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_DataExtracts]
GO

CREATE Procedure dbo.stp_U_DataExtracts
	@DataExtractsID int,
	@storedProcedure varchar(50),
	@defaultDataExtractName varchar(100),
	@defaultDescription varchar(1000),
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 5/21/2004
	Created By		: Carlis Knight
	Description		: This Procedure updates the DataExtracts information.

	Modification Date	:
	Modified By		:
	Description		:
**/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)

Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			Set @cmd = 
				'Update '+ltrim(@CampDBName)+'.dbo.DataExtracts
				 Set	storedProcedure = "'+ltrim(@storedProcedure)+'",
					defaultDataExtractName = "'+ltrim(@defaultDataExtractName)+'",
					defaultDescription = "'+ltrim(@defaultDescription)+'",
					AuditLogonID = '+ltrim(@AuditLogonID)+'
				 Where	DataExtractsID = '+ltrim(@DataExtractsID)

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
Grant Execute on stp_U_DataExtracts to ConfigUser
GO
 
