if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[stp_P_BlueOval_CalculateVolumeCostsforDepADD]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_P_BlueOval_CalculateVolumeCostsforDepADD]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.stp_P_BlueOval_CalculateVolumeCostsforDepADD
	@intTableKey int, -- 1=PersonCoverage, 2=AppPersonCoverage, 4=NextYearPersonCoverage
	@intPersonsID int, 
	@intRecordKeyID int, -- PersonsCoverageID or AppPersonRecordID
	@inteeCoverageLevelsID int, 
	@decMaximumVolume decimal(18,8),
	@intRoundingVolumeRuleID int,
	@intRoundingCostRuleID int, 
	@intTaxFlag int,
	@intVoluntaryProductsID int,
	@decVoluntaryVolume decimal(18,8)
AS

/******************************************************************
Purpose :   This will calculate volume and cost for the Dependent AD&D product for Blue Oval companies
    for the PersonCoverage table

Inputs  :   @EmployersID
		
Returns :   None


Modification History
	3/7/2002	created
	4/17/2002	kbeke	Spec change. Child percentage is the same whether there is 1 child or n children
        5/3/2002    kbeke    v40 	
        6/7/2002    kbeke    Baff codes changed for Dependent AD&D product
        8/6/2002    kbeke    updating as per spec changes made on 7/30 & 8/6 (v1.1 & v1.2)

        08/26/2002    kbeke    v4.5
        04/03/2003    kbeke    v5.0
*******************************************************************/
SET NOCOUNT ON

-- Begin variable declaration section
DECLARE @intNbOfPayChecks int, @decPayPeriodCost decimal(18,2), @decMonthlyCost decimal(18,2), 
	@decDependentVolume decimal(18,8), @decSpouseVolume decimal(18,8), @decChildVolume decimal(18,8), 
	@fSpousePercent float(8), @fChildPercent float(8), @decPayPeriodCostPre decimal(18,2), 
	@decPayPeriodCostPost decimal(18,2), @decMonthlyCostPre decimal(18,2), @decMonthlyCostPost decimal(18,2)
-- End variable declaration section

BEGIN
    	SELECT 	@decPayPeriodCostPre = 0.0, 
		@decPayPeriodCostPost = 0.0, 
		@decMonthlyCostPre = 0.0, 
		@decMonthlyCostPost = 0.0

	If @intTableKey <= 3
	    	SELECT 	@intNbOfPayChecks = pc.NbOfPayChecks 
		FROM 	PayCycle pc
			INNER JOIN Persons p ON pc.PayCycleID = p.PayCycleID
	    	WHERE 	p.PersonsID = @intPersonsID  
	Else
	    	SELECT 	@intNbOfPayChecks = pc.NbOfPayChecks 
		FROM 	NextYearPayCycle pc
			INNER JOIN NextYearSalaries p ON pc.PayCycleID = p.PayCycleID
	    	WHERE 	p.PersonsID = @intPersonsID  

    	If @inteeCoverageLevelsID = 43     -- Spouse Only
        	SELECT @fSpousePercent = .50, @fChildPercent = 0
    	Else If @inteeCoverageLevelsID = 44    -- Children Only
        	SELECT @fSpousePercent = 0, @fChildPercent = .15
    	Else If @inteeCoverageLevelsID = 45    -- Spouse and Children
        	SELECT @fSpousePercent = .40, @fChildPercent = .10
    	Else    -- eeCoverageLevelsID not valid
        	RETURN
                            
    	SET @decSpouseVolume = @decVoluntaryVolume * @fSpousePercent
    	SET @decChildVolume = @decVoluntaryVolume * @fChildPercent 
    	SET @decDependentVolume = @decSpouseVolume + @decChildVolume

    	If (@decMaximumVolume IS Not Null) and (@decDependentVolume > @decMaximumVolume)
        	SET @decDependentVolume = @decMaximumVolume

    	If (@intRoundingVolumeRuleID IS Not Null)
        	EXEC Stp_RoundingValue @decDependentVolume, @intRoundingVolumeRuleID, @decDependentVolume OUTPUT

    	SET @decMonthlyCost = (@decDependentVolume / 1000) * 0.04    -- $.04 per 1000
    	SET @decPayPeriodCost = @decMonthlyCost * 12 / @intNbOfPayChecks

    	If (@intRoundingCostRuleID IS Not Null)
        	BEGIN
            		EXEC stp_RoundingValue @decPayPeriodCost, @intRoundingCostRuleID, @decPayPeriodCost OUTPUT
           	 	EXEC stp_RoundingValue @decMonthlyCost, @intRoundingCostRuleID, @decMonthlyCost OUTPUT
        	END

	If @intTaxFlag in (0,2)
	    SELECT @decPayPeriodCostPost = @decPayPeriodCost, @decMonthlyCostPost = @decMonthlyCost
	Else
	    SELECT @decPayPeriodCostPre = @decPayPeriodCost, @decMonthlyCostPre = @decMonthlyCost

	If @intTableKey = 1
		UPDATE 	PersonCoverage
	    	SET 	PayPeriodCostPost = @decPayPeriodCostPost, 
	        	PayPeriodCostPre = @decPayPeriodCostPre, 
	        	MonthlyCostPost = @decMonthlyCostPost, 
	        	MonthlyCostPre = @decMonthlyCostPre, 
	        	Volume = @decDependentVolume, 
	        	MonthlyPremium = @decMonthlyCost, 
	        	TaxFlag = @intTaxFlag, 
	        	CoverageCostChangeDate = getdate(), 
	        	eeElectionTypeID = 3, 
	        	eeEventID = 56, 
	        	EventDate = getdate(), 
	        	AuditLogonID = -5
	    	WHERE 	PersonsCoverageID = @intRecordKeyID

	Else If @intTableKey = 2
		UPDATE 	AppPersonCoverage
	    	SET 	PayPeriodCostPost = @decPayPeriodCostPost, 
	        	PayPeriodCostPre = @decPayPeriodCostPre, 
	        	MonthlyCostPost = @decMonthlyCostPost, 
	        	MonthlyCostPre = @decMonthlyCostPre, 
	        	Volume = @decDependentVolume, 
	        	MonthlyPremium = @decMonthlyCost,
	        	TaxFlag = @intTaxFlag, 
	        	CoverageCostChangeDate = getdate(), 
	        	eeElectionTypeID = 3, 
	        	eeEventID = 56, 
	        	EventDate = getdate(), 
	        	AuditLogonID = -5
	    	WHERE 	AppPersonRecordID = @intRecordKeyID

	Else If @intTableKey = 4
		UPDATE 	NextYearPersonCoverage
	    	SET 	PayPeriodCostPost = @decPayPeriodCostPost, 
	        	PayPeriodCostPre = @decPayPeriodCostPre, 
	        	MonthlyCostPost = @decMonthlyCostPost, 
	        	MonthlyCostPre = @decMonthlyCostPre, 
	        	Volume = @decDependentVolume, 
	        	MonthlyPremium = @decMonthlyCost, 
	        	TaxFlag = @intTaxFlag, 
	        	CoverageCostChangeDate = getdate(), 
	        	eeElectionTypeID = 3, 
	        	eeEventID = 56, 
	        	EventDate = getdate(), 
	        	AuditLogonID = -5
	    	WHERE 	PersonsCoverageID = @intRecordKeyID

END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
