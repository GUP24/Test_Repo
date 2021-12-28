if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[stp_P_BlueOval_HartfordAgeReduction]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_P_BlueOval_HartfordAgeReduction]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_P_BlueOval_HartfordAgeReduction 
	@intPersonsID int, 
	@intEmployersID int, 
	@intPersonsCoverageID int, 
	@intProductsID int, 
	@intOptionsID int, 
	@intAgeReduceRulesID int, 
     	@inteeEventID int, 
	@dtEventDate smalldatetime, 
	@dtCoverageChangeDate smalldatetime, 
	@intTaxFlag int,
	@intTableFlag tinyint
AS
/******************************************************************
Purpose :   Hartford Age reduction follows rules that are not satisfied by campus functionality. 
    Each night, for Blue Oval companies, we will find all persons whose Hartford product election 
    was changed in the previous day, and if they are over 65, we will reduce their volume. 

    Campus will calculate unreduced volume, and store that. This unreduced volume needs to be reduced, and 
    costs recalculated. 

    Need to search for all Hartford products, that have an age rule SET up with BaffCode = 27. The age rule will 
    be linked to product (AgeReduceRules.ProductsID), but individual options will not be linked to the age rules (Options.AgeReduceRulesID). 

    Need to search tables PersonCoverage, AppPersonCoverage, NextYearPersonCoverage

Inputs  :   None
		
Returns :   None



MODIFICATION
04/30/2003    kbeke    create
03/08/2004    kbeke    ttweb 6143 - wasn't calculating ny values, because table flag was wrong
05/20/2005	Carlis	Release 6.6 - rewrite for 
*******************************************************************/
SET NOCOUNT ON

-- Begin variable declaration section
DECLARE @intNYFlag tinyint, @decVolume decimal(18, 8), @decPayPeriodCostPre decimal(18, 8), 
	@decPayPeriodCostPost decimal(18, 8), @decCurrPayCost decimal(18, 8), @decMonthlyCostPre decimal(18, 8), 
	@decMonthlyCostPost decimal(18, 8), @decCurrMonCost decimal(18, 8), @decCurrPremium decimal(18, 8), 
        @decRate decimal(18, 8), @decRatePer decimal(18, 8), @intEOIFlag int
-- End variable declaration section

IF @intTableFlag <= 3
	SET @intNYFlag = 0
Else
	SET @intNYFlag = 1

EXEC BlueOval_stp_CalculateHartfordVolume @intPersonsID, @intEmployersID, @intProductsID, @intOptionsID, 
			@intAgeReduceRulesID, @intNYFlag, @inteeEventID, @dtEventDate, @dtCoverageChangeDate, 
			@decVolume OUTPUT 

-- calculate costs, using this volume
EXEC stp_CalculateCosts	@intPersonsID, @intEmployersID, @intProductsID, @intOptionsID, @inteeEventID, @dtEventDate, 
			@dtCoverageChangeDate, @intNYFlag, 0, 1, @decVolume, @decCurrPayCost OUTPUT, 
			@decCurrMonCost OUTPUT, @decCurrPremium OUTPUT, @decRate OUTPUT, @decRatePer OUTPUT, 
			@decVolume OUTPUT, @intEOIFlag OUTPUT

If @intTaxFlag in (0, 2)
	SELECT 	@decPayPeriodCostPost = @decCurrPayCost, 
		@decPayPeriodCostPre = 0.0, 
		@decMonthlyCostPost = @decCurrMonCost, 
		@decMonthlyCostPre = 0.0
Else
	SELECT 	@decPayPeriodCostPost = 0.0, 
		@decPayPeriodCostPre = @decCurrPayCost, 
		@decMonthlyCostPost = 0.0, 
		@decMonthlyCostPre = @decCurrMonCost

If @intTableFlag = 1 and exists(SELECT * FROM PersonCoverage WHERE PersonsCoverageID = @intPersonsCoverageID and Volume <> @decVolume)
	UPDATE 	PersonCoverage 
	SET 	Volume = @decVolume, 
		PayPeriodCostPre = @decPayPeriodCostPre, 
		PayPeriodCostPost = @decPayPeriodCostPost, 
		MonthlyCostPre = @decMonthlyCostPre, 
		MonthlyCostPost = @decMonthlyCostPost, 
		MonthlyPremium = @decCurrPremium, 
		Rate = @decRate, 
		RatePer = @decRatePer, 
		TaxFlag = @intTaxFlag, 
		eeElectionTypeID = 3, 
		ReasonID = null, 
		ReasonText = null, 
		AuditLogonID = -5
	WHERE 	PersonsCoverageID = @intPersonsCoverageID

Else If @intTableFlag = 2 and exists(SELECT * FROM AppPersonCoverage WHERE AppPersonRecordID = @intPersonsCoverageID and Volume <> @decVolume)
	UPDATE 	AppPersonCoverage 
	SET 	Volume = @decVolume, 
		PayPeriodCostPre = @decPayPeriodCostPre, 
		PayPeriodCostPost = @decPayPeriodCostPost, 
		MonthlyCostPre = @decMonthlyCostPre, 
		MonthlyCostPost = @decMonthlyCostPost, 
		MonthlyPremium = @decCurrPremium, 
		Rate = @decRate, 
		RatePer = @decRatePer, 
		TaxFlag = @intTaxFlag, 
		eeElectionTypeID = 3, 
		ReasonID = null, 
		ReasonText = null, 
		AuditLogonID = -5
	WHERE 	AppPersonRecordID = @intPersonsCoverageID

Else If @intTableFlag = 4 and exists(SELECT * FROM NextYearPersonCoverage WHERE PersonsCoverageID = @intPersonsCoverageID and Volume <> @decVolume)
	UPDATE 	NextYearPersonCoverage 
	SET 	Volume = @decVolume, 
		PayPeriodCostPre = @decPayPeriodCostPre, 
		PayPeriodCostPost = @decPayPeriodCostPost, 
		MonthlyCostPre = @decMonthlyCostPre, 
		MonthlyCostPost = @decMonthlyCostPost, 
		MonthlyPremium = @decCurrPremium, 
		Rate = @decRate, 
		RatePer = @decRatePer, 
		TaxFlag = @intTaxFlag, 
		eeElectionTypeID = 3, 
		ReasonID = null, 
		ReasonText = null, 
		AuditLogonID = -5
	WHERE 	PersonsCoverageID = @intPersonsCoverageID
