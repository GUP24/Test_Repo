SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_OEDefaultsandReplaceOptions    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OEDefaultsandReplaceOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OEDefaultsandReplaceOptions]
GO


/****** Object:  Stored Procedure dbo.stp_S_OEDefaultsandReplaceOptions    Script Date: 05/01/2002 3:08:18 PM ******/

Create Procedure stp_S_OEDefaultsandReplaceOptions
	@EmployersID int,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/6/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the AE Default Replace Options 

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select nyp.Productsid,nyp.ProductName,nyp.eeProductTypeID,nyo.OptionsID,nyo.OptionName,
			od.OEDefaultOptionID,odnyo.OptionName as OEDefaultOptionName,od.CYtoNYEOIRuleFlag,
			od.OEDefaultCoverageID,odnyocl.CoverageName as OEDefaultCoverageName,OD.OEDefaultCoverageAmount,
			odro.ReplaceOptionsID,onyo.OptionName as ReplaceOptionName,
			isnull(od.OEDefaultLastYearOptionFlag,0) as OEDefaultLastYearOptionFlag
			from '+ltrim(@CampDBName)+'.dbo.NextYearProducts nyp INNER JOIN 
			('+ltrim(@CampDBName)+'.dbo.NextYearOptions nyo 
			LEFT OUTER JOIN ( '+ltrim(@CampDBName)+'.dbo.OEDefaultReplaceOptions odro INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions onyo
					ON odro.ReplaceOptionsID = onyo.OptionsID)
			ON nyo.OptionsID = odro.OptionsID) ON nyp.ProductsID = nyo.ProductsID
			LEFT OUTER JOIN ('+ltrim(@CampDBName)+'.dbo.OEDefaults od  LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptions odnyo 
				ON od.OEDefaultOptionID = odnyo.OptionsID
			LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearOptionsCvgLevels odnyocl 
				ON od.OEDefaultCoverageID = odnyocl.eeCoverageLevelsID
		 	and od.OEDefaultOptionID = odnyocl.OptionsID) ON od.ProductsID = nyp.ProductsID
			Where nyp.EmployersID = '+ltrim(@EmployersID)+' Order By nyp.ProductsID,nyo.OptionsID ' 

	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

