if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_Contributory]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_Contributory]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO




/**************************************************************************************************
FOR:		Rpt_Contributory
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[2/21/02] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Summarize by state of residence	the cost of contributory and non-contributory Group Life volume
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/19/2002	Jchospail	Incorporate changes for version 4.5Added EmployersID and GroupID parameters to the stored procedure. 
				OrgField Values come from PersonOrgValue instead of Persons table.Salary2 comes from PersonSalaryValue table instead of persons
8/7/2002	Jchospail	LEFT JOIN with PersonOrgValue and PersonSalaryValue tables and again LEFT JOIN with orgvalue table 
8/8/2002	Jchospail	ttweb 2168 
8/21/2002	Jchospail	ttweb 2221
4/23/2003	sdarisipudi	Changed to V5.0
10/01/2003	sdarisipudi	fee changed according to the following request #5049; (Note: Changes are for next year**)
	age	rate
From:	<30	 $0.06 ; 30-34	 $0.07 ; 35-39	 $0.08 ; 40-44	 $0.10 ; 45-49	 $0.18 ; 50-54	 $0.27 ; 55-59	 $0.46 ; 60-64	 $0.69 ; 65-69	 $1.04 ; 70-74	 $1.90 ; 75-79	 $3.33 ; 80-84	 $5.62 ; 85-89	 $8.92 ; 90-94	 $46.43 ; 95-99	 $92.05;
To:	<30	 $0.04 ; 30-34	 $0.04 ; 35-39	 $0.06 ; 40-44	 $0.07 ; 45-49	 $0.12 ; 50-54	 $0.19 ; 55-59	 $0.33 ; 60-64	 $0.52 ; 65-69	 $0.83 ; 70-74	 $1.52 ; 75-79	 $2.76 ; 80-84	 $4.57 ; 85-89	 $7.42 ; 90-94	 $38.57 ; 95-99	 $76.46;

6/15/2004	cknight		Ver 1.7 Change selected  options and classes .
            			Change volume calculation logic
            			Change sorting/grouping to sort by Class not Accounting Code

***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_Contributory 
(@AdministrationID int, @RunDate DateTime, @EmployersID int, @GroupId int)

AS

--Declare @AdministrationID int, @RunDate DateTime, @EmployersID int, @GroupId int
--Select @AdministrationID = 40, @RunDate = '6/15/2004', @EmployersID = 4, @GroupId = 4

IF @RunDate IS NULL SET @RunDate = GETDATE()

SET NOCOUNT ON

--  This table stores the "Group Life Employee Rate"
CREATE TABLE #CostTable (MinMaxAge VarChar(7), RatePer1000 Money)
INSERT INTO #CostTable Values ('<30', 0.06)
INSERT INTO #CostTable Values ('30-34', 0.07)
INSERT INTO #CostTable Values ('35-39', 0.10)
INSERT INTO #CostTable Values ('40-44', 0.11)
INSERT INTO #CostTable Values ('45-49', 0.20)
INSERT INTO #CostTable Values ('50-54', 0.34)
INSERT INTO #CostTable Values ('55-59', 0.51)
INSERT INTO #CostTable Values ('60-64', 0.68)
INSERT INTO #CostTable Values ('65-69', 1.04)
INSERT INTO #CostTable Values ('70-74', 1.06)
INSERT INTO #CostTable Values ('75-99', 1.08)

--  This table stores the "Retiree Group Life EA '95-'96 1x Rate"
CREATE TABLE #CostTable4 (MinMaxAge VarChar(7), RatePer1000 Money)
INSERT INTO #CostTable4 Values ('<30', 0.65)
INSERT INTO #CostTable4 Values ('30-34', 0.65)
INSERT INTO #CostTable4 Values ('35-39', 0.65)
INSERT INTO #CostTable4 Values ('40-44', 0.65)
INSERT INTO #CostTable4 Values ('45-49', 0.65)
INSERT INTO #CostTable4 Values ('50-54', 0.65)
INSERT INTO #CostTable4 Values ('55-59', 0.65)
INSERT INTO #CostTable4 Values ('60-64', 0.65)
INSERT INTO #CostTable4 Values ('65-69', 0.75)
INSERT INTO #CostTable4 Values ('70-74', 0.75)
INSERT INTO #CostTable4 Values ('75-99', 0.75)

--  This table stores the "Retiree Group Life EA '97-'98 1x Rate"
CREATE TABLE #CostTable5 (MinMaxAge VarChar(7), RatePer1000 Money)
INSERT INTO #CostTable5 Values ('<30', 0.68)
INSERT INTO #CostTable5 Values ('30-34', 0.68)
INSERT INTO #CostTable5 Values ('35-39', 0.68)
INSERT INTO #CostTable5 Values ('40-44', 0.68)
INSERT INTO #CostTable5 Values ('45-49', 0.68)
INSERT INTO #CostTable5 Values ('50-54', 0.68)
INSERT INTO #CostTable5 Values ('55-59', 0.68)
INSERT INTO #CostTable5 Values ('60-64', 0.68)
INSERT INTO #CostTable5 Values ('65-69', 0.96)
INSERT INTO #CostTable5 Values ('70-74', 0.96)
INSERT INTO #CostTable5 Values ('75-99', 0.96)

--  The following two queries will calculate the age of each person's SSN whose data fits the required criteria.  
CREATE TABLE #CalculateAge (SSN VarChar(11), Age int)

INSERT INTO #CalculateAge
SELECT	DISTINCT  P.SSN,
		CASE WHEN ((DATEPART(mm, P.DateOfBirth) > DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime)))) OR ((DATEPART(mm, P.DateOfBirth) = DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime))) AND (DATEPART(dd, P.DateOfBirth) > DATEPART(dd, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime))))
			THEN (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime) - 365) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
				ELSE (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime)) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
		END 

FROM Persons P 	INNER JOIN EmployersLocation ON P.EmployersLocationID = EmployersLocation.EmployersLocationID
           	INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Classes ON Classes.eeClassID = P.eeClassID  AND Classes.EmployersID = P.EmployersID
		INNER JOIN PersonCoverage ON PersonCoverage.PersonsID = P.PersonsID
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
		LEFT JOIN OrgFieldsValues ON OrgFieldsValues.OrgFieldID = PO.OrgField3ID
	
WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  		--  Only counts coverages in the locations that are accessible to the administrator
		AND     (PersonCoverage.CoverageChangeDate  <= @RunDate) -- jchospail 4/20/02 ttweb 1374
		AND 	(PersonCoverage.CoverageEndDate IS NULL 
			OR PersonCoverage.CoverageEndDate >= @RunDate) -- jchospail 4/29/2002
		AND 	Products.EmployerKey IN ('13','23')	--  Product is "Group Life" or "Group Retiree Group Life"
		AND 	OrgFieldsValues.OrgFieldValue != 'COBRA'   --  Not "COBRA"
		AND 	OrgFieldsValues.EmployerKey != '7'  	--  Not "COBRA"
		AND 	CASE 	WHEN ((DATEPART(mm, P.DateOfBirth) > DATEPART(mm, GETDATE()))) OR ((DATEPART(mm, P.DateOfBirth) = DATEPART(mm, GETDATE())) AND (DATEPART(dd, P.DateOfBirth) > DATEPART(dd, GETDATE())))
					THEN (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, GETDATE() - 365) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
				ELSE (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, GETDATE()) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
			END <= 99 -- age range has increased
		AND	Classes.eeClassID IN (3,12,23,24,32,33,37,38,39,40,41,43,44,45)

--  This table stores each person's SSN whose data fits the required criteria and assigns them to their corresponding age group
CREATE TABLE #AgeGroup (SSN VarChar(11), AgeGroup VarChar(7))

INSERT INTO #AgeGroup
SELECT DISTINCT P.SSN,
		CASE 
			WHEN #CalculateAge.Age < 30 THEN '<30'
			WHEN #CalculateAge.Age BETWEEN 30 AND 34 THEN '30-34'
			WHEN #CalculateAge.Age BETWEEN 35 AND 39 THEN '35-39'
			WHEN #CalculateAge.Age BETWEEN 40 AND 44 THEN '40-44'
			WHEN #CalculateAge.Age BETWEEN 45 AND 49 THEN '45-49'
			WHEN #CalculateAge.Age BETWEEN 50 AND 54 THEN '50-54'
		 	WHEN #CalculateAge.Age BETWEEN 55 AND 59 THEN '55-59'
			WHEN #CalculateAge.Age BETWEEN 60 AND 64 THEN '60-64'
			WHEN #CalculateAge.Age BETWEEN 65 AND 69 THEN '65-69'
			WHEN #CalculateAge.Age BETWEEN 70 AND 74 THEN '70-74'
			WHEN #CalculateAge.Age BETWEEN 75 AND 99 THEN '75-99'
		END 
FROM Persons P INNER JOIN #CalculateAge ON P.SSN = #CalculateAge.SSN

CREATE TABLE #TempGL(AccountGroup varchar(50),Age varchar(5),Volume money,Cost money)

INSERT INTO #TempGL
SELECT	EmployersLocation.Name + ' ' + ClassName AS AccountGroup,
	#AgeGroup.AgeGroup AS Age,
	
	CASE 	WHEN (Products.EmployerKey = '13') THEN
			Volume - (	CASE 	WHEN (PS.Salary2Value > 50000 AND Volume >= 50000) THEN 50000
						WHEN (ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3) <= Volume) THEN
						 	ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3)  -- This causes it to round up
						ELSE Volume
					END) 
		ELSE (IsNull(Volume,0))
	END AS TotalGroupLifeVolume,

	CASE	WHEN (Products.EmployerKey = '13') THEN
			(((Volume - (	CASE 	WHEN (PS.Salary2Value > 50000 AND Volume >= 50000) THEN 50000
						WHEN (ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3) <= Volume) THEN
						 ROUND(IsNull(PS.Salary2Value,0) + 499.99,-3)  -- This causes it to round up
						ELSE Volume
					END))/ 1000) * #CostTable.RatePer1000) 
		ELSE	CASE 	WHEN (Options.EmployerKey = '4') THEN
					(((IsNull(Volume,0)))/1000)* #CostTable4.RatePer1000
				WHEN (Options.EmployerKey = '5') THEN
					(((IsNull(Volume,0)))/1000)* #CostTable5.RatePer1000
				ELSE (((IsNull(Volume,0)))/1000)* #CostTable.RatePer1000
			END
	END AS Cost
FROM 		Persons 
		INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
             	INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		INNER JOIN #AgeGroup ON #AgeGroup.SSN = Persons.SSN
		INNER JOIN Classes ON Classes.eeClassID = Persons.eeClassID  AND Classes.EmployersID = Persons.EmployersID
		INNER JOIN PersonCoverage ON PersonCoverage.PersonsID = Persons.PersonsID
		INNER JOIN #CostTable ON #CostTable.MinMaxAge = #AgeGroup.AgeGroup
		INNER JOIN #CostTable4 ON #CostTable4.MinMaxAge = #AgeGroup.AgeGroup
		INNER JOIN #CostTable5 ON #CostTable5.MinMaxAge = #AgeGroup.AgeGroup
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID
		INNER JOIN Options ON Options.ProductsID = Products.ProductsID AND Options.OptionsID = PersonCoverage.OptionsID AND Options.EmployersID = PersonCoverage.EmployersID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID
		LEFT JOIN OrgFieldsValues ON OrgFieldsValues.OrgFieldID = PO.OrgField3ID
		LEFT JOIN PersonSalaryValue PS ON PS.PersonsID = Persons.PersonsID
WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PersonCoverage.CoverageEndDate IS NULL OR PersonCoverage.CoverageEndDate >= @RunDate)--jchospail 4/29/02
		AND PersonCoverage.CoverageChangeDate <= @RunDate --jchospail 4/29/2002
		AND ((Products.EmployerKey = '13' AND Options.EmployerKey IN ('1','2','3','4','5','6'))
		OR (Products.EmployerKey = '23' AND Options.EmployerKey IN ('4','5','6','7','8')))
		AND Volume > 0
ORDER BY 	AccountGroup,
		#AgeGroup.AgeGroup

SELECT AccountGroup,Age,SUM(Volume) AS TotalGroupLifeVolume,SUM(Cost) AS Cost,Count(*) AS CoverageCount
FROM #TempGL
GROUP BY AccountGroup,Age
ORDER BY AccountGroup,Age

SET NOCOUNT OFF

DROP TABLE #TempGL
DROP TABLE #CostTable
DROP TABLE #CostTable4
DROP TABLE #CostTable5
DROP TABLE #AgeGroup
DROP TABLE #CalculateAge

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
