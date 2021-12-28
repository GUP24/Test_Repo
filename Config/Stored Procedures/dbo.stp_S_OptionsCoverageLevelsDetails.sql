SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_OptionsCoverageLevelsDetails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionsCoverageLevelsDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionsCoverageLevelsDetails]
GO


/****** Object:  Stored Procedure dbo.stp_S_OptionsCoverageLevelsDetails    Script Date: 05/01/2002 3:08:18 PM ******/

Create Procedure dbo.stp_S_OptionsCoverageLevelsDetails
	@OptionsID int,
	@NYFlag tinyint= 0,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/23/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the details of the Coverages defined for a specific option

	Modification Date	:  1/8/2003
	Modified By		: Yogesh Padgaokar
	Description		: Added CoverageDisplayOrder to the List of Fields, NewHireDefaulCoverage not returned

	Modification Date	:  3/10/2009
	Modified By		: Subhash
	Description		: Added new fields for rel 9.05
**/

/** Test Variable Definition
Declare @OptionsID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @OptionsID = 259
Set @NYFlag = 0
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)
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
	/** Added CoverageDisplayOrder **/
	Set @cmd = 'Select p.ProductsID, p.ProductName,ocl.OptionsID,o.OptionName,ocl.eeCoverageLevelsID,ocl.CoverageName,eecl.CoverageLevelDescription,
			ocl.EmployersID,ocl.EmployerKey,ocl.DataChangeDate,ocl.AuditLogonID,ocl.CoverageDisplayOrder, 
			ocl.MinMonthHSAAmount, ocl.MaxMonthHSAAmount, ocl.EmployerHSAContribution, o.HighDeductibleFlag, 
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
				where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
				where CNFLogonID = ocl.AuditlogonID)) as LastLogonName,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearOptionsCvgLevels Where eeCoverageLevelsID = ocl.eeCoverageLevelsID and
					OptionsID = ocl.OptionsID) as NYFlag
			From '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' ocl 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' o  ON ocl.OptionsID = o.OptionsID and ocl.EmployersID = o.EmployersID
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p ON o.ProductsID = p.ProductsID and o.EmployersID = p.EmployersID 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeCoverageLevels eecl  ON ocl.eeCoverageLevelsID = eecl.eeCoverageLevelsID
				Where ocl.OptionsID = '+ltrim(@OptionsID)
			 --(Select count(*) from '+ltrim(@CampDBName)+'.dbo.Products where ProductsID = p.ProductsID and EmployersID = ocl.EmployersID and 
			--			NewHireDefaultCoverageID = ocl.eeCoverageLevelsID )  as IsDefaultCoverage,
--	print @cmd
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

