SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ProductBillingCycleList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ProductBillingCycleList]
GO

Create Procedure stp_S_ProductBillingCycleList
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/17/2003
	Created By		: Yogesh 
	Description		: This Procedure returns the list of Products that are configured for the BillingCycle

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = ' Select Distinct eby.ProductsID,p.ProductName,eby.BillingCycleID,eby.BillingCycleName,
	Case eby.DateDays When 31 then "Last Day of the Month" Else convert(varchar(50),eby.DateDays) End as StartDay
	from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle eby INNER JOIN
	'+ltrim(@CampDBName)+'.dbo.Products p ON eby.ProductsID = p.ProductsID and eby.EmployersID = p.EmployersID
		Where eby.EmployersID = '+ltrim(@EmployersID)+' Order By p.ProductName '

	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ProductBillingCycleList to configuser
GO
