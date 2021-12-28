SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionExtOptionsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionExtOptionsList]
GO

Create Procedure dbo.stp_S_OptionExtOptionsList
	@ProductsID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/13/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Options that have not been configured for the Product

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @ProductsID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @ProductsID = 3
Set @NYFlag = 0
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

Declare @SegCvgTableName varchar(50)
Declare @OptionTableName varchar(50)
Declare @ProductTableName varchar(50)
Declare @CarrierAgeTableName varchar(50)
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @ProductTableName = 'Products'
			Set @OptionTableName = 'Options'
			Set @SegCvgTableName = 'SegmentedCoverageAmount'
			Set @CarrierAgeTableName  = 'AgeEmpProductCarrier'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @ProductTableName = 'NextYearProducts'
			Set @OptionTableName = 'NextYearOptions'
			Set @SegCvgTableName = 'NextYearSegmentedCoverageAmount'
			Set @CarrierAgeTableName  = 'NextYearAgeEmpProductCarrier'
		END
		
	Set @cmd = 'Select Distinct p.EmployersID,p.ProductsID,p.ProductName,o.OptionsID,o.OptionName,o.AgeReduceRuleID,	(Select AgeReduceRuleName from '+ltrim(@CampDBName)+'.dbo.AgeReduceRules 
	where AgeReduceRulesID = o.AgeReduceRuleID and EmployersID = o.EmployersID) as AgeReduceRuleName,o.CostAgeReduceRuleID, 
	(Select AgeReduceRuleName from  '+ltrim(@CampDBName)+'.dbo.AgeReduceRules where AgeReduceRulesID = o.CostAgeReduceRuleID 
	and EmployersID = o.EmployersID) as CostAgeReduceRuleName,o.SegmentedCoverageAmountRuleID,(Select Distinct SegmentedCoverageName from  
	'+ltrim(@CampDBName)+'.dbo.'+ltrim(@SegCvgTableName)+' Where SegmentedCoverageAmountID = o.SegmentedCoverageAmountRuleID and 
	EmployersID = o.EmployersID) as SegmentedCoverageName,Case AgeReduceRuleID When 0 Then Case CostAgeReduceRuleID When 0 Then 
	Case SegmentedCoverageAmountRuleID When 0 Then 0 Else 1 End Else 1 End Else 1 End as IsConfigured,Case isnull(aepc.CarriersID,0) When 0 Then 0 Else 1 End as IsCarrierAgeDefined
	from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' p INNER JOIN  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o
	ON p.ProductsID = o.ProductsID and p.EmployersID = o.EmployersID 
	LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@CarrierAgeTableName)+' aepc On o.CarriersID = aepc.CarriersID and o.ProductsID = aepc.ProductsID
	Where p.ProductsID = '+ltrim(@ProductsID)+' Order By OptionName '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 
 

