CREATE PROCEDURE stage.stp_P_RecalculateHSANextYearPayCycleChange
	@PersonsID int, 
	@OldValue int, 
	@NewValue int,
	@AuditLogonID int

AS

SET NOCOUNT ON

DECLARE	@newNumPayChecks int, @oldNumPayChecks int, @PersonsCoverageID int, @RoundingCostRuleID int,	@PayPeriodCost decimal(18,2), 
		@newPayPeriodCost decimal(18,8), @TaxFlag int, @recordCount int, @recordPosition int, @newRoundedPayPeriodCost decimal(18,2)

CREATE TABLE #HSARecalc (
	recordPosition int identity(1,1), 
	PersonsCoverageID int, 
	PayPeriodCost decimal(18,2), 
	TaxFlag int, 
	RoundingCostRuleID int)

INSERT	INTO #HSARecalc (PersonsCoverageID, PayPeriodCost, TaxFlag, RoundingCostRuleID)
SELECT	PersonsCoverageID, CASE pc.TaxFlag WHEN 1 THEN PayPeriodCostPre ELSE PayPeriodCostPost END AS PayPeriodCost, 
		pc.TaxFlag, RoundingCostRuleID
FROM	NextYearPersonCoverage pc
		INNER JOIN NextYearProducts p on pc.ProductsID = p.ProductsID
		INNER JOIN NextYearOptions o on pc.OptionsID =o.OptionsID
WHERE	PersonsID = @PersonsID
		AND eeProductTypeID = 14
		AND OptOutFlag = 0

SELECT	@recordCount = COUNT(*), @recordPosition = 1 FROM #HSARecalc

WHILE (@recordPosition <= @recordCount)
	BEGIN
		SELECT	@PersonsCoverageID = PersonsCoverageID, @PayPeriodCost = PayPeriodCost, @TaxFlag = TaxFlag, @RoundingCostRuleID = RoundingCostRuleID
		FROM	#HSARecalc
		WHERE	recordPosition = @recordPosition

		SELECT	@newNumPayChecks = NbOfPayChecks FROM NextYearPayCycle WHERE PayCycleID = @NewValue 
		SELECT	@oldNumPayChecks = NbOfPayChecks FROM NextYearPayCycle WHERE PayCycleID = @OldValue

		SET @newPayPeriodCost = (@PayPeriodCost * @oldNumPayChecks)/@newNumPayChecks
		EXEC Stp_RoundingValue @newPayPeriodCost, @RoundingCostRuleID, @newRoundedPayPeriodCost OUTPUT

		If (@TaxFlag = 1)
			UPDATE	NextYearPersonCoverage
			SET		PayPeriodCostPre = @newRoundedPayPeriodCost, AuditLogonID = @AuditLogonID
			WHERE	PersonsCoverageID = @PersonsCoverageID
		Else
			UPDATE	NextYearPersonCoverage
			SET		PayPeriodCostPost = @newRoundedPayPeriodCost, AuditLogonID = @AuditLogonID
			WHERE	PersonsCoverageID = @PersonsCoverageID

		SET	@recordPosition = @recordPosition + 1
	END

DROP TABLE #HSARecalc