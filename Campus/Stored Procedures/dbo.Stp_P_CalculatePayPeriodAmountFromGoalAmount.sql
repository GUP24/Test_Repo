SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Will Calculate Pay period amount based on the current Goal amount contribution and 
		the new Goal Amount
CAMPUS VERSION: 6.6
DATE CREATED:	8/8/2005
AUTHOR: 	Subhash Darisipudi
USED AT		Web
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_______________________________________________________________________________
4/17/2008	Subhash         	Cost Rounding rules (new Amount Rounding Rule) applied

********************************************************************************/

CREATE PROCEDURE stage.Stp_P_CalculatePayPeriodAmountFromGoalAmount
(
@intPersonsID int,
@intEmployersID int,
@intProductsID int,
@intEventID int,
@datEventDate smalldatetime,
@datOptEffDate smalldatetime,
@PresentContribution Decimal(18,2),
@fltPayPeriodAmount Decimal(18,2) output,
@intOptionsID int = 0
)
AS

SET NOCOUNT ON

Declare @strPCPName1_csr varchar(30), @strPCPName2_csr varchar(30), @fltPayPeriodCost_csr decimal(18,2), @fltGoalAmount_csr decimal(18,2), 
	@datCoveBegindate_csr smalldatetime, @datCoveChangeDate_csr smalldatetime, @fltSalCorridor_Csr decimal(18,2), @OptionsID_csr int, 
	@PseudoSSN_csr varchar(100), @ProductStartDate_csr smalldatetime, @CarrierStartDate_csr smalldatetime, @intEstPat1_csr int, 
	@intEstPat2_csr int, @csrPerBenefit cursor, @intNumPaychecksRem int, @datEffDate SmallDateTime, @BillingCode_csr varchar(50), 
	@PriorCoverageMonth_csr int, @AssimentDate_crs smalldatetime, @intAppPersRecID_crs int,@intCoverageLevelsID_csr int

Declare @MinVolume decimal(18,4), @MaxVolume decimal(18,4), @RoundingCostRuleID int, @fltTempPayPeriodAmount decimal(18,8), @fltContributionToDate decimal(18,2)

Select @MinVolume = MinimumVolume, @MaxVolume = MaximumVolume, @RoundingCostRuleID = RoundingCostRuleID from Products where ProductsID = @intProductsID

exec stp_GetEffectiveDate @intPersonsID, @intEmployersID, @intProductsID , @intEventID , @datEventDate, @datOptEffDate ,@datEffDate OUTPUT, @intOptionsID

EXEC Stp_GetCurrentYearPersonBenefit_CYSave @intPersonsID, @intProductsID, @intEmployersID, @datEffDate, @csrResults = @csrPerBenefit OUTPUT
FETCH NEXT FROM @csrPerBenefit INTO @strPCPName1_csr, @strPCPName2_csr, @fltPayPeriodCost_csr, @fltGoalAmount_csr, @datCoveBegindate_csr, 
				@datCoveChangeDate_csr, @fltSalCorridor_Csr, @OptionsID_csr, @PseudoSSN_csr, @ProductStartDate_csr, 
				@CarrierStartDate_csr, @intEstPat1_csr, @intEstPat2_csr, @BillingCode_csr, @PriorCoverageMonth_csr, @AssimentDate_crs, @intAppPersRecID_crs,
				@intCoverageLevelsID_csr


EXEC stp_NumberOfPayChecksRemaining @intPersonsID, @intProductsID, @intEmployersID, @datEffDate, @intNumPaychecksRem OUTPUT
if @fltPayPeriodCost_csr is null
	Set @fltPayPeriodCost_csr = 0
if @fltGoalAmount_csr is null
	Set @fltGoalAmount_csr = 0
if @intNumPaychecksRem is null 
	Set @intNumPaychecksRem = 0

--Select '@intNumPaychecksRem', @intNumPaychecksRem, @PresentContribution, @fltGoalAmount_csr, @fltPayPeriodCost_csr, @RoundingCostRuleID
set @fltContributionToDate = @fltGoalAmount_csr - (@fltPayPeriodCost_csr * @intNumPaychecksRem)
If @intNumPaychecksRem > 1
	SELECT @fltTempPayPeriodAmount = (@PresentContribution - @fltContributionToDate)/@intNumPaychecksRem
else
	SELECT @fltTempPayPeriodAmount = @PresentContribution - @fltContributionToDate

IF (@fltTempPayPeriodAmount IS NULL OR @fltTempPayPeriodAmount < 0)
	SELECT  @fltTempPayPeriodAmount = 0

set @fltPayPeriodAmount = @fltTempPayPeriodAmount

If @RoundingCostRuleID = 30
	begin
		If @fltPayPeriodAmount > 0 And @intNumPaychecksRem > 0 And ((@fltPayPeriodAmount * @intNumPaychecksRem) + @fltContributionToDate) < @MinVolume
			exec Stp_RoundingValue @fltTempPayPeriodAmount, 6 , @fltPayPeriodAmount output --Round Up

		If @fltPayPeriodAmount > 0 And @intNumPaychecksRem > 0 And ((@fltPayPeriodAmount * @intNumPaychecksRem) + @fltContributionToDate) > @MaxVolume
			exec Stp_RoundingValue @fltTempPayPeriodAmount, 7 , @fltPayPeriodAmount output --Round down
	end
else
		exec Stp_RoundingValue @fltTempPayPeriodAmount, @RoundingCostRuleID , @fltPayPeriodAmount output



GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO


