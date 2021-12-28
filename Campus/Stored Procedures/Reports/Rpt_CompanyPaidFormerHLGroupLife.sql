if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_CompanyPaidFormerHLGroupLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_CompanyPaidFormerHLGroupLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		Rpt_CompanyPaidFormerHLGroupLife
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[12/7/01] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Select group of former H.L. retirees who have their retirement Group Life paid for by the Company.  Summarize 
		by 5 year age brackets, sum group life value, cost based on age and volume and count for each age group  		
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/19/2002	Jchospail	Incorporate changes for version 4.5, Added EmployersID and GroupID parameters to the stored procedure.
9/5/2003	pphillips	TTWEB #4918 Added classes "Retirees EA before 1987", "Retirees EO 1/1/87-1/31/92 and AO '87-93", 
				and "Retirees EO 2/1/92-94 and AO '94". Added sort on class 
10/01/2003	sdarisipudi	fee changed according to the following request #5050; (Note: Changes are for next year**)
	age	rate
From:	55-59	 $0.46 ; 60-64	 $0.69 ; 65-69	 $1.04 ; 70-74	 $1.90 ; 75-79	 $3.33 ; 80-84	 $5.62 ; 85-89	 $8.92 ; 90-94	 $46.43 ; 95-99	 $92.05;
To:	<30	 $0.04 ; 30-34	 $0.04 ; 35-39	 $0.06 ; 40-44	 $0.07 ; 45-49	 $0.12 ; 50-54	 $0.19 ; 
	55-59	 $0.33 ; 60-64	 $0.52 ; 65-69	 $0.83 ; 70-74	 $1.52 ; 75-79	 $2.76 ; 80-84	 $4.57 ; 85-89	 $7.42 ; 90-94	 $38.57 ; 95-99	 $76.46;
4/6/2004	cknight		new rate fee - see below - The rates didn't change, but below 55 was not in the logic below
		< 30    $0.04	30 - 34 $0.04	35 - 39 $0.06	40 - 44 $0.07	45 - 49 $0.12	50 - 54 $0.19   
		55 - 59 $0.33 	60 - 64 $0.52   65 - 69 $0.83   70 - 74 $1.52   75 - 79 $2.76   80 - 84 $4.57   
		85 - 89 $7.42   90 - 94 $38.57  95 - 99 $76.46  

***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_CompanyPaidFormerHLGroupLife (@AdministrationID int, @RunDate DateTime, @EmployersID int, @GroupID int) 

AS

IF @RunDate IS NULL SET @RunDate = GETDATE()

SET NOCOUNT ON

--  This table stores the "Group Life Employer Rate"
CREATE TABLE #CostTable (MinMaxAge VarChar(7), RatePer1000 Money)

INSERT INTO 	#CostTable Values ('<30', 0.04)
INSERT INTO 	#CostTable Values ('30-34', 0.04)
INSERT INTO 	#CostTable Values ('35-39', 0.06)
INSERT INTO 	#CostTable Values ('40-44', 0.07)
INSERT INTO 	#CostTable Values ('45-49', 0.12)
INSERT INTO 	#CostTable Values ('50-54', 0.19)
INSERT INTO 	#CostTable Values ('55-59', 0.33)
INSERT INTO 	#CostTable Values ('60-64', 0.52)
INSERT INTO 	#CostTable Values ('65-69', 0.83)
INSERT INTO 	#CostTable Values ('70-74', 1.52)
INSERT INTO 	#CostTable Values ('75-79', 2.76)
INSERT INTO 	#CostTable Values ('80-84', 4.57)
INSERT INTO 	#CostTable Values ('85-89', 7.42)
INSERT INTO 	#CostTable Values ('90-94', 38.57)
INSERT INTO 	#CostTable Values ('95-99', 76.46)


CREATE TABLE #CalculateAge (SSN VarChar(11), Age int)

INSERT INTO 	#CalculateAge
SELECT 	P.SSN,

	CASE WHEN ((DATEPART(mm, P.DateOfBirth) > DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime)))) OR ((DATEPART(mm, P.DateOfBirth) = DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime))) AND (DATEPART(dd, P.DateOfBirth) > DATEPART(dd, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime))))
			THEN (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime) - 365) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
				ELSE (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime)) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
		END 

FROM
		Persons P INNER JOIN EmployersLocation ON P.EmployersLocationID = EmployersLocation.EmployersLocationID
             		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Classes ON Classes.eeClassID = P.eeClassID  AND Classes.EmployersID = P.EmployersID
		INNER JOIN PersonCoverage ON PersonCoverage.PersonsID = P.PersonsID
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID
		INNER JOIN Options ON Options.OptionsID = PersonCoverage.OptionsID AND Options.EmployersID = PersonCoverage.EmployersID

WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PersonCoverage.CoverageEndDate IS NULL OR PersonCoverage.CoverageEndDate >= @RunDate)
		AND PersonCoverage.CoverageChangeDate <= @RunDate --jchospail 5/14/2002
		AND Products.EmployerKey = '23'  --  Product is "Retiree Group Life"
		AND Options.OptOutFlag <> 1 -- Option is not "No Coverage"
		AND Classes.EmployerKey IN (17,18,10,11,12) -- "Former Home Life Employees with Free Grp. Life" or "Former Home Life Employees with Free Grp. Life" or "Retirees EA before 1987" or "Retirees EO 1/1/87-1/31/92 and AO '87-93", or "Retirees EO 2/1/92-94 and AO '94"
		AND CASE WHEN ((DATEPART(mm, P.DateOfBirth) > DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime)))) OR ((DATEPART(mm, P.DateOfBirth) = DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime))) AND (DATEPART(dd, P.DateOfBirth) > DATEPART(dd, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime))))
			THEN (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime) - 365) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
				ELSE (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar) AS DateTime)) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
		END BETWEEN 55 AND 99  -- Person's age is within required age range
		AND P.EmployersID = @EmployersID -- restrict count to specific employer



--  This table stores each person's SSN whose data fits the required criteria and assigns them to their corresponding age group
CREATE TABLE #AgeGroup (SSN VarChar(11), AgeGroup VarChar(7))

INSERT INTO 	#AgeGroup
SELECT 	P.SSN,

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
			WHEN #CalculateAge.Age BETWEEN 75 AND 79 THEN '75-79'
			WHEN #CalculateAge.Age BETWEEN 80 AND 84 THEN '80-84'
			WHEN #CalculateAge.Age BETWEEN 85 AND 89 THEN '85-89'
			WHEN #CalculateAge.Age BETWEEN 90 AND 94 THEN '90-94'
			WHEN #CalculateAge.Age BETWEEN 95 AND 99 THEN '95-99'
		END

FROM 		Persons P 
		INNER JOIN #CalculateAge ON #CalculateAge.SSN = P.SSN
    

DROP TABLE #CalculateAge



SELECT 	DISTINCT EmployersLocation.EmployerKey,
		#AgeGroup.AgeGroup,
		SUM(PersonCoverage.Volume) AS GroupLifeVolume,
		SUM(PersonCoverage.Volume * #CostTable.RatePer1000)/1000 AS Cost,  --  Rate per 1000
		COUNT(PersonCoverage.PersonsCoverageID) AS CoverageCount,
		Classes.ClassName -- Added to accomodate sort by class

FROM 		Persons P INNER JOIN EmployersLocation ON P.EmployersLocationID = EmployersLocation.EmployersLocationID
             		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
		INNER JOIN #AgeGroup ON #AgeGroup.SSN = P.SSN
		INNER JOIN Classes ON Classes.eeClassID = P.eeClassID  AND Classes.EmployersID = P.EmployersID
		INNER JOIN PersonCoverage ON PersonCoverage.PersonsID = P.PersonsID
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID
		INNER JOIN Options ON Options.OptionsID = PersonCoverage.OptionsID AND Options.EmployersID = PersonCoverage.EmployersID
		INNER JOIN #CostTable ON #CostTable.MinMaxAge = #AgeGroup.AgeGroup
WHERE 	
		EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PersonCoverage.CoverageEndDate IS NULL OR PersonCoverage.CoverageEndDate >= @RunDate)
		AND PersonCoverage.CoverageChangeDate <= @RunDate --jchospail 5/14/2002
			AND Products.EmployerKey = '23'  --  Product is "Retiree Group Life"
		AND Options.OptOutFlag <> 1 -- Option is not "No Coverage"
		AND Classes.EmployerKey IN (17,18,10,11,12) -- "Former Home Life Employees with Free Grp. Life" or "Former Home Life Employees with Free Grp. Life" or "Retirees EA before 1987" or "Retirees EO 1/1/87-1/31/92 and AO '87-93", or "Retirees EO 2/1/92-94 and AO '94"
		AND P.EmployersID = @EmployersID -- restrict count to specific employer
GROUP BY 	
		EmployersLocation.EmployerKey,
		Classes.ClassName,
		#AgeGroup.AgeGroup
ORDER BY 	
		EmployersLocation.EmployerKey,
		Classes.ClassName,
		#AgeGroup.AgeGroup

SET NOCOUNT OFF

DROP TABLE	#CostTable
DROP TABLE 	#AgeGroup

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

