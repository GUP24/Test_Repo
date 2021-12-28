SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetPremiumRounding]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetPremiumRounding]
GO

Create Procedure stp_GetPremiumRounding
	@ProductsID int,
	@NYFlag tinyint,
	@NbofPayChecks int,
	@TotalPremium decimal(18,8),
	@PayPremium decimal(18,8) output

WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 9/8/2003
	Created By		: yogesh
	Description		: this procedure rounds the current values

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

BEGIN

Declare @RoundingCostRuleID int
Declare @TempPremium decimal(18,8)


if @NYFLag = 0
	Select @RoundingCostRuleID = RoundingCostRuleID from products Where productsID = @ProductsID
Else if @NYFlag = 1
	Select @RoundingCostRuleID  = RoundingCostRuleiD from NExtYearProducts Where productsiD = @ProductsID

Set @TempPremium = ((@TotalPremium * 12)/@NbofPayChecks)

If @RoundingCostRuleID > 0
	exec stp_RoundingValue @TempPremium,@RoundingCostRuleID, @PayPremium output
Else
	Set @PayPremium = round(@TempPremium,2)
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_GetPremiumRounding to eecampus
GO
