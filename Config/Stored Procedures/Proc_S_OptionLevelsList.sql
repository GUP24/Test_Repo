SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionLevelsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionLevelsList]
GO

Create Procedure dbo.stp_S_OptionLevelsList
	@EmployersID int,
	@NYFlag tinyint  = 0,
	@CNFServerInfoID int
	

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 2/23/2003
	Created By		: Yogesh
	Description		: This Procedure returns a list of Products\Options that have been configured for the Option Level

	Modification Date 	Modified By	Description 
	--------------------------------------------------------------------------------------------------------------------------
	3/1/2004		SD		New Colums Added in Select
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)
Declare @ProductTableName varchar(50)
Declare @OptionTableName varchar(50)
Declare @TableName varchar(50)

BEGIN
	SET NOCOUNT ON		
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @TableName = 'OptionsLevelsText'
			Set @ProductTableName = 'Products'
			Set @OptionTableName = 'Options'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearOptionsLevelsText'
			Set @ProductTableName = 'NextYearProducts'
			Set @OptionTableName = 'NextYearOptions'
		END
	
			
	Set @cmd = ' Select Distinct olt.ProductsID,p.ProductName,olt.OptionsID,o.OptionName,olt.LevelFlag,olt.LevelText,o.CreditCostFlag, olt.EOIProcessFlag, olt.EOIAmountFlag, olt.EOIPermittedAmount, olt.NewHireEOIPermittedAmount from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' olt 
	INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' p ON  olt.ProductsID = p.ProductsID and olt.EmployersID = p.EmployersID
	INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o ON olt.ProductsID = o.ProductsID and olt.OptionsID = o.OptionsID and olt.EmployersID = o.EmployersID
	Where olt.EmployersID = '+ltrim(@EmployersID)+' Order By p.ProductName, o.OptionName '
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
