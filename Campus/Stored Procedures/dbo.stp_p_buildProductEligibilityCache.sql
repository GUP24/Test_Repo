if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_p_BuildProductEligibilityCache]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_p_BuildProductEligibilityCache]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/***********************************************************************************
CREATE DATE	12/18/2007
AUTHOR		Carlis Knight
DESCRIPTION	Create a cache of all product eligibility

MODIFICATION HISTORY
Date		Chnaged BY	Description	
***********************************************************************************/
CREATE Procedure dbo.stp_p_BuildProductEligibilityCache
(
    @PersonsID int = NULL
)

AS

SET NOCOUNT ON

DECLARE @EventDate smalldatetime
SET @EventDate = getdate()

CREATE TABLE #tmpEligibility(
	Nbofdays tinyint,
	NbofMonths tinyint,
	eeEvaluationID int,
	AsOfMonth int,
	AsOfDay int,
	eeTimingsID int,
	PersonsID int,
	ProductsID int,
	OptionsID int,
	HireDate smalldatetime,
	AdjustedHireDate smalldatetime,
	CalculatedDate smalldatetime,
	EffectiveDate smalldatetime,
	ProductStartAppFlag tinyint,
	ProductTerminationAppFlag tinyint,
	ProductStartDate smalldatetime,
	ProductTerminationDate smalldatetime,
	GrandFatherProductFlag tinyint,
	ProductPlanEndDate smalldatetime,
	BaseDateForProductAvailibilityID int,
	ProductAvailibilityYears int,
	ProductPlanStartDate smalldatetime,
	SalaryEligibilityFlag tinyint, 
	SalaryMinCheckFlag tinyint, 
	SalaryMaxCheckFlag tinyint, 
	SalaryEligibilityMinAmount decimal(18,8), 
	SalaryEligibilityMinProcessFlag tinyint, 
	SalaryEligibilityMaxAmount decimal (18,8), 
	SalaryEligibilityMaxProcessFlag tinyint, 
	SalaryValue decimal (18,2),
	ProductName varchar(50),
	eeProductTypeID int,
	ProductOrder tinyint,
	DependentFlag tinyint,
	BeneficiaryFlag tinyint,
	TaxBasis tinyint,
	DependentCheckFlag tinyint,
	ProductLongName varchar(100),
	TaxSelectionFlag tinyint,
	ProductCampusTypeFlag tinyint,
	BeneficiaryEmployeeFlag tinyint,
	ConfirmationPageFlag tinyint,
	Prorate tinyint,
	Result tinyint,
	Eligible tinyint)

INSERT	INTO #tmpEligibility(
		Nbofdays,NbofMonths,eeEvaluationID,AsOfMonth,AsOfDay,eeTimingsID,personsID,productsID,CalculatedDate,
		ProductStartAppFlag,ProductTerminationAppFlag,ProductStartDate,ProductTerminationDate,GrandFatherProductFlag,
		ProductPlanEndDate,BaseDateForProductAvailibilityID,ProductAvailibilityYears,ProductPlanStartDate,HireDate,AdjustedHireDate,
		SalaryEligibilityFlag, SalaryMinCheckFlag, SalaryMaxCheckFlag, SalaryEligibilityMinAmount, SalaryEligibilityMinProcessFlag, 
		SalaryEligibilityMaxAmount, SalaryEligibilityMaxProcessFlag, SalaryValue, ProductName,eeProductTypeID,ProductOrder,DependentFlag,
		BeneficiaryFlag,TaxBasis,DependentCheckFlag,ProductLongName,TaxSelectionFlag,ProductCampusTypeFlag,BeneficiaryEmployeeFlag,
		ConfirmationPageFlag, Prorate, Result, Eligible)
