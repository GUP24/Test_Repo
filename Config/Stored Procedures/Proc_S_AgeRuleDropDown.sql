SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AgeRuleDropDown]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AgeRuleDropDown]
GO
Create Procedure dbo.stp_S_AgeRuleDropDown
	@EmployersID int,
	@CNFServerInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	:  11/4/2002
	Created By		: Yogesh P
	Description		: This Procedure provides the dro down information on the Age Rule.

	Modification Date	: 
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(7500)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select p.ProductsID,p.ProductName,p.eeProductTypeID,
		Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where ProductsID = p.ProductsID) When 0 then 0 When 1 then 2 End AS NYFlag,
		Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.AgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.Options o ON
		aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = p.ProductsID) 
		When 0 Then	Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where ProductsID = p.ProductsID) When 0 Then 0 
		Else Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions o ON
		aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = p.ProductsID) When 0 Then 0 Else 2 End End
		Else Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where ProductsID = p.ProductsID) When 0 Then 1 
		Else Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions o ON
		aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = p.ProductsID) When 0 Then 1	Else 3 End	End
		End as IsCarrierAgeDefined
		from '+ltrim(@CampDBName)+'.dbo.Products p INNER JOIN  '+ltrim(@CampDBName)+'.dbo.eeProductType eept 
		ON  p.eeProductTypeID = eept.eeProductTypeID and p.EmployersID = '+ltrim(@EmployersID)+'
		UNION
		Select nyp.ProductsID,nyp.ProductName,nyp.eeProductTypeID,
		Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.Products Where ProductsID = nyp.ProductsID) When 0 then 1 When 1 then 2 End AS NYFlag,
		Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions o ON
		aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = nyp.ProductsID) When 0 Then 
		Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.Products Where ProductsID = nyp.ProductsID) When 0 Then 0 Else
		Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.AgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.Options o ON
		aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = nyp.ProductsID) When 0 Then 0 Else 1 End	End
		Else Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.Products Where ProductsID = nyp.ProductsID) When 0 Then 2 Else
		Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.AgeEmpProductCarrier aepc INNER JOIN '+ltrim(@CampDBName)+'.dbo.Options o ON
		aepc.ProductsID = o.ProductsID and aepc.CarriersID = o.CarriersID Where o.ProductsID = nyp.ProductsID) When 0 Then 1 Else 3 End End	End as IsCarrierAgeDefined
		from '+ltrim(@CampDBName)+'.dbo.NextYearProducts nyp INNER JOIN  '+ltrim(@CampDBName)+'.dbo.eeProductType eept 
		ON  nyp.eeProductTypeID = eept.eeProductTypeID 	and nyp.EmployersID = '+ltrim(@EmployersID)+'  order by ProductName'

	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 


