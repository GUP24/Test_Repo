
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE stage.stp_P_RecalculateCost
	@intPassedPersonsID int = 0, 
	@intPassedProductsID int = 0, 
	@intPlanYearFlag tinyint = 3, 
	@intDisplayFlag tinyint = 0,
	@intAuditLogonID int = -5

AS

/************************************************************************************************************************
FOR:		Cost/Volume Recalculation.  
		Used by nightly tasks for Cost Processing.
		Used by UI for manual recalcs and pre-recalc display of new cost/volume.
		Used by IT for requested manual recalcs.
CAMPUS VERSION: 4.5 (originally stp_AutomatedRecalculateCost - only for Cost Processing)
		6.6 (recreated to share for manual recalcs)
DATE CREATED:	07/27/2002 - 4.5
		04/08/2005 - 6.6
AUTHOR: 	Pradeep Kumar - 4.5
		Carlis Knight - 6.6
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_______________________________________________________________________________
[Date]	   	[Your Name]         	[Description of Change]
11/20/2002	Pradeep			Changed to handle automatic Recost calculation for Next year
01/13/2003	Tamara			Changed Float to Decimal
01/13/2003	Tamara			Added '@RatePer OUTPUT' into stp_CalculateCosts 
01/13/2003	Tamara			Added @RatePer Value for updating PersonCoverage, 
						appPersonCoverage, PendingPersonCoverge Tables	
01/13/2003	Tamara			Added @RatePer_NY Value for updating NextPersonCoverage, 
						 NextYearPendingPersonCoverge Tables	
01/13/2003	Tamara			Added new Column Names  for inserting into PendingPersonPerson		
01/13/2003	Tamara			Added new Column Names  for inserting into NextYearPendingPersonPerson		
02/14/2003	Pradeep			Added logic to include cost calculation for product type 11
03/21/2003	Subhash			ttweb 3241 - EOI
07/24/2003	sdarisipudi		Updated the CoverageCostChangeDate field during Automatic CostReCalculation
08/01/2003    	kbeke         		ttweb 4776 - On paycycle change, FSA payperiodcost should be recalculated.
                            			Grandfathered Option payperiodcost should be recalculated as well
09/04/2003	Subhash			Record is not updated if there is no change in Volume or Cost fields #4924 (CoverageCostChangeDate)
02/11/2004	yogesh			Added flex related changes 
02/26/2004	yogesh			volume reduced records should not be processed
02/26/2004	yogesh			rewrote parts of the procedure for performance enhacements.
03/08/2004	subhash			tableflag included in Stp_GetStringForOptionsLevels procedure
03/30/3004	yogesh			added logic to filter records that have already been manually age reduced should not be processed again. TD#
06/24/2004	yogesh			added three new parameters to the "stp_getGuaranteedAmount" for handling Age Reduction on GI amounts.
07/02/2004	yogesh			added logic to handle ptype = 3, if previous vol > new volume > GI then approve GI and pend new Volume
07/16/2004	yogesh			products that have "Frozen Costs" set to yes should not be processed for cost recalc
08/05/2004	yogesh			if previous volume and new volume are different, the CoverageChangeDate should change
11/11/2004	yogesh			if the new volume is equal to the current volume then approve it, this was happening because of 
						an earlier change on 7/2/2004
11/16/2004	yogesh			changed stored procedure to handle FSA related issue, it was processing old paycycle changes, TD#2186								
12/03/2004	yogesh			changed the NY VolFlag and COstFlag query to look at the right salarytypes, this is related to td#1574
						and has caused downstream issues like 2405,2412,2415
1/31/2005	subhash			vol, vol & cov level are included to consider salary corridor for CY & NY (EOI Rewrite)
3/02/2005	subhash			Delete Pending EOI records with salary decreases when approved > pending
						replaced person coverage cursor with table variable
5/12/2005	yogesh		included the standard ID generation code --Release 6.6 Project 66-16				
6/15/2005	yogesh		added code to handle cumulative salary changes TD 4155
6/28/2005	yogesh		changed the NY processing to not look at CY election for processing Salary Corridor. 
						If there is a NY record we don't need to verify it with CY.
********************************************************************************/
-- BEGIN Define TableFlag Values
	-- PersonCoverage = 1
	-- AppPersonCoverage = 2
	-- PendingPersCoverage = 3
	-- NextYearPersonCoverage = 4
	-- NextYearPendingPersCoverage = 5
-- END Define TableFlag Values

-- BEGIN Define @intPlanYearFlag Values
	-- Current Year = 1
	-- Next Year = 2
	-- Both = 3
-- END Define @intPlanYearFlag Values

SET NOCOUNT ON

-- BEGIN Test Data
--DECLARE @intPassedPersonsID int, @intPassedProductsID int, @intPlanYearFlag tinyint, @intDisplayFlag tinyint, @intAuditLogonID int
--SELECT @intPassedPersonsID = 214160, @intPassedProductsID = 0, @intPlanYearFlag = 3, @intDisplayFlag = 1, @intAuditLogonID = -2
-- END Test Data

-- BEGIN Variable Declaration
CREATE TABLE #tblSalary(
	OldSalary decimal(18,2), 
	NewSalary Decimal(18,2), 
	CurrentSalary Decimal(18,2), 
	SalaryDiff Decimal(18,2))

DECLARE @tblPersons Table(
      PersonsID int,
      EmployersID int,
      PlanYearFlag int,
      OldValue varchar(50),
      NewValue varchar(50),
      ProcessOrder int identity(1,1))

DECLARE @tblElections Table(
	ProcessOrder int identity(1,1),
	PersonsCoverageID int,
	eeProductTypeID int,
	PersonsID int,
	EmployersID int,
	ProductsID int,
	OptionsID int,
	EventDate smalldatetime,
	CoverageChangeDate smalldatetime,
	eeCoverageLevelsID int,
	Volume decimal(18,2),
	CalculateCostFlag tinyint,
	CalculateVolumeFlag tinyint,
	TableFlag tinyint,
	RecordID int,
	VolumeAge int,
	TaxFlag tinyint,
	PayPeriodCostPre decimal(18,2),
	PayPeriodCostPost decimal(18,2),
	MonthlyCostPre decimal(18,2),
	MonthlyCostPost decimal(18,2),
	MonthlyPremium decimal(18,2),
	Rate decimal(18,4),
	RatePer decimal(18,2),
	OriginalVolume decimal(18,4),
	SalaryTypesID tinyint,
	SalaryCorridor decimal(18,8),
	RoundingVolumeRuleID int,
	CreditProcessFlag tinyint,
	CheckRejectedEOIFlag tinyint,
	eeCostFieldID tinyint,
	eeElectionTypeID int,
	Processed tinyint)

DECLARE @tblProductTypes Table(
	eeProductTypeID int)

DECLARE @tblPPC Table(
	OptionsID int, 
	PendingPersRecordID int, 
	Volume decimal(18,2), 
	eeElectionTypeID int,
	ProcessOrder int identity(1,1))

DECLARE @tblCostProcessing Table(
	PersonsID int)

DECLARE @tblDisplayTable Table(
	OptionID int,
	OptionName varchar(255),
	CoverageLevelID int,
	CoverageName varchar(50),
	VolumeOld decimal(18,2),
	VolumeNew decimal(18,2),
	PayPeriodCostOld decimal(18,2),
	payPeriodCostNew decimal(18,2),
	MonthlyCostOld decimal(18,2),
	MonthlyCostNew decimal(18,2),
	MonthlyPremiumOld decimal(18,2),
	MonthlyPremiumNew decimal(18,2),
	RateOld decimal(18,2),
	RateNew decimal(18,2),
	PersonCoverageID int,
	AppRecordID int,
	TableFlag tinyint,
	OptionProcessOrder int)

