if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[stp_P_AssignDependentLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_P_AssignDependentLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.stp_P_AssignDependentLife
	@intPersonsID int, 
	@inteeClassID int, 
	@dtHireDate smalldatetime, 
	@dtLastTerminationDate smalldatetime, 
	@intOptionsID int,
	@intEmployersID int,
	@intProductsID int
AS

/***********************************************************************************
MODIFICATION HISTORY

    02/21/2002    kbeke    Custom Script to assign the dependent life automatic product to 
            Persons for DI 
    RULES:  For persons with dependents (any combination), give the default option.
            For all other persons, give the opt out option

    06/19/2002    kbeke    If person has opt out but DepCount > 0, then it should be updated to Opt in. 
        Use Dependent.DataChangeDate as the EventDate for calculating new Effective date based on Waiting Rule = 
        1st of month following Event Date

    08/26/2002    kbeke    V4.5

    10/19/2002     kbeke    eeCoverageLevelsId shoul dnever be 0

    04/03/2003    kbeke    v5.0
    05/19/2005    Carlis   v6.6 - rewrite for new CampusTask process
    

exec DI_stp_AssignDependentLife
***********************************************************************************/
SET NOCOUNT ON

-- Begin variable declaration section
DECLARE @inteeWaitingRulesID int, @intRehireOldBenfDays int, 
	@intRehireNewBenfdays int, @dtEffDate smalldatetime, @dtNYProductPlanStartDate smalldatetime, 
	@intPCID int, @intID int, @intAppPCID int, @intSaveOrder int, @fPremium float(8), @fAnnualFactor float(8), 
	@fEmployeeCost float(8), @fRatePer float(8), @intFormulaValuesID int, @fCurrPremium float(8), 
	@fRate float(8), @inteeEventID int, @dtEventDate smalldatetime, @intGracePeriod int, @intTaxFlag int,
	@dtOptionTerminationDate smalldatetime, @dtClassDate smalldatetime, @intAppPersonRecordID int,
	@intAppEventID int, @dtAppCoverageChangeDate smalldatetime
-- End variable declaration section

SELECT 	@dtNYProductPlanStartDate = dateadd(day, 1, ProductPlanEndDate), @intTaxFlag = TaxBasis 
FROM 	Products 
WHERE	ProductsID = @intProductsID

--- Check for Rehire and determine effective date
SELECT 	@intRehireOldBenfDays = ReInstatementMaxDays, @intRehireNewBenfdays = NotReinstatementMaxDays 
FROM 	Employers 
WHERE 	EmployersID = @intEmployersID

-- Get New Hire Grace Period
SELECT 	@intGracePeriod = GracePeriod 
FROM 	EmployersEvents 
WHERE 	EmployersID = @intEmployersID and eeEventsID = 1

-- Check for Option termination date
SELECT 	@dtOptionTerminationDate = OptionTerminationDate 
FROM 	Options 
WHERE 	OptionsID = @intOptionsID

If ( @dtLastTerminationDate IS Null ) and (  getdate() <= dateadd(d, @intGracePeriod, @dtHireDate))
	SET @inteeEventID = 1
Else If ( @dtLastTerminationDate IS Not Null )  
		AND (@dtHireDate > dateadd(d, @intRehireOldBenfDays, @dtLastTerminationDate)) 
		AND (@dtHireDate < dateAdd(d, @intRehireNewBenfdays, @dtLastTerminationDate))
	SET @inteeEventID = 57
Else
	SET @inteeEventID = 13

-- Get waiting rules
If @inteeEventID in (1, 57)    -- use defined rules, 
	BEGIN
	    	SELECT	@inteeWaitingRulesID = EffectiveWaitingRuleID
	    	FROM 	EmployersWaitingRule
	    	WHERE 	EmployersID = @intEmployersID 
			AND ProductID = @intProductsID 
			AND eeEventID = @inteeEventID
	    		AND @inteeClassID between RangeClassIDFROM AND RangeClassIDTo
	
	    	SET @dtEventDate = @dtHireDate
	END
Else
	BEGIN    -- use the 1st of month following event rule. This is default/workaround cause we can't tell what event 
	        -- actually made them eligible
		SET @inteeWaitingRulesID = 8
		
		SELECT 	@dtEventDate = max(d.DataChangeDate)
		FROM 	Dependents d 
			INNER JOIN eeDependentRelation edr ON d.eeDependentRelationID = edr.eeDependentRelationID 
		WHERE 	edr.RelationType in (2,3,4,5) and d.IsBeneficiary in (2,3)    
			AND d.PersonsID = @intPersonsID
		GROUP BY d.PersonsID
	END

If @dtEventDate IS Null
	BEGIN
	
		SELECT @dtClassDate = ClassDate FROM Persons WHERE PersonsID = @intPersonsID
		
		If @dtClassDate <= @dtHireDate
			SET @dtEventDate = @dtHireDate
		Else
			SET @dtEventDate = @dtClassDate
	
	END

-- check class eligiblity
if not exists (SELECT * FROM ClassesOptions WHERE OptionsID = @intOptionsID and eeClassID = @inteeClassID)
	RETURN

EXEC stp_CalculateBeginandChangeDate @inteeWaitingRulesID, @dtEventDate, @dtEffDate OUTPUT

If @dtOptionTerminationDate IS Not Null AND datediff(dd, @dtOptionTerminationDate, @dtEffDate) < 0
	RETURN

-- we need to calculate the premium to save
EXEC stp_CostCalculation @intProductsID, @intOptionsID, null, @intPersonsID, @intEmployersID, @intFormulaValuesID OUTPUT

SELECT 	@fPremium = Premium, @fAnnualFactor = AnnualFactor, @fEmployeeCost = EmployeeCost, @fRatePer = RatePer  
FROM 	FormulavaluesCosts 
WHERE 	FormulavaluesID = @intFormulaValuesID


If (@fPremium IS Not Null)
	BEGIN
            	SET @fCurrPremium = (@fAnnualFactor * @fPremium) /12
        	SET @fRate = (@fAnnualFactor * @fPremium) /12
        END

--- Save this coverage for this person
SELECT 	@intPCID = PersonsCoverageID 	
FROM 	PersonCoverage 	
WHERE 	EmployersID = @intEmployersID and ProductsID = @intProductsID and PersonsID = @intPersonsID 

SELECT 	@intSaveOrder = Max(SaveOrder)
FROM 	AppPersonCoverage 	
WHERE 	ProductsID = @intProductsID 
	and PersonsID = @intPersonsID 

SELECT 	@intAppPCID = PersonsCoverageID, 
	@intAppPersonRecordID = AppPersonRecordID,
	@intAppEventID = eeEventID,
	@dtAppCoverageChangeDate = CoverageChangeDate
FROM 	AppPersonCoverage 	
WHERE 	ProductsID = @intProductsID 
	and PersonsID = @intPersonsID 
	and SaveOrder = @intSaveOrder

If (@intPCID IS Null or @intPCID = 0) and (@intAppPCID IS Null or @intAppPCID = 0)
	EXEC stp_S_NewID 2,1,0,0,0,0,0,-5,@intID OUTPUT
Else
	BEGIN
		If @intPCID IS Null and @intAppPCID IS Not Null
			SET @intID = @intAppPCID
		Else If @intPCID IS Not Null and @intAppPCID IS Null
			SET @intID = @intPCID
		Else If @intPCID IS Not Null and @intAppPCID IS Not Null
			BEGIN
			    SET @intID = @intPCID
			    If @intPCID != @intAppPCID
				BEGIN 
				    DELETE FROM AppPersonCoverage WHERE PersonsCoverageID = @intAppPCID
				    SET @intAppPCID = null
				END
			END
	END

If  datediff(dd, @dtNYProductPlanStartDate, @dtEffDate) < 0  
	if @intAppPersonRecordID IS Null OR @intAppEventID != @inteeEventID OR @dtAppCoverageChangeDate != @dtEffDate
		BEGIN
			EXEC stp_S_NewID 3,1,0,0,0,0,0,-5,@intAppPersonRecordID OUTPUT
	
			SET @intSaveOrder = IsNull(@intSaveOrder,0) + 1 
			
			INSERT INTO AppPersonCoverage (AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, 
				OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
				ProductStartDate, CarrierStartDate, CoverageCostChangeDate, eeElectionTypeID, 
				eeEventID, EventDate, MonthlyPremium, eeApprovalFlagID, TaxFlag, PayPeriodCostPre, 
				PayPeriodCostPost, MonthlyCostPre, MonthlyCostPost, Rate, RatePer, Volume, 
				GoalAmount, CoverageEndDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
				AssignmentDate, EmployerKey, ApprovedBy, ApprovalDate, RejectionReason, 
				ProofDocument, ProofSubmissionDate, ProofRequiredDate, SaveOrder, PendingFlag, 
				AuditLogonID)  
			VALUES (@intAppPersonRecordID, @intID, @intPersonsID, @intProductsID, 
				@intOptionsID, @intEmployersID, 0,  @dtEffDate, @dtEffDate, 
				@dtEffDate, @dtEffDate, @dtEffDate, 3, 
				@inteeEventID, @dtEventDate, IsNull(@fCurrPremium, 0.0), 1, @intTaxFlag, 0.0, 
				0.0, 0.0, 0.0, IsNull(@fRate, 0.0), IsNull(@fRatePer, 0.0), 0.0, 
				0.0, null, null, null, 0, 0, 
				getdate(), 1, -5 , getdate(), null, 
				null, null, null, @intSaveOrder, 0, 
				-5)
	        END
	Else
		UPDATE 	AppPersonCoverage  
		SET 	optionsid = @intOptionsID, 
			eeCoverageLevelsID  = 0, 
			CoverageChangeDate = @dtEffDate , 
			CoverageEndDate = null , 
			eeElectionTypeID = 3 , 
			eeEventID = @inteeEventID ,
			EventDate = @dtEventDate , 
			MonthlyPremium =  IsNull(@fCurrPremium, 0.0), 
			PayPeriodCostPre = 0.0, 
			PayPeriodCostPost = 0.0, 
			MonthlyCostPost = 0.0, 
			MonthlyCostPre = 0.0, 
			Rate = IsNull(@fRate, 0.0), 
			RatePer = IsNull(@fRatePer, 0.0), 
			Volume = 0,  
			eeApprovalFlagID = 1, 
			PCPName1 = null , 
			PCPName2 = null , 
			AssignmentDate = getdate(), 
			ApprovedBy = -5 , 
			ApprovalDate = getdate() , 
			RejectionReason = null , 
			ProofDocument = null , 
			ProofSubmissionDate =  null , 
			ProofRequiredDate = null , 
			SaveOrder = IsNull(SaveOrder, 0) + 1, 
			AuditLogonID = -5
		WHERE 	AppPersonRecordID = @intAppPersonRecordID

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

