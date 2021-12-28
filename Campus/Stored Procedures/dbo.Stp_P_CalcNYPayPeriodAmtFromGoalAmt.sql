
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Will Calculate NY Pay period amount based on NY Goal amount contribution.
CAMPUS VERSION: 6.6
DATE CREATED:	8/12/2005
AUTHOR: 	Subhash Darisipudi
USED AT		Web
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_______________________________________________________________________________
4/17/2008	Subhash         	Cost Rounding rules (new Amount Rounding Rule) applied

********************************************************************************/

CREATE PROCEDURE stage.Stp_P_CalcNYPayPeriodAmtFromGoalAmt
(
@intPersonsID int,
@intEmployersID int,
@intProductsID int,
@intEventID int,
@datEventDate smalldatetime,
@PresentContribution Decimal(18,2),
@fltPayPeriodAmount Decimal(18,2) output,
@intOptionsID int = 0
)
AS

SET NOCOUNT ON

Declare @dtEffDate Smalldatetime, @intNumPaychecksRem Int

Declare @MinVolume decimal(18,4), @MaxVolume decimal(18,4), @RoundingCostRuleID int, @fltTempPayPeriodAmount decimal(18,8)

Select @MinVolume = MinimumVolume, @MaxVolume = MaximumVolume, @RoundingCostRuleID = RoundingCostRuleID from NextYearProducts where ProductsID = @intProductsID

exec stp_GetNextYearEffectiveDate @intPersonsID, @intEmployersID, @intProductsID, @intEventID , @datEventDate, Null, @dtEffDate OUTPUT, @intOptionsID

exec stp_NextYearNumberOfPayChecksRemaining @intPersonsID, @intProductsID, @intEmployersID, @dtEffDate, @intNumPaychecksRem OUTPUT


--Select '@intNumPaychecksRem', @intNumPaychecksRem, '@dtEffDate', @dtEffDate
If @intNumPaychecksRem > 1
	SELECT @fltTempPayPeriodAmount = @PresentContribution/@intNumPaychecksRem
else
	SELECT @fltTempPayPeriodAmount = @PresentContribution

IF (@fltTempPayPeriodAmount IS NULL OR @fltTempPayPeriodAmount < 0)
	SELECT  @fltTempPayPeriodAmount = 0

set @fltPayPeriodAmount = @fltTempPayPeriodAmount

If @RoundingCostRuleID = 30
	begin
		If @fltPayPeriodAmount > 0 And @intNumPaychecksRem > 0 And (@fltPayPeriodAmount * @intNumPaychecksRem) < @MinVolume
			exec Stp_RoundingValue @fltTempPayPeriodAmount, 6 , @fltPayPeriodAmount output --Round Up

		If @fltPayPeriodAmount > 0 And @intNumPaychecksRem > 0 And (@fltPayPeriodAmount * @intNumPaychecksRem) > @MaxVolume
			exec Stp_RoundingValue @fltTempPayPeriodAmount, 7 , @fltPayPeriodAmount output --Round down
	end
Else
	exec Stp_RoundingValue @fltTempPayPeriodAmount, @RoundingCostRuleID , @fltPayPeriodAmount output



GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO


