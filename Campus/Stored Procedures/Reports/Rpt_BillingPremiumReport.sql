/**************************************************************************************************
FOR:		Billing Premium Report
CAMPUS VERSION:	5.0 
DATE CREATED:	[4/28/2003] 
AUTHOR: 	[sdarisipudi]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
9/21/2003	sdarisipudi	Included Age Range calculation logic
7/29/2004	cknight		restructured to meet standards
10/30/2009	Carlis 		Functionality for no records found
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_BillingPremiumReport
(@CycleDate smalldatetime, @CycleID int, @OptionsList varchar(100), @LocationID int, @AddTermList int, @AdminID int, @EmployersID int, @GroupID int)

AS

-- Begin Test Data Section
--Declare @CycleDate smalldatetime, @CycleID int, @OptionsList varchar(100), @LocationID int, @AddTermList int, @AdminID int, @EmployersID int, @GroupID int
--Select @CycleDate = '7/31/2004', @CycleID = 8, @OptionsList = "4855,4856,4857,4858", @LocationID = 0, @AddTermList = 5, @AdminID = 769, @EmployersID = 75, @GroupID = 40
-- End Test Data Section

SET NOCOUNT ON

Declare @ProductsID int,@OptionsID int,@CoverageChangeDate smalldatetime,@PersonsID int
Declare @PreviousBillingCycleEndDate smalldatetime, @BillingCycleEndDate smalldatetime
Declare @BillingCycleStartDate smalldatetime,@PersonsCoverageID int
Declare @Age int, @AgeRange varchar(15), @CostAgeReduceRuleID int, @AgeFieldID int,@EventDate smalldatetime
Declare @j int,@k int, @SQL varchar(1000), @SQL1 nvarchar(1000)

Declare @tmpDetails Table(
	EmployersID int,
	EmployerName varchar(150),
	eeCarriersID int,
	PersonsCoverageID int,
	ProductsID int, 
	ProductName varchar(50),
	eeProductTypeID int,
	OptionsID int,
	OptionName varchar(255),
	eeCoverageLevelsID int , 
	CoverageName varchar(150),
	CoverageBeginDate smalldatetime,
	CoverageChangeDate smalldatetime,
	CoverageEndDate smalldatetime,
	MonthlyPremium decimal(18,2),
	Rate decimal(18,4),
	RatePer decimal(18,2), 
	Volume decimal(18,2),
	CostAgeReduceRuleID int,
	PersonsID int,
	DateOfBirth smalldatetime,
	ProductPlanStartDate smalldatetime,
	eeClassID int,
	Age int,
	AgeRange varchar(15),
	AgeFieldID int,
	LocationID int, 
	LocationName varchar(100),
	EventDate smalldatetime,
	AssignmentDate smalldatetime,
	CycleBeginDate smalldatetime,
	CycleEndDate smalldatetime,
	TerminationAssignmentDate smalldatetime,

	processOrder int identity(1,1))

Declare @tmpUpdateNumbers Table(
	personsCoverageID int,
	updateNumber money)

Create Table #tmpOptionTable(
	optionsID int)

Create Table #tmpUpdateNumbers(
	personsCoverageID int,
	optionsID int,
	updateNumber money)

Set 	@billingCycleEndDate = dateadd(mi,-1,dateadd(dd,1,@CycleDate))

-- Put the option list into a table variable to select against
Set @SQL = '	
	INSERT INTO #tmpOptionTable
	SELECT optionsID FROM options WHERE optionsID in ('+ltrim(@OptionsList)+')'

Set @SQL1 = N''+ltrim(@SQL)+''
Exec sp_ExecuteSQL @SQL1

-- Get the previousBillingCycleEndDate and calculate the current billing cycles start date.
Exec stp_GetBillingCycleStartDate @CycleID ,@EmployersID,@CycleDate,@PreviousBillingCycleEndDate output
If Not (@PreviousBillingCycleEndDate is NULL)
	Set @BillingCycleStartDate = dateadd(day,1, @PreviousBillingCycleEndDate)
Else
	goto error_handler

-- Get only the latest record in the history table that meets the criteria
If @LocationID = 0 -- If a change is made to the SQL below, it must be made to both sides of the Else statement
	INSERT INTO #tmpUpdateNumbers
	SELECT 	personsCoverageID, pc.optionsID, max(updateNumber)
	FROM	PersonCoverageHistory pc
		INNER JOIN Persons p ON pc.PersonsID = p.PersonsID
		INNER JOIN EmpLocationAdmin ela ON p.EmployersLocationID = ela.EmployersLocationID
		INNER JOIN #tmpOptionTable ot ON pc.optionsID=ot.optionsID
	WHERE	ela.AdministrationID = @AdminID
	GROUP BY personsCoverageID, pc.optionsID
Else -- If a change is made to the SQL above or below, it must be made to both sides of the Else statement
	INSERT INTO #tmpUpdateNumbers
	SELECT 	personsCoverageID, pc.optionsID, max(updateNumber)
	FROM	PersonCoverageHistory pc
		INNER JOIN Persons p ON pc.PersonsID = p.PersonsID
		INNER JOIN EmpLocationAdmin ela ON p.EmployersLocationID = ela.EmployersLocationID
		INNER JOIN #tmpOptionTable ot ON pc.optionsID=ot.optionsID
	WHERE	ela.AdministrationID = @AdminID
		AND p.EmployersLocationID = @LocationID -- This is the only difference in the If..Else Query
	GROUP BY personsCoverageID, pc.optionsID

-- Build a table variable with only the personsCoverageID's and updateNumbers that qualify for inclusion
INSERT INTO @tmpUpdateNumbers
SELECT 	pc.personsCoverageID, pc.UpdateNumber
FROM	PersonCoverageHistory pc
	INNER JOIN #tmpUpdateNumbers t on pc.updateNumber=t.updateNumber
		AND pc.personsCoverageID=t.personsCoverageID
		AND pc.optionsID=t.optionsID
WHERE	pc.AssignmentDate <= @BillingCycleEndDate
	AND (pc.CoverageEndDate >= @BillingCycleStartDate OR pc.CoverageEndDate IS NULL)

drop table #tmpUpdateNumbers

INSERT INTO @tmpDetails
SELECT 	pc.EmployersID,E.Name,O.CarriersID,pc.personsCoverageID,pc.productsID,prod.productName,Prod.eeProductTypeID,
	pc.OptionsID,O.OptionName,pc.eeCoverageLevelsID,OCL.CoverageName,pc.CoverageBeginDate,pc.CoverageChangeDate,
	pc.CoverageEndDate,MonthlyPremium,PC.Rate,PC.RatePer,PC.Volume,O.CostAgeReduceRuleID,pc.personsID,P.DateOfBirth,
	prod.ProductPlanStartDate,P.eeClassID,NULL,NULL,prod.BaseDateForCostAgeCalculationID,EL.EmployersLocationID,
	EL.Name,pc.EventDate,pc.AssignmentDate,@BillingCycleStartDate,@BillingCycleEndDate,pc.TerminationAssignmentDate
FROM	PersonCoverageHistory pc
	INNER JOIN @tmpUpdateNumbers u ON pc.personsCoverageID=u.personsCoverageID
		AND pc.updateNumber=u.updateNumber
	INNER JOIN Products prod ON pc.ProductsID = prod.ProductsID 
	INNER JOIN Options O ON pc.optionsID = O.optionsID 
	INNER JOIN Persons p ON pc.personsID=p.personsID
	INNER Join Employers E ON pc.EmployersID = E.EmployersID 
	INNER Join EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
	Left Outer Join OptionsCoverageLevels OCL ON OCL.eeCoverageLevelsID = PC.eeCoverageLevelsID 
		AND OCL.OptionsID = PC.OptionsID AND OCL.EmployersID = PC.EmployersID 

-- Update the premium for new additions
UPDATE 	t
SET	MonthlyPremium = MonthlyPremium * ProratedPercentage / 100
FROM	@tmpDetails t 
	INNER JOIN EmployersBillingRule ebr ON ebr.OptionsID=t.OptionsID
	INNER JOIN BillingRuleValue brv ON ebr.EffectiveBillingRuleID=brv.BillingRuleID
WHERE 	CoverageChangeDate BETWEEN @BillingCycleStartDate AND @BillingCycleEndDate 
	AND AssignmentDate <= @BillingCycleEndDate
	AND datepart(day,CoverageChangeDate) BETWEEN brv.FromDay and brv.ToDay

-- Update the premium for new terminations
UPDATE 	t
SET	MonthlyPremium = MonthlyPremium * ProratedPercentage / 100
FROM	@tmpDetails t 
	INNER JOIN EmployersBillingRule ebr ON ebr.OptionsID=t.OptionsID
	INNER JOIN BillingRuleValue brv ON ebr.TerminatedBillingRuleID=brv.BillingRuleID
WHERE 	CoverageEndDate BETWEEN @BillingCycleStartDate AND @BillingCycleEndDate 
	AND CoverageChangeDate <= @BillingCycleStartDate
	AND datepart(day,CoverageEndDate) BETWEEN brv.FromDay and brv.ToDay
		
-- Calculate the age if the age rules are configured.
SELECT	@j = count(*) 
FROM 	@tmpDetails

SELECT 	TOP 1 @CostAgeReduceRuleID=CostAgeReduceRuleID,@AgeFieldID=AgeFieldID 
FROM 	@tmpDetails

IF @j > 0 AND @CostAgeReduceRuleID > 0 AND @AgeFieldID IS NOT NULL 
	BEGIN
		SET @k = 1
		WHILE @k <= @j
			BEGIN
				SELECT	@EmployersID=EmployersID,@PersonsID=PersonsID,@ProductsID=ProductsID, 
					@OptionsID=OptionsID,@EventDate=EventDate,
					@CoverageChangeDate=CoverageChangeDate
				FROM	@tmpDetails
				WHERE	processOrder=@k 
				
				IF @@rowcount > 0
					BEGIN
						SET 	@Age = 0
						EXEC 	Util_AgeCalculate @EmployersID, @PersonsID, @ProductsID, @OptionsID, @EventDate, @CoverageChangeDate, 0, 0, @Age Output 
					END
						SELECT	@AgeRange = (convert(varchar, Ag1.Age) + '-' + convert(varchar, Ag2.Age-1)) 
						FROM 	@tmpDetails t	
							INNER JOIN AgeReduceValues Ag1 
								ON t.CostAgeReduceRuleID=Ag1.AgeReduceRulesID
							INNER JOIN AgeReduceValues Ag2 
								ON t.CostAgeReduceRuleID=Ag2.AgeReduceRulesID
						WHERE 	Ag1.Age = (
								SELECT max(arv.Age) 
								FROM AgeReduceValues arv
									INNER JOIN @tmpDetails t
										ON arv.AgeReduceRulesID=t.CostAgeReduceRuleID
								WHERE arv.Age <= @Age) 
							AND Ag2.Age = (
								SELECT min(arv.Age) 
								FROM AgeReduceValues arv
									INNER JOIN @tmpDetails t
										ON arv.AgeReduceRulesID=t.CostAgeReduceRuleID
								WHERE arv.Age > @Age) 
							AND processOrder=@k
				
						-- Add top age range ## And Above
						If (@AgeRange = '' OR @AgeRange is Null)
							SELECT	@AgeRange = (convert(varchar, Ag1.Age) + ' And Above') 
							FROM 	AgeReduceValues Ag1 INNER JOIN @tmpDetails t
									ON t.CostAgeReduceRuleID=Ag1.AgeReduceRulesID
							WHERE 	Ag1.Age = (
									SELECT max(arv.Age) 
									FROM AgeReduceValues arv
										INNER JOIN @tmpDetails t
											ON arv.AgeReduceRulesID=t.CostAgeReduceRuleID
									WHERE arv.Age <= @Age) 
								AND processOrder=@k

				UPDATE	@tmpDetails
				SET	Age=@Age, AgeFieldID=1, AgeRange=@AgeRange
				WHERE	processOrder=@k 

				SET 	@AgeRange = ''
				SET	@k=@k+1
			END
	END

If @LocationID = 0 -- If a change is made to the SQL below, it must be made to both sides of the Else statement
	INSERT INTO @tmpDetails(EmployersID,EmployerName,eeCarriersID,PersonsCoverageID,ProductsID,ProductName,
		eeProductTypeID,OptionsID,OptionName,eeCoverageLevelsID,CoverageName,CoverageBeginDate,
		CoverageChangeDate,CoverageEndDate,MonthlyPremium,Rate,RatePer,Volume,CostAgeReduceRuleID,PersonsID,
		DateOfBirth,ProductPlanStartDate,eeClassID,Age,AgeRange,AgeFieldID,LocationID,LocationName,EventDate,
		AssignmentDate,CycleBeginDate,CycleEndDate,TerminationAssignmentDate)
	SELECT 	NULL,Emp.Name,NULL,NULL,NULL,Products.ProductName,NULL,NULL,Options.OptionName,NULL,NULL,NULL,
		NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,EL.EmployersLocationID,
		EL.Name,NULL,NULL,@BillingCycleStartDate,@BillingCycleEndDate,NULL
	FROM 	Employers Emp
		INNER JOIN Options ON Emp.EmployersID = Options.EmployersID 
		INNER JOIN Products ON Products.ProductsID = Options.ProductsID 
		INNER JOIN (EmployersLocation EL 
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = EL.EmployersLocationID 
					AND EA.EmployersID = EL.EmployersID) ON EL.EmployersID = Emp.EmployersID 
		INNER JOIN #tmpOptionTable ot on Options.optionsID=ot.optionsID
	WHERE EA.AdministrationID = @AdminID
		AND Emp.EmployersID = @EmployersID
		AND EL.EmployersLocationID not in (Select distinct LocationID from @tmpDetails)
Else -- If a change is made to the SQL above or below, it must be made to both sides of the Else statement
	INSERT INTO @tmpDetails(EmployersID,EmployerName,eeCarriersID,PersonsCoverageID,ProductsID,ProductName,
		eeProductTypeID,OptionsID,OptionName,eeCoverageLevelsID,CoverageName,CoverageBeginDate,
		CoverageChangeDate,CoverageEndDate,MonthlyPremium,Rate,RatePer,Volume,CostAgeReduceRuleID,PersonsID,
		DateOfBirth,ProductPlanStartDate,eeClassID,Age,AgeRange,AgeFieldID,LocationID,LocationName,EventDate,
		AssignmentDate,CycleBeginDate,CycleEndDate,TerminationAssignmentDate)
	SELECT 	NULL,Emp.Name,NULL,NULL,NULL,Products.ProductName,NULL,NULL,Options.OptionName,NULL,NULL,NULL,
		NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,EL.EmployersLocationID,
		EL.Name,NULL,NULL,@BillingCycleStartDate,@BillingCycleEndDate,NULL
	FROM 	Employers Emp
		INNER JOIN Options ON Emp.EmployersID = Options.EmployersID 
		INNER JOIN Products ON Products.ProductsID = Options.ProductsID 
		INNER JOIN (EmployersLocation EL 
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = EL.EmployersLocationID 
					AND EA.EmployersID = EL.EmployersID) ON EL.EmployersID = Emp.EmployersID 
		INNER JOIN #tmpOptionTable ot on Options.optionsID=ot.optionsID
	WHERE EA.AdministrationID = @AdminID
		AND Emp.EmployersID = @EmployersID
		AND EL.EmployersLocationID not in (Select distinct LocationID from @tmpDetails)
		AND EL.EmployersLocationID = @LocationID -- This is the only difference in the IF..ELSE Queries

drop table #tmpOptionTable
error_handler:

if ((SELECT count(*) FROM @tmpDetails) = 0)
	BEGIN
		INSERT INTO @tmpDetails (EmployerName,CycleBeginDate,CycleEndDate,ProductName,OptionName,LocationName) 
		Values ('No Records Found','1/1/1900','1/1/1900','','','')
	END

If @AddTermList >= 5
	SELECT 	PC.ProductName,
		PC.eeProductTypeID,
		PC.OptionName,				
		PC.CoverageName,
		PC.AgeRange, 
		Count(PC.PersonsCoverageID) AS [Number of Lives],
		SUM(PC.Volume) AS [Coverage Amount],
		PC.Rate,
		PC.RatePer AS [Rate Definition],
		SUM(PC.MonthlyPremium) AS [Premium],
		PC.EmployerName AS [Employers Name],
		PC.LocationID, 
		PC.LocationName AS [Location Name], 
		PC.CycleBeginDate AS BeginDate,
		PC.CycleEndDate AS EndDate
	FROM	@tmpDetails PC
	GROUP BY PC.LocationName,
		PC.OptionName,
		PC.AgeRange,
		PC.CoverageName,
		PC.LocationID, 
		PC.Rate,
		PC.RatePer,
		PC.ProductName,
		PC.EmployerName,
		PC.eeProductTypeID,
		PC.CycleBeginDate,
		PC.CycleEndDate
Else
	SELECT 	PC.ProductName,
		PC.eeProductTypeID,
		PC.OptionName,				
		PC.CoverageName,
		PC.AgeRange, 
		Count(PC.PersonsCoverageID) AS [Number of Lives],
		SUM(PC.Volume) AS [Coverage Amount],
		PC.Rate,
		PC.RatePer AS [Rate Definition],
		SUM(PC.MonthlyPremium) AS [Premium],
		PC.EmployerName AS [Employers Name],
		0 AS LocationID, 
		'No Grouping' AS [Location Name], 
		PC.CycleBeginDate AS BeginDate,
		PC.CycleEndDate AS EndDate
	FROM	@tmpDetails PC
	GROUP BY 
		PC.OptionName,
		PC.AgeRange,
		PC.CoverageName,
		PC.Rate,
		PC.RatePer,
		PC.ProductName,
		PC.EmployerName,
		PC.eeProductTypeID,
		PC.CycleBeginDate,
		PC.CycleEndDate

GO

