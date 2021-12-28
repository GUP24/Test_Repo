SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE stage.stp_P_DefaultAllocation
	@intPersonsID int, 
	@intProductsID int, 
	@intEventID int = 0, 
	@dtEventDate smalldatetime = NULL, 
	@intEEElectionTypeID int = 12,
	@intAuditLogonID int = -5
AS
--==================Verified for Campus 4.5 -- PK ================================
/********************************************************************************
PURPOSE:	Assigns default and automatic coverage for anyone eligible who does not have it already.
CAMPUS VERSION: 4.5 
DATE CREATED:	[06/01/2002]
AUTHOR: 	Pradeep Kumar as stp_NHDefaultBenefitAllocation
		Redeveloped as stp_P_DefaultAllocation by Carlis Knight on 4/20/2005 for release 6.6
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
02/09/2001	Pradeep Kumar
06/19/2001	kbeke		v3.0 schema changes
08/16/2001	kbeke		stp_CalculateAge has changed
				CostAgeReduceRuleID moved from Products to Options
08/17/2001	kbeke		Fixed bug found in 3.0 where employersid not being filtered properly
09/25/2001	kbeke		Moved Cost Calculation code to stp_CalculateCosts
09/26/2001	kbeke		Fixed bug regarding EffDate calculation
				Incorporated logic to use EmpAddInfo - RehireOldBenfDays & RehireNewBenfDays
9/27/2001	kbeke		incorporated SaveOrder logic
11/15/2001	kbeke		Created util_DetermineNewPersonsCoverageID
01/22/2002	kbeke		ttweb 1119 - Remove the GracePeriod + 10 condition
03/06/02	Tamara		OK for Campus4.0
03/21/2002	sdarisipudi
		& pkumar	Changed for Volume Calculation based on LastTerminationDate
06/05/02	sdarisipudi	Procedure Encrypted
				Updated the Query for HasCOB,CobraBegin, CobraEnd, CobraPaidThru, Deleted columns
07/01/2002	Srikanth	Removed Temp Tables and modified qurey accordingly
07/16/2002	Subhash		IsNull Check did before assigning the costs to the variables
08/12/2002	Subhash		Check Product Eligibility for person added
08/28/2002	Subhash		stp_GetEventIDAndDate logic added for EventID and EventDate
				TaxFlag inserted and eeCovLvlID is set to zero if its lessthan 1 or null
10/01/2002	Subhash		Option Salary Range Eligiblity Check included.
1/13/2003	Subhash		Home/Work Zip and Location Eligibility Check included.
1/24/2004	Subhash		Campus 5.0 DB Changes, DefaultCoverageProcessing record insert logic
3/4/2003	Subhash		Assignment Date entry changed to getdate() and Option Start and temination date logic included.
04/16/2003	Subhash		eeElectionType Changed to 12 from 3 while insert & update
				Terminated Coverages considered
02/12/2004	yogesh			added flex related changes to the stored procedure
02/27/2004	yogesh			added new fields to the stp_CalculateCosts stored procedure: Added new fields to the Insert AppPersCov list
								VolumeAge and OringinalVolume
04/20/2004	Subhash		Defaults are assigned with class change event waiting rules when that event caused termination of earlier benefits.
04/26/2004	Subhash		When an event causing the eligibility of benefits, don't assign defaults till the event is closed. #5027 
06/30/2004	Subhash		When a Class Change is received and processed during the New Hire grace period, default assignments should receive 
				an effective date using the Class Change waiting effective date rule at the end of NH grace period. TD #59
8/16/2004	Subhash		Terminated products are not evaluated for old hires #1305
5/18/2005	yogesh			adding code to handle the New ID generation piece.
6/7/2005	Subhash		Effective EventID and Event Date are determined in the stored proc "stp_GetEventIDAndDate"
***********************************************************************************/

SET NOCOUNT ON

-- Begin Variable Declaration Section
DECLARE @tblNewHire Table(
	ProcessOrder int identity(1,1),
	EmployersID int,
	eeClassID int,
	DateOfBirth smalldatetime,
	HireDate smalldatetime,
	NbOfPayChecks int,
	LastTerminationDate smalldatetime,
	ClassDate smalldatetime,
	PreviousEEClassID int,
	DefaultOptionsID int,
	OptionProcessOrder int,
	DefaultCoverageLevelsID int, 
	DefaultCoverageAmount decimal(18,4), 
	TaxBasis tinyint, 
	ProductPlanEndDate smalldatetime,
	PersonsCoverageID int,
	CoverageEndDate smalldatetime, 
	ProductStartDate smalldatetime,
	eeProductTypeID tinyint,
	IsAutomatic tinyint,
	UseGracePeriodRule tinyint,
	GracePeriodWaitingRuleID int,
	GracePeriod int)

DECLARE @intRecordCount int, @intRecordPosition int, @intEmployersID int,
	@intEEClassID int, @dtDateOfBirth smalldatetime, @dtHireDate smalldatetime, @intNbOfPayChecks int,
	@dtLastTerminationDate smalldatetime, @dtClassDate smalldatetime, @intPreviousEEClassID int,
	@intDefaultOptionsID int, @intOptionProcessOrder int, @intProductEligibleFlag tinyint, 
	@intOptionEligibleFlag tinyint, @intDefaultCoverageLevelsID int, 
	@decDefaultCoverageAmount decimal(18,4), @intTaxBasis tinyint, @dtProductPlanEndDate smalldatetime,
	@intIsOptnSalRngEligable tinyint, @dtEffectiveDate smalldatetime, @intPersonsCoverageID int,
	@dtCoverageEndDate smalldatetime, @dtProductStartDate smalldatetime, @intUpdateDependentCoverageFlag tinyint,
	@intOptionDatesEligible tinyint, @decCurrPayCost decimal(18,8), @decCurrMonCost decimal(18,8), 
	@decCurrPremium decimal(18,8), @decRate decimal(18,4), @decRatePer decimal(18,4), 
	@decNewVolume decimal(18,4), @intEOIFlag int, @vLevelString varchar(100), @intVolumeAge int, 
	@decOriginalVolume decimal(18,8), @decMonthlyCostPost decimal(18,8), @decPayPeriodCostPost decimal(18,8),
	@decMonthlyCostPre decimal(18,8), @decPayPeriodCostPre decimal(18,8), @intAppPersonRecordID int,
	@intSaveOrder int, @intPendingPersonsCoverageID int, @intRecordInserted int, @eeProductTypeID int,
	@IsAutomatic tinyint, @UseGracePeriodRule tinyint, @GracePeriodWaitingRuleID int, @datTempEffDate smalldatetime,
	@GracePeriod int
-- End Variable Declaration Section
 
-- Begin Variable Initilization Section
SET @intRecordPosition = 1
SET @intUpdateDependentCoverageFlag = 0
SET @intRecordInserted = 0
-- End Variable Initilization Section

