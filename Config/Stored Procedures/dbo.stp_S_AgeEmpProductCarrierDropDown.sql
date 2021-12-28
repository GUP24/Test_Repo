SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_AgeEmpProductCarrierDropDown    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AgeEmpProductCarrierDropDown]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AgeEmpProductCarrierDropDown]
GO
/****** Object:  Stored Procedure dbo.stp_S_AgeEmpProductCarrierDropDown    Script Date: 05/01/2002 3:08:16 PM ******/
Create Procedure dbo.stp_S_AgeEmpProductCarrierDropDown
			@EmployersID int,
			@NYFlag tinyint = 0,
			@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date	: 3/24/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the List of data to be displayed in the drop downs

	Modification Date	: 3/1/2004 
	Modified By		: yogesh
	Description		:  added 5.5 changes
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @ProductsTableName varchar(50)
Declare @OptionsTableName varchar(50)
BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @NYFlag = 1
		BEGIN
			Set @OptionsTableName = 'NextYearOptions'
			Set @ProductsTableName = 'NextYearProducts'
		END
	Else
		BEGIN
			Set @ProductsTableName = 'Products'
			Set @OptionsTableName = 'Options'
		END

	Set @cmd = 'Select Distinct o.ProductsID,p.ProductName,o.CarriersID, c.Name as CarrierName 
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' o 
			INNER JOIN  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'  p ON o.ProductsID = p.ProductsID and o.EmployersID = p.EmployersID 
			INNER JOIN  '+ltrim(@CampDBName)+'.dbo.Carriers c ON c.CarriersID = o.CarriersID
			where o.EmployersID = '+ltrim(@EmployersID)+' and p.eeProductTypeID NOT IN (12,13)
			Order by p.ProductName,c.Name'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

