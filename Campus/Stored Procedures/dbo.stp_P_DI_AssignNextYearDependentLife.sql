if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[stp_P_DI_AssignNextYearDependentLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_P_DI_AssignNextYearDependentLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.stp_P_DI_AssignNextYearDependentLife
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

    06/21/2002    kbeke    If person has opt out but DepCount > 0, then it should be updated to Opt in. 
        Use Dependent.DataChangeDate as the EventDate for calculating new Effective date based on Waiting Rule = 
        1st of month following Event Date
    
    08/26/2002    kbeke    V4.5

    10/19/2002    kbeke    eeCoverageLevelsID should never be null

    04/03/2003    kbeke    v5.0

exec DI_stp_AssignNextYearDependentLife
***********************************************************************************/
SET NOCOUNT ON

-- Begin variable declaration section
DECLARE @inteeWaitingRulesID int, @dtEffDate smalldatetime, @dtNextYearPlanStartDate smalldatetime, @intPCID int, 
        @fPremium float(8), @fAnnualFactor float(8), @fEmployeeCost float(8), @fRatePer float(8), 
        @intFormulaVALUESID int, @fCurrPremium float(8), @fRate float(8),@inteeEventID int, @dtEventDate smalldatetime, 
        @intTaxFlag int, @dtCBD smalldatetime, @dtCCD smalldatetime, @dtCED smalldatetime, @dtPSD smalldatetime, 
	@dtCSD smalldatetime, @dtCTD smalldatetime, @dtPTD smalldatetime
-- End variable declaration section

SELECT 	@dtNextYearPlanStartDate = ProductPlanStartDate, @intTaxFlag = TaxBasis 
FROM 	NextYearProducts 
WHERE 	ProductsID = @intProductsID

-- use AE event since annual enrollment
SET @inteeEventID = 2

-- make sure they are elgibile
If not exists(SELECT * FROM NextYearClassesOptions WHERE Employersid = @intEmployersID and ProductsID = @intProductsID and OptionsID = @intOptionsID and eeClassID = @inteeClassID)
	RETURN

-- checks if Last year coverage is ended 
If exists (SELECT * FROM PersonCoverage WHERE PersonsID = @intPersonsID and ProductsID = @intProductsID and datediff(day, CoverageEndDate, @dtNextYearPlanStartDate) > 0 )
	OR exists (SELECT * FROM AppPersonCoverage WHERE PersonsID = @intPersonsID and ProductsID = @intProductsID and datediff(day, CoverageEndDate, @dtNextYearPlanStartDate) > 0 )
	RETURN

SELECT 	@inteeWaitingRulesID  = EffectiveWaitingRuleID
FROM 	NextYearEmployersWaitingRule
WHERE 	Employersid =  @intEmployersID 
	AND ProductID = @intProductsID 
	AND eeEventID = @inteeEventID
	AND @inteeClassID BETWEEN RangeClassIDFROM AND RangeClassIDTo

If @inteeWaitingRulesID IS Null 
	RETURN

SET	@dtEventDate = @dtNextYearPlanStartDate

-- we need to calculate the premium to save
EXEC stp_NextYearCostCalculation @intProductsID, @intOptionsID, null, @intPersonsID, @intEmployersID, @intFormulaVALUESID OUTPUT

SELECT 	@fPremium = Premium, @fAnnualFactor = AnnualFactor, @fEmployeeCost = EmployeeCost, @fRatePer = RatePer  
FROM 	NextYearFormulaValCosts 
WHERE 	FormulaVALUESID = @intFormulaVALUESID


If (@fPremium IS Not Null)
	BEGIN
		SET @fCurrPremium = (@fAnnualFactor * @fPremium) /12
		SET @fRate = (@fAnnualFactor * @fPremium) /12
	END

EXEC stp_CalculateBeginandChangeDate @inteeWaitingRulesID, @dtEventDate, @dtEffDate OUTPUT

If exists (SELECT * FROM PersonCoverage WHERE PersonsID = @intPersonsID and ProductsID = @intProductsID
		AND OptionsID = @intOptionsID AND (CoverageEndDate IS Null or CoverageEndDate >= @dtNextYearPlanStartDate))
	SELECT 	@dtPSD = ProductstartDate, @dtCSD = CarrierStartDate, @dtCBD = CoverageBeginDate, 
		@dtCCD = CoverageChangeDate, @dtCED = CoverageEndDate, @dtCTD = CarrierTerminationDate, 
		@dtPTD = ProdOptCovTerminationDate
	FROM 	PersonCoverage 
	WHERE 	PersonsID = @intPersonsID 
		AND ProductsID = @intProductsID
		AND OptionsID = @intOptionsID
		AND (CoverageEndDate IS Null or CoverageEndDate >= @dtNextYearPlanStartDate)
Else If exists (SELECT * FROM AppPersonCoverage WHERE PersonsID = @intPersonsID and ProductsID = @intProductsID
		AND OptionsID = @intOptionsID AND (CoverageEndDate IS Null or CoverageEndDate >= @dtNextYearPlanStartDate))
	SELECT 	@dtPSD = ProductstartDate, @dtCSD = CarrierStartDate, @dtCBD = CoverageBeginDate, 
		@dtCCD = CoverageChangeDate, @dtCED = CoverageEndDate, @dtCTD = CarrierTerminationDate, 
		@dtPTD = ProdOptCovTerminationDate
	FROM 	AppPersonCoverage 
	WHERE 	PersonsID = @intPersonsID 
		AND ProductsID = @intProductsID
		AND OptionsID = @intOptionsID
		AND (CoverageEndDate IS Null or CoverageEndDate >= @dtNextYearPlanStartDate)
Else
    	SELECT 	@dtPSD = @dtEffDate, @dtCSD = @dtEffDate, @dtCBD = @dtEffDate, @dtCCD = @dtEffDate, 
        	@dtCED = null, @dtCTD = null, @dtPTD = null
	
--- Save this coverage for this person
SELECT 	@intPCID = PersonsCoverageID 
FROM 	NextYearPersonCoverage 
WHERE 	EmployersID = @intEmployersID 
	AND ProductsID = @intProductsID 
	AND PersonsID = @intPersonsID 

If (@intPCID IS Null or @intPCID = 0) 
	BEGIN
		EXEC stp_S_NewID 5,1,0,0,0,0,0,-5,@intPCID OUTPUT

              	INSERT INTO NextYearpersoncoverage (PersonsCoverageID, PersonsID, Productsid, 
                	optionsid, Employersid, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
            		CoverageEndDate, ProductstartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, 
                        CoverageCostChangeDate, eeElectionTypeID, eeEventID, EventDate, MonthlyPremium, 
               		PayPeriodCostPost, PayPeriodCostPre, MonthlyCostPost, MonthlyCostPre, Rate, RatePer, Volume, 
		     	PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, EmployerKey, TaxFlag, 
        		AuditLogonID)  
           	VALUES(	@intPCID, @intPersonsID, @intProductsID, 
                        @intOptionsID, @intEmployersID, 0 , @dtCBD, @dtCCD, 
                        @dtCED, @dtPSD, @dtCSD, @dtCTD, @dtPTD, 
                        @dtNextYearPlanStartDate, 3, @inteeEventID, @dtEventDate, isnull(@fCurrPremium, 0.0), 
                        0.0, 0.0, 0.0, 0.0, isnull(@fRate, 0.0) , isnull(@fRatePer, 0.0), 0, 
                        null, null, 0, 0, getdate(), 1, @intTaxFlag, 
                        -5 )
	END
Else     
	UPDATE 	NextYearPersonCoverage
	SET 	OptionsID = @intOptionsID, eeCoverageLevelsID = 0, CoverageBeginDate = @dtCBD, CoverageChangeDate = @dtCCD, 
		CoverageEndDate = @dtCED, ProductstartDate = @dtPSD, CarrierStartDate = @dtCSD, 
		CarrierTerminationDate = @dtCTD, ProdOptCovTerminationDate = @dtPTD, CoverageCostChangeDate = @dtNextYearPlanStartDate, 
		eeElectionTypeID = 3, eeEventID = @inteeEventID, EventDate = @dtEventDate, AssignmentDate = getdate(), 
		MonthlyPremium = isnull(@fCurrPremium, 0.0), Rate = isnull(@fRate, 0.0), RatePer = isnull(@fRatePer, 0.0), 
		TaxFlag = @intTaxFlag, AuditLogonID = -5
	WHERE 	PersonsCOverageID = @intPCID

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO






