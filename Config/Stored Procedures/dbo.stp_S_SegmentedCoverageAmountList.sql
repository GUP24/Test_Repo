SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_SegmentedCoverageAmountList    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_SegmentedCoverageAmountList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_SegmentedCoverageAmountList]
GO
/****** Object:  Stored Procedure dbo.stp_S_SegmentedCoverageAmountList    Script Date: 05/01/2002 3:08:19 PM ******/
CREATE Procedure stp_S_SegmentedCoverageAmountList
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  3/20/2002
	Created By		: Yogesh P
	Description		: This procedure returns a list of SegmentedCoverageAmount for an Employer

	Modification Date	: 12/19/2002
	Modified By		: Yogesh
	Description		: This procedure returns a IsCarrierAgeRequired flag that indicates that AgeRule is used in the SegRule Defn.
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1200)
Declare @TableName varchar(50)
Declare @ProductsTableName varchar(50)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0 
		BEGIN
			Set @TableName = 'SegmentedCoverageAmount'
			Set @ProductsTableName = 'Products'
		END
	Else If  @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearSegmentedCoverageAmount'
			Set @ProductsTableName = 'NextYearProducts'
		END
	Else
		BEGIN
			Set  @TableName = 'SegmentedCoverageAmount'
			Set @ProductsTableName = 'Products'
		END
	
	Set @cmd = 'Select Distinct sga.ProductsID,p.ProductName,sga.SegmentedCoverageAmountID,sga.SegmentedCoverageName,
			Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearSegmentedCoverageAmount
				Where SegmentedCoverageAmountID = sga.SegmentedCoverageAmountID) When 0 then 0 Else 1 End as NYFlag,
			Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = sga.ProductsID and 
			SegmentedCoverageAmountID = sga.SegmentedCoverageAmountID and CostAgeCoverageReduceRuleID > 0) When 0 Then 0 Else 1 End
			as IsCarrierAgeRequired
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  sga
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p ON sga.ProductsID = p.ProductsID
			Where sga.EmployersID = '+ltrim(@EmployersID)+' Order By  sga.SegmentedCoverageName,p.ProductName '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_SegmentedCoverageAmountList to configuser
GO
 

