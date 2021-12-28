SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionRuleOptionsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionRuleOptionsList]
GO

Create Procedure stp_S_OptionRuleOptionsList
	@ProductsID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/13/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Options that have not been configured for the Product

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

Declare @OptionTableName varchar(50)
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		Set @OptionTableName = 'Options'
	Else If @NYFlag = 1
		Set @OptionTableName = 'NextYearOptions'
		
	Set @cmd = 'Select OptionsID,OptionName from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' Where 
	 ProductsID = '+ltrim(@ProductsID)+' and CostAgeReduceRuleID = 0 AND AgeReduceRuleID  = 0 and 
	 SegmentedCoverageAmountRuleID =  0 Order By OptionName '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_OptionRuleOptionsList to configuser
GO
 