If ((Select eeProductTypeID from Products Where ProductsID = @intProductsID) <> 14)
Begin
	-- Automatics
	INSERT INTO @tblNewHire(EmployersID, eeClassID, DateOfBirth, HireDate, NbOfPayChecks, LastTerminationDate, ClassDate,
		PreviousEEClassID, DefaultOptionsID, OptionProcessOrder, DefaultCoverageLevelsID, DefaultCoverageAmount,
		TaxBasis, ProductPlanEndDate, PersonsCoverageID, CoverageEndDate, ProductStartDate, eeProductTypeID,
		IsAutomatic, UseGracePeriodRule, GracePeriodWaitingRuleID, GracePeriod)
	SELECT	DISTINCT p.employersID, p.eeClassID, p.DateOfBirth, p.HireDate,
		pc.NbOfPayChecks, p.LastTerminationDate, p.ClassDate , p.PreviouseeClassID, dpc.DefaultOptionsID, 
		dpc.ProcessOrder, dpc.DefaultCoverageLevelsID, dpc.DefaultCoverageAmount, prod.TaxBasis, 
		prod.ProductPlanEndDate, PCov.PersonsCoverageID, PCov.CoverageEndDate, PCov.ProductStartDate, prod.eeProductTypeID,
		prod.IsAutomatic, ee.UseGracePeriodRule,  ee.GracePeriodWaitingRuleID, ee.GracePeriod  
	FROM 	Persons P  
		INNER JOIN ClassesOptions co ON p.eeClassID = co.eeClassID and p.EmployersID = co.EmployersID
		INNER JOIN Products prod ON co.ProductsID = prod.ProductsID
		INNER JOIN DefaultProductCoverage dpc ON co.OptionsID = dpc.DefaultOptionsID
		INNER JOIN PayCycle pc ON p.PayCycleID = pc.PayCycleID
		INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID 
			AND p.eePersonStatusID = eps.eePersonStatusID 
		LEFT OUTER JOIN PersonCoverage PCov ON p.PersonsID = PCov.PersonsID
			AND prod.ProductsID = PCov.ProductsID 
		LEFT OUTER JOIN AppPersonCoverage apc ON p.PersonsID = apc.PersonsID
			AND prod.ProductsID = apc.ProductsID
		INNER JOIN EmployersEvents ee ON p.EmployersID = ee.EmployersID 
			AND ee.eeEventsID = (Case @intEventID When 0 Then 1 Else @intEventID End)
	WHERE 	eps.ReceiveDefaultFlag = 1
		AND prod.IsAutomatic = 1
		AND (PCov.PersonsCoverageID IS NULL OR PCov.CoverageEndDate IS NOT NULL)
		AND apc.PersonsCoverageID IS NULL
		AND ProductPlanStartDate < getdate()
		AND ProductPlanEndDate > getdate()
		AND (prod.ProductTerminationDate IS NULL OR prod.ProductTerminationDate > getdate())
		AND p.PersonsID = @intPersonsID
		AND prod.ProductsID = @intProductsID
	ORDER BY dpc.ProcessOrder

	-- Defaults
	INSERT INTO @tblNewHire(EmployersID, eeClassID, DateOfBirth, HireDate, NbOfPayChecks, LastTerminationDate, ClassDate,
		PreviousEEClassID, DefaultOptionsID, OptionProcessOrder, DefaultCoverageLevelsID, DefaultCoverageAmount,
		TaxBasis, ProductPlanEndDate, PersonsCoverageID, CoverageEndDate, ProductStartDate, eeProductTypeID,
		IsAutomatic, UseGracePeriodRule, GracePeriodWaitingRuleID, GracePeriod)
	SELECT	DISTINCT p.employersID, p.eeClassID, p.DateOfBirth, p.HireDate,
		pc.NbOfPayChecks, p.LastTerminationDate, p.ClassDate , p.PreviouseeClassID, dpc.DefaultOptionsID, 
		dpc.ProcessOrder, dpc.DefaultCoverageLevelsID, dpc.DefaultCoverageAmount, prod.TaxBasis, 
		prod.ProductPlanEndDate, PCov.PersonsCoverageID, PCov.CoverageEndDate, PCov.ProductStartDate, prod.eeProductTypeID,
		prod.IsAutomatic, ee.UseGracePeriodRule,  ee.GracePeriodWaitingRuleID, ee.GracePeriod   
	FROM 	Persons P  
		INNER JOIN ClassesOptions co ON p.eeClassID = co.eeClassID and p.EmployersID = co.EmployersID
		INNER JOIN Products prod ON co.ProductsID = prod.ProductsID
		INNER JOIN DefaultProductCoverage dpc ON co.OptionsID = dpc.DefaultOptionsID
		INNER JOIN PayCycle pc ON p.PayCycleID = pc.PayCycleID
		INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID 
			AND p.eePersonStatusID = eps.eePersonStatusID 
		INNER JOIN EmployersEvents ee ON p.EmployersID = ee.EmployersID
		LEFT OUTER JOIN PersonCoverage PCov ON p.PersonsID = PCov.PersonsID
			AND prod.ProductsID = PCov.ProductsID 
		LEFT OUTER JOIN AppPersonCoverage apc ON p.PersonsID = apc.PersonsID
			AND prod.ProductsID = apc.ProductsID
		LEFT OUTER JOIN EventTracker et ON p.PersonsID = et.PersonsID
	WHERE 	eps.ReceiveDefaultFlag = 1
		AND ee.eeEventsID = CASE WHEN @intEventID = 0 THEN 1 ELSE @intEventID END
		AND prod.IsAutomatic = 0
		AND (PCov.PersonsCoverageID IS NULL OR PCov.CoverageEndDate IS NOT NULL)
		AND apc.PersonsCoverageID IS NULL
		AND ProductPlanStartDate < getdate()
		AND ProductPlanEndDate > getdate()
		AND (prod.ProductTerminationDate IS NULL OR prod.ProductTerminationDate > getdate())
		AND getdate() > dateadd(day,ee.GracePeriod,p.HireDate)		-- The new hire grace period has expired
		AND (et.PersonsID IS NULL OR et.StatusFlag = 0)			-- There are no open events for this person
		AND p.PersonsID = @intPersonsID
		AND prod.ProductsID = @intProductsID
	ORDER BY dpc.ProcessOrder
