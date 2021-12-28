if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_BPRNewAdditionsReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_BPRNewAdditionsReport]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


CREATE PROCEDURE dbo.Rpt_BPRNewAdditionsReport
(@BillingCycleDate smalldatetime, @CycleID int, @OptionsList varchar(100), @LocationID int, @AddTermList int, @AdministratorID int, @EmployersID int, @GroupID int)

AS

-- Begin Test Data Section
--Declare @BillingCycleDate smalldatetime, @CycleID int, @OptionsList varchar(100), @LocationID int, @AddTermList int, @AdministratorID int, @EmployersID int, @GroupID int
--Select @BillingCycleDate = '6/30/2004', @CycleID = 8, @OptionsList = "4855,4856,4857,4858", @LocationID = 0, @AddTermList = 4, @AdministratorID = 769, @EmployersID = 75, @GroupID = 40
-- End Test Data Section

SET NOCOUNT ON

Declare @ProductsID int,@OptionsID int,@CoverageChangeDate smalldatetime,@PersonsID int
Declare @PreviousBillingCycleEndDate smalldatetime, @BillingCycleEndDate smalldatetime
Declare @BillingCycleStartDate smalldatetime,@PersonsCoverageID int
Declare @Age int, @CostAgeReduceRuleID int, @AgeFieldID int,@EventDate smalldatetime
Declare @j int,@k int, @SQL varchar(1000), @SQL1 nvarchar(1000)

Declare @tmpUpdateNumbers Table(
	personsCoverageID int,
	updateNumber money)

Create Table #tmpOptionTable(
	optionsID int)

Declare @tmpDetails Table(
	Name varchar(200),
	SSN char(11),
	Gender varchar(50),
	BirthDate smalldatetime,
	HireDate smalldatetime,
	TermDate smalldatetime, 
	CoverageChangeDate smalldatetime,
	CoverageEndDate smalldatetime,
	JobTitle varchar(50),
	OptionName varchar(50), 
	ProductName varchar(50), 
	ProductTypeID int, 
	CoverageLevel varchar(50),
	Rate decimal(18,8),
	Premium decimal(18,8),
	Volume decimal(18,2),
	AssignmentDate smalldatetime,
	AdjustmentEndDate smalldatetime, 
	Age int, 
	AgeField bit, 
	EmployerName varchar(100), 
	LocationID int, 
	LocationName varchar(100), 
	BeginDate smalldatetime, 
	EndDate smalldatetime,

	EmployersID int,
	PersonsID int,
	ProductsID int,
	EventDate smalldatetime,
	OptionsID int,
	CostAgeReduceRuleID int,
	processOrder int identity(1,1))

Create Table #tmpUpdateNumbers(
	personsCoverageID int,
	optionsID int,
	updateNumber money)

Set 	@billingCycleEndDate = dateadd(mi,-1,dateadd(dd,1,@BillingCycleDate))

-- Put the option list into a table variable to select against
Set @SQL = '	
	INSERT INTO #tmpOptionTable
	SELECT optionsID FROM options WHERE optionsID in ('+ltrim(@OptionsList)+')'

Set @SQL1 = N''+ltrim(@SQL)+''
Exec sp_ExecuteSQL @SQL1

-- Get the previousBillingCycleEndDate and calculate the current billing cycles start date.
Exec stp_GetBillingCycleStartDate @CycleID ,@EmployersID,@BillingCycleDate,@PreviousBillingCycleEndDate output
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
	WHERE	ela.AdministrationID = @AdministratorID
	GROUP BY personsCoverageID, pc.optionsID
Else -- If a change is made to the SQL above or below, it must be made to both sides of the Else statement
	INSERT INTO #tmpUpdateNumbers
	SELECT 	personsCoverageID, pc.optionsID, max(updateNumber)
	FROM	PersonCoverageHistory pc
		INNER JOIN Persons p ON pc.PersonsID = p.PersonsID
		INNER JOIN EmpLocationAdmin ela ON p.EmployersLocationID = ela.EmployersLocationID
		INNER JOIN #tmpOptionTable ot ON pc.optionsID=ot.optionsID
	WHERE	ela.AdministrationID = @AdministratorID
		AND p.EmployersLocationID = @LocationID -- This is the only difference in the If..Else Query
	GROUP BY personsCoverageID, pc.optionsID

-- Build a table variable with only the personsCoverageID's and updateNumbers that qualify for inclusion
INSERT INTO @tmpUpdateNumbers
SELECT 	pc.personsCoverageID, pc.UpdateNumber
FROM	PersonCoverageHistory pc
	INNER JOIN #tmpUpdateNumbers t on pc.updateNumber=t.updateNumber
		AND pc.personsCoverageID=t.personsCoverageID
		AND pc.optionsID=t.optionsID
WHERE	(pc.CoverageChangeDate between @BillingCycleStartDate AND @BillingCycleEndDate 
		AND pc.AssignmentDate <= @BillingCycleEndDate) 
	OR
	(pc.CoverageChangeDate < @BillingCycleStartDate 
		AND pc.AssignmentDate between @BillingCycleStartDate AND @BillingCycleEndDate 
		AND (pc.CoverageEndDate >= @BillingCycleEndDate OR pc.CoverageEndDate IS NULL))
	OR
	(pc.CoverageChangeDate < @BillingCycleStartDate 
		AND pc.AssignmentDate between @BillingCycleStartDate AND @BillingCycleEndDate 
		AND pc.CoverageEndDate between @BillingCycleStartDate AND @BillingCycleEndDate)


drop table #tmpUpdateNumbers

-- Insert records into the table variable only if it meets all criteria for inclusion.  By joining to the
-- last table variable, only the latest record in the history table will be considered.
INSERT INTO @tmpDetails
SELECT 	p.LastName + ', ' + p.FirstName as Name,p.SSN,eeg.GenderName as Gender,
	p.DateofBirth as BirthDate,p.HireDate,p.TerminationDate as TermDate,pc.CoverageChangeDate,	
	pc.CoverageEndDate,p.Title as JobTitle,o.OptionName,products.productname, 
	products.eeProductTypeID, ocl.CoverageName as CoverageLevel,pc.Rate,pc.monthlyPremium,
	pc.Volume, AssignmentDate,@BillingCycleStartDate, @Age, 
	baseDateForCostAgeCalculationID, E.Name, EL.EmployersLocationID, EL.Name, @BillingCycleStartDate, 
	@BillingCycleEndDate,pc.employersID,pc.personsID,pc.productsID,pc.eventDate,pc.optionsID,
	o.costAgeReduceRuleID
FROM PersonCoverageHistory pc 
	INNER JOIN @tmpUpdateNumbers u ON pc.personsCoverageID=u.personsCoverageID
		AND pc.updateNumber=u.updateNumber
	INNER JOIN (Persons p INNER JOIN eeGender eeg ON p.eeGenderID  = eeg.eeGenderID) ON p.PersonsID = pc.PersonsID
	INNER JOIN Options o ON pc.OptionsID = o.OptionsID 
	INNER JOIN Products ON Products.ProductsID = O.ProductsID
	INNER JOIN Employers E ON P.EmployersID = E.EmployersID 
	INNER JOIN EmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
	LEFT OUTER JOIN OptionsCoverageLevels ocl ON pc.OptionsID = ocl.OptionsID and pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID

-- Update the premium for new additions
UPDATE 	t
SET	Premium = Premium * ProratedPercentage / 100
FROM	@tmpDetails t 
	INNER JOIN EmployersBillingRule ebr ON ebr.OptionsID=t.OptionsID
	INNER JOIN BillingRuleValue brv ON ebr.EffectiveBillingRuleID=brv.BillingRuleID
WHERE 	CoverageChangeDate BETWEEN @BillingCycleStartDate AND @BillingCycleEndDate 
	AND AssignmentDate <= @BillingCycleEndDate
	AND datepart(day,CoverageChangeDate) BETWEEN brv.FromDay and brv.ToDay

-- Update the premium for new terminations
UPDATE 	t
SET	Premium = Premium * ProratedPercentage / 100
FROM	@tmpDetails t 
	INNER JOIN EmployersBillingRule ebr ON ebr.OptionsID=t.OptionsID
	INNER JOIN BillingRuleValue brv ON ebr.TerminatedBillingRuleID=brv.BillingRuleID
WHERE 	CoverageEndDate BETWEEN @BillingCycleStartDate AND @BillingCycleEndDate 
	AND CoverageChangeDate <= @BillingCycleStartDate
	AND datepart(day,CoverageEndDate) BETWEEN brv.FromDay and brv.ToDay

