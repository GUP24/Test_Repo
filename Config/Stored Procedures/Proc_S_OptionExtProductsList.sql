SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionExtProductsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionExtProductsList]
GO

Create Procedure dbo.stp_S_OptionExtProductsList
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/13/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Products that have atleast one Option COnfigured for wither Cost\Volume Age Rule or Segmented Rule

	Modification Date	: 1/10/2003
	Modified By		: Yogesh P
	Description		: This procedure filters certain producttypes

	Modification Date	: 3/1/2004
	Modified By		: yogesh
	Description		:  added 5.5 related changes
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @EmployersID = 1
Set @NYFlag = 0
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

Declare @ProductTableName varchar(50)
Declare @OptionTableName varchar(50)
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
	
	/** On 02/02/2003 **/
	/** and p.eeProductTypeID NOT IN (3,4,5,6,7,8)  Order By p.ProductName ' **/
	
	Set @cmd = 'Select Distinct p.ProductsID,p.ProductName,p.eeProductTypeID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' p INNER JOIN
	'+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o On p.ProductsID = o.ProductsID and o.EmployersID = p.EmployersID 
	Where p.EmployersID = '+ltrim(@EmployersID)+' and (o.CostAgeReduceRuleID > 0 OR o.AgeReduceRuleID > 0 OR o.SegmentedCoverageAmountRuleID > 0)
	and p.eeProductTypeID NOT IN (7,8,12,13)  Order By p.ProductName '

	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

