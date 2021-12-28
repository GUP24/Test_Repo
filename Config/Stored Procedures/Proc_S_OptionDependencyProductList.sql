SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionDependencyProductList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionDependencyProductList]
GO

Create Procedure stp_S_OptionDependencyProductList
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/15/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Products that have their dependency product configured

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

Declare @OptionTableName varchar(50)
Declare @ProductTableName varchar(50)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @OptionTableName = 'Options'
			Set @ProductTableName = 'Products'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @OptionTableName = 'NextYearOptions'
			Set @ProductTableName = 'NextYearProducts'
		END
		
	Set @cmd = 'Select Distinct p.ProductsID,p.ProductName,p.eeProductTypeID  from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' p INNER JOIN
	'+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o ON p.ProductsID = o.ProductsID and p.EmployersID = o.EmployersID
	Where p.EmployersID= '+ltrim(@EmployersID)+' and o.DependencyProductFlag > 0 Order By p.ProductName '
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_OptionDependencyProductList  to  configuser
GO
 

