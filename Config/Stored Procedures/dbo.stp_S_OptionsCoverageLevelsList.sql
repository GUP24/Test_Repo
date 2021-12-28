SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_OptionsCoverageLevelsList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionsCoverageLevelsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionsCoverageLevelsList]
GO


/****** Object:  Stored Procedure dbo.stp_S_OptionsCoverageLevelsList    Script Date: 05/01/2002 3:08:18 PM ******/

CREATE Procedure stp_S_OptionsCoverageLevelsList
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/23/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Coverage definitions done for the Option.

	Modification Date	: 1/8/2003
	Modified By		: Yogesh
	Description		: Added CoverageDisplayOrder to the List and Ordered based on the CoverageDisplayOrder, Removed IsDefaultCoverage
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1200)
Declare @TableName varchar(50)
Declare @ProductsTableName varchar(50)
Declare @OptionsTableName varchar(50)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0 
		BEGIN
			Set @TableName  ='OptionsCoverageLevels'
			Set @ProductsTableName = 'Products'
			Set @OptionsTableName = 'Options'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearOptionsCvgLevels'
			Set @ProductsTableName = 'NextYearProducts'
			Set @OptionsTableName = 'NextYearOptions'
		END

	Else
		BEGIN
			Set @TableName  ='OptionsCoverageLevels'
			Set @ProductsTableName = 'Products'
			Set @OptionsTableName = 'Options'
		END

/* This was initlally referring to the Current Yer Table for the IsDefaultCoverage flag. 	This stp has now been changed to handle the
 Current and Next Year table scenario. -- 10/11/2002 */
 
	Set @cmd = 'Select p.ProductsID, p.ProductName,ocl.OptionsID,o.OptionName,
				ocl.eeCoverageLevelsID,ocl.CoverageName,eecl.CoverageLevelDescription, ocl.EmployersID,ocl.CoverageDisplayOrder,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearOptionsCvgLevels Where eeCoverageLevelsID = ocl.eeCoverageLevelsID and
					OptionsID = ocl.OptionsID) as NYFlag
			From '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' ocl 
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' o  ON ocl.OptionsID = o.OptionsID and ocl.EmployersID = o.EmployersID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p ON o.ProductsID = p.ProductsID and o.EmployersID = p.EmployersID 
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeCoverageLevels  eecl ON ocl.eeCoverageLevelsID = eecl.eeCoverageLevelsID 
			Where ocl.EmployersID = '+ltrim(@EmployersID)+' Order By p.ProductName,o.OptionName,ocl.CoverageName'
--			 (Select count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'  where ProductsID = p.ProductsID and EmployersID = ocl.EmployersID and 
--						NewHireDefaultCoverageID = ocl.eeCoverageLevelsID and NewHireDefaultOptionID = ocl.OptionsID )  as IsDefaultCoverage,

--	print @cmd
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Grant Execute on stp_S_OptionsCoverageLevelsList to configuser
GO


