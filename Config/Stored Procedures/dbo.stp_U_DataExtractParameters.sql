SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_DataExtractParameters]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_DataExtractParameters]
GO

Create Procedure stp_U_DataExtractParameters
	@DataExtractParameterID int,	
	@DataExtractsID int,
	@eeParametersID int,
	@ParameterName varchar(50),
	@ParameterDisplayName varchar(50),
	@ParameterHiddenFlag tinyint = 0,
	@ParameterDisplayOrder tinyint = 0,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/7/2004
	Created By		: Carlis Knight
	Description		: This Procedure updates an existing Data Extract Parameter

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
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.dataExtractParameters
					Set	ParameterName = "'+ltrim(@ParameterName)+'",
						ParameterDisplayName = "'+ltrim(@ParameterDisplayName)+'",
						ParameterHiddenFlag = '+isnull(ltrim(str(@ParameterHiddenFlag)),0)+',
						ParameterDisplayOrder = '+isnull(ltrim(str(@ParameterDisplayOrder)),0)+',
						AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where	dataExtractParameterID = '+ltrim(@DataExtractParameterID)+' and dataExtractsID = '+ltrim(@DataExtractsID)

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
Grant Execute on stp_U_DataExtractParameters to configuser
GO
