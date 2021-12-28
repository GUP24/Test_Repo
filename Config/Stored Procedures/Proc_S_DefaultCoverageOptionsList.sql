SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DefaultCoverageOptionsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DefaultCoverageOptionsList]
GO

Create Procedure stp_S_DefaultCoverageOptionsList
	@ProductsID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/22/2003
	Created By		: Yogesh
	Description		: This Procedure returns the list of Options and associated Coverages for the Products

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @ProductTableName varchar(50)
Declare @OptionTableName  varchar(50)
Declare @CoverageTableName varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef  nvarchar(100)

Declare @eeProductTypeID  int

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @ProductTableName = 'Products'
			Set @OptionTableName = 'Options'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @ProductTableName = 'NextYearProducts'
			Set @OptionTableName = 'NextYearOptions'
		END
	
	Set @cmd1 = N''+' Select @eeProductTypeID  = eeProductTypeID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' Where ProductsID = '+ltrim(@ProductsID)
	Set @paramdef = N' @eeProductTypeID int Output '
	Exec sp_executesql @cmd1,@paramdef,@eeProductTypeID Output
	
	If @eeProductTypeID = 11
		BEGIN
			If @NYFlag = 0
				Set @CoverageTableName = 'OptionsLevels'
			Else If @NYFlag = 1
				Set @CoverageTableName = 'NextYearOptionsLevels'
		END
	Else
		BEGIN
			If @NYFlag = 0
				Set @CoverageTableName = 'OptionsCoverageLevels'
			Else If @NYFlag = 1
				Set @CoverageTableName = 'NextYearOptionsCvgLevels'
		END

	If @eeProductTypeID  = 11
		Set @cmd = 'Select o.OptionsID,o.OptionName,o.OptOutFlag,c.OptionsLevelsID as CoverageID,c.LevelName as CoverageName 
		from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@CoverageTableName)+' c
		ON o.OptionsID = c.OptionsID and o.EmployersID = c.EmployersID 
		Where o.ProductsID = '+ltrim(@ProductsID)+' Order By o.OptionName,CoverageName '
	Else
		Set @cmd = 'Select o.OptionsID,o.OptionName,o.OptOutFlag,c.eeCoverageLevelsID as CoverageID, c.CoverageName from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o
		INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@CoverageTableName)+' c ON o.OptionsID = c.OptionsID and c.EmployersID = o.EmployersID 
		Where o.ProductsID = '+ltrim(@ProductsID)+' Order By o.OptionName,CoverageName '

	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_DefaultCoverageOptionsList to configuser
GO