End
Else -- eeProductTypeID = 14 (HSA)
Begin
	INSERT INTO @tblNewHire(EmployersID, eeClassID, DateOfBirth, HireDate, NbOfPayChecks, LastTerminationDate, ClassDate,
		PreviousEEClassID, DefaultOptionsID, OptionProcessOrder, DefaultCoverageLevelsID, DefaultCoverageAmount,
		TaxBasis, ProductPlanEndDate, PersonsCoverageID, CoverageEndDate, ProductStartDate, eeProductTypeID,
		IsAutomatic, UseGracePeriodRule, GracePeriodWaitingRuleID, GracePeriod)
	SELECT	DISTINCT p.employersID, p.eeClassID, p.DateOfBirth, p.HireDate,
		pc.NbOfPayChecks, p.LastTerminationDate, p.ClassDate , p.PreviouseeClassID, dpc.DefaultOptionsID, 
		dpc.ProcessOrder, dpc.DefaultCoverageLevelsID, dpc.DefaultCoverageAmount, prod2.TaxBasis, 
		prod2.ProductPlanEndDate, 
		CASE PCov.PersonsCoverageID when null Then apc.PersonsCoverageID Else PCov.PersonsCoverageID End AS PersonsCoverageID,
		CASE PCov.CoverageEndDate when null Then apc.CoverageEndDate Else PCov.CoverageEndDate End AS CoverageEndDate, 
		CASE PCov.ProductStartDate when null Then apc.ProductStartDate Else PCov.ProductStartDate END AS ProductStartDate, 
		prod2.eeProductTypeID, prod2.IsAutomatic, ee.UseGracePeriodRule,  ee.GracePeriodWaitingRuleID, ee.GracePeriod  
	FROM Persons P  
      INNER JOIN ClassesOptions co ON p.eeClassID = co.eeClassID and p.EmployersID = co.EmployersID
      INNER JOIN Products prod ON co.ProductsID = prod.ProductsID -- Medical
      INNER JOIN DependencyProducts dp ON prod.ProductsID = dp.DependencyProductID
      INNER JOIN Products prod2 ON dp.PrimaryProductID = prod2.ProductsID -- HSA
      INNER JOIN DefaultProductCoverage dpc ON prod2.ProductsID = dpc.ProductsID --tied to HSA
	  INNER JOIN PayCycle pc ON p.PayCycleID = pc.PayCycleID
      INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID 
            AND p.eePersonStatusID = eps.eePersonStatusID 
      INNER JOIN EmployersEvents ee ON p.EmployersID = ee.EmployersID AND ee.eeEventsID = CASE WHEN @intEventID = 0 THEN 1 ELSE @intEventID END
      LEFT OUTER JOIN PersonCoverage pcType2 ON p.PersonsID = pcType2.PersonsID
            AND dp.DependencyOptionsID = pcType2.OptionsID -- med cov
      LEFT OUTER JOIN AppPersonCoverage apcType2 ON p.PersonsID = apcType2.PersonsID
            AND dp.DependencyOptionsID = apcType2.OptionsID -- med cov app
      LEFT OUTER JOIN PersonCoverage PCov ON p.PersonsID = PCov.PersonsID
            AND prod2.ProductsID = PCov.ProductsID -- hsa cov
      LEFT OUTER JOIN AppPersonCoverage apc ON p.PersonsID = apc.PersonsID
            AND prod2.ProductsID = apc.ProductsID -- hsa cov app
      LEFT OUTER JOIN EventTracker et ON p.PersonsID = et.PersonsID AND et.StatusFlag > 0
	WHERE eps.ReceiveDefaultFlag = 1
      AND prod2.IsAutomatic = 0                                                                 -- HSA is default, not automatic
      AND (PCov.PersonsCoverageID IS NULL OR PCov.CoverageEndDate IS NOT NULL)                  -- There is no active HSA coverage
      AND apc.PersonsCoverageID IS NULL                                                         -- There is no pending HSA coverage
      AND prod.ProductPlanStartDate < getdate()                                                 -- Medical product is within plan dates
      AND prod.ProductPlanEndDate > getdate()                                                   -- Medical product is within plan dates
      AND prod2.ProductPlanStartDate < getdate()                                                -- HSA product is within plan dates
      AND prod2.ProductPlanEndDate > getdate()                                                  -- HSA product is within plan dates
      AND (prod.ProductTerminationDate IS NULL OR prod.ProductTerminationDate > getdate())      -- Medical product is active
      AND (prod2.ProductTerminationDate IS NULL OR prod2.ProductTerminationDate > getdate())    -- HSA product is active
      AND getdate() > dateadd(day,ee.GracePeriod,p.HireDate)                                    -- The new hire grace period has expired
      AND et.PersonsID IS NULL                                                                  -- There are no open events for this person
      -- The next 2 lines verifies that there is an active or pending medical coverage
      AND ((pcType2.PersonsCoverageID IS NOT NULL AND (pcType2.CoverageEndDate IS NULL OR pcType2.CoverageEndDate > getdate())) 
            OR (apcType2.PersonsCoverageID IS NOT NULL AND (apcType2.CoverageEndDate IS NULL OR apcType2.CoverageEndDate > getdate())))
      AND prod.eeProductTypeID = 2
      AND prod2.eeProductTypeID = 14
	  AND p.PersonsID = @intPersonsID
	  AND prod2.ProductsID = @intProductsID
