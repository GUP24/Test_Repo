SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_DataExtractParameters]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_DataExtractParameters]
GO

Create Procedure dbo.stp_I_DataExtractParameters
	@DataExtractParameterID int,
	@DataExtractsID int,
	@eeParametersID int,
	@ParameterName varchar(50),
	@ParameterDisplayName varchar(50),
	@ParameterHiddenFlag tinyint = 0,
	@ParameterDisplayOrder tinyint = 0,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output,
	@NewID int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 5/28/2004
	Created By		: Carlis Knight
	Description		: Insert Parameters for a DataExtract

	Modification Date	:
	Modified By		:
	Description		:
**/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @NewDataExtractParametersID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN

			Set @cmd = 'Select @NewDataExtractParametersID = isnull(max(DataExtractParameterID),0) + 1 
					from '+ltrim(@CampDBName)+'.dbo.DataExtractParameters'
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @NewDataExtractParametersID int Output '
			Exec sp_executesql @cmd1,@paramdef,@NewDataExtractParametersID OUTPUT

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.DataExtractParameters
						(dataExtractParameterID,dataExtractsID,eeParametersID,parameterName,
						parameterDisplayName,parameterHiddenFlag,parameterDisplayOrder,
						auditLogonID)
					Values ('+ltrim(@NewDataExtractParametersID)+','+ltrim(@DataExtractsID)+',
						'+ltrim(@eeParametersID)+',"'+ltrim(@ParameterName)+'",
						"'+ltrim(@ParameterDisplayName)+'",
						'+isnull(ltrim(str(@ParameterHiddenFlag)),0)+','+isnull(ltrim(str(@ParameterDisplayOrder)),0)+',
						'+ltrim(@AuditLogonID)+' )'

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
			Set @NewID = 0
			GOTO ReturnResult
		END
		
	RollBackTransaction:
		Set @ReturnCode = 1
		Set @NewID = 0
		Goto ReturnResult
	CommitandComplete:
		Set @ReturnCode = 0
		Set @NewID = @NewDataExtractParametersID
ReturnResult:

END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute On stp_I_DataExtractParameters To configuser
GO
