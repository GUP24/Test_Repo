SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_DataExtracts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_DataExtracts]
GO

Create Procedure dbo.stp_I_DataExtracts
	@storedProcedure varchar(50),
	@defaultDataExtractName varchar(100),
	@defaultDescription varchar(1000),
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output,
	@NewID int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 5/21/2004
	Created By		: Carlis Knight
	Description		: This Procedure Inserts data in the DataExtracts table.

	Modification Date	:
	Modified By		:
	Description		:
**/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @NewDataExtractsID int

Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Set XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd = 'Select @NewDataExtractsID = isnull(max(DataExtractsID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.DataExtracts'
			Set @paramdef = N' @NewDataExtractsID int OUTPUT'
			Set @cmd1 = N''+ltrim(@cmd)+''
			Exec sp_executesql @cmd1,@paramdef,@NewDataExtractsID Output

			--Select @NewDataExtractsID
			If @NewDataExtractsID is NOT NULL
				BEGIN
					Set @cmd = 
						'Insert into '+ltrim(@CampDBName)+'.dbo.DataExtracts
							(dataExtractsID,storedProcedure,defaultDataExtractName,
							defaultDescription,AuditLogonID)
						 Values('+ltrim(@NewDataExtractsID)+',
							"'+ltrim(@storedProcedure)+'",
							"'+ltrim(@defaultDataExtractName)+'",
							"'+ltrim(@defaultDescription)+'",
							'+ltrim(@AuditLogonID)+' )'
	
					Exec (@cmd)

					If @@Error != 0  OR @@RowCount <= 0 
						GOTO Failure
					If (@cmd is Null) OR (@cmd = "")
						GOTO Failure
								
					GOTO Complete
				END
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END
		
Failure:
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
Complete:
	Set @ReturnCode = 0
	Set @NewID = @NewDataExtractsID
ReturnResult:
	END
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
Grant Execute on stp_I_DataExtracts to ConfigUser

GO