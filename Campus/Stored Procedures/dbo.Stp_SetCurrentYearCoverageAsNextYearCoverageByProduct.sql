IF EXISTS (SELECT * FROM SYSOBJECTS 
		WHERE ID = OBJECT_ID(N'[dbo].[Stp_SetCurrentYearCoverageAsNextYearCoverageByProduct]') 
AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)

DROP PROCEDURE [dbo].[Stp_SetCurrentYearCoverageAsNextYearCoverageByProduct]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		SetCurrentYearCoverageAsNextYearCoverage
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
____________________________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
				Modified NextYearBenCvgPer table for PersonsID and PersonCoveragesID
07/01/2002	Srikanth	Removed Temp Table 
07/23/2002	Srikanth	added code for new columns in the tables
02/14/2003	Pradeep		Add logic for Product Type 11
09/08/2003	Subhash		Added logic to handle Salary Corridor for Product Type 3,4
09/19/2003  kbeke       If Campus Unadministered Product we do not want to transfer CY to NY
11/10/2003	yogesh			if EOIRuleFLag = 0 and NYVolume > CYVolume do not pend
12/31/2003	Subhash		NY EOI record eff dates are same as CY EOI record dates #5504
03/08/2004	subhash		For Multi-level prodtype 11, EOI record is evaluated and moved to Nextyear
04/11/2004	Subhash		OptionsID passed into GI amount procedure
06/24/2004	yogesh			Added new parameters to "stp_GetGuaranteedIssueAmount" to handle Age Reduction Processing
****************************************************************************************************/
CREATE PROCEDURE dbo.Stp_SetCurrentYearCoverageAsNextYearCoverageByProduct
(
	@intPersonsID int,    
	@intEmployersID int,
	@intProductsID int,
	@intAuditLogonID int,
	@intEventID int,
	@intClassID int
)

AS
SET NOCOUNT ON
--Select 'fffffffffffffffffff'
DECLARE @intCYAppPersonRecordID int, @intCYPersonsCoverageID int, @intCYOptionsID int, @sCYPCPName1 varchar(100), @sCYPCPName2 varchar(100), @intCYEstPCP1Patient TINYINT,
	@intCYEstPCP2Patient TINYINT, @intCYeeCoverageLevelsID int, @dtCYCoverageBegindate smallDatetime, @dtCYCoverageChangedate smallDatetime, @fCYPayPeriodCostPre Decimal(18,2), 
	@fCYMonthlyCostPre Decimal(18,2), @fCYMonthlyCostPost Decimal(18,2), @intTaxFlag TINYINT, @sCYBillingCode  varchar(50),@fNYMonthlyCostPre Decimal(18,2), @fNYMonthlyCostPost Decimal(18,2),
	@fNYMonthlyCost Decimal(18,2), @fNYPayPeriodCostPost Decimal(18,2), @fNYPayPeriodCostPre Decimal(18,2), @fCYPayPeriodCostPost Decimal(18,2), @fCYPremium Decimal(18,2), 
	@fCYAssignmentDate smallDatetime,@fCYRate Decimal(18,4), @fCYRatePer Decimal(18,2), @fCYVolume Decimal(18,2), @fCYGoalAmount Decimal(18,2), @intNoOfPayChecks int, @intProductTypeID int, @intCYtoNYEOIRuleFlag int, 
	@intEOIrecordPresent int, @fNYPremium Decimal(18,2), @fNYRate Decimal(18,4), @fNYRatePer Decimal(18,2), @fNYVolume Decimal(18,2), @fNYGoalAmount Decimal(18,2), @fNYEOIMonthlyCost Decimal(18,2), 
	@fNYEOIPremium Decimal(18,2), @fNYEOIRate Decimal(18,4), @fNYEOIRatePer Decimal(18,2), @fNYEOIVolume Decimal(18,2), @fNYEOIGoalAmount Decimal(18,2), @intAddCoverage int, @intCount1 int, 
	@intCount2 int, @ReplaceCount int, @intCount int, @dtNextYearPlanStartDate smalldatetime, @intCYEOIOptionsID int, @intCYEOIeeCoverageLevelsID int, 
	@intCYPriorCoverageMonth int, @fCYEOIVolume int, @intMaxPCID int, @intMaxPendPCID int, @intOptOutFlag int, @intCreditCostFlag int , @intGrandFatherFlag int, @intReplaceOptionFlag int, 
	@intParOptionsID int, @dtCBD smalldatetime, @dtCCD smalldatetime, @EventDate 	smalldatetime, @fCoverageAmount Decimal(18,2), @intDepRecordID int, 
	@intAppDeprecordID int, @intDepCovID int, @intEOIFlag int, @fNYPayPeriodCost Decimal(18,2), @fNYEOIPayPeriodCost Decimal(18,2), @intRowCount TINYINT,
	@datOptTermDate SMALLDATETIME, @intOptTermFlag SMALLINT, @intGrandFatherOptFlag SMALLINT, @fltSalCorridor FLOAT(8), @dtCYProdStartDate SMALLDATETIME,
	@dtCYCarrierStartDate SMALLDATETIME, @dtCYCarrierTermDate SMALLDATETIME, @dtCYProdOptCovTermDate SMALLDATETIME, @dtCYCovCostChangeDate SMALLDATETIME,
	@FSAMaxVol Decimal(18,2), @intOptOutFlag1 int, @intCYtoNYEOIRuleFlag1 int, @LevelString varchar(50), 
	@CYSalary decimal(18,2), @NYSalary decimal(18,2), @SalaryCorridorFlag bit, @NYApprovedVolume Decimal(18,2), @NYPendingVolume Decimal(18,2),
	@dtCYEOICoverageBegindate smalldatetime, @dtCYEOICoverageChangedate smalldatetime, @TableFlag int
Declare @dtcCYEOICovCostChangeDate smalldatetime, @fcCYEOIPayPeriodCostPre decimal(18,2), @fcCYEOIPayPeriodCostPost decimal(18,2), @fcCYEOIMonthlyCostPre decimal(18,2), @fcCYEOIMonthlyCostPost decimal(18,2),
	@fcCYEOIRate decimal(18,4), @fcCYEOIRatePer decimal(18,2), @dtcCYEOIProofRequiredDate smalldatetime, @tCYEOIConfirmationFlag int, @dtCYEOIConfirmationDateTime smalldatetime, @MoveEOILevelRecord int, 
	@intcCYEOIPendingPersRecordID int

Set @MoveEOILevelRecord = 0
Declare @VolumeAge int, @OriginalVolume decimal(18,8),@EOIVolumeAge int,@EOIOriginalVolume decimal(18,8)
-- Next Year Product Details
SELECT @dtNextYearPlanStartDate = ProductPlanStartDate,
	@fltSalCorridor = SalaryCorridor,
	@intProductTypeID = eeProductTypeID,
	@FSAMaxVol = MaximumVolume
FROM NextYearProducts 
WHERE EmployersID = @intEmployersID 
AND ProductsID = @intProductsID


-- If it is a Campus Unadministered Product, we DO NOT want to move the benefit from CY to NY
if @intProductTypeID = 9 
    begin
        set @intAddCoverage = 0
        return
    end


-- CY Salary
select @CYSalary = 
	case Products.SalaryTypesID
		when 1 then PersonSalaryValue.Salary1Value
		when 2 then PersonSalaryValue.Salary2Value
		when 3 then PersonSalaryValue.Salary3Value
		when 4 then PersonSalaryValue.Salary4Value
		when 5 then PersonSalaryValue.Salary5Value
		when 6 then PersonSalaryValue.Salary6Value
		when 7 then PersonSalaryValue.Salary7Value
	end 
	from 
		PersonSalaryValue, 
		Products
	where
		Products.ProductsID            = @intProductsID and
		Products.EmployersID           = @intEmployersID and
		PersonSalaryValue.PersonsID    = @intPersonsID and
		PersonSalaryValue.EmployersID  = @intEmployersID

-- NY Salary
select @NYSalary = 
	case NextYearProducts.SalaryTypesID
		when 1 then NextYearSalaries.Salary1Value
		when 2 then NextYearSalaries.Salary2Value
		when 3 then NextYearSalaries.Salary3Value
		when 4 then NextYearSalaries.Salary4Value
		when 5 then NextYearSalaries.Salary5Value
		when 6 then NextYearSalaries.Salary6Value
		when 7 then NextYearSalaries.Salary7Value
	end 
	from 
		NextYearSalaries, 
		NextYearProducts
	where
		NextYearProducts.ProductsID  = @intProductsID and
		NextYearProducts.EmployersID = @intEmployersID and
		NextYearSalaries.PersonsID   = @intPersonsID


Set @SalaryCorridorFlag = 0 -- For Salary Change from CY to NY
If @NYSalary > @CYSalary -- Salary Increase
	Set @SalaryCorridorFlag = 1


SELECT @intNoOfPayChecks = NbOfPayChecks 
FROM NextYearPayCycle , NextYearSalaries 
WHERE NextYearPayCycle.PayCycleID = NextYearSalaries.PayCycleID 
AND NextYearSalaries.PersonsID = @intPersonsID

SELECT @intCYtoNYEOIRuleFlag = CYtoNYEOIRuleFlag 
FROM OEDefaults 
WHERE EmployersID = @intEmployersID 
AND ProductsID = @intProductsID

SELECT @intRowCount = COUNT(*) 
FROM AppPersonCoverage 
WHERE PersonsID = @intPersonsID 
AND ProductsID = @intProductsID 
AND EmployersID = @intEmployersID 
AND eeApprovalFlagID = 1 
AND DateDiff(day,CoverageChangeDate, @dtNextYearPlanStartdate) > 0 
AND (CoverageEndDate IS NULL OR DATEDIFF(DAY, @dtNextYearPlanStartdate, CoverageEndDate ) > 0)

