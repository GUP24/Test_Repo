SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_OptionsLevelsText]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_OptionsLevelsText]
GO

Create Procedure dbo.stp_M_OptionsLevelsText
	@EmployersID int,
	@ProductsID int,
	@OptionsID int,
	@LevelFlag tinyint,
	@LevelText varchar(200),
	@LevelTypeFlag tinyint,
	@EmployerKey varchar(30) = NULL,
	@AuditLogonID int,
	@IsConfigured tinyint,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int,
	@EOIProcessFlag int,
	@EOIAmountFlag int,
	@EOIPermittedAmount decimal(18,2),
	@NewHireEOIPermittedAmount decimal(18,2),
	@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 2/25/2003
	Created By		: Yogesh
	Description		: This Procedure changes the data in the OptionsLevelsText table

	Modification Date	Modified By	Description	
	-----------------------------------------------------------------------------------------
	3/1/2004		SD		Included new fields for EOI
**/

/** Test Variable Definition
declare   @EmployersID int
declare   @ProductsID int
declare	@OptionsID int
declare	@LevelFlag tinyint
declare	@LevelText varchar(200)
declare	@LevelTypeFlag tinyint
declare	@EmployerKey varchar(30)
declare	@AuditLogonID int
declare	@IsConfigured tinyint
declare	@NYFlag tinyint 
declare	@CNFServerInfoID int
declare	@ReturnCode int 

Set @EmployersID = 17
Set @ProductsID = 692
Set @OptionsID = 1783
Set @LevelFlag = 6
Set @LevelText  = "Level 5"
Set @LevelTypeFlag = 0
Set @AuditlogonID = 3
Set @NYFlag = 0
Set @CNFServerInfoID =1
Set @IsCOnfigured = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TableName varchar(50)
Declare @LevelCount int
Declare @OptionsLevelsTableName varchar(50)
Declare @TransactionName varchar(50)
Declare @LevelStart int, @LevelLoop int
Declare @Str1 varchar(10)
Declare @OptionsTableName varchar(50),@CreditCostFlag tinyint
Set @TransactionName = object_name(@@ProcID)
Set @Str1  = 'Null'

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag  = 0
		BEGIN
			Set @TableName = 'OptionsLevelsText'
			Set @OptionsLevelsTableName = 'OptionsLevels'
			Set @OptionsTableName  = 'Options'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearOptionsLevelsText'
			Set @OptionsLevelsTableName = 'NextYearOptionsLevels'
			Set @OptionsTableName = 'NextYearOptIons'
		END

	If @IsConfigured IN (2,3)
		BEGIN
			Set @cmd1 = N''+' Select @CreditCostFlag  = CreditCostFlag  from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' Where OptionsID = '+ltrim(@OptionsID)
			Set @paramdef = N' @CreditCostFlag tinyint Output '
			Exec sp_executesql @cmd1,@paramdef,@CreditCostFlag Output
			
			If @LevelFlag > @CreditCostFlag
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
		END
		
	If @IsConfigured = 2
		BEGIN
			Set @cmd1 = N''+' Select @LevelCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID=  '+ltrim(@OptionsID)+'
			and EmployersID = '+ltrim(@EmployersID)+' and (LevelFlag = '+ltrim(@LevelFlag)+' OR LevelText = "'+ltrim(@LevelText)+'")'
			SET @paramdef = N' @LevelCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@LevelCount Output
			
			If @LevelCount  > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
			
			Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' (ProductsID,OptionsID,EmployersID,LevelFlag,LevelText,LevelTypeFlag,EmployerKey,AuditLogonID,EOIProcessFlag, EOIAmountFlag, EOIPermittedAmount, NewHireEOIPermittedAmount)
			Values ('+ltrim(@ProductsID)+','+ltrim(@OptionsID)+','+ltrim(@EmployersID)+','+ltrim(@LevelFlag)+',"'+ltrim(@LevelText)+'",'+ltrim(@LevelTypeFlag)+', '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditlogonID)+','+ltrim(@EOIProcessFlag)+','+ltrim(@EOIAmountFlag)+','+ltrim(@EOIPermittedAmount)+','+ltrim(@NewHireEOIPermittedAmount)+')' 
			
			Exec (@cmd)
			
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			
			GOTO CommitandComplete
		END
	Else If @IsConfigured = 3
		BEGIN
			Set @cmd1 = N''+' Select @LevelCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID=  '+ltrim(@OptionsID)+'
			and EmployersID = '+ltrim(@EmployersID)+' and LevelFlag != '+ltrim(@LevelFlag)+' and LevelText = "'+ltrim(@LevelText)+'"'
			SET @paramdef = N' @LevelCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@LevelCount Output
			
			If @LevelCount  > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
		
			Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
			Set LevelText = "'+ltrim(@LevelText)+'",LevelTypeFlag = '+ltrim(@LevelTypeFlag)+',
			EmployerKey =  '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+', AuditLogonID = '+ltrim(@AuditlogonID)+',
			EOIProcessFlag = '+ltrim(@EOIProcessFlag)+', EOIAmountFlag = '+ltrim(@EOIAmountFlag)+',
			EOIPermittedAmount = '+ltrim(@EOIPermittedAmount)+', NewHireEOIPermittedAmount = '+ltrim(@NewHireEOIPermittedAmount)+'
			Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)+' and
			LevelFlag = '+ltrim(@LevelFlag)
			
			Exec (@cmd)
			
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			
			GOTO CommitandComplete
		END
	Else If @IsConfigured = 4 -- The delete of a given level results in the levels being rearranged
		BEGIN
			Set @cmd1 = N''+' Select @LevelCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID=  '+ltrim(@OptionsID)+'
			and EmployersID = '+ltrim(@EmployersID)+' and LevelFlag > '+ltrim(@LevelFlag) 
			SET @paramdef = N' @LevelCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@LevelCount Output
		
			BEGIN TRANSACTION @TransactionName
			-- Validate whetther the data to be deleted is not present in the costs and Coverage tables
			
			Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTableName)+' Where ProductsID = '+ltrim(@ProductsID)+' and
			OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)+' and LevelFlag = '+ltrim(@LevelFlag)
			Exec (@cmd)
			If @@Error != 0
				GOTO RollbackTransaction
			
			Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)+' and
			OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)+' and LevelFlag = '+ltrim(@LevelFlag)
			Exec (@cmd)
			If @@Error != 0
				GOTO RollbackTransaction
				
			If @LevelCount > 0
			BEGIN
				Set @LevelLoop = @LevelFlag + @LevelCount
				Set @LevelStart  = @LevelFlag + 1
				While @LevelStart <= @LevelLoop
					BEGIN
						Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
						Set LevelFlag = LevelFlag - 1
						Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)+' and 
						EmployersID = '+ltrim(@EmployersID)+' and LevelFlag = '+ltrim(@LevelStart)
						Exec (@cmd)
						If @@Error != 0
							GOTO RollbackTransaction
						
						Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTableName)+'
						Set LevelFlag = LevelFlag - 1
						Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)+' and 
						EmployersID = '+ltrim(@EmployersID)+' and LevelFlag = '+ltrim(@LevelStart)
						Exec (@cmd)
						If @@Error != 0
							GOTO RollbackTransaction
						
						Set @LevelStart = @LevelStart + 1
					END
			END
			
			GOTO CommitandComplete
		END
RollBackTransaction:
	If @@TranCount > 0
		ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
if @@Trancount > 0
	COMMIT TRANSACTION @TransactionName
Set @ReturnCode = 0
ReturnResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
