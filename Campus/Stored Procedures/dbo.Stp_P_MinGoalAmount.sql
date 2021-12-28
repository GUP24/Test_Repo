SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Calculating the Minimum Goal Amount equal to the current contributions to date if any,  
		or if there are no contributions to date, Product minimum
CAMPUS VERSION: 6.6
DATE CREATED:	8/23/2005
AUTHOR: 	Subhash Darisipudi
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_______________________________________________________________________________
[Date]	   	[Your Name]         	[Description of Change]

********************************************************************************/

CREATE PROCEDURE stage.Stp_P_MinGoalAmount
(
@intPersonsID int,
@intEmployersID int,
@intProductsID int,
@intEventID int,
@datEventDate smalldatetime,
@datOptEffDate smalldatetime,
@fltMinGoalAmount Decimal(18,2) output,
@intOptionsID int = 0
)
AS

SET NOCOUNT ON

Declare @strPCPName1_csr varchar(30), @strPCPName2_csr varchar(30), @fltPayPeriodCost_csr decimal(18,2), @fltGoalAmount_csr decimal(18,2), 
	@datCoveBegindate_csr smalldatetime, @datCoveChangeDate_csr smalldatetime, @fltSalCorridor_Csr decimal(18,2), @OptionsID_csr int, 
	@PseudoSSN_csr varchar(100), @ProductStartDate_csr smalldatetime, @CarrierStartDate_csr smalldatetime, @intEstPat1_csr int, 
	@intEstPat2_csr int, @csrPerBenefit cursor, @intNumPaychecksRem int, @datEffDate SmallDateTime, @BillingCode_csr varchar(50), 
	@PriorCoverageMonth_csr int, @AssimentDate_crs smalldatetime, @intAppPersRecID_crs int,@intCoverageLevelsID_csr int,
	@ContributionsToDate decimal(18,2), @ProdGoalMin decimal(18,2)

select @ProdGoalMin = MinimumVolume from products where productsid = @intProductsID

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
--select '@fltGoalAmount_csr', @fltGoalAmount_csr, '@fltPayPeriodCost_csr', @fltPayPeriodCost_csr, '@intNumPaychecksRem', @intNumPaychecksRem, '@ProdGoalMin', @ProdGoalMin
Set @ContributionsToDate = @fltGoalAmount_csr - @fltPayPeriodCost_csr * @intNumPaychecksRem 

If @ContributionsToDate > @ProdGoalMin
	Set @fltMinGoalAmount = @ContributionsToDate
Else
	Set @fltMinGoalAmount = @ProdGoalMin

GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