--select 'row count', @intRowCount, '@intProductsID', @intProductsID, '@dtNextYearPlanStartdate', @dtNextYearPlanStartdate
IF @intRowCount > 0
BEGIN
	SELECT TOP 1 @intCYAppPersonRecordID = AppPersonRecordID, 
			@intCYPersonsCoverageID = PersonsCoverageID,
			@intCYOptionsID = OptionsID, 
			@sCYPCPName1 = PCPName1,
			@sCYPCPName1 = PCPName1,
			@intCYEstPCP1Patient = EstPCP1Patient,
			@intCYEstPCP2Patient = EstPCP2Patient,
 			@intCYeeCoverageLevelsID = eeCoverageLevelsID, 
			@dtCYCoverageBegindate = CoverageBegindate, 
			@dtCYCoverageChangedate = CoverageChangeDate, 
			@dtCYProdStartDate = ProductStartDate,
			@dtCYCarrierStartDate = CarrierStartDate,
			@dtCYCarrierTermDate = CarrierTerminationDate,
			@dtCYProdOptCovTermDate = ProdOptCovTerminationDate,
			@dtCYCovCostChangeDate = CoverageCostChangeDate,
			@fCYPayPeriodCostPre = PayPeriodCostPre, 
			@fCYPayPeriodCostPost = PayPeriodCostPost, 
			@fCYMonthlyCostPre = MonthlyCostPre, 
			@fCYMonthlyCostPost = MonthlyCostPost, 
			@fCYPremium = MonthlyPremium,
			@fCYAssignmentDate = AssignmentDate, 
			@fCYRate = Rate,
			@fCYRatePer = RatePer, 
			@fCYVolume = Volume, 
			@fCYGoalAmount = GoalAmount,
			@intTaxFlag = TaxFlag,
			@sCYBillingCode = BillingCode,
			@intCYPriorCoverageMonth  = PriorCoverageMonth ,
			@VolumeAge = VolumeAge,
			@OriginalVolume = OriginalVolume
		FROM AppPersonCoverage 
		WHERE PersonsID = @intPersonsID 
		AND ProductsID = @intProductsID 
		AND EmployersID = @intEmployersID 
		AND eeApprovalFlagID = 1 
		AND DATEDIFF(DAY, CoverageChangeDate, @dtNextYearPlanStartdate) > 0 
		AND (CoverageEndDate IS NULL OR DATEDIFF(DAY, @dtNextYearPlanStartdate, CoverageEndDate ) > 0)
		order by SaveOrder desc
END
ELSE
BEGIN
	SELECT TOP 1 @intCYAppPersonRecordID = -1, 
			@intCYPersonsCoverageID = PersonsCoverageID,
			@intCYOptionsID = OptionsID, 
			@sCYPCPName1 = PCPName1,
			@sCYPCPName1 = PCPName1,
			@intCYEstPCP1Patient = EstPCP1Patient,
			@intCYEstPCP2Patient = EstPCP2Patient,
			@intCYeeCoverageLevelsID = eeCoverageLevelsID, 
			@dtCYCoverageBegindate = CoverageBegindate, 
			@dtCYCoverageChangedate = CoverageChangeDate, 
			@dtCYProdStartDate = ProductStartDate,
			@dtCYCarrierStartDate = CarrierStartDate,
			@dtCYCarrierTermDate = CarrierTerminationDate,
			@dtCYProdOptCovTermDate = ProdOptCovTerminationDate,
			@dtCYCovCostChangeDate = CoverageCostChangeDate,
			@fCYPayPeriodCostPre = PayPeriodCostPre, 
			@fCYPayPeriodCostPost = PayPeriodCostPost, 
			@fCYMonthlyCostPre = MonthlyCostPre, 
			@fCYMonthlyCostPost = MonthlyCostPost, 
			@fCYPremium = MonthlyPremium, 
			@fCYRate = Rate,
			@fCYRatePer = RatePer,  
			@fCYVolume = Volume, 
			@fCYGoalAmount = GoalAmount,
			@fCYAssignmentDate = AssignmentDate,
			@intTaxFlag = TaxFlag,
			@sCYBillingCode = BillingCode,
			@intCYPriorCoverageMonth  = PriorCoverageMonth ,
			@VolumeAge = VolumeAge,
			@OriginalVolume = OriginalVolume
			FROM PersonCoverage 
			WHERE PersonsID = @intPersonsID 
			AND ProductsID = @intProductsID 
			AND EmployersID = @intEmployersID 
			AND DATEDIFF(DAY, CoverageChangeDate , @dtNextYearPlanStartdate) > 0 
			AND (CoverageEndDate IS NULL OR DATEDIFF(DAY, @dtNextYearPlanStartdate, CoverageEndDate ) > 0)

END
if isnull(@intCYOptionsID,0) < 1
	Begin
	SET @intAddCoverage = 0
	Return
	End
Set @intCYEOIOptionsID = 0

-- Check for EOI COverage 
IF EXISTS(SELECT * FROM PendingPersCoverage 
		WHERE PersonsCoverageID = @intCYPersonsCOverageID) 
--		AND AppPersonRecordID = @intCYAppPersonRecordID) 
BEGIN
	SELECT TOP 1 @intCYEOIOptionsID = OptionsID, 
		@intCYEOIeeCoverageLevelsID = eeCoverageLevelsID, 
		@dtCYEOICoverageBegindate = CoverageBegindate, 
		@dtCYEOICoverageChangedate = CoverageChangeDate, 
		@fCYEOIVolume = Volume,
		@EOIOriginalVolume = OriginalVolume
	FROM PendingPersCoverage 
	WHERE PersonsCoverageID = @intCYPersonsCoverageID 
	order by DataChangeDate desc
--	AND AppPersonRecordID = @intCYAppPersonRecordID
END

SET @intEOIrecordPresent = 0

IF @intCYEOIOptionsID IS NOT NULL AND @intCYEOIOptionsID > 0 
	SET @intEOIrecordPresent = 1

IF @intCYeeCoverageLevelsID IS NULL 
	SET @intCYeeCoverageLevelsID = 0

SET @intReplaceOptionFlag = 0
SET @intAddCoverage = 0
--Select '@intEOIrecordPresent1', @intEOIrecordPresent

SELECT @intOptOutFlag = OptoutFlag,
	@intCreditCostFlag = CreditCostFlag, 
	@intGrandFatherOptFlag = GrandFatherOptionFlag,
	@datOptTermDate = OptionTerminationDate,
	@intOptTermFlag = OptionTerminationAppFlag
FROM NextYearOptions 
WHERE OptionsID = @intCYOptionsID 
AND ProductsID = @intProductsID 
AND EmployersID = @intEmployersID

Select @intOptOutFlag1 = @intOptOutFlag

if @intEOIrecordPresent = 1
	Begin
	SELECT @intOptOutFlag = OptoutFlag,
		@intCreditCostFlag = CreditCostFlag, 
		@intGrandFatherOptFlag = GrandFatherOptionFlag,
		@datOptTermDate = OptionTerminationDate,
		@intOptTermFlag = OptionTerminationAppFlag
	FROM NextYearOptions 
		WHERE OptionsID = @intCYEOIOptionsID 
		AND ProductsID = @intProductsID 
		AND EmployersID = @intEmployersID
	End
Set @intCYtoNYEOIRuleFlag1 = 0
if @intCYtoNYEOIRuleFlag = 3 
	Begin
	if @intOptOutFlag1 = 1
		Begin
		Set @intCYtoNYEOIRuleFlag1 = @intCYtoNYEOIRuleFlag
		Set @intCYtoNYEOIRuleFlag = 1
		end
	else
		Begin
		Set @intCYtoNYEOIRuleFlag = 2
		End
	end

--Select '@intCYtoNYEOIRuleFlag1', @intCYtoNYEOIRuleFlag1, '@intCYtoNYEOIRuleFlag', @intCYtoNYEOIRuleFlag
IF @intOptTermFlag = 1 AND @datOptTermDate < @dtNextYearPlanStartDate AND @intGrandFatherOptFlag = 1
	SELECT @intGrandFatherFlag = 1
ELSE
	SELECT @intGrandFatherFlag = 0
--print @intGrandFatherFlag
SELECT @intCount = COUNT(*) FROM NextYearClassesOptions 
WHERE ProductsID = @intProductsID 
AND EmployersID = @intEmployersID 
AND OptionsID = @intCYOptionsID 
AND eeClassID = @intClassID 

IF @intCount > 0
BEGIN

	IF (@intProductTypeID = 2 or @intProductTypeID = 4) and @intOptOutFlag = 0
	BEGIN
		SELECT @intCount1 = count(*) from NextYearOptionsCvgLevels where OptionsID = @intCYOptionsID and 
			eeCoverageLevelsID = @intCYeeCoverageLevelsID and EmployersID = @intEmployersID
		IF @intCount1 > 0 
			SET @intAddCoverage = 1
	END
	ELSE
	BEGIN
		SET @intAddCoverage = 1
	END
END
ELSE
BEGIN
	IF @intGrandFatherFlag = 1 
	BEGIN
		SET @intAddCoverage = 1
	END
	ELSE
	BEGIN			
		SELECT @intParOptionsID = OptionsID 
		FROM NextYearEmpNegOptions 
		WHERE NegativeOptionsID = @intCYOptionsID 
		AND ProductsID = @intProductsID 
		AND EmployersID = @intEmployersID

		IF @intParOptionsID IS NOT NULL
		BEGIN
			SELECT @intCount2 = COUNT(*) FROM NextYearClassesOptions 
			WHERE ProductsID = @intProductsID 
			AND EmployersID = @intEmployersID 
			AND OptionsID = @intParOptionsID 
			AND eeClassID = @intClassID 				

			--Select 'Negative Option Check  : ', @intCount2
			IF @intCount2 > 0
			BEGIN
				IF (@intProductTypeID = 2 OR @intProductTypeID = 4) AND @intOptOutFlag = 0
				BEGIN
					SELECT @intCount1 = COUNT(*) FROM NextYearOptionsCvgLevels 
					WHERE OptionsID = @intParOptionsID 
					AND eeCoverageLevelsID = @intCYeeCoverageLevelsID 
					AND EmployersID = @intEmployersID

					IF @intCount1 > 0 
						SET @intAddCoverage = 1
				END
				ELSE
				BEGIN
					SET @intAddCoverage = 1
				END
			END
		END
		ELSE -- 	Check for replace Option
		BEGIN
			SELECT @replaceCount = COUNT(*) 
			FROM OEDefaultReplaceOptions 
			WHERE ProductsID = @intProductsID 
			AND OptionsID = @intCYOptionsID 
			AND EmployersID = @intEmployersID

			IF @replaceCount = 1 
			BEGIN
				SELECT @intCYOptionsID = ReplaceOptionsID 
				FROM OEDefaultReplaceOptions 
				WHERE ProductsID = @intProductsID 
				AND OptionsID = @intCYOptionsID 
				AND EmployersID = @intEmployersID

				SET @intAddCoverage = 1
				SET @intReplaceOptionFlag = 1

				--Select 'Replace Options ID Check :', @intCYOptionsID
			END
		END
	END
END
--Select '@intAddCoverage', @intAddCoverage
IF @intAddCoverage = 1
BEGIN
	SET @Eventdate = getdate()

	-- Get Person Coverage ID from NextYear Persons COverage and Next Year Pending Pers COverage
	SELECT @intMaxPCID = ISNULL(MAX(PersonsCoverageID),0) +1 FROM NextYearPersonCoverage
	Select @intMaxPendPCID = ISNULL(MAX(PersonsCoverageID),0) + 1 FROM NextYearPendingPersCoverage

	IF @intMaxPCID < @intMaxPendPCID
		SET @intMaxPCID = @intMaxPendPCID

	--Get Coverage Begin Date and Coverage End date for New COverage and Dependents COverage 
	IF @intReplaceOptionFlag = 0 --or @intProductTypeID  <> 7
	BEGIN
		SET @dtCBD = @dtCYCoverageBegindate
		SET @dtCCD = @dtCYCoverageChangedate
	END
	ELSE
	BEGIN
		SET @dtCBD = @dtNextYearPlanStartDate
		SET @dtCCD = @dtNextYearPlanStartDate
	END
	IF @intProductTypeID = 7
	BEGIN
		SET @dtCBD = @dtNextYearPlanStartDate
		SET @dtCCD = @dtNextYearPlanStartDate
	END
--print @intReplaceOptionFlag
--Print @dtCBD
	-- Process Different coverage based on Optout, Credit costs and Gran father options
	IF (@intOptOutFlag = 1 and  @intCreditCostFlag = 0) or @intGrandFatherFlag = 1
	BEGIN
--		Select 'Optout'

		INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
							CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
							CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
							eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
							EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
							PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
							Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
							ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
		VALUES(@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, @intCYeeCoverageLevelsID, @dtCBD, 
			@dtCCD, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
			@dtCYCovCostChangeDate,'', 1, @intEventID, @Eventdate, @sCYPCPName1, @sCYPCPName2, @intCYEstPCP1Patient, 
			@intCYEstPCP2Patient, @fCYAssignmentDate, @fCYPayPeriodCostPre, 
			isnull(@fCYPayPeriodCostPost,0), isnull(@fCYGoalAmount,0), isnull(@fCYMonthlyCostPre,0), isnull(@fCYMonthlyCostPost,0), 
			isnull(@fCYPremium,0), isnull(@fCYVolume,0),
			Null, isnull(@fCYRate,0), isnull(@fCYRatePer,0), @intTaxFlag, @sCYBillingCode, 0, GetDate(),0, Null, 
			@intCYPriorCoverageMonth, @intAuditLogonID,@VolumeAge,@OriginalVolume)
	END
	ELSE 
	BEGIN

		IF @intProductTypeID = 7
		Begin
			IF @intTaxFlag = 0
			BEGIN
				Set @fNYGoalAmount = @fCYPayPeriodCostPost * @intNoOfPayChecks
				Set @fNYVolume = @fNYGoalAmount
				Set @fNYMonthlyCostPost = (@fCYPayPeriodCostPost * @intNoOfPayChecks)/12
				Set @fNYMonthlyCostPre = 0
			END
			ELSE IF @intTaxFlag = 1
			BEGIN
				Set @fNYGoalAmount = @fCYPayPeriodCostPre * @intNoOfPayChecks
				Set @fNYVolume = @fNYGoalAmount
				Set @fNYMonthlyCostPre = (@fCYPayPeriodCostPre * @intNoOfPayChecks)/12
				Set @fNYMonthlyCostPost = 0
			END
			ELSE IF @intTaxFlag = 2
			BEGIN
				Set @fNYGoalAmount = @fCYPayPeriodCostPost * @intNoOfPayChecks
				Set @fNYVolume = @fNYGoalAmount
				Set @fNYMonthlyCostPost = (@fCYPayPeriodCostPost * @intNoOfPayChecks)/12
				Set @fNYMonthlyCostPre = 0
			END
			ELSE IF @intTaxFlag = 3
			BEGIN
				Set @fNYGoalAmount = 0 
				Set @fNYVolume = @fNYGoalAmount
				Set @fNYMonthlyCostPost = (@fCYPayPeriodCostPost * @intNoOfPayChecks)/12
				Set @fNYMonthlyCostPre = (@fCYPayPeriodCostPre * @intNoOfPayChecks)/12
			END				
			If @fNYGoalAmount > @FSAMaxVol 
				Begin
				Set @intAddCoverage = 0
				End
			Else	
				Begin			
				INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
							CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
							CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
							eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
							EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
							PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
							Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
							ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID)
					values
					(@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, 0, @dtCBD, @dtCCD, null,
					@dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, @dtCYCovCostChangeDate, 
					'', 1, @intEventID, @Eventdate , Null, Null, @intCYEstPCP1Patient, @intCYEstPCP2Patient, 
					@fCYAssignmentDate, isnull(@fCYPayPeriodCostPre,0), isnull(@fCYPayPeriodCostPost,0), isnull(@fNYGoalAmount,0), 
					isnull(@fNYMonthlyCostPre,0), isnull(@fNYMonthlyCostPost,0), 0, isnull(@fNYVolume,0), NULL, 0, 0, @intTaxFlag, 
					@sCYBillingCode, 0, GetDate(),0, Null, @intCYPriorCoverageMonth, @intAuditLogonID)
				End
		End
		Else if @intProductTypeID in (1,2)
		Begin
 			exec dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYOptionsID , @intEventID, 
				@Eventdate, @dtNextYearPlanStartDate , 1, @intCYeeCoverageLevelsID , 0, 0.0, @fNYPayPeriodCost outPut, 
				@fNYMonthlyCost outPut, @fNYPremium outPut, @fNYRate outPut, @fNYRatePer outPut, @fNYVolume outPut, @intEOIFlag  OutPut	
		
			--Setting Nulls to zeros
			IF @fNYPayPeriodCost IS NULL
				SET @fNYPayPeriodCost = 0
			IF @fNYMonthlyCost IS NULL
				SET @fNYMonthlyCost = 0
			IF @fNYPremium IS NULL
				SET @fNYPremium = 0
			IF @fNYRate IS NULL
				SET @fNYRate = 0
			IF @fNYRatePer IS NULL
				SET @fNYRatePer = 0
			IF @fNYVolume IS NULL
				SET @fNYRate = 0
			--

			IF @intTaxFlag = 0
			BEGIN
				SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
				SELECT @fNYPayPeriodCostPre = 0
				SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
				SELECT @fNYMonthlyCostPre = 0			
			END
			ELSE IF @intTaxFlag = 1
			BEGIN
				SELECT @fNYPayPeriodCostPost = 0
				SELECT @fNYPayPeriodCostPre = @fNYPayPeriodCost
				SELECT @fNYMonthlyCostPost = 0
				SELECT @fNYMonthlyCostPre = @fNYMonthlyCost
			END
			ELSE IF @intTaxFlag = 2
			BEGIN
				SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
				SELECT @fNYPayPeriodCostPre = 0
				SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
				SELECT @fNYMonthlyCostPre = 0
			END
			-- Insert Data in Next Year person Coverage			

			INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
							CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
							CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
							eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
							EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
							PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
							Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
							ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID)
			values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, @intCYeeCoverageLevelsID, @dtCBD, 
				@dtCCD, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
				@dtCYCovCostChangeDate, '', 1, @intEventID, @Eventdate ,@sCYPCPName1, @sCYPCPName2, 
				@intCYEstPCP1Patient, @intCYEstPCP2Patient, @fCYAssignmentDate, isnull(@fNYPayPeriodCostPre,0), 
				isnull(@fNYPayPeriodCostPost,0), 0, isnull(@fNYMonthlyCostPre,0), isnull(@fNYMonthlyCostPost,0), 
				isnull(@fNYPremium,0), isnull(@fNYVolume,0), NULL, isnull(@fNYRate,0), 
				isnull(@fNYRatePer,0), @intTaxFlag, @sCYBillingCode, 0, GetDate(),0, Null, @intCYPriorCoverageMonth, @intAuditLogonID)
		END
		ELSE IF @intProductTypeID in (3,4)
		BEGIN
