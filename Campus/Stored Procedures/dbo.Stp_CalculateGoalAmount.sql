SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Will Calculate Goal Amount Based on Present Contribution of Employee and his
		/her Last contribution
CAMPUS VERSION: 4.5
DATE CREATED:	11/08/2002
AUTHOR: 	Pradeep Kumar
USED AT		Used for Automatic Recost calculation Schedule Job trigger by Cost processing table.
		Not Used in the COM Component.
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_______________________________________________________________________________
[Date]	   	[Your Name]         	[Description of Change]
01/08/2002	Pradeep			Changed Float to Decimal
02/17/2004	subhash			included additional AppPersRecordID is returned by 
					Stp_GetCurrentYearPersonBenefit_CYSave proc
01/14/2005	yogesh				added eeCoverageLevelsID to the return cursor					
********************************************************************************/

CREATE PROCEDURE stage.Stp_CalculateGoalAmount
(
@intPersonsID int,
@intEmployersID int,
@intProductsID int,
@intEventID int,
@datEventDate smalldatetime,
@datOptEffDate smalldatetime,
@PresentContribution Decimal(18,8),
@fltGoalAmount Decimal(18,8) output,
@intOptionsID int = 0
)

AS

--Set @datEventDate = convert(smalldatetime, @datEventDate, 101)
--Set @datOptEffDate = convert(smalldatetime,@datOptEffDate,101)

Declare @strPCPName1_csr varchar(30), @strPCPName2_csr varchar(30), @fltPayPeriodCost_csr decimal(18,2), @fltGoalAmount_csr decimal(18,2), 
	@datCoveBegindate_csr smalldatetime, @datCoveChangeDate_csr smalldatetime, @fltSalCorridor_Csr decimal(18,2), @OptionsID_csr int, 
	@PseudoSSN_csr varchar(100), @ProductStartDate_csr smalldatetime, @CarrierStartDate_csr smalldatetime, @intEstPat1_csr int, 
	@intEstPat2_csr int, @csrPerBenefit cursor, @intNumPaychecksRem int, @datEffDate SmallDateTime, @BillingCode_csr varchar(50), 
	@PriorCoverageMonth_csr int, @AssimentDate_crs smalldatetime, @intAppPersRecID_crs int,@intCoverageLevelsID_csr int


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
--Select '@intNumPaychecksRem', @intNumPaychecksRem, @PresentContribution, @fltGoalAmount_csr, @fltPayPeriodCost_csr
SELECT @fltGoalAmount = (@fltGoalAmount_csr - @fltPayPeriodCost_csr * @intNumPaychecksRem) + (@PresentContribution * @intNumPaychecksRem)

IF @fltGoalAmount IS NULL
	SELECT  @fltGoalAmount = 0


GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO


