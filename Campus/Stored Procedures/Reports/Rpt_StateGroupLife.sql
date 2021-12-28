SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		Not EnrolledR eport
CAMPUS VERSION:	1 .0(Last revised on 7/19/02)
DATE CREATED:	[2/21/02] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Summarize by state of residence	the cost of contributory and non-contributory Group Life volume
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/19/2002	Jchospail	version 4.5; Added EmployersID and GroupID parameters to the stored procedure. 
				OrgField Values come from PersonOrgValue instead of Persons table. 
				The Salary now comes from the PersonSalaryValue table instead of persons table
8/7/2002	Jchospail	LEFT JOIN with PersonOrgValue and PersonSalaryValue tables and again LEFT JOIN with orgvalue table 
4/11/2003	sdarisipudi	Modified for Ver5.0; Changed 'Accounting Code' to 'Accounting Codes'
1/14/2004	sdarisipudi	Rates changed for 2004 #5735 updated rates per monthly
6/14/2004	cknight		Ver 1.4 Remove the selection on orgfield3(account code)
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_StateGroupLife 
(@RunDate DateTime, @AdministrationID int,@EmployersID int, @GroupID int) 

AS 

--Declare @RunDate DateTime, @AdministrationID int,@EmployersID int, @GroupID int
--Select @RunDate = '6/15/2004', @AdministrationID = 40,@EmployersID = 4, @GroupID = 4
SET NOCOUNT ON 


IF @RunDate IS NULL SET @RunDate = GETDATE()


--  Employer Group Life Rates
CREATE TABLE #CostTable (MinAge int, MaxAge int, RatePer1000 Money)

INSERT INTO #CostTable Values (0, 29, 0.04)
INSERT INTO #CostTable Values (30,34, 0.04)
INSERT INTO #CostTable Values (35,39, 0.06)
INSERT INTO #CostTable Values (40,44, 0.07)
INSERT INTO #CostTable Values (45,49, 0.12)
INSERT INTO #CostTable Values (50,54, 0.19)
INSERT INTO #CostTable Values (55,59, 0.33)
INSERT INTO #CostTable Values (60,64, 0.52)
INSERT INTO #CostTable Values (65,69, 0.83)
INSERT INTO #CostTable Values (70,74, 1.52)
INSERT INTO #CostTable Values (75,79, 2.76)
INSERT INTO #CostTable Values (80,84, 4.57)
INSERT INTO #CostTable Values (85,89, 7.42)
INSERT INTO #CostTable Values (90,94, 38.57)
INSERT INTO #CostTable Values (95,99, 76.46)

CREATE TABLE #CalculateAge (PersonsID int, Age int, RatePer1000 Money)

INSERT INTO #CalculateAge
SELECT P.PersonsID,
CASE 	WHEN ((DATEPART(mm, P.DateOfBirth) > DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime)))) OR ((DATEPART(mm, P.DateOfBirth) = DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime))) AND (DATEPART(dd, P.DateOfBirth) > DATEPART(dd, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime))))
		THEN (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime) - 365) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
	ELSE (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime)) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
END,
(SELECT #CostTable.RatePer1000 FROM #CostTable WHERE (	CASE 	WHEN ((DATEPART(mm, P.DateOfBirth) > DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime)))) OR ((DATEPART(mm, P.DateOfBirth) = DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime))) AND (DATEPART(dd, P.DateOfBirth) > DATEPART(dd, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime))))
									THEN (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime) - 365) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
								ELSE (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime)) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
							END) BETWEEN #CostTable.MinAge AND #CostTable.MaxAge)
FROM 	Persons P 
	INNER JOIN EmployersLocation ON P.EmployersLocationID = EmployersLocation.EmployersLocationID
	INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
	AND P.EmployersID = @EmployersID -- restrict count to specific employer

-- Employee Group Life Rates
DELETE #CostTable -- Clean out employer Rates

