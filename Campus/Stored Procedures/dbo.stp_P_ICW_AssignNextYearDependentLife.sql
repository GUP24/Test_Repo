if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[stp_P_ICW_AssignNextYearDependentLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_P_ICW_AssignNextYearDependentLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.stp_P_ICW_AssignNextYearDependentLife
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

    10/18/2002    kbeke    Custom Script to assign the dependent life automatic product to 
            Persons for ICW
    RULES:  For persons with dependents (any combination), give the default option.
            For all other persons, give the opt out option


EXEC ICW_stp_AssignDependentLife_NY
***********************************************************************************/
SET NOCOUNT ON

DECLARE @dtEffDate smalldatetime, @dtNextYearPlanStartDate smalldatetime, @intPCID int, @intID int, 
        @fPremium float(8), @fAnnualFactor float(8), @fEmployeeCost float(8), @fRatePer float(8), 
        @intFormulaValuesID int, @fCurrPremium float(8), @fRate float(8), @inteeEventID int, @dtEventDate smalldatetime,
	@intTaxFlag int, @dtCBD smalldatetime, @dtCCD smalldatetime, @dtCED smalldatetime, @dtPSD smalldatetime, 
	@dtCSD smalldatetime

SELECT 	@dtNextYearPlanStartDate = ProductPlanStartDate, 
	@intTaxFlag = TaxBasis 
FROM 	NextYearProducts 
WHERE 	EmployersID = @intEmployersID and EmployerKey = '17'

-- use AE event since annual enrollment
SET @inteeEventID = 2
SET @dtEventDate = getdate()
SET @dtEffDate = @dtNextYearPlanStartDate

-- make sure they are elgibile
If Not exists(SELECT * FROM NextYearClassesOptions WHERE employersid = @intEmployersID and ProductsID = @intProductsID and OptionsID = @intOptionsID and eeClassID = @inteeClassID)
	RETURN

-- checks if Last year coverage is ended 
If exists (SELECT * FROM PersonCoverage WHERE PersonsID = @intPersonsID and ProductsID = @intProductsID and datediff(day, CoverageEndDate, @dtNextYearPlanStartDate) > 0 )
	OR exists (SELECT * FROM AppPersonCoverage WHERE PersonsID = @intPersonsID and ProductsID = @intProductsID and datediff(day, CoverageEndDate, @dtNextYearPlanStartDate) > 0 )
	RETURN

            
If exists (SELECT * FROM PersonCoverage WHERE PersonsID = @intPersonsID and ProductsID = @intProductsID
		AND OptionsID = @intOptionsID AND (CoverageEndDate IS Null or CoverageEndDate >= @dtNextYearPlanStartDate))
	If (exists (SELECT * FROM PersonCoverage WHERE PersonsID = @intPersonsID and OptionsID = @intOptionsID) )
            SELECT 	@dtCSD = CarrierStartDate, @dtPSD = ProductStartDate, @dtCBD = CoverageBeginDate, 
                	@dtCCD = CoverageChangeDate, @dtCED = CoverageEndDate 
            FROM 	PersonCoverage 
            WHERE 	PersonsID = @intPersonsID and OptionsID = @intOptionsID
    	Else 
            SELECT 	@dtCSD= @dtNextYearPlanStartDate, @dtPSD = ProductStartDate, @dtCBD = @dtNextYearPlanStartDate, 
                	@dtCCD = @dtNextYearPlanStartDate, @dtCED = CoverageEndDate
            FROM 	PersonCoverage
            WHERE 	PersonsID = @intPersonsID and ProductsID = @intProductsID
Else If exists (SELECT * FROM AppPersonCoverage WHERE PersonsID = @intPersonsID and ProductsID = @intProductsID
		AND OptionsID = @intOptionsID AND (CoverageEndDate IS Null or CoverageEndDate >= @dtNextYearPlanStartDate))
    	If (exists (SELECT * FROM AppPersonCoverage WHERE PersonsID = @intPersonsID and OptionsID = @intOptionsID) )
            SELECT 	@dtCSD = CarrierStartDate, @dtPSD = ProductStartDate, @dtCBD = CoverageBeginDate, 
                	@dtCCD = CoverageChangeDate, @dtCED = CoverageEndDate 
            FROM 	AppPersonCoverage 
            WHERE 	PersonsID = @intPersonsID and OptionsID = @intOptionsID
    	Else
            SELECT 	@dtCSD= @dtNextYearPlanStartDate, @dtPSD = ProductStartDate, @dtCBD = @dtNextYearPlanStartDate, 
                	@dtCCD = @dtNextYearPlanStartDate, @dtCED = CoverageEndDate
            FROM 	AppPersonCoverage
            WHERE 	PersonsID = @intPersonsID and ProductsID = @intProductsID
Else
    	SELECT 	@dtCSD = @dtNextYearPlanStartDate, @dtPSD= @dtNextYearPlanStartDate, @dtCBD = @dtNextYearPlanStartDate, 
                @dtCCD = @dtNextYearPlanStartDate, @dtCED = null

-- we need to calculate the premium to save
EXEC stp_NextYearCostCalculation @intProductsID, @intOptionsID, null, @intPersonsID, @intEmployersID, @intFormulaValuesID OUTPUT

SELECT 	@fPremium = Premium, @fAnnualFactor = AnnualFactor, @fEmployeeCost = EmployeeCost, @fRatePer = RatePer  
FROM 	NextYearFormulaValCosts 
WHERE 	FormulavaluesID = @intFormulaValuesID

If (@fPremium IS Not Null)
	BEGIN
	    	SET @fCurrPremium = (@fAnnualFactor * @fPremium) /12
		SET @fRate = (@fAnnualFactor * @fPremium) /12
	END
Else
	BEGIN
		SET @fCurrPremium = 0
		SET @fRate = 0
	END

--- Save this coverage for this person
SELECT 	@intPCID = PersonsCoverageID 
FROM 	NextYearpersonCoverage 
WHERE 	EmployersID = @intEmployersID and Productsid = @intProductsID and PersonsID = @intPersonsID 

If (@intPCID IS Null or @intPCID = 0) 
	EXEC stp_S_NewID 5,1,0,0,0,0,0,-5,@intID OUTPUT
Else
    	SET @intID = @intPCID

If exists (SELECT * FROM NExtYearPersonCoverage WHERE personsCoverageID = @intID)
	UPDATE 	NextYearPersonCoverage
	SET 	PersonsID = @intPersonsID, ProductsID = @intProductsID, OptionsID = @intOptionsID, 
		eeCoverageLevelsID = 0, EmployersID = @intEmployersID, CoverageBeginDate = @dtCBD, 
		CoverageChangeDate = @dtCCD, ProductStartDate = @dtPSD, CarrierStartDate = @dtCSD,  
		eeElectionTypeID = 3, eeEventID = @inteeEventID, EventDate = @dtEventDate, 
		MonthlyPremium = @fCurrPremium, PayPeriodCostPost = 0.0, PayPeriodCostPre = 0.0, 
		MonthlyCostPost = 0.0, MonthlyCostPre = 0.0, Rate = @fRate, RatePer = @fRatePer, Volume = 0.0, 
		CoverageEndDate = @dtCED, AssignmentDate = getdate(), TaxFlag = @intTaxFlag, AuditLogonID = -5, 
		ReasonID = null, ReasonText = null
	WHERE 	PersonsCoverageID = @intID
Else
	INSERT INTO NextYearpersoncoverage (PersonsCoverageID, personsid, productsid, optionsid, employersid, 
		eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, ProductStartDate, CarrierStartDate, 
		eeElectionTypeID, eeEventID, EventDate, MonthlyPremium, PayPeriodCostPost, PayPeriodCostPre, 
		MonthlyCostPost, MonthlyCostPre, Rate, RatePer, Volume, CoverageEndDate, PCPName1, PCPName2, 
		EstPCP1Patient, EstPCP2Patient, AssignmentDate, EmployerKey, TaxFlag, AuditLogonID)  
	VALUES (@intID, @intPersonsID, @intProductsID, @intOptionsID, @intEmployersID, 
		0 , @dtCBD, @dtCCD, @dtPSD, @dtCSD, 
		3, @inteeEventID, @dtEventDate, @fCurrPremium, 0.0, 0.0, 
		0.0, 0.0, @fRate, @fRatePer, 0, @dtCED, null, null, 
		0, 0, getdate(), 1, @intTaxFlag, -5 )
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
