Select	'Current Active Coverage'

/*
SELECT	'All Employers' as [Employer Name],
		SUM([PayPeriodCostPre]) as PayPeriodCostPre, 
		SUM([PayPeriodCostPost]) as PayPeriodCostPost, 
		SUM([MonthlyCostPre]) as MonthlyCostPre, 
		SUM([MonthlyCostPost]) as MonthlyCostPost, 
		SUM([MonthlyPremium]) as MonthlyPremium
FROM 	[PersonCoverage] PC
		INNER JOIN Options O 
			ON PC.OptionsID = O.OptionsID
WHERE	O.CarriersID = 17
AND		O.OptOutFlag = 0
AND		PC.CoverageEndDate IS NULL
*/

SELECT	E.Name as [Employer Name],
		PROD.ProductName,
		PROD.EmployerKey as ProdutBAFFCode,
		SUM([PayPeriodCostPre]) as PayPeriodCostPre, 
		SUM([PayPeriodCostPost]) as PayPeriodCostPost, 
		SUM([MonthlyCostPre]) as MonthlyCostPre, 
		SUM([MonthlyCostPost]) as MonthlyCostPost, 
		SUM([MonthlyPremium]) as MonthlyPremium
FROM 	[PersonCoverage] PC
		INNER JOIN Products PROD
			ON PC.ProductsID = PROD.ProductsID
		INNER JOIN Options O 
			ON PC.OptionsID = O.OptionsID
		INNER JOIN Employers E
			ON E.EmployersID = PC.EmployersID
WHERE	O.CarriersID = 17
AND		O.OptOutFlag = 0
AND		PC.CoverageEndDate IS NULL
Group by 
		E.Name,
		PROD.ProductName,
		PROD.EmployerKey
ORDER BY 
		E.Name,
		PROD.ProductName,
		PROD.EmployerKey
		

Select	'Pending QLE Active Coverage'

SELECT	E.Name as [Employer Name],
		PROD.ProductName,
		SUM([PayPeriodCostPre]) as PayPeriodCostPre, 
		SUM([PayPeriodCostPost]) as PayPeriodCostPost, 
		SUM([MonthlyCostPre]) as MonthlyCostPre, 
		SUM([MonthlyCostPost]) as MonthlyCostPost, 
		SUM([MonthlyPremium]) as MonthlyPremium
FROM 	[AppPersonCoverage] PC
		INNER JOIN Products PROD
			ON PC.ProductsID = PROD.ProductsID
		INNER JOIN Options O 
			ON PC.OptionsID = O.OptionsID
		INNER JOIN Employers E
			ON E.EmployersID = PC.EmployersID
WHERE	O.CarriersID = 17
AND		O.OptOutFlag = 0
AND		PC.CoverageEndDate IS NULL
Group by 
		E.Name,
		PROD.ProductName
ORDER BY 
		E.Name,
		PROD.ProductName

Select	'Pending EOI Active Coverage'

SELECT	E.Name as [Employer Name],
		PROD.ProductName,
		SUM([PayPeriodCostPre]) as PayPeriodCostPre, 
		SUM([PayPeriodCostPost]) as PayPeriodCostPost, 
		SUM([MonthlyCostPre]) as MonthlyCostPre, 
		SUM([MonthlyCostPost]) as MonthlyCostPost, 
		SUM([MonthlyPremium]) as MonthlyPremium
FROM 	[PendingPersCoverage] PC
		INNER JOIN Products PROD
			ON PC.ProductsID = PROD.ProductsID
		INNER JOIN Options O 
			ON PC.OptionsID = O.OptionsID
		INNER JOIN Employers E
			ON E.EmployersID = PC.EmployersID
WHERE	O.CarriersID = 17
AND		O.OptOutFlag = 0
AND		PC.CoverageEndDate IS NULL
Group by 
		E.Name,
		PROD.ProductName
ORDER BY 
		E.Name,
		PROD.ProductName