SELECT	Nbofdays, NbofMonths, eeEvaluationID, AsOfMonth, AsOfDay, eeTimingsID, p.PersonsID, ProductID,
		CASE eeTimingsID WHEN 11 THEN GetDate() ELSE CASE HireDateUseFlag WHEN 1 THEN AdjustedHireDate ELSE HireDate END END,
		ProductStartAppFlag,ProductTerminationAppFlag,ProductStartDate,ProductTerminationDate,GrandFatherProductFlag,
		ProductPlanEndDate,BaseDateForProductAvailibilityID,ProductAvailibilityYears,ProductPlanStartDate,HireDate,AdjustedHireDate,
		SalaryEligibilityFlag, SalaryMinCheckFlag, SalaryMaxCheckFlag, SalaryEligibilityMinAmount,
		SalaryEligibilityMinProcessFlag, SalaryEligibilityMaxAmount, SalaryEligibilityMaxProcessFlag,
		CASE SalaryTypesID
			WHEN 1 THEN isnull(Salary1Value,0.0)
			WHEN 2 THEN isnull(Salary2Value,0.0)
			WHEN 3 THEN isnull(Salary3Value,0.0)
			WHEN 4 THEN isnull(Salary4Value,0.0)
			WHEN 5 THEN isnull(Salary5Value,0.0)
			WHEN 6 THEN isnull(Salary6Value,0.0)
			WHEN 7 THEN isnull(Salary7Value,0.0)
			ELSE 0 
		END, 
		nyp.ProductName,nyp.eeProductTypeID,nyp.ProductOrder,nyp.DependentFlag,nyp.BeneficiaryFlag,nyp.TaxBasis,nyp.DependentCheckFlag,
		nyp.ProductLongName,nyp.TaxSelectionFlag,nyp.ProductCampusTypeFlag,nyp.BeneficiaryEmployeeFlag,nyp.ConfirmationPageFlag,nyp.Prorate,0, 1
FROM	Persons p
		INNER JOIN OESchedules oes ON p.EmployersID = oes.EmployersID 
			AND p.eeClassID = oes.eeClassID 
			AND p.EmployersLocationID = oes.EmployersLocationID
		INNER JOIN OEScheduleProducts oesp ON oes.OESchedulesID = oesp.OESchedulesID
		INNER JOIN NextYearEmployersWaitingRule nyewr ON p.EmployersID = nyewr.EmployersID AND oesp.ProductsID = nyewr.ProductID
		INNER JOIN eeWaitingRules ee ON nyewr.EffectiveWaitingRuleID = ee.eeWaitingRulesID
		INNER JOIN NextYearProducts nyp ON oesp.ProductsID = nyp.ProductsID
		INNER JOIN NextYearSalaries nys ON p.PersonsID = nys.PersonsID
		LEFT OUTER JOIN PersonProductEligibility ppe ON p.PersonsID = ppe.PersonsID AND nyp.ProductsID = ppe.ProductsID
WHERE	p.PersonsID = CASE WHEN @PersonsID IS NULL THEN p.PersonsID ELSE @PersonsID END
		and nyewr.eeEventID = 2
		and p.eeClassID BETWEEN RangeClassIDFrom AND RangeClassIDTo
		and LastTerminationDate IS NULL
		and ppe.PersonsID IS NULL
		and oes.EndDate > getdate()

UPDATE	#tmpEligibility SET CalculatedDate = @EventDate WHERE @EventDate > CalculatedDate
UPDATE	#tmpEligibility SET CalculatedDate = dateadd(day,NbofDays -1,CalculatedDate) WHERE NbOfDays > 0
UPDATE	#tmpEligibility SET CalculatedDate = dateadd(month,Nbofmonths,CalculatedDate) WHERE NbOfMonths > 0
UPDATE	#tmpEligibility SET eeTimingsID = 1 WHERE eeTimingsID = 11 AND NbOfMonths = 0 AND NbOfDays = 0  
UPDATE	#tmpEligibility SET eeTimingsID = 3 WHERE eeTimingsID = 11  
UPDATE	#tmpEligibility SET eeTimingsID = CASE datepart(dd,CalculatedDate) WHEN 1 THEN 1 ELSE 2 END WHERE	eeTimingsID = 9  
UPDATE	#tmpEligibility SET eeTimingsID = 2 WHERE eeTimingsID = 8 AND datepart(dd,CalculatedDate) BETWEEN 1 AND 16
UPDATE	#tmpEligibility SET eeTimingsID = 2, CalculatedDate = dateadd(month,1,CalculatedDate) WHERE eeTimingsID = 8
UPDATE	#tmpEligibility SET eeTimingsID = 3 WHERE eeTimingsID = 16 AND datepart(dd,CalculatedDate) BETWEEN 1 AND 16
UPDATE	#tmpEligibility SET eeTimingsID = 5 WHERE eeTimingsID = 16

UPDATE	#tmpEligibility SET EffectiveDate = CalculatedDate WHERE eeTimingsID = 1

UPDATE	#tmpEligibility 
SET		EffectiveDate = dateadd(yy,1,convert(smalldatetime, str(1) + '/1/' + str(datepart(yyyy, CalculatedDate)),101)) 
WHERE	eeTimingsID = 2 AND datepart(mm, CalculatedDate) = 12

