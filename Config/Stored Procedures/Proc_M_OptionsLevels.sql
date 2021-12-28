SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_OptionsLevels]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_OptionsLevels]
GO

Create Procedure dbo.stp_M_OptionsLevels
	@OptionsLevelsID int = Null,
	@ProductsID int,
	@OptionsID int,
	@EmployersID int,
	@LevelFlag tinyint,
	@LevelName varchar(50),
	@LevelDisplayOrder int = 0,
	@LevelProcessOrder int = 0,
	@MinimumVolume decimal(18,8) = 0,
	@MaximumVolume decimal(18,8) = 0,
	@MaxVolSalMultiple decimal(18,8) = 0,
	@IncrementalAmount decimal(18,8) = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@NYFlag tinyint = 0,
	@IsConfigured tinyint,
	@CNFServerInfoID int,
	@NewHireMinimumVolume decimal(18,8) = 0,
	@NewHireMaximumVolume decimal(18,8) = 0,
	@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******[
	Creation Date 		: 2/25/2003
	Created By		: Yogesh
	Description		: This Procedure modifies data in the OptionsLevels table in Campus

	Modification Date	Modified By	Description	
	---------------------------------------------------------------------------------------------
	3/1/2004		SD		Included New Fields
**/

/** Test Variable Definition
declare	@OptionsLevelsID int
declare	@ProductsID int
declare	@OptionsID int
declare	@EmployersID int
declare	@LevelFlag tinyint
declare	@LevelName varchar(50)
declare	@LevelDisplayOrder int
declare	@LevelProcessOrder int
declare	@MinimumVolume decimal(18,2)
declare	@MaximumVolume decimal(18,2)
declare	@MaxVolSalMultiple decimal(18,2)
declare	@IncrementalAmount decimal(18,2)
declare	@EmployerKey varchar(30)
declare	@AuditLogonID int
declare	@NYFlag tinyint 
declare	@IsConfigured tinyint
declare	@CNFServerInfoID int
declare	@ReturnCode int 

Set @OptionsLevelsID = 17
Set @ProductsID = 692
Set @EmployersID= 17
Set @OptionsID = 1783
Set @LevelFlag = 1
Set @LevelName = ' Three Year Tested'
Set @LevelDisplayOrder = 3
Set @LevelProcessOrder = 3
Set @AuditLogonID = 1
Set @CNFServerInfoID = 1
Set @NYFlag = 0
Set @IsConfigured = 4
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)
Declare @LevelCount int
Declare @LevelTypeFlag tinyint,@VolumeFlag tinyint
Declare @TableName varchar(50)
Declare @OLTTableName varchar(50),@FormulaValuesTableName varchar(50),@AppCoverageTableName varchar(50)
Declare @Str1 varchar(10)
Set @AppCoverageTableName = 'AppPersonsLevelCoverage'
Set @Str1  = 'Null'
BEGIN
	SET NOCOUNT ON	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag  = 0
		BEGIN
			Set @TableName = 'OptionsLevels'
			Set @OLTTableName = 'OptionsLevelsText'
			Set @FormulaValuesTableName = 'FormulaValues'

		END			
	Else If @NYFlag = 1
		BEGIN
			Set @TableName  = 'NextYearOptionsLevels'
			Set @OLTTableName = 'NextYearOptionsLevelsText'
			Set @FormulaValuesTableName = 'NextYearFormulaValues'
		END

	If @IsConfigured in (2,3)
		BEGIN

			Set @cmd1 = N''+' Select @LevelCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)+'
			and OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)+' and LevelName = "'+ltrim(@LevelName)+'"'

					
			If @IsConfigured = 3 
				Set @cmd1 = @cmd1 + ' and OptionsLevelsID != '+ltrim(@OptionsLevelsID)
			Set @paramdef = N' @LevelCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@LevelCount Output

			If @LevelCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
			Set @cmd1 = ''
			Set @cmd1 = N''+' If (Select LevelTypeFlag from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OLTTableName)+' Where ProductsID = '+ltrim(@ProductsID)+'
			and OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)+' and LevelFlag = '+ltrim(@LevelFlag)+') in (0,1)
				BEGIN
					If (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)+'
					and OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)+' and  LevelFlag = '+ltrim(@LevelFlag)+' and '
				
			If @IsConfigured = 3 
				Set @cmd1 = @cmd1 + ' OptionsLevelsID != '+ltrim(@OptionsLevelsID)+' and '
				
			Set @cmd1 = @cmd1 + 	' (LevelProcessOrder  = '+ltrim(@LevelProcessOrder)+' OR LevelDisplayOrder = '+ltrim(@LevelDisplayOrder)+')) > 0
						Set @LevelCount  = 1
					Else 	Set @LevelCount = 0
				END Else Set @LevelCount = 0 '
			Set @paramdef = N' @LevelCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@LevelCount Output
						
			If @LevelCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END

		
			Set @cmd1 = N''+' Select @LevelTypeFlag = LevelTypeFlag from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OLTTableName)+' Where ProductsID = '+ltrim(@ProductsID)+'
			and OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)+' and LevelFlag = '+ltrim(@LevelFlag)
			Set @paramdef = N' @LevelTypeFlag tinyint Output '
			Exec sp_executesql @cmd1,@paramdef,@LevelTypeFlag Output
			
			If @LevelTypeFlag = 0
				Set @VolumeFlag = 0
			Else If @LevelTypeFlag in (1,2)
				Set @VolumeFlag = 1
				
		END
	
	If @IsConfigured = 2
		BEGIN
			Set @cmd1 = N''+' Select @OptionsLevelsID = max(MaxID) from (select isnull(max(OptionsLevelsID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.OptionsLevels
				union select isnull(max(OptionsLevelsID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearOptionsLevels) As MaxIDs'
			Set @paramdef = N' @OptionsLevelsID int Output '
			Exec sp_executesql @cmd1,@paramdef,@OptionsLevelsID Output
			
			Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' (OptionsLevelsID,ProductsID,OptionsID,EmployersID,LevelFlag,LevelName,LevelDisplayOrder,LevelProcessOrder,
			MinimumVolume,MaximumVolume,MaxVolSalMultiple,IncrementalAmount,VolumeFlag,EmployerKey,AuditlogonID,NewHireMinimumVolume,NewHireMaximumVolume)
			Values ('+ltrim(@OptionsLevelsID)+','+ltrim(@ProductsID)+','+ltrim(@OptionsID)+','+ltrim(@EmployersID)+','+ltrim(@LevelFlag)+',"'+ltrim(@LevelName)+'",'+isnull(ltrim(str(@LevelDisplayOrder)),0)+','+isnull(ltrim(str(@LevelProcessOrder)),0)+',
			'+isnull(ltrim(@MinimumVolume),0)+','+isnull(ltrim(@MaximumVolume),0)+','+isnull(ltrim(@MaxVolSalMultiple),0)+','+isnull(ltrim(@IncrementalAmount),0)+','+ltrim(@VolumeFlag)+', '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+','+isnull(ltrim(@NewHireMinimumVolume),0)+','+isnull(ltrim(@NewHireMaximumVolume),0)+')'
			
			Exec (@cmd)
			
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			
			GOTO CommitandComplete
		END
	Else If @IsConfigured = 3
		BEGIN
			Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'		
			SET LevelName = "'+ltrim(@LevelName)+'",LevelDisplayOrder = '+isnull(ltrim(str(@LevelDisplayOrder)),0)+',
			LevelProcessOrder = '+isnull(ltrim(str(@LevelProcessOrder)),0)+',MinimumVolume = '+isnull(ltrim(@MinimumVolume),0)+',
			MaximumVolume = '+isnull(ltrim(@MaximumVolume),0)+',MaxVolSalMultiple = '+isnull(ltrim(@MaxVolSalMultiple),0)+',
			IncrementalAmount = '+isnull(ltrim(@IncrementalAmount),0)+',VolumeFlag = '+ltrim(@VolumeFlag)+', 
			EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditlogonID = '+ltrim(@AuditLogonID)+',
			NewHireMinimumVolume = '+isnull(ltrim(@NewHireMinimumVolume),0)+', NewHireMaximumVolume = '+isnull(ltrim(@NewHireMaximumVolume),0)+'
			Where OptionsLevelsID= '+ltrim(@OptionsLevelsID)

			Exec (@cmd)
			
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			
			GOTO CommitandComplete
		END
	Else If @IsConfigured = 4
		BEGIN
			Set @cmd1 = N''+' Select @LevelCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FormulaValuesTableName)+' Where
			ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' and KeyValue = '+ltrim(convert(varchar(50),@OptionsLevelsID))
			Set @paramdef = N' @LevelCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@LevelCount Output

			If @LevelCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
			
			Set @cmd1 = N''+' Select @LevelCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@AppCoverageTableName)+' Where OptionsLevelsID = '+ltrim(@OptionsLevelsID)
			Set @paramdef = N' @LevelCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@LevelCount Output

			If @LevelCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
			
			Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where OptionsLevelsID = '+ltrim(@OptionsLevelsID)
			
			Exec (@cmd)
			
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			
			GOTO CommitandComplete
		END

RollBackTransaction:
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
ReturnResult:
--Select @ReturnCode
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

