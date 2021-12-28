CREATE PROCEDURE stage.stp_P_RecalculateHSAPayCycleChange
	@PersonsID int, 
	@OldValue int, 
	@NewValue int,
	@AuditLogonID int

AS

SET NOCOUNT ON

DECLARE	@Today datetime, @newRemNumPayChecks int, @oldRemNumPayChecks int, @PersonsCoverageID int, @AppPersonRecordID int, @RoundingCostRuleID int,
		@PayPeriodCost decimal(18,2), @newPayPeriodCost decimal(18,8), @TaxFlag int, @SaveOrder int, @recordCount int, @recordPosition int,
		@newRoundedPayPeriodCost decimal(18,2), @effectiveDate smalldatetime
SELECT	@Today = Convert(datetime,Convert(varchar,getdate(),101))

CREATE TABLE #HSARecalc (
	recordPosition int identity(1,1), 
	PersonsCoverageID int, 
	AppPersonRecordID int, 
	PayPeriodCost decimal(18,2), 
	TaxFlag int, 
	SaveOrder int,
	RoundingCostRuleID int,
	CoverageChangeDate smalldatetime)

INSERT	INTO #HSARecalc (PersonsCoverageID, AppPersonRecordID, PayPeriodCost, TaxFlag, RoundingCostRuleID)
SELECT	PersonsCoverageID, -1 [AppPersonRecordID], CASE pc.TaxFlag WHEN 1 THEN PayPeriodCostPre ELSE PayPeriodCostPost END AS PayPeriodCost, 
		pc.TaxFlag, RoundingCostRuleID
FROM	PersonCoverage pc
		INNER JOIN Products p on pc.ProductsID = p.ProductsID
		INNER JOIN Options o on pc.OptionsID =o.OptionsID
WHERE	PersonsID = @PersonsID
		AND (CoverageEndDate IS NULL OR CoverageEndDate > @Today)
		AND eeProductTypeID = 14
		AND OptOutFlag = 0

INSERT	INTO #HSARecalc (PersonsCoverageID, AppPersonRecordID, PayPeriodCost, TaxFlag, SaveOrder, RoundingCostRuleID, CoverageChangeDate)
SELECT	PersonsCoverageID, AppPersonRecordID, CASE pc.TaxFlag WHEN 1 THEN PayPeriodCostPre ELSE PayPeriodCostPost END AS PayPeriodCost, 
		pc.TaxFlag, SaveOrder, RoundingCostRuleID, CoverageChangeDate
FROM	AppPersonCoverage pc
		INNER JOIN Products p on pc.ProductsID = p.ProductsID
		INNER JOIN Options o on pc.OptionsID =o.OptionsID
WHERE	PersonsID = @PersonsID
		AND (CoverageEndDate IS NULL OR CoverageEndDate > @Today)
		AND eeProductTypeID = 14
		AND OptOutFlag = 0

SELECT	@recordCount = COUNT(*), @recordPosition = 1 FROM #HSARecalc

WHILE (@recordPosition <= @recordCount)
	BEGIN
		SELECT	@PersonsCoverageID = PersonsCoverageID, @AppPersonRecordID = AppPersonRecordID, @effectiveDate = CoverageChangeDate,
				@PayPeriodCost = PayPeriodCost, @TaxFlag = TaxFlag, @SaveOrder = SaveOrder, @RoundingCostRuleID = RoundingCostRuleID
		FROM	#HSARecalc
		WHERE	recordPosition = @recordPosition

		If (@AppPersonRecordID = -1)
			BEGIN
				SELECT	@newRemNumPayChecks = (SELECT COUNT(*) FROM PayCalendar WHERE PayCycleID = @NewValue AND PayrollSnapDate >= @Today)
				SELECT	@oldRemNumPayChecks = (SELECT COUNT(*) FROM PayCalendar WHERE PayCycleID = @OldValue AND PayrollSnapDate >= @Today)
			END
		Else
			BEGIN
				SELECT	@newRemNumPayChecks = (SELECT COUNT(*) FROM PayCalendar WHERE PayCycleID = @NewValue AND PayrollSnapDate >= @effectiveDate)
				SELECT	@oldRemNumPayChecks = (SELECT COUNT(*) FROM PayCalendar WHERE PayCycleID = @OldValue AND PayrollSnapDate >= @effectiveDate)
			END

		SET @newPayPeriodCost = (@PayPeriodCost * @oldRemNumPayChecks)/@newRemNumPayChecks
		EXEC Stp_RoundingValue @newPayPeriodCost, @RoundingCostRuleID, @newRoundedPayPeriodCost OUTPUT

		If (@AppPersonRecordID = -1)
			BEGIN
				If (@TaxFlag = 1)
					UPDATE	PersonCoverage
					SET		PayPeriodCostPre = @newRoundedPayPeriodCost, AuditLogonID = @AuditLogonID
					WHERE	PersonsCoverageID = @PersonsCoverageID
				Else
					UPDATE	PersonCoverage
					SET		PayPeriodCostPost = @newRoundedPayPeriodCost, AuditLogonID = @AuditLogonID
					WHERE	PersonsCoverageID = @PersonsCoverageID
			END
		Else
			BEGIN
				If (@TaxFlag = 1)
					UPDATE	AppPersonCoverage
					SET		PayPeriodCostPre = @newRoundedPayPeriodCost, AuditLogonID = @AuditLogonID
					WHERE	PersonsCoverageID = @PersonsCoverageID AND AppPersonRecordID = @AppPersonRecordID
				Else
					UPDATE	AppPersonCoverage
					SET		PayPeriodCostPost = @newRoundedPayPeriodCost, AuditLogonID = @AuditLogonID
					WHERE	PersonsCoverageID = @PersonsCoverageID AND AppPersonRecordID = @AppPersonRecordID
			END

		SET	@recordPosition = @recordPosition + 1
	END

DROP TABLE #HSARecalc