--			Select '@intEOIrecordPresent', @intEOIrecordPresent
			if @VolumeAge > 0
				BEGIN
					IF @intEOIrecordPresent = 1 -- process pending perscoverage calculates new cocts with existing volume and saves changes
						begin
							EXEC dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYEOIOptionsID , @intEventID, 
								@Eventdate, @dtNextYearPlanStartDate , 1, @intCYEOIeeCoverageLevelsID , 4, @fCYEOIVolume, @fNYEOIPayPeriodCost outPut, 
								@fNYEOIMonthlyCost outPut, @fNYEOIPremium outPut, @fNYEOIRate outPut, @fNYEOIRatePer outPut, @fNYEOIVolume outPut, @intEOIFlag  OutPut
								
							INSERT INTO NextYearPendingPersCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, 
										eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, 
										ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
										CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1,
										PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
										PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost,
										MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, 
										ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, TaxFlag, BillingCode, 
										ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
							values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYEOIOptionsID, @intEmployersID, @intCYEOIeeCoverageLevelsID, 
								@dtCYEOICoverageBegindate, @dtCYEOICoverageChangedate, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
								@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate ,Null, Null, @intCYEstPCP1Patient, 
								@intCYEstPCP2Patient, @fCYAssignmentDate, 
								Case When @intTaxFlag = 1 then isnull(@fNYEOIPayPeriodCost,0) Else 0 End,
								Case When @intTaxFlag in (0,2) then isnull(@fNYEOIPayPeriodCost,0) Else 0 End,0,
								Case When @intTaxFlag = 1 then isnull(@fNYEOIMonthlyCost,0) Else 0 End,
								Case When @intTaxFlag in (0,2) then isnull(@fNYEOIMonthlyCost,0) Else 0 End,
								isnull(@fNYEOIPremium,0), isnull(@fCYEOIVolume,0), 
								NULL, 2, NULL, NULL, NULL, 'Evidence of Insurability', NULL, 
								@dtNextYearPlanStartDate, isnull(@fNYEOIRate,0), isnull(@fNYEOIRatePer,0), @intTaxFlag, 
								@sCYBillingCode, 0, GetDate(),0, Null, @intCYPriorCoverageMonth, @intAuditLogonID,@VolumeAge,@EOIOriginalVolume)
						end
					
					exec dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYOptionsID , 
							@intEventID, @Eventdate, @dtNextYearPlanStartDate , 1, @intCYEOIeeCoverageLevelsID , 4, 
							@fCYVolume, @fNYPayPeriodCost outPut, @fNYMonthlyCost outPut, @fNYPremium outPut, 
							@fNYRate outPut, @fNYRatePer outPut, @fNYVolume outPut, @intEOIFlag  OutPut,'',
							@VolumeAge Output, @OriginalVolume Output
					
					INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
							CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
							CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
							eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
							EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
							PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
							Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
							ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
					values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, @intCYeeCoverageLevelsID, 
						@dtCBD, @dtCCD, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
						@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate, Null, Null, @intCYEstPCP1Patient, 
						@intCYEstPCP2Patient, @fCYAssignmentDate,
						Case When @intTaxFlag = 1 then isnull(@fNYPayPeriodCost,0) Else 0 End,
						Case When @intTaxFlag in (0,2) then isnull(@fNYPayPeriodCost,0) Else 0 End,0,
						Case When @intTaxFlag = 1 then isnull(@fNYMonthlyCost,0) Else 0 End,
						Case When @intTaxFlag in (0,2) then isnull(@fNYMonthlyCost,0) Else 0 End,
						isnull(@fNYPremium,0), isnull(@fCYVolume,0), 
						NULL, isnull(@fNYRate,0), isnull(@fNYRatePer,0), @intTaxFlag, 
						@sCYBillingCode, 0, GetDate(),0, Null, @intCYPriorCoverageMonth, @intAuditLogonID,@VolumeAge,@OriginalVolume)
				END
			Else
				BEGIN
					IF @intEOIrecordPresent = 1 
					BEGIN
		--				Select 'optid', @intCYEOIOptionsID
						EXEC dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYEOIOptionsID , @intEventID, 
								@Eventdate, @dtNextYearPlanStartDate , 1, @intCYEOIeeCoverageLevelsID , 0, 0.0, @fNYEOIPayPeriodCost outPut, 
								@fNYEOIMonthlyCost outPut, @fNYEOIPremium outPut, @fNYEOIRate outPut, @fNYEOIRatePer outPut, @fNYEOIVolume outPut, @intEOIFlag  OutPut,
								'',@EOIVolumeAge output, @EOIOriginalVolume output

		--				Select 'vol', @fNYEOIVolume

						--Setting Nulls to zeros
						IF @fNYEOIPayPeriodCost IS NULL
							SET @fNYEOIPayPeriodCost = 0
						IF @fNYEOIMonthlyCost IS NULL
							SET @fNYEOIMonthlyCost = 0
						IF @fNYEOIPremium IS NULL
							SET @fNYEOIPremium = 0
						IF @fNYEOIRate IS NULL
							SET @fNYEOIRate = 0
						IF @fNYEOIRatePer IS NULL
							SET @fNYEOIRatePer = 0
						IF @fNYEOIVolume IS NULL
							SET @fNYEOIVolume = 0

						if (@SalaryCorridorFlag = 1) 
							Begin
							EXEC dbo.Stp_CalculateNYVolumeForSalaryCorridor @intPersonsID, @intEmployersID, @intProductsID,@fltSalCorridor, 
								@fCYVolume, @fCYEOIVolume, @fNYEOIVolume, @NYApprovedVolume OUTPUT, @NYPendingVolume OUTPUT, @intEOIFlag OUTPUT
							End

						if @intCYtoNYEOIRuleFlag1 = 3 
							Set @intEOIFlag = 1

						If @intEOIFlag = 1 
						Begin
							if @intCYtoNYEOIRuleFlag1 < 3 
							Begin
								exec dbo.Stp_GetGuaranteedIssueAmount @intEmployersID, @intProductsID, @intCYEOIOptionsID, @intPersonsID, @intEventID, 1, @fCoverageAmount output,
								null,null,@EOIVolumeAge,@intCYEOIeeCoverageLevelsID,0
							End
							else
							Begin
								Set @fCoverageAmount = 0
							End

		--					Select 'dddd', @fCoverageAmount , @fCYVolume

							If @fCoverageAmount > @fCYVolume
							Begin
		--						Select '@intCYtoNYEOIRuleFlag',@intCYtoNYEOIRuleFlag
								If @intCYtoNYEOIRuleFlag in (1,0)
								Begin
									Set @fNYVolume = @fCYVolume
		--							Select '@fCYVolume',@fCYVolume
								End
								Else if @intCYtoNYEOIRuleFlag  = 2
								Begin
									Set @fNYVolume = @fCoverageAmount
									Set @intCYOptionsID = @intCYEOIOptionsID
		--							Select 'Opt,Vol',@intCYEOIOptionsID, @fCoverageAmount
								End
							End
							Else
							Begin
								Set @fNYVolume = @fCYVolume
							End

							if @SalaryCorridorFlag = 1 -- consider salary change 
							begin
								Set @fNYVolume = @NYApprovedVolume
								Set @fNYEOIVolume = @NYPendingVolume
							end

							exec dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYOptionsID , 
									@intEventID, @Eventdate, @dtNextYearPlanStartDate , 1, @intCYEOIeeCoverageLevelsID , 2, 
									@fNYVolume, @fNYPayPeriodCost outPut, @fNYMonthlyCost outPut, @fNYPremium outPut, 
									@fNYRate outPut, @fNYRatePer outPut, @fNYVolume outPut, @intEOIFlag  OutPut,'',
									@VolumeAge Output, @OriginalVolume Output

							--Setting Nulls to zeros
							IF @fNYPayPeriodCost IS NULL
								SET @fNYPayPeriodCost = 0
							IF @fNYMonthlyCost IS NULL
								SET @fNYMonthlyCost = 0
							IF @fNYPremium IS NULL
								SET @fNYPremium = 0
							IF @fNYRate IS NULL
								SET @fNYRate = 0
							IF @fNYRatePer IS NULL
								SET @fNYRatePer = 0
							IF @fNYVolume IS NULL
								SET @fNYVolume = 0
							--

							IF @intTaxFlag = 0
							BEGIN
								SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
								SELECT @fNYPayPeriodCostPre = 0
								SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
								SELECT @fNYMonthlyCostPre = 0			
							END
							ELSE IF @intTaxFlag = 1
							BEGIN
								SELECT @fNYPayPeriodCostPost = 0
								SELECT @fNYPayPeriodCostPre = @fNYPayPeriodCost
								SELECT @fNYMonthlyCostPost = 0
								SELECT @fNYMonthlyCostPre = @fNYMonthlyCost
							END
							ELSE IF @intTaxFlag = 2
							BEGIN
								SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
								SELECT @fNYPayPeriodCostPre = 0
								SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
								SELECT @fNYMonthlyCostPre = 0
							END
		--Select '@fNYVolume', @fNYVolume
							INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
									CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
									CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
									eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
									EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
									PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
									Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
									ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
							values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, @intCYeeCoverageLevelsID, 
								@dtCBD, @dtCCD, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
								@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate, Null, Null, @intCYEstPCP1Patient, 
								@intCYEstPCP2Patient, @fCYAssignmentDate, isnull(@fNYPayPeriodCostPre,0), isnull(@fNYPayPeriodCostPost,0), 
								0, isnull(@fNYMonthlyCostPre,0), isnull(@fNYMonthlyCostPost,0), isnull(@fNYPremium,0), isnull(@fNYVolume,0), 
								NULL, isnull(@fNYRate,0), isnull(@fNYRatePer,0), @intTaxFlag, 
								@sCYBillingCode, 0, GetDate(),0, Null, @intCYPriorCoverageMonth, @intAuditLogonID,@VolumeAge,@OriginalVolume)

							IF @intTaxFlag = 0
							BEGIN
								SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
								SELECT @fNYPayPeriodCostPre = 0
								SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
								SELECT @fNYMonthlyCostPre = 0			
							END
							ELSE IF @intTaxFlag = 1
							BEGIN
								SELECT @fNYPayPeriodCostPost = 0
								SELECT @fNYPayPeriodCostPre = @fNYEOIPayPeriodCost
								SELECT @fNYMonthlyCostPost = 0
								SELECT @fNYMonthlyCostPre = @fNYEOIMonthlyCost
							END
							ELSE IF @intTaxFlag = 2
							BEGIN
								SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
								SELECT @fNYPayPeriodCostPre = 0
								SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
								SELECT @fNYMonthlyCostPre = 0
							END

							INSERT INTO NextYearPendingPersCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, 
										eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, 
										ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
										CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1,
										PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
										PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost,
										MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, 
										ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, TaxFlag, BillingCode, 
										ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
							values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYEOIOptionsID, @intEmployersID, @intCYEOIeeCoverageLevelsID, 
								@dtCYEOICoverageBegindate, @dtCYEOICoverageChangedate, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
								@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate ,Null, Null, @intCYEstPCP1Patient, 
								@intCYEstPCP2Patient, @fCYAssignmentDate, isnull(@fNYPayPeriodCostPre,0), isnull(@fNYPayPeriodCostPost,0), 
								0, isnull(@fNYMonthlyCostPre,0), isnull(@fNYMonthlyCostPost,0), isnull(@fNYEOIPremium,0), isnull(@fNYEOIVolume,0), 
								NULL, 2, NULL, NULL, NULL, 'Evidence of Insurability', NULL, 
								@dtNextYearPlanStartDate, isnull(@fNYEOIRate,0), isnull(@fNYEOIRatePer,0), @intTaxFlag, 
								@sCYBillingCode, 0, GetDate(),0, Null, @intCYPriorCoverageMonth, @intAuditLogonID,@EOIVolumeAge,@EOIOriginalVolume)

						End
						else if @intEOIFlag = 0
						Begin

							--Select 'CY eoi NY not EOI'
							IF @intTaxFlag = 0
							BEGIN
								SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
								SELECT @fNYPayPeriodCostPre = 0
								SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
								SELECT @fNYMonthlyCostPre = 0			
							END
							ELSE IF @intTaxFlag = 1
							BEGIN
								SELECT @fNYPayPeriodCostPost = 0
								SELECT @fNYPayPeriodCostPre = @fNYEOIPayPeriodCost
								SELECT @fNYMonthlyCostPost = 0
								SELECT @fNYMonthlyCostPre = @fNYEOIMonthlyCost
							END
							ELSE IF @intTaxFlag = 2
							BEGIN
								SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
								SELECT @fNYPayPeriodCostPre = 0
								SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
								SELECT @fNYMonthlyCostPre = 0
							END

							if @SalaryCorridorFlag = 1 -- consider salary change 
							begin
								Set @fNYVolume = @NYApprovedVolume
							end

							INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
									CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
									CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
									eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
									EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
									PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
									Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
									ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
							values
									(@intMaxPCID, @intPersonsID, @intProductsID, @intCYEOIOptionsID, @intEmployersID, @intCYEOIeeCoverageLevelsID, 
									@dtCBD, @dtCCD, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
									@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate ,Null, Null, @intCYEstPCP1Patient, 
									@intCYEstPCP2Patient, @fCYAssignmentDate, isnull(@fNYPayPeriodCostPre,0), isnull(@fNYPayPeriodCostPost,0), 
									0, isnull(@fNYMonthlyCostPre,0), isnull(@fNYMonthlyCostPost,0), isnull(@fNYEOIPremium,0), isnull(@fNYEOIVolume,0), 
									NULL, isnull(@fNYEOIRate,0), isnull(@fNYEOIRatePer,0), @intTaxFlag,  
									@sCYBillingCode, 0, GetDate(),0, Null, @intCYPriorCoverageMonth, @intAuditLogonID,@VolumeAge,@OriginalVolume)
						END					
					END
				ELSE IF @intEOIrecordPresent = 0
					BEGIN
						EXEC dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYOptionsID , @intEventID, 
								@Eventdate, @dtNextYearPlanStartDate , 1, @intCYeeCoverageLevelsID , 0, 0.0, @fNYEOIPayPeriodCost outPut, 
								@fNYEOIMonthlyCost outPut, @fNYEOIPremium outPut, @fNYEOIRate outPut, @fNYEOIRatePer outPut, @fNYEOIVolume outPut, @intEOIFlag  OutPut,'',
								@EOIVolumeAge,@EOIOriginalVolume

						--Select '@intEOIFlag', @intEOIFlag
						--Setting Nulls to zeros
						IF @fNYEOIPayPeriodCost IS NULL
							SET @fNYEOIPayPeriodCost = 0
						IF @fNYEOIMonthlyCost IS NULL
							SET @fNYEOIMonthlyCost = 0
						IF @fNYEOIPremium IS NULL
							SET @fNYEOIPremium = 0
						IF @fNYEOIRate IS NULL
							SET @fNYEOIRate = 0
						IF @fNYEOIRatePer IS NULL
							SET @fNYEOIRatePer = 0
						IF @fNYEOIVolume IS NULL
							SET @fNYEOIVolume = 0

						If @fCYVolume >= @fNYEOIVolume
						Begin
							Set @intEOIFlag = 0
						End
		/**				Else if  (@fCYVolume < @fNYEOIVolume) and @intCYtoNYEOIRuleFlag = 0 -- TTWEB 5257 yogesh start change NOT REQUIRED
							BEGIN
								Set @intEOIFlag = 0
							END
							-- end change**/

						if (@SalaryCorridorFlag = 1) or (@intCYtoNYEOIRuleFlag = 0 and @fCYVolume < @fNYEOIVolume)-- ttweb 5257 NOT REQUIRED
						Begin
							EXEC dbo.Stp_CalculateNYVolumeForSalaryCorridor @intPersonsID, @intEmployersID, @intProductsID,	@fltSalCorridor, 
								@fCYVolume, @fCYEOIVolume, @fNYEOIVolume, @NYApprovedVolume OUTPUT, @NYPendingVolume OUTPUT, @intEOIFlag OUTPUT
						End

						if @intCYtoNYEOIRuleFlag = 3
							Set @intEOIFlag = 1	
		--				Select '@intEOIFlag', @intEOIFlag , '@intCYtoNYEOIRuleFlag', @intCYtoNYEOIRuleFlag
		--				If @intEOIFlag = 1 and @intCYtoNYEOIRuleFlag > 0
						If @intEOIFlag = 1
						Begin
							if @intCYtoNYEOIRuleFlag1 < 3
							Begin
								exec dbo.Stp_GetGuaranteedIssueAmount @intEmployersID, @intProductsID, @intCYOptionsID, @intPersonsID, @intEventID, 1, @fCoverageAmount output,
								null,null,@EOIVolumeAge,@intCYeeCoverageLevelsID,0
		--						Select '@fCoverageAmount-1-1-', @fCoverageAmount
							End
							Else
							Begin	
								Set @fCoverageAmount = 0
							End

		--					Select '@fCoverageAmount---', @fCoverageAmount, '@fCYVolume--', @fCYVolume
							If @fCoverageAmount > @fCYVolume
							Begin
		/* 						IF @fltSalCorridor > 0
									SET @fNYVolume = @fCYVolume + @fltSalCorridor
		*/
								If @intCYtoNYEOIRuleFlag in (1,0)
									Set @fNYVolume = @fCYVolume
								Else if @intCYtoNYEOIRuleFlag  = 2
									Set @fNYVolume = @fCoverageAmount
							End
							Else
							Begin
								Set @fNYVolume = @fCYVolume
							End

							if @SalaryCorridorFlag = 1 -- consider salary change 
								begin
									Set @fNYVolume = @NYApprovedVolume
									Set @fNYEOIVolume = @NYPendingVolume
								end

							exec dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYOptionsID , 
								@intEventID, @Eventdate, @dtNextYearPlanStartDate , 1, @intCYEOIeeCoverageLevelsID , 2, 
								@fNYVolume, @fNYPayPeriodCost outPut, @fNYMonthlyCost outPut, @fNYPremium outPut, 
								@fNYRate outPut, @fNYRatePer outPut, @fNYVolume outPut, @intEOIFlag  OutPut,'',
								@VolumeAge Output, @OriginalVolume Output

							--Setting Nulls to zeros
							IF @fNYPayPeriodCost IS NULL
								SET @fNYPayPeriodCost = 0
							IF @fNYMonthlyCost IS NULL
								SET @fNYMonthlyCost = 0
							IF @fNYPremium IS NULL
								SET @fNYPremium = 0
							IF @fNYRate IS NULL
								SET @fNYRate = 0
							IF @fNYRatePer IS NULL
								SET @fNYRatePer = 0
							IF @fNYVolume IS NULL
								SET @fNYRate = 0

							IF @intTaxFlag = 0
								BEGIN
									SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
									SELECT @fNYPayPeriodCostPre = 0
									SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
									SELECT @fNYMonthlyCostPre = 0			
								END
							ELSE IF @intTaxFlag = 1
								BEGIN
									SELECT @fNYPayPeriodCostPost = 0
									SELECT @fNYPayPeriodCostPre = @fNYPayPeriodCost
									SELECT @fNYMonthlyCostPost = 0
									SELECT @fNYMonthlyCostPre = @fNYMonthlyCost
								END
							ELSE IF @intTaxFlag = 2
								BEGIN
									SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
									SELECT @fNYPayPeriodCostPre = 0
									SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
									SELECT @fNYMonthlyCostPre = 0
								END

							INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
								CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
								CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
								eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
								EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
								PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
								Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
								ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
								VALUES (@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, @intCYeeCoverageLevelsID, 
									@dtCBD, @dtCCD, null,  @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
									@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate, Null, Null, @intCYEstPCP1Patient,
									@intCYEstPCP2Patient, @fCYAssignmentDate, isnull(@fNYPayPeriodCostPre,0), isnull(@fNYPayPeriodCostPost,0), 
									0, isnull(@fNYMonthlyCostPre,0), isnull(@fNYMonthlyCostPost,0), isnull(@fNYPremium,0), isnull(@fNYVolume,0), 
									NULL, isnull(@fNYRate,0), isnull(@fNYRatePer,0), @intTaxFlag, 
									@sCYBillingCode, 0, GetDate(), 0, Null, @intCYPriorCoverageMonth, @intAuditLogonID,@VolumeAge,@OriginalVolume)

							IF @intTaxFlag = 0
								BEGIN
									SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
									SELECT @fNYPayPeriodCostPre = 0
									SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
									SELECT @fNYMonthlyCostPre = 0			
								END
							ELSE IF @intTaxFlag = 1
								BEGIN
									SELECT @fNYPayPeriodCostPost = 0
									SELECT @fNYPayPeriodCostPre = @fNYEOIPayPeriodCost
									SELECT @fNYMonthlyCostPost = 0
									SELECT @fNYMonthlyCostPre = @fNYEOIMonthlyCost
								END
							ELSE IF @intTaxFlag = 2
								BEGIN
									SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
									SELECT @fNYPayPeriodCostPre = 0
									SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
									SELECT @fNYMonthlyCostPre = 0
								END

							INSERT INTO NextYearPendingPersCoverage 
								(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, 
								eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, 
								ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
								CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1,
								PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
								PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost,
								MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
								RejectionReason, ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, 
								TaxFlag, BillingCode, ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, 
								PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
							values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, 
								@intCYEOIeeCoverageLevelsID, @dtCBD, @dtCCD, null, 
								@dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
								@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate ,Null, 
								Null, @intCYEstPCP1Patient, @intCYEstPCP2Patient, @fCYAssignmentDate, isnull(@fNYPayPeriodCostPre,0), 
								isnull(@fNYPayPeriodCostPost,0), 0, isnull(@fNYMonthlyCostPre,0), isnull(@fNYMonthlyCostPost,0), 
								isnull(@fNYEOIPremium,0), isnull(@fNYEOIVolume,0), NULL, 2, NULL, NULL, 
								NULL, 'Evidence of Insurability', NULL, @dtNextYearPlanStartDate, isnull(@fNYRate,0), isnull(@fNYRatePer,0), 
								@intTaxFlag, @sCYBillingCode, 0, GetDate(), 0, Null, 
								@intCYPriorCoverageMonth, @intAuditLogonID,@EOIVolumeAge,@EOIOriginalVolume)
							End
						Else if @intEOIFlag = 0 --and @intCYtoNYEOIRuleFlag >= 0
							Begin
	
								IF @intTaxFlag = 0
									BEGIN
										SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
										SELECT @fNYPayPeriodCostPre = 0
										SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
										SELECT @fNYMonthlyCostPre = 0			
									END
								ELSE IF @intTaxFlag = 1
									BEGIN
										SELECT @fNYPayPeriodCostPost = 0
										SELECT @fNYPayPeriodCostPre = @fNYEOIPayPeriodCost
										SELECT @fNYMonthlyCostPost = 0
										SELECT @fNYMonthlyCostPre = @fNYEOIMonthlyCost
									END
								ELSE IF @intTaxFlag = 2
									BEGIN
										SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
										SELECT @fNYPayPeriodCostPre = 0
										SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
										SELECT @fNYMonthlyCostPre = 0
									END
	
								if @SalaryCorridorFlag = 1 -- consider salary change 
									begin
										Set @fNYVolume = @NYApprovedVolume
									end
								--select 'Check1'
								INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
										CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
										CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
										eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
										EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
										PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
										Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
										ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
								values
										(@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, @intCYeeCoverageLevelsID, 
										@dtCBD, @dtCCD, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
										@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate, Null, Null, @intCYEstPCP1Patient, 
										@intCYEstPCP2Patient, @fCYAssignmentDate, isnull(@fNYPayPeriodCostPre,0), isnull(@fNYPayPeriodCostPost,0), 
										0, isnull(@fNYMonthlyCostPre,0), isnull(@fNYMonthlyCostPost,0), isnull(@fNYEOIPremium,0), isnull(@fNYEOIVolume,0), 
										NULL, isnull(@fNYEOIRate,0), isnull(@fNYEOIRatePer,0), @intTaxFlag, 
										@sCYBillingCode, 0, GetDate(), 0, Null, @intCYPriorCoverageMonth, @intAuditLogonID,@VolumeAge,@OriginalVolume)
							End
						end						
				END
		End
		Else if @intProductTypeID  in (5,6)
		Begin
			if (@intProducttypeID = 5 and @VolumeAge > 0)
				BEGIN
					IF @intEOIrecordPresent = 1 -- process pending perscoverage calculates new cocts with existing volume and saves changes
						begin
							EXEC dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYEOIOptionsID , @intEventID, 
								@Eventdate, @dtNextYearPlanStartDate , 1, @intCYEOIeeCoverageLevelsID , 4, @fCYEOIVolume, @fNYEOIPayPeriodCost outPut, 
								@fNYEOIMonthlyCost outPut, @fNYEOIPremium outPut, @fNYEOIRate outPut, @fNYEOIRatePer outPut, @fNYEOIVolume outPut, @intEOIFlag  OutPut
								
							INSERT INTO NextYearPendingPersCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, 
										eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, 
										ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
										CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1,
										PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
										PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost,
										MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, 
										ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, TaxFlag, BillingCode, 
										ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
							values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYEOIOptionsID, @intEmployersID, @intCYEOIeeCoverageLevelsID, 
								@dtCYEOICoverageBegindate, @dtCYEOICoverageChangedate, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
								@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate ,Null, Null, @intCYEstPCP1Patient, 
								@intCYEstPCP2Patient, @fCYAssignmentDate, 
								Case When @intTaxFlag = 1 then isnull(@fNYEOIPayPeriodCost,0) Else 0 End,
								Case When @intTaxFlag = 0 then isnull(@fNYEOIPayPeriodCost,0) Else 0 End,0,
								Case When @intTaxFlag = 1 then isnull(@fNYEOIMonthlyCost,0) Else 0 End,
								Case When @intTaxFlag = 0 then isnull(@fNYEOIMonthlyCost,0) Else 0 End,
								isnull(@fNYEOIPremium,0), isnull(@fCYEOIVolume,0), 
								NULL, 2, NULL, NULL, NULL, 'Evidence of Insurability', NULL, 
								@dtNextYearPlanStartDate, isnull(@fNYEOIRate,0), isnull(@fNYEOIRatePer,0), @intTaxFlag, 
								@sCYBillingCode, 0, GetDate(),0, Null, @intCYPriorCoverageMonth, @intAuditLogonID,@VolumeAge,@EOIOriginalVolume)
						end
					
					exec dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYOptionsID , 
							@intEventID, @Eventdate, @dtNextYearPlanStartDate , 1, @intCYEOIeeCoverageLevelsID , 4, 
							@fCYVolume, @fNYPayPeriodCost outPut, @fNYMonthlyCost outPut, @fNYPremium outPut, 
							@fNYRate outPut, @fNYRatePer outPut, @fNYVolume outPut, @intEOIFlag  OutPut,'',
							@VolumeAge Output, @OriginalVolume Output
					
					INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
							CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
							CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
							eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
							EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
							PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
							Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
							ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
					values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, @intCYeeCoverageLevelsID, 
						@dtCBD, @dtCCD, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
						@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate, Null, Null, @intCYEstPCP1Patient, 
						@intCYEstPCP2Patient, @fCYAssignmentDate,
						Case When @intTaxFlag = 1 then isnull(@fNYPayPeriodCost,0) Else 0 End,
						Case When @intTaxFlag = 0 then isnull(@fNYPayPeriodCost,0) Else 0 End,0,
						Case When @intTaxFlag = 1 then isnull(@fNYMonthlyCost,0) Else 0 End,
						Case When @intTaxFlag = 0 then isnull(@fNYMonthlyCost,0) Else 0 End,
						isnull(@fNYPremium,0), isnull(@fCYVolume,0), 
						NULL, isnull(@fNYRate,0), isnull(@fNYRatePer,0), @intTaxFlag, 
						@sCYBillingCode, 0, GetDate(),0, Null, @intCYPriorCoverageMonth, @intAuditLogonID,@VolumeAge,@OriginalVolume)
				END
			Else
				BEGIN
					if @intEOIrecordPresent = 1 
					Begin
						exec dbo.Stp_GetGuaranteedIssueAmount @intEmployersID, @intProductsID, @intPersonsID, @intEventID, @intCYOptionsID, 1, @fCoverageAmount output,
						@EventDate,@dtCCD,0,0,0
						
						Set @fNYVolume = @fCYVolume
						if @intCYtoNYEOIRuleFlag = 2
							Set @fNYVolume = @fCoverageAmount
						exec dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYOptionsID , 
								@intEventID, @Eventdate, @dtNextYearPlanStartDate , 1, 0 , 2, 
								@fNYVolume, @fNYPayPeriodCost outPut, @fNYMonthlyCost outPut, @fNYPremium outPut, 
								@fNYRate outPut, @fNYRatePer outPut, @fNYVolume outPut, @intEOIFlag  OutPut,'',
								@VolumeAge output, @OriginalVolume output

						--Setting Nulls to zeros
						IF @fNYPayPeriodCost IS NULL
							SET @fNYPayPeriodCost = 0
						IF @fNYMonthlyCost IS NULL
							SET @fNYMonthlyCost = 0
						IF @fNYPremium IS NULL
							SET @fNYPremium = 0
						IF @fNYRate IS NULL
							SET @fNYRate = 0
						IF @fNYRatePer IS NULL
							SET @fNYRatePer = 0
						IF @fNYVolume IS NULL
							SET @fNYRate = 0
						--

						exec dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYEOIOptionsID , 
								@intEventID, @Eventdate, @dtNextYearPlanStartDate , 1, 0 ,  
								2, @fCYEOIVolume, @fNYEOIPayPeriodCost outPut, @fNYEOIMonthlyCost outPut, @fNYEOIPremium outPut, 
								@fNYEOIRate outPut, @fNYEOIRatePer outPut, @fNYEOIVolume outPut, @intEOIFlag  OutPut,'',
								@EOIVolumeAge output, @EOIOriginalVolume output

						--Setting Nulls to zeros
						IF @fNYEOIPayPeriodCost IS NULL
							SET @fNYEOIPayPeriodCost = 0
						IF @fNYEOIMonthlyCost IS NULL
							SET @fNYEOIMonthlyCost = 0
						IF @fNYEOIPremium IS NULL
							SET @fNYEOIPremium = 0
						IF @fNYEOIRate IS NULL
							SET @fNYEOIRate = 0
						IF @fNYEOIRatePer IS NULL
							SET @fNYEOIRatePer = 0
						IF @fNYEOIVolume IS NULL
							SET @fNYEOIVolume = 0
						--
						IF @intProductTypeID = 6 -- No Age Reduction Processing for producttype 6
							BEGIN
								Set @EOIVolumeAge = 0
								Set @EOIOriginalVolume = Null
								Set @OriginalVolume = Null
								Set @VolumeAge = Null
							END

						IF @intTaxFlag = 0
						BEGIN
							SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
							SELECT @fNYPayPeriodCostPre = 0
							SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
							SELECT @fNYMonthlyCostPre = 0			
						END
						ELSE IF @intTaxFlag = 1
						BEGIN
							SELECT @fNYPayPeriodCostPost = 0
							SELECT @fNYPayPeriodCostPre = @fNYPayPeriodCost
							SELECT @fNYMonthlyCostPost = 0
							SELECT @fNYMonthlyCostPre = @fNYMonthlyCost
						END
						ELSE IF @intTaxFlag = 2
						BEGIN
							SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
							SELECT @fNYPayPeriodCostPre = 0
							SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
							SELECT @fNYMonthlyCostPre = 0
						END

						INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
									CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
									CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
									eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
									EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
									PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
									Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
									ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
						values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, @intCYeeCoverageLevelsID, @dtCBD, 
							@dtCCD, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
							@dtCYCovCostChangeDate, NULL, 1, @intEventID, @Eventdate, Null, Null, @intCYEstPCP1Patient,
							@intCYEstPCP2Patient, @fCYAssignmentDate,  isnull(@fNYPayPeriodCostPre,0), isnull(@fNYPayPeriodCostPost,0), 
							0, isnull(@fNYMonthlyCostPre,0), isNull(@fNYMonthlyCostPost,0), isnull(@fNYPremium,0), isnull(@fNYVolume,0), 
							NULL, isnull(@fNYRate,0), isnull(@fNYRatePer,0),  @intTaxFlag,
							@sCYBillingCode, 0, GetDate(), 0, Null, @intCYPriorCoverageMonth, @intAuditLogonID,@VolumeAge,@OriginalVolume)

						IF @intTaxFlag = 0
						BEGIN
							SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
							SELECT @fNYPayPeriodCostPre = 0
							SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
							SELECT @fNYMonthlyCostPre = 0			
						END
						ELSE IF @intTaxFlag = 1
						BEGIN
							SELECT @fNYPayPeriodCostPost = 0
							SELECT @fNYPayPeriodCostPre = @fNYEOIPayPeriodCost
							SELECT @fNYMonthlyCostPost = 0
							SELECT @fNYMonthlyCostPre = @fNYEOIMonthlyCost
						END
						ELSE IF @intTaxFlag = 2
						BEGIN
							SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
							SELECT @fNYPayPeriodCostPre = 0
							SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
							SELECT @fNYMonthlyCostPre = 0
						END

						INSERT INTO NextYearPendingPersCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, 
										eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, 
										ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
										CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1,
										PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
										PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost,
										MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, 
										ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, TaxFlag, BillingCode, 
										ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,
										VolumeAge,OriginalVolume)
						values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYEOIOptionsID, @intEmployersID, @intCYEOIeeCoverageLevelsID, 
							@dtCYEOICoverageBegindate, @dtCYEOICoverageChangedate, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
							@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate ,Null, Null, @intCYEstPCP1Patient,
							@intCYEstPCP2Patient, @fCYAssignmentDate, isnull(@fNYPayPeriodCostPre,0), isNull(@fNYPayPeriodCostPost,0), 
							0, isnull(@fNYMonthlyCostPre,0), isnull(@fNYMonthlyCostPost,0), isnull(@fNYEOIPremium,0), isnull(@fNYEOIVolume,0), 
							NULL, 2, NULL, NULL, 
							NULL, 'Evidence of Insurability', NULL, 
							@dtNextYearPlanStartDate, isnull(@fNYRate,0), isnull(@fNYRatePer,0), @intTaxFlag,
							@sCYBillingCode, 0, GetDate(), 0, Null, @intCYPriorCoverageMonth, @intAuditLogonID, @EOIVolumeAge,@EOIOriginalVolume)
					End
					Else if @intEOIrecordPresent = 0
					Begin
						exec dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYOptionsID , 
								@intEventID, @Eventdate, @dtNextYearPlanStartDate , 1, 0 , 2, 
								@fCYVolume, @fNYPayPeriodCost outPut, @fNYMonthlyCost outPut, @fNYPremium outPut, 
								@fNYRate outPut, @fNYRatePer outPut, @fNYVolume outPut, @intEOIFlag  OutPut,'',
								@VolumeAge output, @OriginalVolume output

						--Setting Nulls to zeros
						IF @fNYPayPeriodCost IS NULL
							SET @fNYPayPeriodCost = 0
						IF @fNYMonthlyCost IS NULL
							SET @fNYMonthlyCost = 0
						IF @fNYPremium IS NULL
							SET @fNYPremium = 0
						IF @fNYRate IS NULL
							SET @fNYRate = 0
						IF @fNYRatePer IS NULL
							SET @fNYRatePer = 0
						IF @fNYVolume IS NULL
							SET @fNYRate = 0
						--

						IF @intProductTypeID = 6 -- No Age Reduction Processing for producttype 6
							BEGIN
								Set @EOIVolumeAge = 0
								Set @EOIOriginalVolume = Null
								Set @OriginalVolume = Null
								Set @VolumeAge = Null
							END

						IF @intTaxFlag = 0
						BEGIN
							SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
							SELECT @fNYPayPeriodCostPre = 0
							SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
							SELECT @fNYMonthlyCostPre = 0			
						END
						ELSE IF @intTaxFlag = 1
						BEGIN
							SELECT @fNYPayPeriodCostPost = 0
							SELECT @fNYPayPeriodCostPre = @fNYPayPeriodCost
							SELECT @fNYMonthlyCostPost = 0
							SELECT @fNYMonthlyCostPre = @fNYMonthlyCost
						END
						ELSE IF @intTaxFlag = 2
						BEGIN
							SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
							SELECT @fNYPayPeriodCostPre = 0
							SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
							SELECT @fNYMonthlyCostPre = 0
						END

						INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
									CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
									CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
									eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
									EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
									PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
									Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
									ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
						values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, @intCYeeCoverageLevelsID, @dtCBD, 
							@dtCCD, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
							@dtCYCovCostChangeDate, null, 1, @intEventID, @Eventdate, Null, Null, @intCYEstPCP1Patient,
							@intCYEstPCP2Patient, @fCYAssignmentDate, isnull(@fNYPayPeriodCostPre,0), isnull(@fNYPayPeriodCostPost,0), 
							0, isnull(@fNYMonthlyCostPre,0), isnull(@fNYMonthlyCostPost,0), isnull(@fNYPremium,0), isnull(@fNYVolume,0), 
							NULL, isnull(@fNYRate,0), isnull(@fNYRatePer,0),  @intTaxFlag,
							@sCYBillingCode, 0, GetDate(), 0, Null, @intCYPriorCoverageMonth, @intAuditLogonID,@VolumeAge,@OriginalVolume)
					end
				END			
		end
		Else if @intProductTypeID in (11)
		Begin
			If @intCYAppPersonRecordID > 0
				Set @TableFlag = 2
			Else
				Set @TableFlag = 1
			exec Stp_GetStringForOptionsLevels @intPersonsID, @intEmployersID, @intCYAppPersonRecordID, @intCYPersonsCoverageID, 0, @TableFlag, @levelString output
 			exec dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYOptionsID , 
				@intEventID, @Eventdate, @dtNextYearPlanStartDate , 1, 0 , 2, 
				@fCYVolume, @fNYPayPeriodCost outPut, @fNYMonthlyCost outPut, @fNYPremium outPut, 
				@fNYRate outPut, @fNYRatePer outPut, @fNYVolume outPut, @intEOIFlag  OutPut, @LevelString
		
			--Setting Nulls to zeros
			IF @fNYPayPeriodCost IS NULL
				SET @fNYPayPeriodCost = 0
			IF @fNYMonthlyCost IS NULL
				SET @fNYMonthlyCost = 0
			IF @fNYPremium IS NULL
				SET @fNYPremium = 0
			IF @fNYRate IS NULL
				SET @fNYRate = 0
			IF @fNYRatePer IS NULL
				SET @fNYRatePer = 0
			IF @fNYVolume IS NULL
				SET @fNYRate = 0
			--

			IF @intTaxFlag = 0
			BEGIN
				SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
				SELECT @fNYPayPeriodCostPre = 0
				SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
				SELECT @fNYMonthlyCostPre = 0			
			END
			ELSE IF @intTaxFlag = 1
			BEGIN
				SELECT @fNYPayPeriodCostPost = 0
				SELECT @fNYPayPeriodCostPre = @fNYPayPeriodCost
				SELECT @fNYMonthlyCostPost = 0
				SELECT @fNYMonthlyCostPre = @fNYMonthlyCost
			END
			ELSE IF @intTaxFlag = 2
			BEGIN
				SELECT @fNYPayPeriodCostPost = @fNYPayPeriodCost
				SELECT @fNYPayPeriodCostPre = 0
				SELECT @fNYMonthlyCostPost = @fNYMonthlyCost
				SELECT @fNYMonthlyCostPre = 0
			END
			-- Insert Data in Next Year person Coverage			

			INSERT INTO NextYearPersonCoverage (PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
							CoverageBeginDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate,
							CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, 
							eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, 
							EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
							PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium,
							Volume, EmployerKey, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, 
							ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID)
			values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYOptionsID, @intEmployersID, @intCYeeCoverageLevelsID, @dtCBD, 
				@dtCCD, null, @dtCYProdStartDate, @dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, 
				@dtCYCovCostChangeDate, '', 1, @intEventID, @Eventdate ,@sCYPCPName1, @sCYPCPName2, 
				@intCYEstPCP1Patient, @intCYEstPCP2Patient, @fCYAssignmentDate, isnull(@fNYPayPeriodCostPre,0), 
				isnull(@fNYPayPeriodCostPost,0), 0, isnull(@fNYMonthlyCostPre,0), isnull(@fNYMonthlyCostPost,0), isnull(@fNYPremium,0), 
				isnull(@fNYVolume,0), NULL, isnull(@fNYRate,0), 
				isnull(@fNYRatePer,0), @intTaxFlag, @sCYBillingCode, 0, GetDate(),0, Null, @intCYPriorCoverageMonth, @intAuditLogonID)

			If @intEOIrecordPresent = 1 --  move pending record
				Begin
				exec Stp_GetStringForOptionsLevels @intPersonsID, @intEmployersID, @intCYAppPersonRecordID, @intCYPersonsCoverageID, 0, 3, @levelString output
				EXEC dbo.stp_CalculateCosts @intPersonsID , @intEmployersID , @intProductsID , @intCYEOIOptionsID , 
					@intEventID, @Eventdate, @dtNextYearPlanStartDate , 1, 0 , 2, 
					@fCYEOIVolume, @fNYEOIPayPeriodCost outPut, @fNYEOIMonthlyCost outPut, @fNYEOIPremium outPut, 
					@fNYEOIRate outPut, @fNYEOIRatePer outPut, @fNYEOIVolume outPut, @intEOIFlag  OutPut
						
				--Setting Nulls to zeros
				IF @fNYEOIPayPeriodCost IS NULL
					SET @fNYEOIPayPeriodCost = 0
				IF @fNYEOIMonthlyCost IS NULL
					SET @fNYEOIMonthlyCost = 0
				IF @fNYEOIPremium IS NULL
					SET @fNYEOIPremium = 0
				IF @fNYEOIRate IS NULL
					SET @fNYEOIRate = 0
				IF @fNYEOIRatePer IS NULL
					SET @fNYEOIRatePer = 0
				IF @fNYEOIVolume IS NULL
					SET @fNYEOIVolume = 0

				IF @intTaxFlag = 0
				BEGIN
					SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
					SELECT @fNYPayPeriodCostPre = 0
					SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
					SELECT @fNYMonthlyCostPre = 0			
				END
				ELSE IF @intTaxFlag = 1
				BEGIN
					SELECT @fNYPayPeriodCostPost = 0
					SELECT @fNYPayPeriodCostPre = @fNYEOIPayPeriodCost
					SELECT @fNYMonthlyCostPost = 0
					SELECT @fNYMonthlyCostPre = @fNYEOIMonthlyCost
				END
				ELSE IF @intTaxFlag = 2
				BEGIN
					SELECT @fNYPayPeriodCostPost = @fNYEOIPayPeriodCost
					SELECT @fNYPayPeriodCostPre = 0
					SELECT @fNYMonthlyCostPost = @fNYEOIMonthlyCost
					SELECT @fNYMonthlyCostPre = 0
				END

				SELECT TOP 1 	@intcCYEOIPendingPersRecordID = PendingPersRecordID, 
						@dtcCYEOICovCostChangeDate = CoverageCostChangeDate, 
						@fcCYEOIPayPeriodCostPre = isnull(PayPeriodCostPre,0), 
						@fcCYEOIPayPeriodCostPost = isnull(PayPeriodCostPost,0), 
						@fcCYEOIMonthlyCostPre = isnull(MonthlyCostPre,0),
						@fcCYEOIMonthlyCostPost = isnull(MonthlyCostPost,0),
						@fcCYEOIRate = isnull(Rate,0),
						@fcCYEOIRatePer = isnull(RatePer,0),
						@dtcCYEOIProofRequiredDate = ProofRequiredDate,
						@sCYBillingCode = BillingCode,
					--	@tCYEOIConfirmationFlag = ConfirmationFlag, 
					--@dtCYEOIConfirmationDateTime = convert(varchar,ConfirmationDateTime,101),
						@intCYPriorCoverageMonth = PriorCoverageMonth
				FROM PendingPersCoverage 
				WHERE PersonsCoverageID = @intCYPersonsCoverageID And OptionsID = @intCYEOIOptionsID
				order by DataChangeDate desc

				-- if any of the ny costs are different from cy pending costs, update the coverage cost change date to today
				If ((@fNYPayPeriodCostPost <> @fcCYEOIPayPeriodCostPost) OR (@fNYPayPeriodCostPre <> @fcCYEOIPayPeriodCostPre) OR (@fNYMonthlyCostPost <> @fcCYEOIMonthlyCostPost) OR 
					(@fNYMonthlyCostPre <> @fcCYEOIMonthlyCostPre) OR (@fNYEOIRate <> @fcCYEOIRate) OR (@fNYEOIRatePer <> @fcCYEOIRatePer))
					Begin
					Set @dtCYCovCostChangeDate = convert(varchar, getdate(),101)
					End

				-- Insert Data in Next Year Pending person Coverage
				INSERT INTO NextYearPendingPersCoverage 
					(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
					CoverageBeginDate, CoverageChangeDate, CoverageEndDate, TerminationAssignmentDate, ProductStartDate, 
					CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN,
					eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient,
					AssignmentDate, PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, 
					Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate,
					ProofRequiredDate, Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, ConfirmationDateTime, 
					ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID)
				values (@intMaxPCID, @intPersonsID, @intProductsID, @intCYEOIOptionsID, @intEmployersID, @intCYEOIeeCoverageLevelsID, 
					@dtCYEOICoverageBegindate, @dtCYEOICoverageChangedate, Null, Null, @dtCYProdStartDate, 
					@dtCYCarrierStartDate, @dtCYCarrierTermDate, @dtCYProdOptCovTermDate, @dtCYCovCostChangeDate, '', 
					1, @intEventID, @Eventdate ,@sCYPCPName1, @sCYPCPName2, @intCYEstPCP1Patient, @intCYEstPCP2Patient, 
					@fCYAssignmentDate, @fNYPayPeriodCostPre, @fNYPayPeriodCostPost, 0, @fNYMonthlyCostPre, @fNYMonthlyCostPost, @fNYPremium, 
					@fNYEOIVolume, NULL, 2, NULL, NULL, NULL, 'Evidence of Insurability', NULL,
					@dtcCYEOIProofRequiredDate, @fNYEOIRate, @fNYEOIRatePer, @intTaxFlag, @sCYBillingCode, 0, getdate(),
					0, Null, @intCYPriorCoverageMonth, @intAuditLogonID)

				SET @MoveEOILevelRecord = 1
				End
		END
	END
