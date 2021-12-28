SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_AgeReduceRulesList    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AgeReduceRulesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AgeReduceRulesList]
GO
/****** Object:  Stored Procedure dbo.stp_S_AgeReduceRulesList    Script Date: 05/01/2002 3:08:16 PM ******/
CREATE Procedure dbo.stp_S_AgeReduceRulesList
	@EmployersID int,
	@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/18/2002
	Created By		: Yogesh P
	Description		: This procedure lists the AgeReduceRules for a specific employer

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(7800)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)
Declare @ProductsTableName varchar(100)

BEGIN
	Set  NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd1 = N''+' If Exists (Select p.* from '+ltrim(@CampDBName)+'.dbo.Products p INNER JOIN '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr ON p.ProductsID = arr.ProductsID and arr.EmployersID = p.EmployersID and arr.EmployersID = '+ltrim(@EmployersID)+')
		Set @ProductsTableName = "Products"	Else If Exists (Select p.* from '+ltrim(@CampDBName)+'.dbo.NextYearProducts p INNER JOIN '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr ON p.ProductsID = arr.ProductsID and arr.EmployersID = p.EmployersID and arr.EmployersID = '+ltrim(@EmployersID)+')
		Set @ProductsTableName = "NextYearProducts"'+''
	--	print @cmd1
	Set @paramdef = N' @ProductsTableName varchar(100) Output '
	Exec sp_executesql @cmd1,@paramdef,@ProductsTableName Output
	
	If  (@ProductsTableName is NULL OR @ProductsTableName = "")
		Set @ProductsTableName = 'Products'
	
	Set @cmd = 'Select arr.AgeReduceRulesID,arr.ProductsID ,arr.AgeReduceRuleName,
			p.ProductName,p.eeProductTypeID as SysProductTypeID,
			Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where ProductsID = arr.ProductsID)  When 0 then 0 When 1 then 2 End as NYFlag,
			Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.AgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.Options o ON
			aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = arr.ProductsID) 
			When 0 Then	Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where ProductsID = arr.ProductsID) When 0 Then 0 
			Else Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions o ON
			aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = arr.ProductsID) When 0 Then 0 Else 2 End End
			Else Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where ProductsID = arr.ProductsID) When 0 Then 1 
			Else Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions o ON
			aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = arr.ProductsID) When 0 Then 1	Else 3 End	End
			End as IsCarrierAgeDefined,IsCarrierAgeRequired = 1,RuleTypeFlag
			from  '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p
			ON p.ProductsID = arr.ProductsID	and p.EmployersID = arr.EmployersID		
			Where arr.EmployersID = '+ltrim(@EmployersID)+' 
			UNION
			Select arr1.AgeReduceRulesID,arr1.ProductsID ,arr1.AgeReduceRuleName,
			nyp.ProductName,nyp.eeProductTypeID as SysProductTypeID,
			Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.Products Where ProductsID = arr1.ProductsID)  When 0 then 1 when 1 then 2 End as NYFlag,
			Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions o ON
			aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = arr1.ProductsID) When 0 Then 
			Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.Products Where ProductsID = arr1.ProductsID) When 0 Then 0 Else
			Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.AgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.Options o ON
			aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = arr1.ProductsID) When 0 Then 0 Else 1 End	End
			Else Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.Products Where ProductsID = arr1.ProductsID) When 0 Then 2 Else
			Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.AgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.Options o ON
			aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = arr1.ProductsID) When 0 Then 1 Else 3 End End	
			End as IsCarrierAgeDefined,IsCarrierAgeRequired = 1,RuleTypeFlag
			from  '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr1 INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts  nyp
			ON nyp.ProductsID = arr1.ProductsID	and nyp.EmployersID = arr1.EmployersID		
			Where arr1.EmployersID = '+ltrim(@EmployersID)+' 
			Order By arr.AgeReduceRuleName,ProductName'
	--	Print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