-- Calculate the age if the age rules are configured.
SELECT	@j = count(*) 
FROM 	@tmpDetails

SELECT 	TOP 1 @CostAgeReduceRuleID=CostAgeReduceRuleID,@AgeFieldID=AgeField 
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

				UPDATE	@tmpDetails
				SET	Age=@Age, AgeField=1
				WHERE	processOrder=@k 

				SET	@k=@k+1
			END
	END

-- Add a row to the report for any location that does not have any data
IF @AddTermList >= 5 OR (Select count(*) from @tmpDetails) = 0
	If @LocationID = 0 -- If a change is made to the SQL below, it must be made to both sides of the Else statement
		INSERT INTO @tmpDetails(Name,SSN,Gender,BirthDate,HireDate,TermDate,CoverageChangeDate,
			CoverageEndDate,JobTitle,OptionName,ProductName,ProductTypeID,CoverageLevel,Rate,Premium,
			Volume,AssignmentDate,AdjustmentEndDate,Age,AgeField,EmployerName,LocationID,LocationName, 
			BeginDate,EndDate)
		SELECT 	Distinct NULL,NULL,NULL,NULL,NULL,NULL,NULL,
			NULL,NULL,Null,Null,Null,NULL,NULL,
			NULL,NULL,NULL,NULL, NULL,NULL,E.Name,EL.EmployersLocationID,EL.Name, 
			@BillingCycleStartDate,@BillingCycleEndDate 
		FROM 	Employers E
			INNER JOIN Options O ON E.EmployersID = O.EmployersID 
			INNER JOIN (EmployersLocation EL 
					INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = EL.EmployersLocationID 
						AND EA.EmployersID = EL.EmployersID) ON EL.EmployersID = E.EmployersID 
			INNER JOIN #tmpOptionTable ot on O.optionsID=ot.optionsID
		WHERE EA.AdministrationID = @AdministratorID
			AND E.EmployersID = @EmployersID
			AND EL.EmployersLocationID not in (Select distinct LocationID from @tmpDetails)
	Else -- If a change is made to the SQL above or below, it must be made to both sides of the Else statement
		INSERT INTO @tmpDetails(Name,SSN,Gender,BirthDate,HireDate,TermDate,CoverageChangeDate,
			CoverageEndDate,JobTitle,OptionName,ProductName,ProductTypeID,CoverageLevel,Rate,Premium,
			Volume,AssignmentDate,AdjustmentEndDate,Age,AgeField,EmployerName,LocationID,LocationName, 
			BeginDate,EndDate )
		SELECT 	Distinct NULL,NULL,NULL,NULL,NULL,NULL,NULL,
			NULL,NULL,NULL,NULL,NULL,NULL,NULL,
			NULL,NULL,NULL,NULL, NULL,NULL,E.Name,EL.EmployersLocationID,EL.Name, 
			@BillingCycleStartDate,@BillingCycleEndDate 
		FROM 	Employers E
			INNER JOIN Options O ON E.EmployersID = O.EmployersID 
			INNER JOIN (EmployersLocation EL 
					INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = EL.EmployersLocationID 
						AND EA.EmployersID = EL.EmployersID) ON EL.EmployersID = E.EmployersID 
			INNER JOIN #tmpOptionTable ot on O.optionsID=ot.optionsID
		WHERE EA.AdministrationID = @AdministratorID
			AND E.EmployersID = @EmployersID
			AND EL.EmployersLocationID not in (Select distinct LocationID from @tmpDetails)
			AND EL.EmployersLocationID = @LocationID -- This is the only difference in the IF..ELSE Query

drop table #tmpOptionTable

error_handler:
	
SELECT 	Name,
	SSN,
	Gender,
	BirthDate,
	HireDate,
	TermDate, 
	CoverageChangeDate,
	CoverageEndDate,
	JobTitle,
	OptionName, 
	ProductName, 
	ProductTypeID, 
	CoverageLevel,
	Rate,
	Premium,
	Volume,
	AssignmentDate,
	AdjustmentEndDate, 
	Age, 
	AgeField, 
	EmployerName, 
	LocationID, 
	LocationName, 
	BeginDate, 
	EndDate
FROM 	@tmpDetails 
ORDER BY Name

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