INSERT INTO #CostTable Values (0, 29, 0.06)
INSERT INTO #CostTable Values (30,34, 0.07)
INSERT INTO #CostTable Values (35,39, 0.10)
INSERT INTO #CostTable Values (40,44, 0.11)
INSERT INTO #CostTable Values (45,49, 0.20)
INSERT INTO #CostTable Values (50,54, 0.34)
INSERT INTO #CostTable Values (55,59, 0.51)
INSERT INTO #CostTable Values (60,64, 0.68)
INSERT INTO #CostTable Values (65,69, 1.04)
INSERT INTO #CostTable Values (70,74, 1.06)
INSERT INTO #CostTable Values (75,99, 1.08)

CREATE TABLE #CalculateAgeEmployee (PersonsID int, Age int, RatePer1000 Money)

INSERT INTO #CalculateAgeEmployee
SELECT P.PersonsID,
CASE 	WHEN ((DATEPART(mm, P.DateOfBirth) > DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime)))) OR ((DATEPART(mm, P.DateOfBirth) = DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime))) AND (DATEPART(dd, P.DateOfBirth) > DATEPART(dd, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime))))
		THEN (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime) - 365) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
	ELSE (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime)) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
END,
(SELECT #CostTable.RatePer1000 FROM #CostTable WHERE (	CASE 	WHEN ((DATEPART(mm, P.DateOfBirth) > DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime)))) OR ((DATEPART(mm, P.DateOfBirth) = DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime))) AND (DATEPART(dd, P.DateOfBirth) > DATEPART(dd, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime))))
									THEN (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime) - 365) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
								ELSE (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR(4)) AS DateTime)) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
							END) BETWEEN #CostTable.MinAge AND #CostTable.MaxAge)
FROM 	Persons P 
	INNER JOIN EmployersLocation ON P.EmployersLocationID = EmployersLocation.EmployersLocationID
	INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
	AND P.EmployersID = @EmployersID -- restrict count to specific employer

SELECT 
		P.FirstName, P.LastName, 
		Products.ProductName,
		P.State,
		EmployersLocation.Name AS Location,
		PersonCoverage.PersonsCoverageID,  --  This field will be used to count the number of coverages

		(((CASE 	WHEN (PS.Salary2Value > 50000) THEN 50000
			ELSE (ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3)) -- This causes it to round up
		END)/ 1000) * #CalculateAge.RatePer1000) AS EmployerCost,

		(((Volume - (	CASE 	WHEN (PS.Salary2Value > 50000 AND Volume >= 50000) THEN 50000
					WHEN (ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3) <= Volume) THEN
						 ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3)  -- This causes it to round up
					ELSE Volume
				END))/ 1000) * #CalculateAgeEmployee.RatePer1000) AS EmployeeCost,

		(CASE 	WHEN (PS.Salary2Value > 50000) THEN 50000
			ELSE (ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3)) -- This causes it to round up
		END) AS NonContribVol,

		Volume - (	CASE 	WHEN (PS.Salary2Value > 50000 AND Volume >= 50000) THEN 50000
					WHEN (ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3) <= Volume) THEN
						 ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3)  -- This causes it to round up
					ELSE Volume
				END) AS ContribVol
FROM 		
		Persons P 
		INNER JOIN EmployersLocation ON P.EmployersLocationID = EmployersLocation.EmployersLocationID
 		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
		INNER JOIN #CalculateAge ON #CalculateAge.PersonsID = P.PersonsID
		INNER JOIN #CalculateAgeEmployee ON #CalculateAgeEmployee.PersonsID = P.PersonsID
		INNER JOIN PersonCoverage ON P.PersonsID = PersonCoverage.PersonsID
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID
		LEFT JOIN PersonSalaryValue PS ON P.PersonsID =PS.PersonsID
		INNER JOIN Options ON Options.OptionsID = PersonCoverage.OptionsID
WHERE
		EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PersonCoverage.CoverageEndDate IS NULL OR PersonCoverage.CoverageEndDate >= @RunDate)
		AND PersonCoverage.CoverageChangeDate <= @RunDate -- jchospail
		AND Products.EmployerKey = '13'  -- Product is Group Life
		AND P.EmployersID = @EmployersID -- restrict count to specific employer	
		AND Options.EmployerKey != '8'   -- exclude the decline option
ORDER BY 	
		P.State,
	 	Location

Drop Table #CostTable
Drop Table #CalculateAge
Drop Table #CalculateAgeEmployee

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