END
--Select 'dddddddddddddddd'
IF @intAddCoverage = 1
BEGIN
	IF @intCYAppPersonRecordID > 0 and  @intCYPersonsCoverageID > 0
	BEGIN
		DECLARE curDep1 CURSOR  FOR
		SELECT AppDepRecordID 
		FROM AppDependentCoverage 
		WHERE AppPersonRecordID  = @intCYAppPersonRecordID 
		AND PersonsCoverageID = @intCYPersonsCoverageID 
		AND CoverageEndDate IS NULL

		OPEN curDep1
		FETCH NEXT FROM curDep1 INTO @intAppDepRecordID
		WHILE @@FETCH_STATUS = 0
		BEGIN
--			************************* Dependent Coverage -- App Person Coverage ******************************'
			SELECT @intDepCovID = ISNULL(MAX(DependentCoveragesID),0) + 1 FROM NextYearDependentCoverage
			INSERT INTO NextYearDependentCoverage (DependentCoveragesID, DependentsID, EmployersID, PersonsCoverageID, ProductStartDate, 
						CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, 
						eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
						AssignmentDate, OverageCoverageFlag, PriorCoverageMonth, ReasonID, 
						ReasonText, EmployerKey, AuditLogonID)				
			SELECT @intDepCovID, DependentsID, EmployersID,  @intMaxPCID, ProductStartDate, CoverageBeginDate, CoverageChangedate, 
				COverageEnddate, NULL, 1, @intEventID, getDate(), PCPName1, PCPName2, EstPCP1Patient, 
				EstPCP2Patient, AssignmentDate, 1, PriorCoverageMonth, ReasonID, ReasonText, EmployerKey, @intAuditLogonID
			from AppDependentCoverage 
			where AppDepRecordID  = @intAppDepRecordID

			FETCH NEXT FROM curDep1 into @intAppDeprecordID
		END
		CLOSE curDep1
		DEALLOCATE curDep1
	END	
	ELSE IF @intCYAppPersonRecordID < 1 and  @intCYPersonsCoverageID > 0
	BEGIN
		DECLARE curDep1 CURSOR  FOR

		SELECT DependentCoveragesID 
		FROM DependentCoverage 
		WHERE PersonsCoverageID = @intCYPersonsCoverageID 
		AND CoverageEndDate IS NULL

		OPEN curDep1
		FETCH NEXT FROM curDep1 into @intDepRecordID
		WHILE @@FETCH_STATUS = 0
		BEGIN
