SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_DataExtractParameterDefaultValues]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_DataExtractParameterDefaultValues]
GO

Create Procedure stp_D_DataExtractParameterDefaultValues
	@DataExtractParameterID int,
	@EmployersID int,
	@CNFServerInfoID int,
	@ReturnCode int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/10/2004
	Created By		: Carlis Knight
	Description		: This Procedure delete a record from the dataExtractParameterDefaultValue table

	Modification Date	:
	Modified By		:
	Description		:
**/

Declare @CampDBName varchar(50)
Declare @cmd varchar(550)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)
Declare @DVRowCount int
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd = ' Select @DVRowCount = count(*) 
					From '+ltrim(@CampDBName)+'.dbo.dataExtractParameterDefaultValue 
					Where	dataExtractParameterID = '+ltrim(@DataExtractParameterID)+' and
						EmployersID = '+ltrim(@employersID)
			
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @DVRowCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @DVRowCount Output

			If @DVRowCount > 0
				BEGIN
					Set @cmd = '
						Delete From '+ltrim(@CampDBName)+'.dbo.dataExtractParameterDefaultValue 
						Where	dataExtractParameterID = '+ltrim(@DataExtractParameterID)+' and
							EmployersID = '+ltrim(@employersID)
					exec (@cmd)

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
END		

RollBackTransaction:
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
ReturnResult:

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