End

SELECT @intRecordCount = count(*) FROM @tblNewHire

WHILE @intRecordPosition <= @intRecordCount
	BEGIN
		SELECT 	@intEmployersID = EmployersID,
			@intEEClassID = eeClassID, @dtDateOfBirth = DateOfBirth, @dtHireDate = HireDate, 
			@intNbOfPayChecks = NbOfPayChecks, @dtLastTerminationDate = LastTerminationDate, 
			@dtClassDate = ClassDate, @intPreviousEEClassID = PreviousEEClassID,
			@intDefaultOptionsID = DefaultOptionsID, @intOptionProcessOrder = OptionProcessOrder,
			@intDefaultCoverageLevelsID = DefaultCoverageLevelsID, 
			@decDefaultCoverageAmount = DefaultCoverageAmount, @intTaxBasis = TaxBasis, 
			@dtProductPlanEndDate = ProductPlanEndDate, @intPersonsCoverageID = PersonsCoverageID,
			@dtCoverageEndDate = CoverageEndDate, @dtProductStartDate = ProductStartDate, 
			@eeProductTypeID = eeProductTypeID,  @IsAutomatic = IsAutomatic, @UseGracePeriodRule = UseGracePeriodRule,
			@GracePeriodWaitingRuleID = GracePeriodWaitingRuleID, @GracePeriod = GracePeriod  
		FROM 	@tblNewHire
		WHERE	ProcessOrder = @intRecordPosition

		If @intPersonsID IS NOT NULL AND @intRecordInserted = 0
			BEGIN
				--Grace period rule: Wait to process non-automatic benefits till the Grace period waiting rule passes
				if (@IsAutomatic = 0 and @UseGracePeriodRule = 1)
				begin
					EXEC stp_CalculateBeginandChangeDate @GracePeriodWaitingRuleID, @dtHireDate, @datTempEffDate OUTPUT
					if Datediff(day,dateadd(day,@GracePeriod,@datTempEffDate), getdate()) <= 0 -- EE is still a New Hire 
						return
				end

				If @eeProductTypeID = 14
					BEGIN
						set @intEventID = 1
						set  @dtEventDate = @dtHireDate
					END
				Else If (@intEventID = 0 and @eeProductTypeID <> 14)
					BEGIN
						EXEC stp_GetEventIDAndDate @intPersonsID, @intProductsID, @intEventID OUTPUT, @dtEventDate OUTPUT 
					END

				EXEC stp_ProductEligible @intPersonsID, @intEmployersID, @intProductsID, @intEventID, @dtEventDate, 2, @intProductEligibleFlag OUTPUT
				
				If @intProductEligibleFlag = 1
					BEGIN
						If @eeProductTypeID = 14 -- Check HSA opt out eligibility
							Begin
								Exec stp_GetHSAEffectiveDate @intPersonsID, @intEmployersID, @intProductsID, @intEventID, @dtEventDate, 2, null, @dtEffectiveDate OUTPUT

								Exec stp_CheckHSAoptoutEligibility @intPersonsID, @intEmployersID, @intProductsID, @dtEffectiveDate, 2, @intOptionEligibleFlag OUTPUT
								If @intOptionEligibleFlag = 1
								Begin
									SET @dtProductStartDate = @dtEffectiveDate
									GOTO ENDCOSTCALCULATION
								End
								Else -- not eligble, goto next default record
									GOTO NextDefaultRecord
							End --end Check HSA opt out eligibility

						EXEC stp_CheckOptionEligible @intDefaultOptionsID, @intPersonsID, @intEmployersID, 0, @intOptionEligibleFlag OUTPUT
						
						If @intOptionEligibleFlag = 1
							BEGIN
								EXEC stp_CheckOptionSalaryRangeEligable @intEmployersID, @intPersonsID, @intProductsID, @intDefaultOptionsID, 1, @intIsOptnSalRngEligable OUTPUT
								If @intIsOptnSalRngEligable = 1
									BEGIN
										EXEC dbo.stp_GetEffectiveDate @intPersonsID, @intEmployersID, @intProductsid, @intEventID, @dtEventDate, Null, @dtEffectiveDate OUTPUT, @intDefaultOptionsID
		
										If @intPersonsCoverageID IS NOT NULL
											BEGIN
												If @dtCoverageEndDate >= @dtEffectiveDate
													BEGIN
														SET @dtEffectiveDate = convert(VARCHAR,DateAdd(day,1,@dtCoverageEndDate),101)
														SET @intUpdateDependentCoverageFlag = 1
													END
											END
										Else
											SET @dtProductStartDate = @dtEffectiveDate
		
										EXEC stp_CheckOptionStartTerminationRangeEligable @intEmployersID,@intProductsID,@intDefaultOptionsID, @dtEffectiveDate, 1, @intOptionDatesEligible OUTPUT
										
										If @intOptionDatesEligible = 1
											BEGIN
												If (@dtLastTerminationDate IS NULL) OR (@dtEffectiveDate >= @dtLastTerminationDate)
													BEGIN
														If (@decDefaultCoverageAmount > 0) -- do not calculate volume
															BEGIN
																EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intDefaultOptionsID, @intEventID, @dtEventDate, 
																	@dtEffectiveDate, 0, @intDefaultCoverageLevelsID, 1, @decDefaultCoverageAmount, @decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, 
																	@decCurrPremium OUTPUT, @decRate OUTPUT, @decRatePer OUTPUT, @decNewVolume OUTPUT, @intEOIFlag OUTPUT, @vLevelString,
																	@intVolumeAge OUTPUT, @decOriginalVolume OUTPUT
															END
														Else	-- calculate volume
															BEGIN
																EXEC stp_CalculateCosts @intPersonsID, @intEmployersID, @intProductsID, @intDefaultOptionsID, @intEventID, @dtEventDate, 
																	@dtEffectiveDate, 0, @intDefaultCoverageLevelsID, 0, 0, @decCurrPayCost OUTPUT, @decCurrMonCost OUTPUT, 
																	@decCurrPremium OUTPUT, @decRate OUTPUT, @decRatePer OUTPUT, @decNewVolume OUTPUT, @intEOIFlag OUTPUT, @vLevelString,
																	@intVolumeAge OUTPUT, @decOriginalVolume OUTPUT
															END	
												ENDCOSTCALCULATION:
														If @decRate IS NULL
															SET @decRate = 0.0
														If @decRatePer IS NULL
															SET @decRatePer = 0.0
								
														SELECT 	@intPendingPersonsCoverageID = PersonsCoverageID 
														FROM 	PendingPersCoverage 
														WHERE 	ProductsID = @intProductsID and PersonsID = @intPersonsID
		
														If @intPersonsCoverageID IS NULL AND @intPendingPersonsCoverageID IS NULL
											                        	--EXEC util_DetermineNewPersonsCoverageID @intPersonsCoverageID OUTPUT
											                        	Exec stp_S_NewID 2,1,0,0,0,0,0,@intAuditLogonID,@intPersonsCoverageID output	
														Else
															BEGIN
																If @intPersonsCoverageID IS NULL
																	Exec stp_S_NewID 2,1,@intPersonsID,@intProductsID,@intEmployersID,0,0,@intAuditLogonID,@intPersonsCoverageID output	
		
																If @intPendingPersonsCoverageID IS NOT NULL AND @intPersonsCoverageID != @intPendingPersonsCoverageID -- included this clause also.
																	DELETE FROM PendingPersCoverage WHERE PersonsCoverageID = @intPendingPersonsCoverageID
															END
		
														If @dtProductPlanEndDate > @dtEffectiveDate
															BEGIN
																If (@intTaxBasis in (0,2)) -- Post Tax
																	BEGIN
																		SET @decMonthlyCostPost = IsNull(@decCurrMonCost,0)
																		SET @decPayPeriodCostPost = IsNull(@decCurrPayCost,0)
																		SET @decMonthlyCostPre = 0
																		SET @decPayPeriodCostPre = 0
																	END
																Else If (@intTaxBasis = 1) -- Pre Tax
																	BEGIN
																		SET @decMonthlyCostPost = 0
																		SET @decPayPeriodCostPost = 0
																		SET @decMonthlyCostPre = IsNull(@decCurrMonCost,0)
																		SET @decPayPeriodCostPre = IsNull(@decCurrPayCost,0)
																	END
																Else If (@intTaxBasis = 3) -- N/A
																	BEGIN
																		SET @decMonthlyCostPost = 0
																		SET @decPayPeriodCostPost = 0
																		SET @decMonthlyCostPre = 0
																		SET @decPayPeriodCostPre = 0
																	END
															
																If (@intDefaultCoverageLevelsID IS NULL OR @intDefaultCoverageLevelsID < 1)
																	SET @intDefaultCoverageLevelsID = 0
															
																-- AGE PROCESSING ELIGIBILITY
																If NOT exists (SELECT * FROM products WHERE ProductsID = @intProductsID AND AgeReductionTimingFlag IN (1,3) AND eeProductTypeID IN (3,4,5))
																	BEGIN
																		SET @intVolumeAge = 0
																		SET @decOriginalVolume = 0
																	END
															
														        	--SELECT @intAppPersonRecordID = IsNull(Max(AppPersonRecordID), 0)+1 from AppPersonCoverage -- New AppPersonRecordID
																Exec stp_S_NewID 3,1,0,0,0,0,0,@intAuditLogonID,@intAppPersonRecordID output	
																
																INSERT INTO AppPersonCoverage(
																	AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
																	CoverageBEGINDate, CoverageChangeDate, CoverageEndDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, 
																	CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, 
																	PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, GoalAmount, PayPeriodCostPre, PayPeriodCostPost, 
																	MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
																	RejectionReason, ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, PendingFlag, SaveOrder, 
																	TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, AuditLogonID,VolumeAge,OriginalVolume)
																VALUES (
																	@intAppPersonRecordID, @intPersonsCoverageID, @intPersonsID, @intProductsID, @intDefaultOptionsID, @intEmployersID, @intDefaultCoverageLevelsID,
																	@dtEffectiveDate, @dtEffectiveDate, NULL, @dtProductStartDate, @dtEffectiveDate, NULL, 
																	@dtEffectiveDate, NULL, @intEEElectionTypeID, @intEventID, @dtEventDate, 
																	NULL, NULL, 0, 0, getdate(), 0, rtrim(@decPayPeriodCostPre), rtrim(@decPayPeriodCostPost), 
																	rtrim(@decMonthlyCostPre), rtrim(@decMonthlyCostPost), rtrim(isnull(@decCurrPremium,0)), rtrim(isnull(@decNewVolume,0)), 1, -5, getdate(), 
																	NULL, NULL, NULL, NULL, rtrim(@decRate), rtrim(@decRatePer), 0, 1, 
																	@intTaxBasis, NULL, NULL, NULL, NULL, @intAuditLogonID, @intVolumeAge, @decOriginalVolume)
																
																--Make sure no other coverages for this person/product are attempted
																SET @intRecordInserted = 1

																-- Update Dependent Coverage Records (if any)
																If @intUpdateDependentCoverageFlag = 1 AND exists(SELECT * FROM DependentCoverage WHERE PersonsCoverageID = @intPersonsCoverageID) AND @dtEffectiveDate <= getdate()
																	BEGIN
																		-- Delete Dependents coverage when new option is optout
																		If (SELECT OptOutFlag FROM Options WHERE OptionsID = @intDefaultOptionsID) = 1 
																			DELETE FROM DependentCoverage WHERE PersonsCoverageID = @intPersonsCoverageID
																		Else
																			UPDATE 	DependentCoverage 
																			SET 	CoverageBeginDate = @dtEffectiveDate, 
																				CoverageChangeDate = @dtEffectiveDate, 
																				CoverageEndDate = NULL, 
																				TerminationAssignmentDate = NULL, 
																				eeElectionTypeID = @intEEElectionTypeID, 
																				eeEventID = @intEventID, 
																				EventDate = @dtEventDate, 
																				AssignmentDate = getdate(), 
																				AuditLogonID = @intAuditLogonID
																			WHERE PersonsCoverageID = @intPersonsCoverageID
														
																		SET @intUpdateDependentCoverageFlag = 0
																	END
															END -- End of DateDiff of EffDate and NYPlnStartDt
													END -- (@dtLastTerminationDate IS NULL) OR (@dtEffectiveDate >= @dtLastTerminationDate)
											END -- @intOptionDatesEligible = 1
									END -- @intIsOptnSalRngEligable = 1
							END -- @intOptionEligibleFlag = 1
					END -- @intProductEligibleFlag = 1
			END
	NextDefaultRecord:
		SET @intUpdateDependentCoverageFlag = 0
		SET @intRecordPosition = @intRecordPosition + 1
	END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO