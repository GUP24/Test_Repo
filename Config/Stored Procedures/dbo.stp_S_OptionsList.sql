SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/****** Object:  Stored Procedure dbo.stp_S_OptionsList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionsList]
GO
/****** Object:  Stored Procedure dbo.stp_S_OptionsList    Script Date: 05/01/2002 3:08:19 PM ******/
Create Procedure [dbo].stp_S_OptionsList
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/2/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Options defined for an Employer

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @ProductsTableName varchar(50)
Declare @TableName varchar(50)
-- Added for New table in Campus5.0 DefaultProductCoverage, sdarisipudi on 1/28/03
-- Also added 'dbo' prefix to create stored procedure name
Declare @DefaultCvgTableName varchar(50)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @ProductsTableName = 'Products'
			Set @TableName = 'Options'
			Set @DefaultCvgTableName = 'DefaultProductCoverage'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @ProductsTableName = 'NextYearProducts'
			Set @TableName = 'NextYearOptions'
			Set @DefaultCvgTableName = 'NextYearDefaultProductCoverage'
		END
	Else
		BEGIN
			Set @ProductsTableName = 'Products'
			Set @TableName = 'Options'
			Set @DefaultCvgTableName = 'DefaultProductCoverage'
		END

	Set @cmd = 'Select o.ProductsID, p.ProductName, p.eeProductTypeID, o.OptionsID, o.OptionDisplayOrder, o.OptionProcessOrder, o.OptionName,
			case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' cp LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@DefaultCvgTableName)+' d ON cp.ProductsID = d.ProductsID and cp.EmployersID = d.EmployersID 
				 where cp.ProductsID = o.productsid and d.DefaultOptionsID = o.OptionsID) when 0 then 0 else 1  end as NewHireDefaultOption,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearOptions Where OptionsID = o.OptionsID) as NYFlag
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'  p, '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' o  
			where o.ProductsID = p.ProductsID and o.EmployersID = p.EmployersID and o.EmployersID = '+ltrim(@EmployersID)+' order by p.ProductName, o.OptionName'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO

Grant Execute on stp_S_OptionsList  to configuser
GO
