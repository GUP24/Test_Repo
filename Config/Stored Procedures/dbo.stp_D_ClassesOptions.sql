SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_D_ClassesOptions    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_ClassesOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_ClassesOptions]
GO
/****** Object:  Stored Procedure dbo.stp_D_ClassesOptions    Script Date: 05/01/2002 3:05:47 PM ******/
Create Procedure stp_D_ClassesOptions
		@EmployersID int,
		@eeClassID int,
		@ProductsID int,
		@OptionsID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/1/2002
	Created By		: Yogesh P
	Description		:  This Procedure deletes the ClassesOptions

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 
DECLARE	@NewID int


Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(2000)
Declare @paramdef nvarchar(100)

Declare @i int
Declare @j int
Declare @TableName varchar(50)
Declare @CYFVCount int
Declare @NYFVCount int
Declare @ProcessFlag int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @ProcessFlag = 0
Set @i = 1
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN

			Set @cmd = 'Select @CYFVCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.FormulaValues Where
						ProductsID = '+ltrim(@ProductsID)+' and KeyCombinationID = (Select KeyCombinationID from
						'+ltrim(@CampDBName)+'.dbo.Formula Where ProductsID = '+ltrim(@ProductsID)+' )
						and EmployersID = '+ltrim(@EmployersID)+' and eeTableKeysID = 3 and KeyValue = '+ltrim(convert(varchar(50),@eeClassID))+'
						and FormulaValuesID in (Select Distinct FormulaValuesID from '+ltrim(@CampDBName)+'.dbo.FormulaValues Where 
						ProductsID = '+ltrim(@ProductsID)+' and eeTableKeysID = 2 and KeyValue = '+ltrim(convert(varchar(50),@OptionsID))+' and
						KeyCombinationID = (Select KeyCombinationID from '+ltrim(@CampDBName)+'.dbo.Formula Where 
						ProductsID = '+ltrim(@ProductsID)+'))'
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @CYFVCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @CYFVCount  Output
	
			Set @cmd1 = ""
			Set @paramdef = ""
			Set @cmd = ""

			Set @cmd = 'Select @NYFVCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearFormulaValues Where
						ProductsID = '+ltrim(@ProductsID)+' and KeyCombinationID = (Select KeyCombinationID from
						'+ltrim(@CampDBName)+'.dbo.NextYearFormula Where ProductsID = '+ltrim(@ProductsID)+' )
						and EmployersID = '+ltrim(@EmployersID)+' and eeTableKeysID = 3 and KeyValue = '+ltrim(convert(varchar(50),@eeClassID))+'
						and FormulaValuesID in (Select Distinct FormulaValuesID from '+ltrim(@CampDBName)+'.dbo.NextYearFormulaValues Where 
						ProductsID = '+ltrim(@ProductsID)+' and eeTableKeysID = 2 and KeyValue = '+ltrim(convert(varchar(50),@OptionsID))+' and
						KeyCombinationID = (Select KeyCombinationID from '+ltrim(@CampDBName)+'.dbo.NextYearFormula Where 
						ProductsID = '+ltrim(@ProductsID)+'))'
						
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @NYFVCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @NYFVCount  Output

			Set @cmd1 = ""
			Set @paramdef = ""
			Set @cmd = ""

			If @NYFlag = 0	
				BEGIN
					If @CYFVCount  = 0
						Set @ProcessFlag  = 1
					Else
						Set @ProcessFlag = 2
				END
			Else If @NYFlag = 1
				BEGIN
					If @NYFVCount  = 0
						Set @ProcessFlag = 1
					Else
						Set @ProcessFlag = 2
				END
			Else If @NYFlag = 2
				BEGIN
					If @CYFVCount = 0 and @NYFVCount  = 0
						Set @ProcessFlag = 1
					Else
						Set @ProcessFlag = 2
				END

			If @ProcessFlag = 1
				BEGIN
					If @NYFlag IN (0,1)
						Set @j = 1
					Else if @NYFlag = 2
						Set @j = 2

					Set XACT_ABORT ON
					BEGIN TRANSACTION

					While @i <= @j
						BEGIN
							if @NYFlag IN (0,2)
								BEGIN
									if @i = 1
										Set @TableName = 'ClassesOptions'
									else if @i = 2
										Set @TableName = 'NextYearClassesOptions'
								END
							Else if @NYFlag = 1
								Set @TableName = 'NextYearClassesOptions'
						
--							Select 'Loop Entry '
--							Select @TableName

							Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
									Where eeClassID = '+ltrim(@eeClassID)+' and ProductsID = '+ltrim(@ProductsID)+' and
									OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)
					
							Exec (@cmd)
							If @@Error != 0  OR @@RowCount <= 0 
								GOTO RollbackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction
				
							Set @i = @i + 1
						END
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
		if @@Trancount > 0
			ROLLBACK TRANSACTION
		Set @ReturnCode = 1
		Goto ReturnResult

	CommitandComplete:
		if @@Trancount > 0
			COMMIT TRANSACTION
		Set @ReturnCode = 0
		GOTO ReturnResult

	ReturnResult:
	Set XACT_ABORT OFF
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_D_ClassesOptions to configuser
GO
 
