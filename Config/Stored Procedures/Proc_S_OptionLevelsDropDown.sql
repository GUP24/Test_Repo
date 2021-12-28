SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionLevelsDropDown]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionLevelsDropDown]
GO

Create Procedure stp_S_OptionLevelsDropDown
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 2/23/2003
	Created By		: Yogesh
	Description		: This Procedure returns a list of Products,Options and the associated levels for Product Type 11

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare	@EmployersID int
Declare	@NYFlag tinyint 
Declare	@CNFServerInfoID int

Set @EmployersiD = 1
Set @NYFlag = 0
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @ProductTableName varchar(50)
Declare @OptionTableName varchar(50)
Declare @TableName varchar(50)

Declare @ProductsID int
Declare @OptionsID  int
Declare @ProductName varchar(50)
Declare @OptionName varchar(50)
Declare @CreditCostFlag tinyint
Declare @ProcessFlag tinyint
Declare @IsConfigured tinyint
Declare @LevelTypeFlag tinyint
Declare @cmd1 nvarchar(1500)
Declare @paramdef nvarchar(100)
Set @ProcessFlag = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @ProductTableName = 'Products'
			Set @OptionTableName =  'Options'
			Set @TableName = 'OptionsLevelsText'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @ProductTableName = 'NextYearProducts'
			Set @OptionTableName = 'NextYearOptions'
			Set @TableName = 'NextYearOptionsLevelsText'
		END

	Create Table #tmp_Cr(ProductsID int ,ProductName varchar(50),OptionsID int,OptionName varchar(50),LevelNumber tinyint,IsConfigured tinyint,LevelStatus tinyint)	
	
	If @@Error != 0 
		GOTO error_handler

	Set @cmd = ' Declare Csr_OptionsListforLevels Cursor for Select o.ProductsID,p.ProductName,o.OptionsID,o.OptionName,o.CreditCostFlag
	from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+'  p INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'  o ON p.ProductsID  = o.ProductsID and p.EmployersID = o.EmployersID
	Where o.EmployersID = '+ltrim(@EmployersID)+'  and o.OptOutFlag = 0 and p.eeProductTypeID = 11 Order By ProductName,OptionName '
	Exec (@cmd)

	If @@Error != 0 
		GOTO error_handler
	
	Open Csr_OptionsListforLevels

	If @@Error != 0 
		GOTO error_handler
	
	Fetch Next from Csr_OptionsListforLevels into @ProductsID,@ProductName,@OptionsID,@OptionName,@CreditCostFlag
	While @@Fetch_Status = 0
		BEGIN
			While @ProcessFlag <= @CreditCostFlag
				BEGIN
					Set @cmd1 = N''+' if Exists (Select * from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)+' and EmployersID =  '+ltrim(@EmployersID)+' and LevelFlag = '+ltrim(@ProcessFlag)+')
						Set @IsConfigured = 1 Else	Set @IsConfigured = 0 '
					Set @paramdef = N' @IsConfigured tinyint Output '
					Exec sp_executesql @cmd1,@paramdef,@IsConfigured Output

					If @@Error != 0 
						GOTO error_handler

					Set @cmd1 = N''+' if Exists (Select * from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)+' and EmployersID =  '+ltrim(@EmployersID)+' and LevelTypeFlag = 1)
						Set @LevelTypeFlag = 1 Else	
						begin
							if Exists (Select * from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)+' and EmployersID =  '+ltrim(@EmployersID)+' and LevelTypeFlag = 2 )
								Set @LevelTypeFlag = 2 Else	Set @LevelTypeFlag = 0
						end '
					Set @paramdef = N' @LevelTypeFlag tinyint Output '
					Exec sp_executesql @cmd1,@paramdef,@LevelTypeFlag Output
					If @@Error != 0 
						GOTO error_handler
					Insert into #tmp_Cr values(ltrim(@ProductsID),ltrim(@ProductName),ltrim(@OptionsID),ltrim(@OptionName),ltrim(@ProcessFlag),ltrim(@IsConfigured),ltrim(@LevelTypeFlag))
					If @@Error != 0 
						GOTO error_handler
					
					Set @ProcessFlag = @ProcessFlag + 1
				END		
							
				Set @ProcessFlag  = 1
				Fetch Next from Csr_OptionsListforLevels into @ProductsID,@ProductName,@OptionsID,@OptionName,@CreditCostFlag
		END
		Close Csr_OptionsListforLevels
		Deallocate Csr_OptionsListforLevels
		Select * from #tmp_Cr Order By ProductName,OptionName,LevelNumber
		goto tableEnd
	
error_handler:
	if cursor_status('local','Csr_OptionsListforLevels') <> -3
			Deallocate Csr_OptionsListforLevels
			If Exists (Select * from Sysobjects Where Name = '#tmp_Cr')
				drop table #tmp_Cr	
			goto EndResult
tableEnd:
		drop table #tmp_Cr
EndResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_OptionLevelsDropDown to configuser
GO