UPDATE	#tmpEligibility 
SET		EffectiveDate = convert(smalldatetime, str(datepart(mm, CalculatedDate) + 1) + '/1/' + str(datepart(yyyy, CalculatedDate)),101) 
WHERE	eeTimingsID = 2 AND datepart(mm, CalculatedDate) != 12

UPDATE	#tmpEligibility 
SET		EffectiveDate = convert(smalldatetime, str(datepart(mm, CalculatedDate)) + '/1/' + str(datepart(yyyy, CalculatedDate)),101) 
WHERE	eeTimingsID = 3

UPDATE	#tmpEligibility 
SET		EffectiveDate = 
			CASE datepart(mm, CalculatedDate)
				WHEN 12 THEN DateAdd(yy,1,dateAdd(dd, -1, convert(smalldatetime, str(2) + '/1/' + str(datepart(yyyy, CalculatedDate)),101))) 
				WHEN 11 THEN dateAdd(dd, -1, dateadd(yy,1,convert(smalldatetime, str(1) + '/1/' + str(datepart(yyyy, CalculatedDate)),101)))
				ELSE dateAdd(dd, -1, convert(smalldatetime, str(datepart(mm, CalculatedDate) + 2) + '/1/' + str(datepart(yyyy, CalculatedDate)),101))
			END
WHERE	eeTimingsID = 4

UPDATE	#tmpEligibility 
SET		EffectiveDate = 
			CASE datepart(mm, CalculatedDate)
				WHEN 12 THEN dateAdd(dd, -1, dateadd(yy,1,convert(smalldatetime, str(1) + '/1/' + str(datepart(yyyy, CalculatedDate)),101)))
				ELSE dateAdd(dd,-1,convert(smalldatetime, str(datepart(mm, CalculatedDate) + 1) + '/1/' + str(datepart(yyyy, CalculatedDate)),101))
			END
WHERE	eeTimingsID = 5 