DECLARE	@intProcessCount int ,@intEEProductTypeID int,@intEmployersID int,@intOptionsID int,
	@intEEEventID int,@dtEventDate smalldatetime,@dtCoverageChangeDate smalldatetime,
	@intEECoverageLevelsID int,@decPreviousVolume decimal(18,2),@intPersonsID int,@intProductsID int,
	@intCalculateCostFlag tinyint,@intCalculateVolumeFlag tinyint,@intTableFlag tinyint,
	@intRecordCount int,@intNextYearFlag tinyint,@intCalculateVolFlag tinyint,
	@decCurrPayCost Decimal(18,8),@decCurrMonCost Decimal(18,8),@decCurrPremium Decimal(18,8),
	@decRate Decimal(18,4),@decRatePer Decimal(18,4),@decNewVolume decimal(18,4),@intEOIFlag int,
	@vLevelString varchar(100),@intVolumeAge int,@decOriginalVolume decimal(18,8),@decGivenVolume Decimal(18,8),
	@intRecordID int, @intPersonsCoverageID int, @intSalaryMultipleFlag tinyint,@decPreviousVolumeSM decimal(18,2),
	@intTaxFlag tinyint, @decPayPeriodCostPre decimal(18,2), @decPayPeriodCostPost decimal(18,2),
	@decMonthlyCostPre decimal(18,2), @decMonthlyCostPost decimal(18,2), @decMonthlyPremium decimal(18,2),
	@intSalaryTypesID tinyint, @decPayPeriodCostPost_EOI decimal(18,2),@decMonthlyCostPost_EOI decimal(18,2),
	@decPayPeriodCostPre_EOI decimal(18,2), @decMonthlyCostPre_EOI decimal(18,2), @intIsNewHire tinyint,
	@decSalaryCorridor decimal(18,8), @intRoundingVolumeRuleID int, @intCheckPendEOIRecForDel tinyint, 
	@intNewVolLTCA tinyint, @intDataRecalculatedFlag tinyint, @intAddNewEOIRecord tinyint,
	@decCurrPayCost_EOI decimal(18,2), @decCurrMonCost_EOI decimal(18,2), @decCurrPremium_EOI decimal(18,2),
	@decRate_EOI decimal(18,4), @decRatePer_EOI decimal(18,2), @decNewVolume_EOI decimal(18,4),
	@decOriginalVolume_EOI decimal(18,4), @intVolumeAge_EOI int, @decGIVolume decimal(18,2),
	@decSalaryMultiple decimal(18,8), @decNewApprdVolume decimal(18,2), @decOldSalary decimal(18,2), 
	@decNewSalary decimal(18,2), @decCurrentSalary decimal(18,2), @decSalaryDiff decimal(18,2), 
	@decSalaryMultipleVolume decimal(18,2), @decSalCorrAppVol decimal(18,2), @vLastDay varchar(10), 
	@vToday varchar(10), @intPendCount tinyint, @intPendingPersID_EOI int, @intPPCOptionsID int,
	@intPPCPendingPersRecordID int, @decPPCVolume decimal(18,2), @intEEElectionTypeID int, @intPPCProcessCount int,	
	@decMonthlyPremiumOld decimal(18,2),@decPayPeriodCostPreOld decimal(18,2),@decPayPeriodCostPostOld decimal(18,2),
	@decRateOld Decimal(18,4),@decRatePerOld Decimal(18,4),@decMonthlyCostPreOld decimal(18,2),@decMonthlyCostPostOld decimal(18,2),
	@intTableFlagGetStringForOptionsLevels tinyint,@decOldDisplayVolume decimal(18,2), @CheckRejectedEOIFlag tinyint,
	@RejectedEOIFlag tinyint, @eeCostFieldID tinyint, @NewSalary decimal(18,2), @OldSalary decimal(18,2), @oldValue int, @newValue int
-- END Variable Declaration

-- BEGIN Variable Initilization
SET @intProcessCount = 1
-- END Variable Initilization

INSERT INTO @tblProductTypes
SELECT eeProductTypeID FROM eeProductType WHERE eeProductTypeID IN (1,2,3,4,5,6,11)

