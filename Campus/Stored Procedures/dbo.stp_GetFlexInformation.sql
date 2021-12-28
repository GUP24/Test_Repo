SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetFlexInformation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetFlexInformation]
GO

Create Procedure dbo.stp_GetFlexInformation
	@EmployersID int,
	@PersonsID int,
	@ProductsID int,
	@NYFlag tinyint = 0
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 2/5/2004
	Created By		: yogesh
	Description		: this procedure returns the flex information for the product. 

	Modification Date	:
	Modified By		:
	Description		:
**/
/** Test Variable Definition
declare @EmployersID int
Declare @ProductsID int
declare @PersonsID int
Declare @NYFlag tinyint

Set @personsid = 215090
set @EmployersID = 1
Set @ProductsID = 1170
set @NYFlag = 0
End Test Variable Definition **/


Declare @isNewHire int
BEGIN
	exec stp_isNewHire @personsiD, @isnewHire output
	
	If @NYFlag = 0
		BEGIN
			if exists (Select * from AppPersonCoverage where productsID = @ProductsID and personsiD = @PersonsID) and @isNewHire = 1
				Select o.OptionName,
				pc.PayPeriodCostPost  as Cost from AppPersonCoverage pc INNER JOIN
				Options o ON  pc.OptionsID = o.OptionsID INNER JOIN Employers e ON e.EmployersID = pc.EmployersID
				Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and pc.ProductsID = @ProductsID
			Else if exists (Select * from PersonCoverage where productsID = @productsID and personsiD = @personsid)
				Select o.OptionName,
				pc.PayPeriodCostPost  as Cost from PersonCoverage pc INNER JOIN
				Options o ON  pc.OptionsID = o.OptionsID INNER JOIN Employers e ON e.EmployersID = pc.EmployersID
				Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and pc.ProductsID = @ProductsID
			Else
				Select o.OptionName,Cost = 0 from Options o INNER JOIN Products p ON p.ProductsID = o.ProductsID
					Where p.ProductsID = @productsID
		END
	Else If @NYFlag = 1
		BEGIN
			If exists (Select * from NextyearpersonCoverage where personsid = @personsid and productsid = @productsid)
				Select o.OptionName,
				pc.PayPeriodCostPost as Cost from NextYearPersonCoverage pc INNER JOIN
				NextYearOptions o ON  pc.OptionsID = o.OptionsID INNER JOIN Employers e ON e.EmployersID = pc.EmployersID
				Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and pc.ProductsID = @ProductsID
			Else
				Select o.OptionName, Cost = 0 from NextYearOptions o INNER JOIN NextYearProducts p ON o.ProductsID = p.ProductsID
				Where o.ProductsID = @productsID
		END
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
