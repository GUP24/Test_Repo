SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_OptionsCvgLevelsDropDown    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionsCvgLevelsDropDown]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionsCvgLevelsDropDown]
GO


/****** Object:  Stored Procedure dbo.stp_S_OptionsCvgLevelsDropDown    Script Date: 05/01/2002 3:08:18 PM ******/

Create Procedure dbo.stp_S_OptionsCvgLevelsDropDown
	@EmployersID int, 
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date	: 3/23/2002 
	Created By		: Yogesh P
	Description		: This Procedure returns the data that is required for the dropdowns to be used on the WebPage

	Modification Date	:  3/10/2009
	Modified By		: Subhash
	Description		: Added new fields for rel 9.05
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @EmployersID = 1
Set @NYFlag = 0
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @ProductsTableName varchar(50)
Declare @OptionsTableName varchar(50)

BEGIN
SET NOCOUNT ON	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0 
		BEGIN
			Set @ProductsTableName = 'Products'
			Set @OptionsTableName = 'Options'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @ProductsTableName = 'NextYearProducts'
			Set @OptionsTableName = 'NextYearOptions'
		END

	Else
		BEGIN
			Set @ProductsTableName = 'Products'
			Set @OptionsTableName = 'Options'
		END

-- changed 'NewHireDefaultOptionID = o.OptionsID' to 'EmployersID = 0' to return IsDefault Value as 0 for UI temperorely in the below query
	Set @cmd = 'Select p.ProductsID,p.ProductName,o.OptionsID,o.OptionName,
			Case( Select count(*)  from '+ltrim(@CampDBName)+'.dbo.Products Where ProductsID = p.ProductsID and EmployersID = 0)
				When 0 then 0 when 1 then 1 End as "IsDefault",
				o.OptOutFlag,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearOptions nyo INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts nyp 
					ON nyo.ProductsID = nyp.ProductsID and nyo.EmployersID = nyp.EmployersID Where
						nyo.OptionsID = o.OptionsID and nyo.ProductsID = p.ProductsID) as NYFlag, o.HighDeductibleFlag 
			 from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' o
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'  p ON o.ProductsID = p.ProductsID and o.EmployersID = p.EmployersID
			Where o.EmployersID = '+ltrim(@EmployersID)+' and p.eeProductTypeID IN (2,4)  Order By p.ProductName,o.OptionName '


	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

