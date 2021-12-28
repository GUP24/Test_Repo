SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_ProductsList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ProductsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ProductsList]
GO
/****** Object:  Stored Procedure dbo.stp_S_ProductsList    Script Date: 05/01/2002 3:08:19 PM ******/
CREATE Procedure dbo.stp_S_ProductsList
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int,
	@ParamID tinyint = 0
	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/15/2002
	Created By		: Yogesh P
	Description		: This Procedure gets the List of Products defined for Current Year or Next Year

	Modification Date	: 11/21/2002
	Modified By		: Yogesh P
	Description		: This Procedure filters Producttype 9 and 10 as they should not have anything configured other than Product and Option.

	Modification Date	: 1/10/2003
	Modified By		: Yogesh P
	Description		: This Procedure filters Producttype based on the pages that are calling this method
	
	Modification Date	: 1/17/2003
	Modified By		: Yogesh P
	Description		:  Added one more ParamID for ProductBillingCycle.This Procedure returns only those Products that have not been 
	configured for Product Billing Cycle and eeProducttypeID != 8,9,10

	Modification Date	: 1/17/2003
	Modified By		: Yogesh P
	Description		: Added one more ParamID for the Option Levels Page to Handle Product Type  = 11

	Modification Date	: 3/1/2004
	Modified By		: Yogesh P
	Description		: Added 5.5 related changes.

**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @TableName varchar(50)
Declare @WhereClause varchar(2000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		Set @TableName = 'Products'
	Else If @NYFlag = 1
		Set @TableName = 'NextYearProducts'
	Else
		Set @TableName = 'Products'

	If @ParamID is null OR @ParamID  = 0
		Set @WhereClause = ''
	Else If @ParamID  = 1 -- Event Product
		Set @WhereClause = ' and p.eeProductTypeID NOT IN (9,10,12,13) '
	Else If @ParamID = 2 -- CoverageCost
		Set @WhereClause = ' and p.eeProductTypeID NOT IN (6,7,8,9,10,12,13) '
	Else If @ParamID = 3 -- Option Page
		Set @WhereClause = ' and p.eeProductTypeID NOT IN (8,9,10,12,13) '
	Else If @ParamID = 4 -- SegmentedCoverageAmount
		Set @WhereClause = ' and p.eeProductTypeID IN (3,4) '		
	Else If @ParamID = 5 -- For Billing Cycle
		Set @WhereClause = ' and p.eeProductTypeID NOT IN (8,9,10,12,13) and (Select count(*)  from '+ltrim(@CampDBName)+'.dbo.Options o Where ProductsID  = p.ProductsID and 
		NOT EXISTS (Select * from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle Where ProductsID = o.ProductsID and OptionsID = o.OptionsID)) > 0'
		
--		p.ProductsID not in (Select Distinct ProductsID from '+ltrim(@CampDBName)+'.dbo.EmployersBillingCycle Where EmployersID = '+ltrim(@EmployersID)+') '
	Else If @ParamID = 6 -- For Option Levels
		Set @WhereClause = ' and p.eeProductTypeID = 11 '
	
	Set @cmd = 'Select p.ProductsID,p.ProductName,p.ProductOrder,p.eeProductTypeID,
				eept.ProductTypeName as ProductType,p.BaseDateforCostAgeCalculationID,p.DependentFlag as IsAgeRequired,
				(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where ProductsID = p.ProductsID) as NYFlag
				from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  p INNER JOIN  '+ltrim(@CampDBName)+'.dbo.eeProductType eept 
				ON  p.eeProductTypeID = eept.eeProductTypeID 
				Where 	p.EmployersID = '+ltrim(@EmployersID)+'  '+ltrim(@WhereClause)+' order by p.ProductName'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