UPDATE	#tmpEligibility 
SET		EffectiveDate = 
			CASE datepart(mm, CalculatedDate)
				WHEN 1 THEN convert(smalldatetime, '4/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 2 THEN convert(smalldatetime, '4/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 3 THEN convert(smalldatetime, '4/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 4 THEN convert(smalldatetime, '7/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 5 THEN convert(smalldatetime, '7/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 6 THEN convert(smalldatetime, '7/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 7 THEN convert(smalldatetime, '10/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 8 THEN convert(smalldatetime, '10/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 9 THEN convert(smalldatetime, '10/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 10 THEN convert(smalldatetime, '1/1/' + str(datepart(yyyy, CalculatedDate)+1)) 
				WHEN 11 THEN convert(smalldatetime, '1/1/' + str(datepart(yyyy, CalculatedDate)+1)) 
				WHEN 12 THEN convert(smalldatetime, '1/1/' + str(datepart(yyyy, CalculatedDate)+1)) 
			END
WHERE	eeTimingsID = 6 

UPDATE	#tmpEligibility 
SET		EffectiveDate = 
			CASE datepart(mm, CalculatedDate)
				WHEN 1 THEN convert(smalldatetime, '2/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 2 THEN convert(smalldatetime, '4/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 3 THEN convert(smalldatetime, '4/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 4 THEN convert(smalldatetime, '6/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 5 THEN convert(smalldatetime, '6/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 6 THEN convert(smalldatetime, '8/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 7 THEN convert(smalldatetime, '8/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 8 THEN convert(smalldatetime, '10/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 9 THEN convert(smalldatetime, '10/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 10 THEN convert(smalldatetime, '12/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 11 THEN convert(smalldatetime, '12/1/' + str(datepart(yyyy, CalculatedDate))) 
				WHEN 12 THEN convert(smalldatetime, '2/1/' + str(datepart(yyyy, CalculatedDate)+1)) 
			END
WHERE	eeTimingsID = 7 

UPDATE	#tmpEligibility 
SET		EffectiveDate = 
			CASE eeEvaluationID
				WHEN 1 THEN convert(smalldatetime, str(AsOfMonth) + '/' + str(AsOfDay) + '/' + str(datepart(yyyy, CalculatedDate)))
				WHEN 2 THEN convert(smalldatetime, str(AsOfMonth) + '/' + str(AsOfDay) + '/' + str(datepart(yyyy, CalculatedDate)+1))
			END
WHERE	eeTimingsID = 10 

UPDATE	#tmpEligibility SET EffectiveDate = dateadd(day, -1, CalculatedDate) WHERE	eeTimingsID = 12

UPDATE	#tmpEligibility
SET		EffectiveDate = 
			CASE 
				WHEN datepart(month,CalculatedDate) >= 12 THEN dateadd(day,-1,'1/1/'+ltrim(datepart(year,dateadd(year,1,CalculatedDate)))+'')
				ELSE dateadd(day,-1,''+ltrim(datepart(month,dateadd(month,1,CalculatedDate)))+'/1/'+ltrim(datepart(year,CalculatedDate))+'')
			END
WHERE	eeTimingsID = 13 AND datepart(day,CalculatedDate) != 1

UPDATE	#tmpEligibility SET EffectiveDate = dateadd(day,-1,CalculatedDate) WHERE eeTimingsID = 13 AND datepart(day,CalculatedDate) = 1

UPDATE	#tmpEligibility 
SET		EffectiveDate = 
			CASE datepart(day, CalculatedDate)
				WHEN 1 THEN	CASE datepart(mm, CalculatedDate)
								WHEN 12 THEN convert(smalldatetime, '1/1/'+ str(datepart(yyyy, CalculatedDate)+1),101)
								WHEN 13 THEN convert(smalldatetime, '2/1/'+ str(datepart(yyyy, CalculatedDate)+1),101)
								ELSE convert(smalldatetime, str(datepart(mm, CalculatedDate) + 1) + '/1/' + str(datepart(yyyy, CalculatedDate)),101)
							END
				ELSE	CASE datepart(mm, CalculatedDate)
							WHEN 11 THEN convert(smalldatetime, '1/1/'+ str(datepart(yyyy, CalculatedDate)+1),101)
							WHEN 12 THEN convert(smalldatetime, '2/1/'+ str(datepart(yyyy, CalculatedDate)+1),101)
							ELSE convert(smalldatetime, str(datepart(mm, CalculatedDate) + 2) + '/1/' + str(datepart(yyyy, CalculatedDate)),101)
						END
			END
WHERE	eeTimingsID = 14

UPDATE	#tmpEligibility 
SET		EffectiveDate = 
			CASE datepart(qq,CalculatedDate)
				WHEN 1 THEN convert(smalldatetime, '3/31/'+ str(datepart(yyyy, CalculatedDate)),101)
				WHEN 2 THEN convert(smalldatetime, '6/30/'+ str(datepart(yyyy, CalculatedDate)),101)
				WHEN 3 THEN convert(smalldatetime, '9/30/'+ str(datepart(yyyy, CalculatedDate)),101)
				WHEN 4 THEN convert(smalldatetime, '12/31/'+ str(datepart(yyyy, CalculatedDate)),101)
			END
WHERE	eeTimingsID = 15

UPDATE	#tmpEligibility SET EffectiveDate = ProductPlanStartDate WHERE ProductPlanStartDate > EffectiveDate

UPDATE	#tmpEligibility SET Eligible = 0
WHERE	BaseDateForProductAvailibilityID > 0
		AND dateDiff(Day,dateAdd(month,ProductAvailibilityYears,CASE BaseDateForProductAvailibilityID 
																	WHEN 1 THEN HireDate 
																	ELSE AdjustedHireDate 
																END),getdate()) < 0
		AND Eligible = 1

UPDATE	#tmpEligibility SET Eligible = 0
WHERE	ProductPlanEndDate IS NOT NULL
		AND	datediff(day, ProductPlanEndDate , getdate()) > 0 
		AND Eligible = 1

UPDATE	#tmpEligibility SET Eligible = 0
WHERE	ProductStartAppFlag = 1
		AND (	ProductStartDate > EffectiveDate 
				OR (ProductStartDate <= EffectiveDate AND (ProductPlanStartDate IS NOT NULL OR ProductPlanStartDate > EffectiveDate)))
		AND Eligible = 1

UPDATE	t SET Result = 1, t.OptionsID = pc.OptionsID
FROM	EventPersonCoverage pc
		INNER JOIN #tmpEligibility t ON pc.PersonsID = t.PersonsID AND pc.ProductsID = t.ProductsID
WHERE	(CoverageEndDate IS NULL OR DATEDIFF(DAY, EffectiveDate, CoverageEndDate) > 0)
		AND Eligible = 1

UPDATE	t SET Result = 1, t.OptionsID = pc.OptionsID
FROM	AppPersonCoverage pc
		INNER JOIN #tmpEligibility t ON pc.PersonsID = t.PersonsID AND pc.ProductsID = t.ProductsID
WHERE	(CoverageEndDate IS NULL OR DATEDIFF(DAY, EffectiveDate, CoverageEndDate) > 0)
		AND Eligible = 1
		AND Result = 0

UPDATE	t SET Result = 1, t.OptionsID = pc.OptionsID
FROM	PersonCoverage pc
		INNER JOIN #tmpEligibility t ON pc.PersonsID = t.PersonsID AND pc.ProductsID = t.ProductsID
WHERE	(CoverageEndDate IS NULL OR DATEDIFF(DAY, EffectiveDate, CoverageEndDate) > 0)
		AND Eligible = 1
		AND Result = 0

UPDATE	tE SET Eligible = 0
FROM	#tmpEligibility tE
		INNER JOIN Options o ON tE.OptionsID = o.OptionsID
WHERE	ProductTerminationAppFlag = 1
		AND OptOutFlag = 0
		AND Result = 0
		AND GrandFatherProductFlag = 1
		AND Eligible = 1

UPDATE	#tmpEligibility SET Eligible = 0
WHERE	ProductTerminationAppFlag = 1
		AND ProductTerminationDate <= EffectiveDate
		AND GrandFatherProductFlag != 1
		AND Eligible = 1

UPDATE	#tmpEligibility
SET		Eligible = 0
WHERE	Eligible = 1
		AND SalaryEligibilityFlag = 1
		AND SalaryMinCheckFlag = 1
		AND (	(SalaryEligibilityMinProcessFlag = 1 AND SalaryValue >= SalaryEligibilityMinAmount)
			OR	(SalaryEligibilityMinProcessFlag = 2 AND SalaryValue <= SalaryEligibilityMinAmount)
			OR	(SalaryEligibilityMinProcessFlag = 3 AND SalaryValue < SalaryEligibilityMinAmount)
			OR	(SalaryEligibilityMinProcessFlag = 4 AND SalaryValue > SalaryEligibilityMinAmount)
			OR	(SalaryEligibilityMinProcessFlag = 5 AND SalaryValue != SalaryEligibilityMinAmount)
			OR	(SalaryEligibilityMinProcessFlag = 6 AND SalaryValue = SalaryEligibilityMinAmount)
			)

UPDATE	#tmpEligibility
SET		Eligible = 0
WHERE	Eligible = 1
		AND SalaryEligibilityFlag = 1
		AND SalaryMaxCheckFlag = 1
		AND (	(SalaryEligibilityMaxProcessFlag = 1 AND SalaryValue >= SalaryEligibilityMaxAmount)
			OR	(SalaryEligibilityMaxProcessFlag = 2 AND SalaryValue <= SalaryEligibilityMaxAmount)
			OR	(SalaryEligibilityMaxProcessFlag = 3 AND SalaryValue < SalaryEligibilityMaxAmount)
			OR	(SalaryEligibilityMaxProcessFlag = 4 AND SalaryValue > SalaryEligibilityMaxAmount)
			OR	(SalaryEligibilityMaxProcessFlag = 5 AND SalaryValue != SalaryEligibilityMaxAmount)
			OR	(SalaryEligibilityMaxProcessFlag = 6 AND SalaryValue = SalaryEligibilityMaxAmount)
			)	

INSERT	INTO PersonProductEligibility (PersonsID,eeEventsID,ProductsID,RecordFlag,ProductName,eeProductTypeID,ProductOrder,DependentFlag,
				BeneficiaryFlag,TaxBasis,DependentCheckFlag,ProductLongName,TaxSelectionFlag,ProductCampusTypeFlag,BeneficiaryEmployeeFlag,
				ConfirmationPageFlag,Prorate,Result,IsEligible,RecordDateTime,EffectiveDate)
SELECT	PersonsID,2,ProductsID,1,ProductName,eeProductTypeID,ProductOrder,DependentFlag,BeneficiaryFlag,TaxBasis,DependentCheckFlag,
		ProductLongName,TaxSelectionFlag,ProductCampusTypeFlag,BeneficiaryEmployeeFlag, ConfirmationPageFlag,Prorate,Result,1,getdate(),
		EffectiveDate
FROM	#tmpEligibility tE
WHERE	Eligible = 1

drop table #tmpEligibility

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