--			************************* Dependent Coverage -- Person Coverage *******************************'
			SELECT @intDepCovID = ISNULL(MAX(DependentCoveragesID),0) + 1 FROM NextYearDependentCoverage
			INSERT INTO NextYearDependentCoverage (DependentCoveragesID, DependentsID, EmployersID, PersonsCoverageID, ProductStartDate, 
						CoverageBeginDate, CoverageChangeDate, CoverageEndDate, PseudoSSN, eeElectionTypeID, 
						eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
						AssignmentDate, OverageCoverageFlag, PriorCoverageMonth, ReasonID, 
						ReasonText, EmployerKey, AuditLogonID)
			SELECT @intDepCovID, DependentsID, EmployersID, @intMaxPCID, ProductStartDate, CoverageBeginDate, CoverageChangedate, 
				COverageEnddate, NULL, 1, @intEventID, getDate(), PCPName1, PCPName2, EstPCP1Patient,
				EstPCP2Patient, AssignmentDate, 1, PriorCoverageMonth, ReasonID, ReasonText, EmployerKey, @intAuditLogonID 
			from DependentCoverage 
			where DependentCoveragesID = @intDepRecordID

			Set @intDepCovID = null
			FETCH NEXT FROM curDep1 into @intDepRecordID
		END
		CLOSE curDep1
		DEALLOCATE curDep1
	END	
	IF @intCYPersonsCoverageID > 0
	BEGIN
