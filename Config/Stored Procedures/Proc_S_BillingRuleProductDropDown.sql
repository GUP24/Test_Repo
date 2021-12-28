SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_BillingRuleProductDropDown]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_BillingRuleProductDropDown]
GO

Create Procedure stp_S_BillingRuleProductDropDown
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/20/2003
	Created By		: Yogesh
	Description		: This Procedure returns the Products that are configured in the BillingCycle

	Modification Date	: 1/21/2003
	Modified By		: Yogesh
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = ' Select Distinct ebc.ProductsID,p.ProductName,p.eeProductTypeID from
	'+ltrim(@CampDBName)+'.dbo.Products p 	INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle ebc
	ON p.ProductsID = ebc.ProductsID and p.EmployersID = ebc.EmployersID 
	Where ebc.EmployersID = '+ltrim(@EmployersID)+' 
	and (Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle ebc1 Where ProductsID = ebc.ProductsID and OptionsID = ebc.OptionsID and
	NOT EXISTS (Select * from '+ltrim(@CampDBName)+'.dbo.EmployersBillingRule  Where  ProductsID = ebc1.ProductsID)) > 0
	Order By p.ProductName '
	
--ebc.ProductsID not in (Select Distinct ProductsID from '+ltrim(@CampDBName)+'.dbo.EmployersBillingRule Where EmployersID = '+ltrim(@EmployersID)+')
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_BillingRuleProductDropDown to configuser
GO
