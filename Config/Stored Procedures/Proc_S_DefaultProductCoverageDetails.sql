SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DefaultProductCoverageDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DefaultProductCoverageDetails]
GO

Create Procedure dbo.stp_S_DefaultProductCoverageDetails
	@ProductsID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By		:
	Description		:

	Modification Date	: 3/11/2003
	Modified By		: yogesh
	Description		: changed the SQL statement for ProductType 2 and 4 for OptOut to be displayed

	Modification Date	:  3/10/2009
	Modified By		: Subhash
	Description		: Added new fields for rel 9.05
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @ProductTableName varchar(50)
Declare @OptionTableName  varchar(50)
Declare @CoverageTableName varchar(50)
Declare @TableName varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef  nvarchar(100)

Declare @eeProductTypeID  int

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @ProductTableName = 'Products'
			Set @OptionTableName = 'Options'
			Set @TableName = 'DefaultProductCoverage'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @ProductTableName = 'NextYearProducts'
			Set @OptionTableName = 'NextYearOptions'
			Set @TableName = 'NextYearDefaultProductCoverage'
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
/** Case isnull(dc.OptionsID,0) When 0 Then 0 Else 1 End as IsConfigured **/
/** LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' dc ON o.OptionsID = dc.DefaultOptionsID and c.eeCoverageLevelsID = dc.DefaultCoverageLevelsID and dc.ProductsID = '+ltrim(@ProductsID)+'  **/

	If @eeProductTypeID = 11
		Set @cmd = 'Select p.ProductsID,p.ProductName,o.OptionsID,o.OptionName,o.OptOutFlag,CoverageID = 0,CoverageName = NULL,
		dc.ProcessOrder,dc.DefaultCoverageAmount,dc.EmployerKey,dc.AuditLogonID,p.EmployersID,
		Case isnull(dc.DefaultOptionsID ,0) When 0 Then 0 Else 1 End as IsConfigured
		from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' p INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o ON p.ProductsID  = o.ProductsID and p.EmployersID = o.EmployersID
		LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' dc ON o.OptionsID = dc.DefaultOptionsID and o.ProductsID = dc.ProductsID 
		Where p.ProductsID = '+ltrim(@ProductsID)+' Order By o.OptionName'
	Else If @eeProductTypeID in (5,6)
		Set @cmd = 'Select p.ProductsID,p.ProductName,o.OptionsID,o.OptionName,o.OptOutFlag,CoverageID = NULL,CoverageName = NULL,
		dc.ProcessOrder,dc.DefaultCoverageAmount,dc.EmployerKey,dc.AuditLogonID,p.EmployersID,
		Case isnull(dc.DefaultOptionsID ,0) When 0 Then 0 Else 1 End as IsConfigured
		from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' p INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o ON p.ProductsID  = o.ProductsID and p.EmployersID = o.EmployersID
		LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' dc ON o.OptionsID = dc.DefaultOptionsID and dc.ProductsID = '+ltrim(@ProductsID)+'
		Where p.ProductsID = '+ltrim(@ProductsID)+' Order By o.OptionName'
	Else If @eeProductTypeID in (2,4)
		/** 3/11/2003 START**/
		Set @cmd = 'Select p.ProductsID,p.ProductName,o.OptionsID,o.OptionName,o.OptOutFlag,c.eeCoverageLevelsID as CoverageID, c.CoverageName,
		dc.ProcessOrder,dc.DefaultCoverageAmount,dc.EmployerKey,dc.AuditLogonID,p.EmployersID,
		Case isnull(dc.DefaultOptionsID ,0) When 0 Then 0 Else 1 End as IsConfigured
		from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' p INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o ON p.ProductsID  = o.ProductsID and p.EmployersID = o.EmployersID
		LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@CoverageTableName)+' c ON  o.OptionsID = c.OptionsID and o.EmployersID = c.EmployersID
		LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' dc ON dc.DefaultOptionsID = Case o.OptOutFlag When 1 Then o.OptionsID Else c.OptionsID End and dc.DefaultCoverageLevelsID  = Case o.OptOutFlag When 1 Then 0 Else c.eeCoverageLevelsID End
		and dc.ProductsID = '+ltrim(@ProductsID)+' Where p.ProductsID = '+ltrim(@ProductsID)+' Order By o.OptionName,CoverageName '
	/** 3/11/2003 END **/
	Else If @eeProductTypeID in (1,3,7,14)
			Set @cmd = 'Select p.ProductsID,p.ProductName,o.OptionsID,o.OptionName,o.OptOutFlag,CoverageID=NULL, CoverageName=NULL,
			dc.ProcessOrder,dc.DefaultCoverageAmount,dc.EmployerKey,dc.AuditLogonID,p.EmployersID,
			Case isnull(dc.DefaultOptionsID ,0) When 0 Then 0 Else 1 End as IsConfigured
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' p INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o ON p.ProductsID  = o.ProductsID and p.EmployersID = o.EmployersID
			LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' dc ON o.OptionsID = dc.DefaultOptionsID and dc.ProductsID = '+ltrim(@ProductsID)+'
		Where p.ProductsID = '+ltrim(@ProductsID)+' Order By o.OptionName,CoverageName '
		
	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

