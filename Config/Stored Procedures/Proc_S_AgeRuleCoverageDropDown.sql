SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AgeRuleCoverageDropDown]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AgeRuleCoverageDropDown]
GO

Create Procedure stp_S_AgeRuleCoverageDropDown
	@ProductsID int,
	@NYFlag int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/13/2002
	Created By		: Yogesh P
	Description		: This procedure returns a list of Coverages that are applicable in the Age Rule Coverage drop down for the Product

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @ProductsID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int
Set @ProductsID = 10
Set @NYFlag = 0
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @CoverageTableName varchar(50)
Declare @OptionTableName varchar(50)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @NYFlag = 0
		BEGIN
			Set @CoverageTableName = 'OptionsCoverageLevels'
			Set @OptionTableName = 'Options'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @CoverageTableName = 'NextYearOptionsCvgLevels'
			Set @OptionTableName = 'NextYearOptions'
		END
	
	Set @cmd = 'Select Distinct eeCoverageLevelsID,CoverageName from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@CoverageTableName)+' ocl INNER JOIN 
	'+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o ON ocl.OptionsID = o.OptionsID Where o.ProductsID = '+ltrim(@ProductsID)+' Order By
	ocl.CoverageName '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_AgeRuleCoverageDropDown to configuser
GO
 

