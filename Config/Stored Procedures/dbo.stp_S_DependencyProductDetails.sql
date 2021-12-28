SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_DependencyProductDetails    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DependencyProductDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DependencyProductDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_DependencyProductDetails    Script Date: 05/01/2002 3:08:17 PM ******/
Create Procedure stp_S_DependencyProductDetails
	@ProductsID int,
	@NYFlag tinyint  = 0,
	@CNFServerInfoID int
WITH ENCRYPTION	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/1/2002
	Created By		: Yogesh P
	Description		:This Procedure returns the DependencyProductDetails

	Modification Date	: 12/17/2002
	Modified By		: Yogesh
	Description		: This procedure returns the complete set of data that is present for the Product
**/

/** Test Variable Definition
Declare @ProductsID int
Declare @OptionsID int
Declare @NYFlag tinyint
Declare @EmployersID int
Declare @CNFServerInfoID int

Set @ProductsID = 0
Set @OptionsID = 0
Set @NYFlag = 1
Set @CNFServerInfoID  =1
Set @EmployersID = 2
End Test Variable Definition **/
Declare @CampDBName varchar(50)
Declare @cmd varchar(1600)

Declare @TableName varchar(50)
Declare @ProductsTableName varchar(50)
Declare @OptionsTableName varchar(50)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag  = 0
		BEGIN
			Set @TableName = 'DependencyProducts'
			Set @ProductsTableName = 'Products'
			Set @OptionsTableName = 'Options'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearDependencyProducts'
			Set @ProductsTableName = 'NextYearProducts'
			Set @OptionsTableName = 'NextYearOptions'
		END
	Else
		BEGIN
			Set @TableName = 'DependencyProducts'
			Set @ProductsTableName = 'Products'
			Set @OptionsTableName = 'Options'
		END
/** On 02/05/2003 **/
/** Case o.OptOutFlag When 0 Then 0 Else 1 End When 3 Then Case o.OptOutFlag When 0 Then 1 Else 0 End END as IsConfigured **/

	Set @cmd = 'Select Distinct o.ProductsID,p.ProductName,o.EmployersID,o.OptionsID,o.OptionName,o.OptOutFlag,
	o.DependencyProductFlag,dp.DependencyProductID,p1.ProductName as DependencyProductName,
	dp.DependencyPercentage,	dp.DepProductsID,dp.DependencyOptionsID,dp.EmployerKey,
	(Select OptionName from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' Where OptionsID  = dp.DependencyOptionsID) as DependencyOptionName,
	Case o.DependencyProductFlag When 0 Then 0 WHen 1 Then Case dp.PrimaryOptionsID When o.OptionsID Then 1 Else 0 End	When 2 Then 
	Case o.OptOutFlag When 0 Then 1 Else 0 End When 3 Then Case o.OptOutFlag When 0 Then 1 Else 0 End END as IsConfigured
	from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+'
	o On p.ProductsID = o.ProductsID and p.EmployersID = o.EmployersID
	LEFT OUTER JOIN ('+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' dp INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p1 ON dp.DependencyProductID = p1.ProductsID) 
	ON dp.PrimaryProductID = o.ProductsID and o.OptionsID = isnull(dp.PrimaryOptionsID,o.OptionsID) Where o.ProductsID = '+ltrim(@ProductsID)+'
	Order By p.ProductName,o.OptionName '

	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_DependencyProductDetails to configuser
GO
 