--		*********** Beneficiary Coverage ****************'
		INSERT INTO NextYearBenCvgPer (PersonsID, DependentsID, ProductsID, EmployersID, IsPrimary, 
						Percentage, AssignmentDate, EmployerKey, AuditLogonID)
		Select PersonsID, DependentsID, ProductsID, EmployersID, IsPrimary, Percentage, 
			AssignmentDate, EmployerKey, @intAuditLogonID 
		FROM BeneficiaryCoveragePercents 
		WHERE PersonsID = @intPersonsID 
		AND ProductsID = @intProductsID 
	END
	-- For product type 11
	IF @intCYAppPersonRecordID > 0 and  @intCYPersonsCoverageID > 0 and @intProductTypeID = 11
		BEGIN
		Insert into NextYearPersonsLevelCoverage ( PersonsCoverageID, EmployersID , PersonsID, 
		OptionsLevelsID, LevelFlag, LevelAmount, EmployerKey, AuditLogonID) Select @intMaxPCID,
		EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, EmployerKey, @intAuditLogonID
		From AppPersonsLevelCoverage where  PersonsID = @intPersonsID  and EmployersID = @intEmployersID
		And PersonsCoverageID = @intCYPersonsCoverageID and AppPersonCoverageID = @intCYAppPersonRecordID
		End
	ELSE IF @intCYAppPersonRecordID < 1 and  @intCYPersonsCoverageID > 0 and @intProductTypeID = 11
		BEGIN
		Insert into NextYearPersonsLevelCoverage ( PersonsCoverageID, EmployersID , PersonsID, 
		OptionsLevelsID, LevelFlag, LevelAmount, EmployerKey, AuditLogonID) Select @intMaxPCID,
		EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, EmployerKey, @intAuditLogonID
		From PersonsLevelCoverage where  PersonsID = @intPersonsID  and EmployersID = @intEmployersID
		And PersonsCoverageID = @intCYPersonsCoverageID 
		End

	If @MoveEOILevelRecord = 1
		Begin
		Insert into NextYearPendingPersLevelCoverage (PersonsCoverageID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, EmployerKey, AuditLogonID)
			Select @intMaxPCID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, EmployerKey, @intAuditLogonID From PendingPersLevelCoverage
			Where PersonsCoverageID = @intCYPersonsCoverageID And PendingPersRecordID = @intcCYEOIPendingPersRecordID
		Set @MoveEOILevelRecord = 0
		End
END
--Select 'rrrrrrrrrrrrrrrrrr'
RETURN @intAddCoverage

GO
SET QUOTED_IDENTIFIER  OFF SET ANSI_NULLS  ON 
GO