-- Current year cost processing
If @intPassedProductsID = 0 AND @intPlanYearFlag = 3 AND @intAuditLogonID = -5
	BEGIN 
		INSERT INTO @tblElections (PersonsCoverageID,eeProductTypeID,PersonsID,EmployersID,ProductsID,OptionsID,
			EventDate,CoverageChangeDate,eeCoverageLevelsID,Volume,CalculateCostFlag,
			CalculateVolumeFlag,TableFlag,RecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag, eeCostFieldID, eeElectionTypeID)
		SELECT 	PersonsCoverageID,p.eeProductTypeID,cp.PersonsID,pc.EmployersID,pc.ProductsID,pc.OptionsID,
			pc.EventDate,pc.CoverageChangeDate,pc.eeCoverageLevelsID,pc.Volume,CalculateCostFlag, 
			CalculateVolumeFlag,1,-1,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,cp.eeCostFieldID, eeElectionTypeID
		FROM	CostProcessing cp
			INNER JOIN PersonCoverage pc ON cp.PersonsID = pc.PersonsID
			INNER JOIN Products p ON pc.ProductsID = p.ProductsID
			INNER JOIN Options o ON pc.OptionsID = o.OptionsID
			INNER JOIN @tblProductTypes tPT on p.eeProductTypeID = tPT.eeProductTypeID
			INNER JOIN EmployersCostFieldConfig ecf ON p.EmployersID = ecf.EmployersID
				AND cp.eeCostFieldID = ecf.eeCostFieldID
				AND IsNull(p.SalaryTypesID,0) = 
					CASE ecf.eeCostFieldID 
						When 11 Then 1 
						When 12 Then 2 
						When 13 Then 3 
						When 14 Then 4 
						When 15 Then 5
						When 16 Then 6 
						When 17 Then 7 
						ELSE IsNull(p.SalaryTypesID,0)
					END
		WHERE	cp.StatusFlag = 0
			AND pc.PersonsID = @intPassedPersonsID
			AND (pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND FrozenCostFlag = 0
			AND ProductCampusTypeFlag = 0 
			AND GrandFatherProductFlag = 0
			AND (ProductTerminationDate IS NULL OR ProductTerminationDate > getdate())
			AND ((CalculateCostFlag > 0 OR CalculateVolumeFlag > 0) OR (CalculateCostFlag IS NULL AND CalculateVolumeFlag IS NULL))
			AND GrandFatherOptionFlag = 0
			AND (OptionTerminationDate IS NULL OR OptionTerminationDate > getdate())
			AND (OptOutFlag = 0 OR (OptOutFlag = 1 AND CreditCostFlag = 1))
			AND ecf.eeCostFieldID  <= 17

		INSERT INTO @tblElections (PersonsCoverageID,eeProductTypeID,PersonsID,EmployersID,ProductsID,OptionsID,
			EventDate,CoverageChangeDate,eeCoverageLevelsID,Volume,CalculateCostFlag,
			CalculateVolumeFlag,TableFlag,RecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag, eeCostFieldID, eeElectionTypeID)
		SELECT 	PersonsCoverageID,p.eeProductTypeID,cp.PersonsID,pc.EmployersID,pc.ProductsID,pc.OptionsID,
			pc.EventDate,pc.CoverageChangeDate,pc.eeCoverageLevelsID,pc.Volume,CalculateCostFlag,	
			CalculateVolumeFlag,2,AppPersonRecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,cp.eeCostFieldID,eeElectionTypeID
		FROM	CostProcessing cp
			INNER JOIN AppPersonCoverage pc ON cp.PersonsID = pc.PersonsID
			INNER JOIN Products p ON pc.ProductsID = p.ProductsID
			INNER JOIN Options o ON pc.OptionsID = o.OptionsID
			INNER JOIN @tblProductTypes tPT on p.eeProductTypeID = tPT.eeProductTypeID
			INNER JOIN EmployersCostFieldConfig ecf ON p.EmployersID = ecf.EmployersID
				AND cp.eeCostFieldID = ecf.eeCostFieldID
				AND IsNull(p.SalaryTypesID,0) = 
					CASE ecf.eeCostFieldID 
						When 11 Then 1 
						When 12 Then 2 
						When 13 Then 3 
						When 14 Then 4 
						When 15 Then 5
						When 16 Then 6 
						When 17 Then 7 
						ELSE IsNull(p.SalaryTypesID,0)
					END
		WHERE	cp.StatusFlag = 0
			AND pc.PersonsID = @intPassedPersonsID
			AND (pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND FrozenCostFlag = 0
			AND ProductCampusTypeFlag = 0 
			AND GrandFatherProductFlag = 0
			AND (ProductTerminationDate IS NULL OR ProductTerminationDate > getdate())
			AND ((CalculateCostFlag > 0 OR CalculateVolumeFlag > 0) OR (CalculateCostFlag IS NULL AND CalculateVolumeFlag IS NULL))
			AND GrandFatherOptionFlag = 0
			AND (OptionTerminationDate IS NULL OR OptionTerminationDate > getdate())
			AND (OptOutFlag = 0 OR (OptOutFlag = 1 AND CreditCostFlag = 1))
			AND ecf.eeCostFieldID  <= 17
		
		INSERT INTO @tblElections (PersonsCoverageID,eeProductTypeID,PersonsID,EmployersID,ProductsID,OptionsID,
			EventDate,CoverageChangeDate,eeCoverageLevelsID,Volume,CalculateCostFlag,
			CalculateVolumeFlag,TableFlag,RecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeCostFieldID,eeElectionTypeID)
		SELECT 	PersonsCoverageID,p.eeProductTypeID,cp.PersonsID,pc.EmployersID,pc.ProductsID,pc.OptionsID,
			pc.EventDate,pc.CoverageChangeDate,pc.eeCoverageLevelsID,pc.Volume,CalculateCostFlag, 
			CalculateVolumeFlag,3,PendingPersRecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,cp.eeCostFieldID,eeElectionTypeID
		FROM	CostProcessing cp
			INNER JOIN PendingPersCoverage pc ON cp.PersonsID = pc.PersonsID
			INNER JOIN Products p ON pc.ProductsID = p.ProductsID
			INNER JOIN Options o ON pc.OptionsID = o.OptionsID
			INNER JOIN @tblProductTypes tPT on p.eeProductTypeID = tPT.eeProductTypeID
			INNER JOIN EmployersCostFieldConfig ecf ON p.EmployersID = ecf.EmployersID
				AND cp.eeCostFieldID = ecf.eeCostFieldID
				AND IsNull(p.SalaryTypesID,0) = 
					CASE ecf.eeCostFieldID 
						When 11 Then 1 
						When 12 Then 2 
						When 13 Then 3 
						When 14 Then 4 
						When 15 Then 5
						When 16 Then 6 
						When 17 Then 7 
						ELSE IsNull(p.SalaryTypesID,0)
					END
		WHERE	cp.StatusFlag = 0
			AND pc.PersonsID = @intPassedPersonsID
			AND (pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND FrozenCostFlag = 0
			AND ProductCampusTypeFlag = 0 
			AND GrandFatherProductFlag = 0
			AND (ProductTerminationDate IS NULL OR ProductTerminationDate > getdate())
			AND ((CalculateCostFlag > 0 OR CalculateVolumeFlag > 0) OR (CalculateCostFlag IS NULL AND CalculateVolumeFlag IS NULL))
			AND GrandFatherOptionFlag = 0
			AND (OptionTerminationDate IS NULL OR OptionTerminationDate > getdate())
			AND (OptOutFlag = 0 OR (OptOutFlag = 1 AND CreditCostFlag = 1))
			AND ecf.eeCostFieldID  <= 17
	END
-- Current Year - Not from cost processing
Else If @intPlanYearFlag IN (1,3)
	BEGIN 
		INSERT INTO @tblElections (PersonsCoverageID, eeProductTypeID,PersonsID,EmployersID,ProductsID,OptionsID,
			EventDate,CoverageChangeDate,eeCoverageLevelsID,Volume,TableFlag,RecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeElectionTypeID,CalculateCostFlag,
			CalculateVolumeFlag)
		SELECT 	PersonsCoverageID,p.eeProductTypeID,per.PersonsID,pc.EmployersID,pc.ProductsID,pc.OptionsID,
			pc.EventDate,pc.CoverageChangeDate,pc.eeCoverageLevelsID,pc.Volume,1,-1,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeElectionTypeID,1,1
		FROM	PersonCoverage pc
			INNER JOIN Persons per ON pc.PersonsID = per.PersonsID
			INNER JOIN Products p ON pc.ProductsID = p.ProductsID
			INNER JOIN Options o ON pc.OptionsID = o.OptionsID
			INNER JOIN @tblProductTypes tPT on p.eeProductTypeID = tPT.eeProductTypeID
		WHERE	(CoverageEndDate IS NULL OR CoverageEndDate > getdate())
			AND pc.ProductsID = Case When (@intPassedProductsID > 0) then @intPassedProductsID else pc.ProductsID End
			AND pc.PersonsID = Case When (@intPassedPersonsID > 0) then @intPassedPersonsID else pc.PersonsID End
			AND FrozenCostFlag = 0
			AND ProductCampusTypeFlag = 0 
			AND GrandFatherProductFlag = 0
			AND (ProductTerminationDate IS NULL OR ProductTerminationDate > getdate())
			AND GrandFatherOptionFlag = 0
			AND (OptionTerminationDate IS NULL OR OptionTerminationDate > getdate())
			AND (OptOutFlag = 0 OR (OptOutFlag = 1 AND CreditCostFlag = 1))

		INSERT INTO @tblElections (PersonsCoverageID,eeProductTypeID,PersonsID,EmployersID,ProductsID,OptionsID,
			EventDate,CoverageChangeDate,eeCoverageLevelsID,Volume,TableFlag,RecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeElectionTypeID,CalculateCostFlag,
			CalculateVolumeFlag)
		SELECT 	PersonsCoverageID,p.eeProductTypeID,per.PersonsID,pc.EmployersID,pc.ProductsID,pc.OptionsID,
			pc.EventDate,pc.CoverageChangeDate,pc.eeCoverageLevelsID,pc.Volume,2,AppPersonRecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeElectionTypeID,1,1
		FROM	AppPersonCoverage pc 
			INNER JOIN Persons per ON pc.PersonsID = per.PersonsID
			INNER JOIN Products p ON pc.ProductsID = p.ProductsID
			INNER JOIN Options o ON pc.OptionsID = o.OptionsID
			INNER JOIN @tblProductTypes tPT ON p.eeProductTypeID = tPT.eeProductTypeID
		WHERE	(pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND pc.ProductsID = Case When (@intPassedProductsID > 0) then @intPassedProductsID else pc.ProductsID End
			AND pc.PersonsID = Case When (@intPassedPersonsID > 0) then @intPassedPersonsID else pc.PersonsID End
			AND FrozenCostFlag = 0
			AND ProductCampusTypeFlag = 0 
			AND GrandFatherProductFlag = 0
			AND (ProductTerminationDate IS NULL OR ProductTerminationDate > getdate())
			AND GrandFatherOptionFlag = 0
			AND (OptionTerminationDate IS NULL OR OptionTerminationDate > getdate())
			AND (OptOutFlag = 0 OR (OptOutFlag = 1 AND CreditCostFlag = 1))
		
		INSERT INTO @tblElections (PersonsCoverageID,eeProductTypeID,PersonsID,EmployersID,ProductsID,OptionsID,
			EventDate,CoverageChangeDate,eeCoverageLevelsID,Volume,TableFlag,RecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeElectionTypeID,CalculateCostFlag,
			CalculateVolumeFlag)
		SELECT 	PersonsCoverageID,p.eeProductTypeID,per.PersonsID,pc.EmployersID,pc.ProductsID,pc.OptionsID,
			pc.EventDate,pc.CoverageChangeDate,pc.eeCoverageLevelsID,pc.Volume,3,PendingPersRecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeElectionTypeID,1,1
		FROM	PendingPersCoverage pc 
			INNER JOIN Persons per ON pc.PersonsID = per.PersonsID
			INNER JOIN Products p ON pc.ProductsID = p.ProductsID
			INNER JOIN Options o ON pc.OptionsID = o.OptionsID
			INNER JOIN @tblProductTypes tPT on p.eeProductTypeID = tPT.eeProductTypeID
		WHERE	(pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND pc.ProductsID = Case When (@intPassedProductsID > 0) then @intPassedProductsID else pc.ProductsID End
			AND pc.PersonsID = Case When (@intPassedPersonsID > 0) then @intPassedPersonsID else pc.PersonsID End
			AND FrozenCostFlag = 0
			AND ProductCampusTypeFlag = 0 
			AND GrandFatherProductFlag = 0
			AND (ProductTerminationDate IS NULL OR ProductTerminationDate > getdate())
			AND GrandFatherOptionFlag = 0
			AND (OptionTerminationDate IS NULL OR OptionTerminationDate > getdate())
			AND (OptOutFlag = 0 OR (OptOutFlag = 1 AND CreditCostFlag = 1))
	END

-- Next Year Cost Processing
If @intPassedProductsID = 0 AND @intPlanYearFlag = 3 AND @intAuditLogonID = -5
	BEGIN 
		INSERT INTO @tblElections (PersonsCoverageID,eeProductTypeID,PersonsID,EmployersID,ProductsID,OptionsID,
			EventDate,CoverageChangeDate,eeCoverageLevelsID,Volume,CalculateCostFlag,
			CalculateVolumeFlag,TableFlag,RecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeCostFieldID,eeElectionTypeID)
		SELECT 	PersonsCoverageID,p.eeProductTypeID,cp.PersonsID,pc.EmployersID,pc.ProductsID,pc.OptionsID,
			pc.EventDate,pc.CoverageChangeDate,pc.eeCoverageLevelsID,pc.Volume,CalculateCostFlag, 
			CalculateVolumeFlag,4,-1,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,cp.eeCostFieldID,eeElectionTypeID
		FROM	CostProcessing cp
			INNER JOIN NextYearPersonCoverage pc ON cp.PersonsID = pc.PersonsID
			INNER JOIN NextYearProducts p ON pc.ProductsID = p.ProductsID
			INNER JOIN NextYearOptions o ON pc.OptionsID = o.OptionsID
			INNER JOIN @tblProductTypes tPT on p.eeProductTypeID = tPT.eeProductTypeID
			INNER JOIN EmployersCostFieldConfig ecf ON p.EmployersID = ecf.EmployersID
				AND cp.eeCostFieldID = ecf.eeCostFieldID
				AND IsNull(p.SalaryTypesID,0) = 
					CASE ecf.eeCostFieldID 
						When 19 Then 1 
						When 20 Then 2 
						When 21 Then 3 
						When 22 Then 4 
						When 23 Then 5
						When 24 Then 6 
						When 25 Then 7 
						ELSE IsNull(p.SalaryTypesID,0)
					END
		WHERE	cp.StatusFlag = 0
			AND pc.PersonsID = @intPassedPersonsID
			AND (pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND FrozenCostFlag = 0
			AND ProductCampusTypeFlag = 0 
			AND GrandFatherProductFlag = 0
			AND (ProductTerminationDate IS NULL OR ProductTerminationDate > getdate())
			AND ((CalculateCostFlag > 0 OR CalculateVolumeFlag > 0) OR (CalculateCostFlag IS NULL AND CalculateVolumeFlag IS NULL))
			AND GrandFatherOptionFlag = 0
			AND (OptionTerminationDate IS NULL OR OptionTerminationDate > getdate())
			AND (OptOutFlag = 0 OR (OptOutFlag = 1 AND CreditCostFlag = 1))
			AND ecf.eeCostFieldID NOT IN (6,11,12,13,14,15,16,17)

		INSERT INTO @tblElections (PersonsCoverageID,eeProductTypeID,PersonsID,EmployersID,ProductsID,OptionsID,
			EventDate,CoverageChangeDate,eeCoverageLevelsID,Volume,CalculateCostFlag,
			CalculateVolumeFlag,TableFlag,RecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeCostFieldID,eeElectionTypeID)
		SELECT 	PersonsCoverageID,p.eeProductTypeID,cp.PersonsID,pc.EmployersID,pc.ProductsID,pc.OptionsID,
			pc.EventDate,pc.CoverageChangeDate,pc.eeCoverageLevelsID,pc.Volume,CalculateCostFlag, 
			CalculateVolumeFlag,5,-1,VolumeAge,TaxFlag,PayPeriodCostPre,PayPeriodCostPost,
			MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,SalaryTypesID,
			SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,cp.eeCostFieldID,eeElectionTypeID
		FROM	CostProcessing cp
			INNER JOIN NextYearPendingPersCoverage pc ON cp.PersonsID = pc.PersonsID
			INNER JOIN NextYearProducts p ON pc.ProductsID = p.ProductsID
			INNER JOIN NextYearOptions o ON pc.OptionsID = o.OptionsID
			INNER JOIN @tblProductTypes tPT on p.eeProductTypeID = tPT.eeProductTypeID
			INNER JOIN EmployersCostFieldConfig ecf ON p.EmployersID = ecf.EmployersID
				AND cp.eeCostFieldID = ecf.eeCostFieldID
				AND IsNull(p.SalaryTypesID,0) = 
					CASE ecf.eeCostFieldID 
						When 19 Then 1 
						When 20 Then 2 
						When 21 Then 3 
						When 22 Then 4 
						When 23 Then 5
						When 24 Then 6 
						When 25 Then 7 
						ELSE IsNull(p.SalaryTypesID,0)
					END
		WHERE	cp.StatusFlag = 0
			AND pc.PersonsID = @intPassedPersonsID
			AND (pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND FrozenCostFlag = 0
			AND ProductCampusTypeFlag = 0 
			AND GrandFatherProductFlag = 0
			AND (ProductTerminationDate IS NULL OR ProductTerminationDate > getdate())
			AND ((CalculateCostFlag > 0 OR CalculateVolumeFlag > 0) OR (CalculateCostFlag IS NULL AND CalculateVolumeFlag IS NULL))
			AND GrandFatherOptionFlag = 0
			AND (OptionTerminationDate IS NULL OR OptionTerminationDate > getdate())
			AND (OptOutFlag = 0 OR (OptOutFlag = 1 AND CreditCostFlag = 1))
			AND ecf.eeCostFieldID  NOT IN (6,11,12,13,14,15,16,17)
	END
-- Next Year - Not from cost processing
Else If (@intPassedPersonsID > 0 OR @intPassedProductsID > 0) AND @intPlanYearFlag IN (2,3)
	BEGIN 
		INSERT INTO @tblElections (PersonsCoverageID,eeProductTypeID,PersonsID,EmployersID,ProductsID,OptionsID,
			EventDate,CoverageChangeDate,eeCoverageLevelsID,Volume,TableFlag,RecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeElectionTypeID,CalculateCostFlag,
			CalculateVolumeFlag)
		SELECT 	PersonsCoverageID,p.eeProductTypeID,per.PersonsID,pc.EmployersID,pc.ProductsID,pc.OptionsID,
			pc.EventDate,pc.CoverageChangeDate,pc.eeCoverageLevelsID,pc.Volume,4,-1,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeElectionTypeID,1,1
		FROM	NextYearPersonCoverage pc 
			INNER JOIN Persons per ON pc.PersonsID = per.PersonsID
			INNER JOIN NextYearProducts p ON pc.ProductsID = p.ProductsID
			INNER JOIN NextYearOptions o ON pc.OptionsID = o.OptionsID
			INNER JOIN @tblProductTypes tPT on p.eeProductTypeID = tPT.eeProductTypeID
		WHERE	(pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND pc.ProductsID = Case When (@intPassedProductsID > 0) then @intPassedProductsID else pc.ProductsID End
			AND pc.PersonsID = Case When (@intPassedPersonsID > 0) then @intPassedPersonsID else pc.PersonsID End
			AND FrozenCostFlag = 0
			AND ProductCampusTypeFlag = 0 
			AND GrandFatherProductFlag = 0
			AND (ProductTerminationDate IS NULL OR ProductTerminationDate > getdate())
			AND GrandFatherOptionFlag = 0
			AND (OptionTerminationDate IS NULL OR OptionTerminationDate > getdate())
			AND (OptOutFlag = 0 OR (OptOutFlag = 1 AND CreditCostFlag = 1))

		INSERT INTO @tblElections (PersonsCoverageID,eeProductTypeID,PersonsID,EmployersID,ProductsID,OptionsID,
			EventDate,CoverageChangeDate,eeCoverageLevelsID,Volume,TableFlag,RecordID,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeElectionTypeID,CalculateCostFlag,
			CalculateVolumeFlag)
		SELECT 	PersonsCoverageID,p.eeProductTypeID,per.PersonsID,pc.EmployersID,pc.ProductsID,pc.OptionsID,
			pc.EventDate,pc.CoverageChangeDate,pc.eeCoverageLevelsID,pc.Volume,5,-1,VolumeAge,TaxFlag,PayPeriodCostPre,
			PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Rate,RatePer,OriginalVolume,
			SalaryTypesID,SalaryCorridor,RoundingVolumeRuleID,CheckRejectedEOIFlag,eeElectionTypeID,1,1
		FROM	NextYearPendingPersCoverage pc
			INNER JOIN Persons per ON pc.PersonsID = per.PersonsID
			INNER JOIN NextYearProducts p ON pc.ProductsID = p.ProductsID
			INNER JOIN NextYearOptions o ON pc.OptionsID = o.OptionsID
			INNER JOIN @tblProductTypes tPT on p.eeProductTypeID = tPT.eeProductTypeID
		WHERE	(pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND pc.ProductsID = Case When (@intPassedProductsID > 0) then @intPassedProductsID else pc.ProductsID End
			AND pc.PersonsID = Case When (@intPassedPersonsID > 0) then @intPassedPersonsID else pc.PersonsID End
			AND FrozenCostFlag = 0
			AND ProductCampusTypeFlag = 0 
			AND GrandFatherProductFlag = 0
			AND (ProductTerminationDate IS NULL OR ProductTerminationDate > getdate())
			AND GrandFatherOptionFlag = 0
			AND (OptionTerminationDate IS NULL OR OptionTerminationDate > getdate())
			AND (OptOutFlag = 0 OR (OptOutFlag = 1 AND CreditCostFlag = 1))
	END

SELECT @intRecordCount = Count(*) FROM @tblElections

WHILE (@intProcessCount <= @intRecordCount)
	BEGIN
		SELECT 	@intPersonsCoverageID = PersonsCoverageID,
			@intEEProductTypeID = eeProductTypeID,
			@intPersonsID = PersonsID,
			@intEmployersID = EmployersID,
			@intProductsID = ProductsID,
			@intOptionsID = OptionsID,
			@dtEventDate = EventDate,
			@dtCoverageChangeDate = CoverageChangeDate,
			@intEECoverageLevelsID = eeCoverageLevelsID,
			@decPreviousVolume = Volume,
			@intCalculateCostFlag = CalculateCostFlag,
			@intCalculateVolumeFlag = CalculateVolumeFlag,
			@intTableFlag = TableFlag,
			@intRecordID = RecordID,
			@intVolumeAge = VolumeAge,
			@intTaxFlag = TaxFlag,	
			@decPayPeriodCostPreOld = PayPeriodCostPre,
			@decPayPeriodCostPostOld = PayPeriodCostPost,
			@decMonthlyCostPreOld = MonthlyCostPre,
			@decMonthlyCostPostOld = MonthlyCostPost,
			@decMonthlyPremiumOld = MonthlyPremium,
			@decRateOld = Rate,
			@decRatePerOld = RatePer,
			@decOriginalVolume = OriginalVolume,
			@intSalaryTypesID = SalaryTypesID,
			@decSalaryCorridor = SalaryCorridor,
			@intRoundingVolumeRuleID = RoundingVolumeRuleID,
			@CheckRejectedEOIFlag = CheckRejectedEOIFlag,
			@eeCostFieldID = eeCostFieldID,
			@intEEElectionTypeID = eeElectionTypeID
		FROM 	@tblElections
		WHERE	ProcessOrder = @intProcessCount

		SET @decOldDisplayVolume = @decPreviousVolume

		-- This is necessary because PPC records could be deleted from the temp table later in the process
		If @intPersonsCoverageID IS NOT NULL
			BEGIN
				SET @vLevelString = ''

				If (@intTableFlag IN (1,2,3))
					SET @intNextYearFlag = 0
				Else 
					SET @intNextYearFlag = 1
		
				SET @intCheckPendEOIRecForDel = 0
				SET @intNewVolLTCA = 0
				SET @decPayPeriodCostPre = 0.0
				SET @decMonthlyCostPre = 0.0
				SET @decPayPeriodCostPost = 0.0
				SET @decMonthlyCostPost = 0.0
				SET @decMonthlyPremium = 0.0
				SET @decRate = 0.0
				SET @decRatePer = 0.0
				SET @intDataRecalculatedFlag = 0
				SET @dtEventDate = getdate()
				SET @intAddNewEOIRecord = 0
				SET @decCurrPayCost_EOI = 0
				SET @decCurrMonCost_EOI = 0
				SET @decCurrPremium_EOI = 0
				SET @decRate_EOI = 0
				SET @decRatePer_EOI = 0
				SET @decNewVolume_EOI = 0
				SET @RejectedEOIFlag = 0
				SET @NewSalary = 0 
				SET @OldSalary = 0

				If (@eeCostFieldID is null) and @intNextYearFlag = 0 -- when not from costprocessing table. i.e., form Campus cost recalc feature, BACentral Recalc etc.,
					select @eeCostFieldID = isnull(Max(eeCostFieldID),0) from costprocessing where personsid = @intPersonsID and statusflag = 0 and eeCostFieldID < 18
				Else If ((@eeCostFieldID is null) and @intNextYearFlag = 1)
					select @eeCostFieldID = isnull(Max(eeCostFieldID),0) from costprocessing where personsid = @intPersonsID and statusflag = 0 and eeCostFieldID >= 18

				If @intEEProductTypeID IN (1,2) AND @intCalculateCostFlag = 1
					--Calculate only cost
					BEGIN
						SET @intDataRecalculatedFlag = 1
						EXEC stp_CalculateCosts	@intPersonsID, @intEmployersID, @intProductsID, @intOptionsID, 56, 
							@dtEventDate, @dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID, 
							0, 0, @decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, 
							@decCurrPremium  OUTPUT, @decRate OUTPUT, @decRatePer OUTPUT, 
							@decNewVolume  OUTPUT, @intEOIFlag OUTPUT
					END
				Else If @intEEProductTypeID IN (3,4) AND @intCalculateVolumeFlag = 1
					-- Calcualte New Cost AND Volume
					BEGIN
						If @intVolumeAge > 0 
							-- for age reduced records do only cost recalc
							BEGIN
								SET @intAddNewEOIRecord = 0
								SET @intDataRecalculatedFlag = 1
								EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID, 56, @dtEventDate, 
									@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID, 4, @decPreviousVolume, 
									@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium  OUTPUT,
									@decRate OUTPUT, @decRatePer OUTPUT, @decNewVolume  OUTPUT, @intEOIFlag OUTPUT
								SET @decNewVolume = @decPreviousVolume
							END
						Else
							BEGIN
								If @intTableFlag IN (1,2,4)
									BEGIN
										EXEC stp_IsNewHire @intPersonsID, @intIsNewHire OUTPUT

										If @intIsNewHire = 0
											SET @intEEEventID = 56
										Else
											SET @intEEEventID = 1

										SET @intDataRecalculatedFlag = 1 
										EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID, 56, @dtEventDate , 
											@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID, 0, 0, 
											@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium  OUTPUT,
											@decRate OUTPUT, @decRatePer OUTPUT, @decNewVolume  OUTPUT, @intEOIFlag OUTPUT,'',
											@intVolumeAge OUTPUT, @decOriginalVolume OUTPUT
										
										EXEC stp_GetGuaranteedIssueAmount @intEmployersID ,@intProductsID , @intOptionsID, @intPersonsID , 
											@intEEEventID, @intNextYearFlag, @decGIVolume OUTPUT, null, null, @intVolumeAge, @intEECoverageLevelsID, 0											
		
										If @intVolumeAge > 0 
											-- If age reduction to kick in , validate the current reduced volume is not the current volume
											EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID, 56, @dtEventDate, 
												@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID,2, @decPreviousVolume, 
												@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium  OUTPUT,
												@decRate OUTPUT, @decRatePer OUTPUT, @decPreviousVolume  OUTPUT, @intEOIFlag OUTPUT
								
										SET @decCurrPayCost_EOI = IsNull(ltrim(@decCurrPayCost),0) 
										SET @decCurrMonCost_EOI = IsNull(ltrim(@decCurrMonCost),0)
										SET @decCurrPremium_EOI = IsNull(ltrim(@decCurrPremium),0) 
										SET @decRate_EOI = IsNull(ltrim(@decRate),0)
										SET @decRatePer_EOI = IsNull(ltrim(@decRatePer),0)
										SET @decNewVolume_EOI = IsNull(ltrim(@decNewVolume),0) 
										SET @decOriginalVolume_EOI = @decOriginalVolume
										SET @intVolumeAge_EOI = @intVolumeAge
		
										If @intNextYearFlag = 0
											SELECT @decSalaryMultiple = SalaryMultiple FROM options WHERE optionsID = @intOptionsID
										Else
											SELECT @decSalaryMultiple = SalaryMultiple FROM NextYearOptions WHERE optionsID = @intOptionsID

										If IsNull(@decSalaryMultiple,0) > 0 
											BEGIN
												SET @vLastDay = convert (varchar(10),@dtCoverageChangeDate,101)
												SET @vToday = convert(varchar(10),getdate(),101)
												DELETE FROM #tblSalary
												INSERT INTO #tblSalary (OldSalary, NewSalary, CurrentSalary, SalaryDiff)
													EXEC stp_S_PersonSalaryChanges @vLastDay, @vToday, @intPersonsID, @intProductsID, @intNextYearFlag, 1
												SELECT @NewSalary = isnull(NewSalary,0), @OldSalary = isnull(OldSalary,0) FROM #tblSalary
												
												If (@NewSalary - @OldSalary) < 0 -- Salary decrease
													BEGIN
														SET @intCheckPendEOIRecForDel = 1 -- to DELETE EOI rec
														SET @decNewApprdVolume = IsNull(ltrim(@decNewVolume),0)  -- to compare with EOI volume
													END
											END

										If @CheckRejectedEOIFlag = 1 AND (@NewSalary - @OldSalary) > 0 AND
											((@intTableFlag in (1,2) and @eeCostFieldID in (11,12,13,14,15,16,17)) Or (@intTableFlag = 4 and @eeCostFieldID in (19,20,21,22,23,24,25))) AND
											Exists(select * from RejectedPendingCoverage where PersonsID = @intPersonsID and ProductsID = @intProductsID)--#10353
											BEGIN
												SET @intAddNewEOIRecord = 1
												SET @RejectedEOIFlag = 1
											END
		
										If @decGIVolume > 0
											BEGIN
												If ((@decNewVolume > @decGIVolume) AND (@decNewVolume > @decPreviousVolume)) -- Selected(new) volume is greater than Guaranteed Issue
													BEGIN
														If @intVolumeAge > 0 
															BEGIN
																SET @intDataRecalculatedFlag = 1
																EXEC stp_GetGuaranteedIssueAmount @intEmployersID, @intProductsID, 
																	@intOptionsID, @intPersonsID, @intEEEventID, @intNextYearFlag, 
																	@decOriginalVolume OUTPUT, null, null, 0, @intEECoverageLevelsID,0	
																SET @decGIVolume = @decOriginalVolume	
																
																EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID,56, @dtEventDate , 
																	@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID, 2, @decGIVolume, 
																	@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium  OUTPUT,
																	@decRate OUTPUT, @decRatePer OUTPUT, @decNewVolume  OUTPUT, @intEOIFlag OUTPUT,'',
																	@intVolumeAge OUTPUT, @decOriginalVolume OUTPUT																		
															END	
														Else
															BEGIN
																--Consider Salary corridor
																-- If we are looking at an NY election, we don't really care qwhat the CY volume is as 
																-- for Recalc we consider the enrollment as is.... per email from Sid on 6/28/2005
																If IsNull(@decSalaryMultiple,0) > 0 --AND @intNextYearFlag = 0 
																	BEGIN
																		SET @intSalaryMultipleFlag = 1
																		SET @decPreviousVolumeSM = @decPreviousVolume
																	END
																Else
																	SET @intSalaryMultipleFlag = 0

																If IsNull(@decSalaryMultiple,0) > 0 AND @intSalaryMultipleFlag = 1
																	BEGIN
																		SELECT 	@decOldSalary = OldSalary, @decNewSalary = NewSalary, @decCurrentSalary = CurrentSalary, @decSalaryDiff = SalaryDiff 
																		FROM 	#tblSalary
																		
																		SET @decSalaryMultipleVolume = @decSalaryMultiple * @decOldSalary
		
																		If IsNull(@intRoundingVolumeRuleID,0) > 0 AND @decSalaryMultipleVolume > 0
																			EXEC Stp_RoundingValue @decSalaryMultipleVolume,@intRoundingVolumeRuleID,@decSalaryMultipleVolume OUTPUT
		
																		If @decPreviousVolumeSM <> @decSalaryMultipleVolume --Curr Appr'd volume not equal to Exact salary multiple
																			BEGIN
																				SET @intAddNewEOIRecord = 1
																				SET @intDataRecalculatedFlag = 1
																				EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID, 56, @dtEventDate, 
																					@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID, 2, @decPreviousVolume, 
																					@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium OUTPUT, @decRate OUTPUT, 
																					@decRatePer OUTPUT, @decNewVolume OUTPUT, @intEOIFlag OUTPUT, '', @intVolumeAge OUTPUT,
																					@decOriginalVolume OUTPUT
		
																				SET @decNewApprdVolume = IsNull(@decNewVolume,0)
																			END
																		Else -- same volume
																			BEGIN
																				-- New code to process cumulative salary corridor changes
																				If @decSalaryCorridor > 0 and @decSalaryDiff > 0
																					Begin
																						Set @decSalaryCorridor = @decSalaryCorridor - @decSalaryMultiple*(@decSalaryDiff - (@decNewSalary-@decOldSalary))
																						If @decSalaryCorridor < 0
																							Set @decSalaryCorridor = 0
																					End
																			
																				If @decPreviousVolumeSM + @decSalaryCorridor < @decNewVolume
																					BEGIN
																						SET @intAddNewEOIRecord = 1
																						SET @intDataRecalculatedFlag = 1
																						SET @decSalCorrAppVol = @decPreviousVolumeSM + @decSalaryCorridor
																						EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID,56, @dtEventDate, 
																							@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID, 2, @decSalCorrAppVol, 
																							@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium  OUTPUT, @decRate OUTPUT, 
																							@decRatePer OUTPUT, @decNewVolume  OUTPUT, @intEOIFlag OUTPUT,'',@intVolumeAge OUTPUT,
																							@decOriginalVolume OUTPUT
		
																						SET @decNewApprdVolume = IsNull(@decNewVolume,0)
																					END
																			END -- same volume
																	END --IsNull(@decSalaryMultiple,0) > 0 AND @intSalaryMultipleFlag = 1
																Else
																	BEGIN
																		SET @intAddNewEOIRecord = 1
																	END
															END -- Else off of @intVolumeAge > 0
													END -- END of @decNewVolume > @decGIVolume and @decNewVolume > @decPreviousVolume
												Else
													BEGIN
														If @decNewVolume < @decPreviousVolume
															SET @intNewVolLTCA = 1
													END
											END -- END of @decGIVolume > 0
										Else
											BEGIN
												SET @intDataRecalculatedFlag = 1
											END
									END
								Else -- @intTableFlag not IN (1,2,4) i.e., pending record
									BEGIN
										SET @intDataRecalculatedFlag = 1
										EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID,56, @dtEventDate, 
											@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID,0,0, 
											@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium  OUTPUT, @decRate OUTPUT, 
											@decRatePer OUTPUT, @decNewVolume  OUTPUT, @intEOIFlag OUTPUT,'',@intVolumeAge OUTPUT,
											@decOriginalVolume OUTPUT
										
									END
							END -- END of @intVolumeAge = 0
					END
				Else If @intEEProductTypeID IN (3,4) AND @intCalculateVolumeFlag = 0 AND @intCalculateCostFlag = 1
					--Calculate only Cost
					BEGIN
						SET @intDataRecalculatedFlag = 1
						If (@intVolumeAge > 0) 
							EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID,56, @dtEventDate, 
								@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID, 4, @decPreviousVolume, 
								@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium  OUTPUT,
								@decRate OUTPUT, @decRatePer OUTPUT, @decNewVolume  OUTPUT, @intEOIFlag OUTPUT
						Else
							EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID,56, @dtEventDate, 
								@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID, 2, @decPreviousVolume, 
								@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium  OUTPUT, @decRate OUTPUT, 
								@decRatePer OUTPUT, @decNewVolume  OUTPUT, @intEOIFlag OUTPUT,'',@intVolumeAge OUTPUT,
								@decOriginalVolume OUTPUT
					END
				Else If @intEEProductTypeID IN (5,6) AND @intCalculateCostFlag = 1
					--Calculate only cost
					BEGIN
						SET @intDataRecalculatedFlag = 1
						If (@intEEProductTypeID = 5 AND @intVolumeAge > 0)
							EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID,56, @dtEventDate, 
								@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID, 4, @decPreviousVolume, 
								@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium  OUTPUT,
								@decRate OUTPUT, @decRatePer OUTPUT, @decNewVolume  OUTPUT, @intEOIFlag OUTPUT
						Else
							EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID,56, @dtEventDate, 
								@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID, 2, @decPreviousVolume, 
								@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium  OUTPUT, @decRate OUTPUT, 
								@decRatePer OUTPUT, @decNewVolume  OUTPUT, @intEOIFlag OUTPUT,'',@intVolumeAge OUTPUT,
								@decOriginalVolume OUTPUT
					END
				Else If @intEEProductTypeID IN (11) AND @intCalculateCostFlag = 1
					--Calculate only cost
					BEGIN
						SET @intDataRecalculatedFlag = 1

						If @intNextYearFlag = 0
							SET @intTableFlagGetStringForOptionsLevels = @intTableFlag
						Else If @intTableFlag = 4
							SET @intTableFlagGetStringForOptionsLevels = 1
						Else
							SET @intTableFlagGetStringForOptionsLevels = 3
				
						EXEC Stp_GetStringForOptionsLevels @intPersonsID, @intEmployersID, @intRecordID, @intPersonsCoverageID, @intNextYearFlag, 
							@intTableFlagGetStringForOptionsLevels, @vLevelString OUTPUT
						EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID,56, @dtEventDate, 
							@dtCoverageChangeDate, @intNextYearFlag, @intEECoverageLevelsID, 2, @decPreviousVolume, 
							@decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, @decCurrPremium  OUTPUT, @decRate OUTPUT, 
							@decRatePer OUTPUT, @decNewVolume  OUTPUT, @intEOIFlag OUTPUT, @vLevelString
					END
				Else
					BEGIN
						SET @intDataRecalculatedFlag = 0 -- Cost AND Volume not recalculated
					END
					
				If @intDisplayFlag = 1
					BEGIN
						INSERT INTO @tblDisplayTable
						SELECT	@intOptionsID AS OptionID,
							OptionName AS OptionName,
							@intEECoverageLevelsID AS CoverageLevelID,
							CoverageName AS CoverageName,
							@decOldDisplayVolume AS VolumeOld,
							CASE @RejectedEOIFlag WHEN 0 THEN @decNewVolume ELSE @decOldDisplayVolume END AS VolumeNew,
							CASE @intTaxFlag WHEN 1 THEN @decPayPeriodCostPreOld ELSE @decPayPeriodCostPostOld END AS PayPeriodCostOld,
							CASE @RejectedEOIFlag WHEN 0 THEN @decCurrPayCost ELSE @decPayPeriodCostPostOld END AS payPeriodCostNew,
							CASE @intTaxFlag WHEN 1 THEN @decMonthlyCostPreOld ELSE @decMonthlyCostPostOld END AS MonthlyCostOld,
							CASE @RejectedEOIFlag WHEN 0 THEN @decCurrMonCost ELSE @decMonthlyCostPostOld END AS MonthlyCostNew,
							@decMonthlyPremiumOld AS MonthlyPremiumOld,
							CASE @RejectedEOIFlag WHEN 0 THEN @decCurrPremium ELSE @decMonthlyPremiumOld END AS MonthlyPremiumNew,
							@decRateOld AS RateOld,
							CASE @RejectedEOIFlag WHEN 0 THEN @decRate ELSE @decRateOld END AS RateNew,
							@intPersonsCoverageID AS PersonCoverageID,
							@intRecordID AS AppRecordID,
							@intTableFlag AS TableFlag,
							OptionProcessOrder
						FROM  	@tblElections t
							INNER JOIN Options o ON t.OptionsID = o.OptionsID
							LEFT OUTER JOIN OptionsCoverageLevels ocl ON t.eeCoverageLevelsID = ocl.eeCoverageLevelsID 
								AND t.optionsID = ocl.optionsID
						WHERE 	ProcessOrder = @intProcessCount
					END
				
				Else If @intDataRecalculatedFlag = 1 -- Cost AND Volume  recalculate
					BEGIN
						If (@intTaxFlag IN (0, 2))
							BEGIN
								SET @decPayPeriodCostPost = IsNull(ltrim(@decCurrPayCost),0)
								SET @decMonthlyCostPost = IsNull(ltrim(@decCurrMonCost),0)
								SET @decPayPeriodCostPre = 0
								SET @decMonthlyCostPre = 0
								SET @decPayPeriodCostPost_EOI = IsNull(ltrim(@decCurrPayCost_EOI),0)
								SET @decMonthlyCostPost_EOI = IsNull(ltrim(@decCurrMonCost_EOI),0)
								SET @decPayPeriodCostPre_EOI = 0
								SET @decMonthlyCostPre_EOI = 0
							END
						Else If (@intTaxFlag = 1)
							BEGIN
								SET @decPayPeriodCostPre = IsNull(ltrim(@decCurrPayCost),0)
								SET @decMonthlyCostPre = IsNull(ltrim(@decCurrMonCost),0)
								SET @decPayPeriodCostPost = 0
								SET @decMonthlyCostPost = 0
								SET @decPayPeriodCostPre_EOI = IsNull(ltrim(@decCurrPayCost_EOI),0)
								SET @decMonthlyCostPre_EOI = IsNull(ltrim(@decCurrMonCost_EOI),0)
								SET @decPayPeriodCostPost_EOI = 0
								SET @decMonthlyCostPost_EOI = 0
							END
						
						If ((IsNull(@decPreviousVolume, 0) <> IsNull(@decNewVolume, 0)) or (IsNull(@decPayPeriodCostPreOld, 0) <> @decPayPeriodCostPre) or (IsNull(@decPayPeriodCostPostOld, 0) <> @decPayPeriodCostPost) 
							or (IsNull(@decMonthlyCostPreOld, 0) <> @decMonthlyCostPre) or (IsNull(@decMonthlyCostPostOld, 0) <> @decMonthlyCostPost) 
							or (IsNull(@decMonthlyPremiumOld, 0) <> IsNull(@decCurrPremium, 0)) or (IsNull(@decRateOld, 0) <> IsNull(@decRate, 0)) or (IsNull(@decRatePerOld, 0) <> IsNull(@decRatePer, 0))) -- #4924, SD, 9/3/03
							BEGIN
								UPDATE @tblElections SET CreditProcessFlag = 1 WHERE ProcessOrder = @intProcessCount
								If (@intTableFlag = 1)
									UPDATE 	PersonCoverage 
									SET 	CoverageCostChangeDate = getdate(), eeEventID =  56, EventDate = getDate(),  Volume = IsNull(ltrim(@decNewVolume),0), 
										PayPeriodCostPre = IsNull(ltrim(@decPayPeriodCostPre),0), PayPeriodCostPost = IsNull(ltrim(@decPayPeriodCostPost),0), 
										MonthlyCostPre = IsNull(ltrim(@decMonthlyCostPre),0), MonthlyCostPost = IsNull(ltrim(@decMonthlyCostPost),0), 
										MonthlyPremium = IsNull(ltrim(@decCurrPremium),0),  Rate = IsNull(ltrim(@decRate),0), RatePer = IsNull(ltrim(@decRatePer),0), AuditLogonID = @intAuditLogonID,
										OriginalVolume = @decOriginalVolume,VolumeAge = @intVolumeAge,
										CoverageChangeDate = CASE When (IsNull(@decOldDisplayVolume, 0) <> IsNull(@decNewVolume, 0)) 
																		Then CASE When (CoverageChangeDate > convert(varchar(10),getdate(),101) ) Then CoverageChangeDate 
																				Else convert(varchar(10),getdate(),101) END
																		Else CoverageChangeDate END
									WHERE PersonsCoverageID = @intPersonsCoverageID
										And @RejectedEOIFlag = 0
								Else If (@intTableFlag = 2)
									UPDATE AppPersonCoverage SET CoverageCostChangeDate = getdate(), eeEventID =  56, EventDate = getDate(),  Volume = IsNull(ltrim(@decNewVolume),0), 
										PayPeriodCostPre = IsNull(ltrim(@decPayPeriodCostPre),0), PayPeriodCostPost = IsNull(ltrim(@decPayPeriodCostPost),0), 
										MonthlyCostPre = IsNull(ltrim(@decMonthlyCostPre),0), MonthlyCostPost = IsNull(ltrim(@decMonthlyCostPost),0), 
										MonthlyPremium = IsNull(ltrim(@decCurrPremium),0), Rate = IsNull(ltrim(@decRate),0), RatePer = IsNull(ltrim(@decRatePer),0), AuditLogonID = @intAuditLogonID,
										OriginalVolume = @decOriginalVolume,VolumeAge = @intVolumeAge,
										CoverageChangeDate = CASE When (IsNull(@decOldDisplayVolume, 0) <> IsNull(@decNewVolume, 0)) 
																		Then CASE When (CoverageChangeDate > convert(varchar(10),getdate(),101) ) Then CoverageChangeDate 
																				Else convert(varchar(10),getdate(),101) END
																		Else CoverageChangeDate END
										WHERE AppPersonRecordID = @intRecordID
											And @RejectedEOIFlag = 0
								Else If (@intTableFlag = 3)
									UPDATE PendingPersCoverage  SET CoverageCostChangeDate = getdate(), eeEventID = 56, EventDate = getDate(), Volume = IsNull(ltrim(@decNewVolume),0), 
										PayPeriodCostPre = IsNull(ltrim(@decPayPeriodCostPre),0), PayPeriodCostPost = IsNull(ltrim(@decPayPeriodCostPost),0), 
										MonthlyCostPre = IsNull(ltrim(@decMonthlyCostPre),0), MonthlyCostPost = IsNull(ltrim(@decMonthlyCostPost),0), 
										MonthlyPremium = IsNull(ltrim(@decCurrPremium),0), Rate = IsNull(ltrim(@decRate),0), RatePer = IsNull(ltrim(@decRatePer),0), AuditLogonID = @intAuditLogonID,
										OriginalVolume = @decOriginalVolume,VolumeAGe = @intVolumeAge,
										CoverageChangeDate = CASE When (IsNull(@decOldDisplayVolume, 0) <> IsNull(@decNewVolume, 0)) 
																		Then CASE When (CoverageChangeDate > convert(varchar(10),getdate(),101) ) Then CoverageChangeDate 
																				Else convert(varchar(10),getdate(),101) END
															Else CoverageChangeDate END
										WHERE PendingPersRecordID = @intRecordID
								If (@intTableFlag = 4)
									UPDATE 	NextYearPersonCoverage 
									SET 	CoverageCostChangeDate = getdate(), eeEventID =  56, EventDate = getDate(),  Volume = IsNull(ltrim(@decNewVolume),0), 
										PayPeriodCostPre = IsNull(ltrim(@decPayPeriodCostPre),0), PayPeriodCostPost = IsNull(ltrim(@decPayPeriodCostPost),0), 
										MonthlyCostPre = IsNull(ltrim(@decMonthlyCostPre),0), MonthlyCostPost = IsNull(ltrim(@decMonthlyCostPost),0), 
										MonthlyPremium = IsNull(ltrim(@decCurrPremium),0),  Rate = IsNull(ltrim(@decRate),0), RatePer = IsNull(ltrim(@decRatePer),0), AuditLogonID = @intAuditLogonID,
										OriginalVolume = @decOriginalVolume,VolumeAge = @intVolumeAge,
										CoverageChangeDate = CASE When (IsNull(@decOldDisplayVolume, 0) <> IsNull(@decNewVolume, 0)) 
																		Then CASE When (CoverageChangeDate > convert(varchar(10),getdate(),101) ) Then CoverageChangeDate 
																				Else convert(varchar(10),getdate(),101) END
																		Else CoverageChangeDate END
									WHERE PersonsCoverageID = @intPersonsCoverageID
										And @RejectedEOIFlag = 0
								If (@intTableFlag = 5)
									UPDATE 	NextYearPendingPersCoverage 
									SET 	CoverageCostChangeDate = getdate(), eeEventID =  56, EventDate = getDate(),  Volume = IsNull(ltrim(@decNewVolume),0), 
										PayPeriodCostPre = IsNull(ltrim(@decPayPeriodCostPre),0), PayPeriodCostPost = IsNull(ltrim(@decPayPeriodCostPost),0), 
										MonthlyCostPre = IsNull(ltrim(@decMonthlyCostPre),0), MonthlyCostPost = IsNull(ltrim(@decMonthlyCostPost),0), 
										MonthlyPremium = IsNull(ltrim(@decCurrPremium),0),  Rate = IsNull(ltrim(@decRate),0), RatePer = IsNull(ltrim(@decRatePer),0), AuditLogonID = @intAuditLogonID,
										OriginalVolume = @decOriginalVolume,VolumeAge = @intVolumeAge,
										CoverageChangeDate = CASE When (IsNull(@decOldDisplayVolume, 0) <> IsNull(@decNewVolume, 0)) 
																		Then CASE When (CoverageChangeDate > convert(varchar(10),getdate(),101) ) Then CoverageChangeDate 
																				Else convert(varchar(10),getdate(),101) END
																		Else CoverageChangeDate END
									WHERE PersonsCoverageID = @intPersonsCoverageID
							END
		
							DELETE @tblPPC

							If @intNextYearFlag = 0
								INSERT 	INTO @tblPPC (OptionsID,PendingPersRecordID,Volume,eeElectionTypeID)
								SELECT 	OptionsID, PendingPersRecordID, Volume, eeElectionTypeID 
								FROM 	PendingPersCoverage 
								WHERE 	PersonsCoverageID = @intPersonsCoverageID
							Else
								INSERT 	INTO @tblPPC (OptionsID,Volume,eeElectionTypeID)
								SELECT 	OptionsID, Volume, eeElectionTypeID 
								FROM 	NextYearPendingPersCoverage 
								WHERE 	PersonsCoverageID = @intPersonsCoverageID
		
							SELECT @intPendCount = count(*) FROM @tblPPC

							If @intPendCount = 0 AND @intAddNewEOIRecord = 1
								BEGIN
									If @intNextYearFlag = 0
										--SELECT @intPendingPersID_EOI = IsNull((Max(PendingPersRecordID)+1),1) FROM PendingPersCoverage  	
										Exec stp_S_NewID 4,1,0,0,0,0,0,-5,@intPendingPersID_EOI output

									If (@intTableFlag = 1)
										INSERT INTO PendingPersCoverage
											(PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
											CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
											ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
											EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
											MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
											ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
											AuditLogonID,OriginalVolume,VolumeAge)
										SELECT 	@intPendingPersID_EOI, PersonsCoverageID, PersonsID, 
											ProductsID, OptionsID, EmployersID, eeCoverageLevelsID,CoverageBeginDate, 
											CoverageChangeDate = CASE When (IsNull(@decPreviousVolume, 0) <> IsNull(@decNewVolume, 0)) 
																	Then CASE When (CoverageChangeDate > convert(varchar(10),getdate(),101) ) Then CoverageChangeDate 
																			Else convert(varchar(10),getdate(),101) END
																	Else CoverageChangeDate END,
											CoverageEndDate,Null, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
											CoverageCostChangeDate,	PseudoSSN, 5, 56, getdate(), PCPName1, PCPName2, 
											IsNull(EstPCP1Patient,0), IsNull(EstPCP2Patient,0), AssignmentDate, IsNull(@decPayPeriodCostPre_EOI,0), IsNull(@decPayPeriodCostPost_EOI,0), 
											IsNull(GoalAmount,0), IsNull(@decMonthlyCostPre_EOI,0), IsNull(@decMonthlyCostPost_EOI,0), IsNull(@decCurrPremium_EOI,0), 
											IsNull(@decNewVolume_EOI,0), EmployerKey, 2, Null, Null, Null, 'Evidence of Insurability', dateadd(day,30,getdate()), 
											dateadd(day,30,getdate()), IsNull(@decRate_EOI,0), IsNull(@decRatePer_EOI,0), 1, @intTaxFlag, BillingCode, ReasonID, 
											ReasonText, 0, PriorCoverageMonth, GetDate(), @intAuditLogonID,@decOriginalVolume_EOI,@intVolumeAge_EOI
										FROM PersonCoverage  
										WHERE PersonsCoverageID = @intPersonsCoverageID
									Else If (@intTableFlag = 2)
										INSERT INTO PendingPersCoverage
											(PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
											CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
											ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
											EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
											MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
											ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
											AuditLogonID,OriginalVolume,VolumeAge)
										SELECT 	@intPendingPersID_EOI, PersonsCoverageID, PersonsID, 
											ProductsID, OptionsID, EmployersID, eeCoverageLevelsID,CoverageBeginDate,
											CoverageChangeDate = CASE When (IsNull(@decPreviousVolume, 0) <> IsNull(@decNewVolume, 0)) 
																	Then CASE When (CoverageChangeDate > convert(varchar(10),getdate(),101) ) Then CoverageChangeDate 
																			Else convert(varchar(10),getdate(),101) END
																	Else CoverageChangeDate END,
											CoverageEndDate, Null,ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
											CoverageCostChangeDate,	PseudoSSN, 5 , 56, getdate(), PCPName1, PCPName2,   
											IsNull(EstPCP1Patient,0), IsNull(EstPCP2Patient,0), AssignmentDate, IsNull(@decPayPeriodCostPre_EOI,0), IsNull(@decPayPeriodCostPost_EOI,0), 
											IsNull(GoalAmount,0), IsNull(@decMonthlyCostPre_EOI,0), IsNull(@decMonthlyCostPost_EOI,0), IsNull(@decCurrPremium_EOI,0), 
											IsNull(@decNewVolume_EOI,0), EmployerKey, 2, Null, Null, Null, 'Evidence of Insurability', dateadd(day,30,getdate()), 
											dateadd(day,30,getdate()), IsNull(@decRate_EOI,0), IsNull(@decRatePer_EOI,0),  (SELECT CASE When eeApprovalFlagID = 1 Then 1 When eeApprovalFlagID = 2 Then 0 END), 
											@intTaxFlag, BillingCode, ReasonID, ReasonText, (SELECT CASE When eeApprovalFlagID = 1 Then 0 When eeApprovalFlagID = 2 Then AppPersonRecordID END), 
											PriorCoverageMonth, GetDate(), @intAuditLogonID,@decOriginalVolume_EOI,@intVolumeAge_EOI
										FROM 	AppPersonCoverage 
										WHERE 	AppPersonRecordID = @intRecordID
									Else If (@intTableFlag = 4)
										INSERT INTO NextYearPendingPersCoverage
											(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, 
											eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, 
											ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
											CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1,
											PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, PayPeriodCostPre, 
											PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost,
											MonthlyPremium, Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, 
											ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, TaxFlag, BillingCode, 
											ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth,DataChangeDate,
											AuditLogonID,VolumeAge,OriginalVolume)
										SELECT 	PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, 
											eeCoverageLevelsID,CoverageBeginDate,
											CoverageChangeDate = CASE When ((@decPreviousVolume <> @decNewVolume)) 
																Then CASE When (CoverageChangeDate > convert(varchar(10),getdate(),101) ) then CoverageChangeDate
																		Else convert(varchar(10),getdate(),101) END
																Else CoverageChangeDate END,
											CoverageEndDate,
											ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
											CoverageCostChangeDate,	PseudoSSN, 5, 56, getdate(), PCPName1, PCPName2, 
											IsNull(EstPCP1Patient,0), IsNull(EstPCP2Patient,0), AssignmentDate, IsNull(@decPayPeriodCostPre_EOI,0), 
											IsNull(@decPayPeriodCostPost_EOI,0), IsNull(GoalAmount,0), IsNull(@decMonthlyCostPre_EOI,0), IsNull(@decMonthlyCostPost_EOI,0), 
											IsNull(@decCurrPremium_EOI,0), IsNull(@decNewVolume_EOI,0), EmployerKey, 2, Null, Null, Null, 
											'Evidence of Insurability', dateadd(day,30,getdate()), dateadd(day,30,getdate()), 
											IsNull(@decRate_EOI,0), IsNull(@decRatePer_EOI,0), @intTaxFlag, BillingCode, ConfirmationFlag, ConfirmationDateTime,
											ReasonID, ReasonText, PriorCoverageMonth,  GetDate(), @intAuditLogonID,@intVolumeAge_EOI,@decOriginalVolume_EOI 
										FROM 	NextYearPersonCoverage  
										WHERE 	PersonsCoverageID = @intPersonsCoverageID
								END -- @intPendCount = 0 AND @intAddNewEOIRecord = 1
		
							If @intCheckPendEOIRecForDel = 1 
								BEGIN
									If @intPendCount > 0
										BEGIN
											SET @intPPCProcessCount = 1
		
											While @intPPCProcessCount <= @intPendCount
												BEGIN
													SELECT 	@intPPCOptionsID = OptionsID, @intPPCPendingPersRecordID = PendingPersRecordID, @decPPCVolume = Volume, @intEEElectionTypeID= eeElectionTypeID 
													FROM 	@tblPPC 
													WHERE 	ProcessOrder = @intPPCProcessCount
		
													If ((@decNewApprdVolume - @decPPCVolume) > 0 OR @intNewVolLTCA = 1) AND @intPPCOptionsID = @intOptionsID -- #3372
														BEGIN		
															If @intNextYearFlag = 0
																BEGIN
																	DELETE 	FROM @tblElections 
																	WHERE 	TableFlag = 3 
																		AND PersonsCoverageID = @intPersonsCoverageID
																		AND eeElectionTypeID = @intEEElectionTypeID
		
																	DELETE FROM PendingPersCoverage WHERE PendingPersRecordID = @intPPCPendingPersRecordID
																END
															Else
																BEGIN
																	DELETE 	FROM @tblElections 
																	WHERE 	TableFlag = 5 
																		AND PersonsCoverageID = @intPersonsCoverageID
																		AND eeElectionTypeID = @intEEElectionTypeID
		
																	DELETE 	FROM NextYearPendingPersCoverage 
																	WHERE 	PersonsCoverageID = @intPersonsCoverageID 
																		AND eeElectionTypeID = @intEEElectionTypeID
																END
														END

													SET @intPPCProcessCount = @intPPCProcessCount + 1
												END
										END
									SET @intCheckPendEOIRecForDel = 0
									SET @intNewVolLTCA = 0
								END -- @intCheckPendEOIRecForDel = 1

						IF @intPassedProductsID = 0 AND @intPlanYearFlag = 3 AND @intAuditLogonID = -5
							INSERT INTO @tblCostProcessing VALUES(@intPersonsID)

					END -- @intDataRecalculatedFlag = 1
			END -- @intPersonsCoverageID IS NOT NULL

			UPDATE @tblElections SET Processed = 1 WHERE ProcessOrder = @intProcessCount
	
		SET @intProcessCount = @intProcessCount + 1
	END -- @intProcessCount <= @intRecordCount

If @intDisplayFlag = 1 
 	SELECT * FROM @tblDisplayTable ORDER BY TableFlag
Else
	BEGIN
		-- If PayCycleID changed, recalculate FSA PayPeriodCosts and Grandfathered Option PayPeriodCosts
		If @intPassedProductsID = 0 AND @intPlanYearFlag = 3 AND @intAuditLogonID = -5
 			-- Only do this as part of CostProcessing nightly job
			BEGIN

                DELETE @tblPersons
                SET @intProcessCount = 1

                INSERT INTO @tblPersons (PersonsID, EmployersID, PlanYearFlag, OldValue, NewValue)
                SELECT      DISTINCT cp.PersonsID, cp.EmployersID, cp.eeCostFieldID, cp.OldValue, cp.NewValue
                FROM  CostProcessing cp
                      INNER JOIN EmployersCostFieldConfig ecf ON cp.EmployersID = ecf.EmployersID
                            AND cp.eeCostFieldID = ecf.eeCostFieldID 
                WHERE       cp.eeCostFieldID IN (6,18)
                      AND ecf.CalculateCostFlag = 1 
                      AND cp.StatusFlag = 0
					  AND cp.PersonsID = @intPersonsID

                SELECT @intRecordCount = Count(*) FROM @tblPersons

                WHILE (@intProcessCount <= @intRecordCount)
                      BEGIN
                            SELECT      @intPersonsID = PersonsID, @intEmployersID = EmployersID,
                                  @intNextYearFlag = CASE PlanYearFlag WHEN 6 THEN 0 ELSE 1 END, 
                                  @oldValue = CAST(OldValue AS int), @newValue = CAST(NewValue AS int)
                            FROM  @tblPersons
                            WHERE ProcessOrder = @intProcessCount

                            If @intNextYearFlag = 0
                                  BEGIN
                                        EXEC stp_Recalc_FSAPayPeriodCosts_PayCycleChange @intPersonsID, @intEmployersID

                                        EXEC stp_Recalc_GrandfatherPayPeriodCosts_PayCycleChange @intPersonsID, @intEmployersID

                                        EXEC stp_P_RecalculateHSAPayCycleChange @intPersonsID, @oldValue, @newValue, @intAuditLogonID
                                  END
                            Else
                                  BEGIN
                                        EXEC stp_Recalc_FSAPayPeriodCosts_PayCycleChange_NY @intPersonsID, @intEmployersID

                                        EXEC stp_Recalc_GrandfatherPayPeriodCosts_PayCycleChange_NY @intPersonsID, @intEmployersID

                                        EXEC stp_P_RecalculateHSANextYearPayCycleChange @intPersonsID, @oldValue, @newValue, @intAuditLogonID
                                  END

                            IF @intPassedProductsID = 0 AND @intPlanYearFlag = 3 AND @intAuditLogonID = -5
                                  INSERT INTO @tblCostProcessing VALUES(@intPersonsID)

                            SET @intProcessCount = @intProcessCount + 1
                      END
                  END


		-- End FSA and GrandFather Recalculation

		-- Clean the CostProcessing Table
		IF @intPassedProductsID = 0 AND @intPlanYearFlag = 3 AND @intAuditLogonID = -5
			BEGIN
				UPDATE 	cp
				SET 	StatusFlag = 1
				FROM	CostProcessing cp
					INNER JOIN @tblCostProcessing t ON cp.PersonsID = t.PersonsID
				WHERE	StatusFlag = 0

				UPDATE 	cp
				SET 	StatusFlag = 2
				FROM	CostProcessing cp
				WHERE	StatusFlag = 0
					AND PersonsID = @intPassedPersonsID
			END
			
	END
	
DROP TABLE #tblSalary