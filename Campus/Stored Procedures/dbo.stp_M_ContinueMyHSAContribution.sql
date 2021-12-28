CREATE PROCEDURE stage.stp_M_ContinueMyHSAContribution
	@PersonsID int, 
	@OptionsID int, 
	@EffectiveDate smalldatetime, 
	@PayPeriodCost decimal(18,2), 
	@AuditLogonID int

AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_M_ContinueMyHSAContribution
--Purpose		: Called from within Stp_I_ContinueMyBenefitsByProduct.  Populates PersonsHSAContribution during CMB
--Notes			: Release 9.05
--Created By	: Carlis Knight
--Created On	: 3/20/2009

--Modifications:
	
{date modified}	{developer name}	{description of the modification, include TD#\spec ID if any}
									
**********************************************************************************************************************************************/

SET NOCOUNT ON
DECLARE	@ProductsID int, @CalendarYear int, @ProductPlanStartDate smalldatetime, @ProductPlanEndDate smalldatetime,
		@MaxMonthHSAAmount decimal(9,2), @EmployerHSAContribution decimal(9,2), @EmployersID int, @TwoYears tinyint,
		@EndMonth tinyint, @BeginMonth tinyint, @NumberOfPayChecks tinyint

SET @TwoYears = 0

SELECT	@EmployerHSAContribution = EmployerHSAContribution, @MaxMonthHSAAmount = MaxMonthHSAAmount
FROM	NextYearOptionsCvgLevels ocl
		INNER JOIN NextYearDependencyProducts dp ON ocl.OptionsID = dp.DependencyOptionsID
		INNER JOIN NextYearPersonCoverage pc ON dp.DependencyOptionsID = pc.OptionsID AND ocl.eeCoverageLevelsID = pc.eeCoverageLevelsID
WHERE	dp.PrimaryOptionsID = @OptionsID
		AND pc.PersonsID = @PersonsID

if (@EmployerHSAContribution IS NULL)
	SET @EmployerHSAContribution = 0

SET @MaxMonthHSAAmount = @MaxMonthHSAAmount + (@EmployerHSAContribution/12)

SELECT	@ProductPlanStartDate = ProductPlanStartDate, @ProductPlanEndDate = ProductPlanEndDate, @ProductsID = p.ProductsID, @EmployersID = p.EmployersID
FROM	NextYearProducts p
		INNER JOIN NextYearOptions o ON p.ProductsID = o.ProductsID
WHERE	o.OptionsID = @OptionsID

if (@EffectiveDate < @ProductPlanStartDate)
	SET @EffectiveDate = @ProductPlanStartDate

SET @CalendarYear = DatePart(yyyy,@EffectiveDate)
SET @BeginMonth = DatePart(mm,@EffectiveDate)

if (DatePart(yyyy,@EffectiveDate) != DatePart(yyyy,@ProductPlanEndDate))
	BEGIN
		SET @TwoYears = 1
		SET @EndMonth = 12
	END
else
		SET @EndMonth = DatePart(mm,@ProductPlanEndDate)

SELECT	@NumberOfPayChecks = count(*)
FROM	NextYearPayCalendar pc
		INNER JOIN NextYearSalaries s ON pc.PayCycleID = s.PayCycleID 
WHERE	PersonsID = @PersonsID
		AND DatePart(yyyy,PayrollSnapDate) = @CalendarYear

InsertUpdateRecord:

if exists (SELECT * FROM PersonsHSAContribution WHERE PersonsID = @PersonsID AND ProductsID = @ProductsID AND CalendarYear = @CalendarYear)
	BEGIN
		UPDATE	PersonsHSAContribution
		SET		EmployerContribution = EmployerContribution + @EmployerHSAContribution,
				PersonContribution = PersonContribution + (@NumberOfPayChecks * @PayPeriodCost),
				MaxContributionMonth1 = CASE WHEN 1 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth1 END,
				MaxContributionMonth2 = CASE WHEN 2 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth2 END,
				MaxContributionMonth3 = CASE WHEN 3 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth3 END,
				MaxContributionMonth4 = CASE WHEN 4 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth4 END,
				MaxContributionMonth5 = CASE WHEN 5 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth5 END,
				MaxContributionMonth6 = CASE WHEN 6 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth6 END,
				MaxContributionMonth7 = CASE WHEN 7 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth7 END,
				MaxContributionMonth8 = CASE WHEN 8 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth8 END,
				MaxContributionMonth9 = CASE WHEN 9 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth9 END,
				MaxContributionMonth10 = CASE WHEN 10 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth10 END,
				MaxContributionMonth11 = CASE WHEN 11 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth11 END,
				MaxContributionMonth12 = CASE WHEN 12 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE MaxContributionMonth12 END,
				DataChangeDate = getdate(),
				AuditLogonID = @AuditLogonID
		WHERE	PersonsID = @PersonsID 
				AND ProductsID = @ProductsID 
				AND CalendarYear = @CalendarYear
	END
else
	BEGIN
		INSERT	INTO PersonsHSAContribution (PersonsID,ProductsID,CalendarYear,EmployersID,EmployerContribution,PersonContribution,
			MaxContributionMonth1,MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,MaxContributionMonth6,
			MaxContributionMonth7,MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,MaxContributionMonth11,MaxContributionMonth12,
			DataChangeDate,AuditLogonID)
		VALUES (@PersonsID,@ProductsID,@CalendarYear,@EmployersID,@EmployerHSAContribution,(@NumberOfPayChecks * @PayPeriodCost),
				CASE WHEN 1 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				CASE WHEN 2 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				CASE WHEN 3 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				CASE WHEN 4 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				CASE WHEN 5 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				CASE WHEN 6 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				CASE WHEN 7 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				CASE WHEN 8 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				CASE WHEN 9 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				CASE WHEN 10 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				CASE WHEN 11 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				CASE WHEN 12 BETWEEN @BeginMonth AND @EndMonth THEN @MaxMonthHSAAmount ELSE 0 END,
				getdate(),@AuditLogonID)
	END

if (@TwoYears = 1)
	BEGIN
		SET @CalendarYear = @CalendarYear + 1
		SET @BeginMonth = 1
		SET @EndMonth = DatePart(mm,@ProductPlanEndDate)
		SET @EmployerHSAContribution = 0
		SET @TwoYears = 0

		SELECT	@NumberOfPayChecks = count(*)
		FROM	NextYearPayCalendar pc
				INNER JOIN NextYearSalaries s ON pc.PayCycleID = s.PayCycleID 
		WHERE	PersonsID = @PersonsID
				AND DatePart(yyyy,PayrollSnapDate) = @CalendarYear

		goto InsertUpdateRecord
	END

