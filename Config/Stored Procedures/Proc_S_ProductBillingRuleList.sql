SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ProductBillingRuleList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ProductBillingRuleList]
GO

Create Procedure stp_S_ProductBillingRuleList
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/17/2003
	Created By		: Yogesh 
	Description		: This procedure returns the list of Products that are configured for Billing Rules

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = ' Select Distinct ebr.ProductsID,p.ProductName from '+ltrim(@CampDBName)+'.dbo.EmployersBillingRule ebr INNER JOIN
	 '+ltrim(@CampDBName)+'.dbo.Products p ON ebr.ProductsID = p.ProductsID and ebr.EmployersID = p.EmployersID
	  Where ebr.EmployersID = '+ltrim(@EmployersID)+'  Order By p.ProductName '

	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ProductBillingRuleList to configuser
GO
