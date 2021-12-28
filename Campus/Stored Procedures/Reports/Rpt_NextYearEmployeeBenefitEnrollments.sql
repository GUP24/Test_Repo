
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		NextYear Employee Benefit Enrollments
CAMPUS VERSION:	x.x
DATE CREATED:	[Date] 
AUTHOR: 	[Author]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/9/2002	Jchospail	Incorporate changes for version 4.5 
8/7/02		Jchospail	Person status should come from custom table 
11/7/2002	Jchospail	Made changes according to the new spec version 1.3
3/31/2003	sdarisipudi	Modified for Ver5.0 
8/31/2010	sdarisipudi	Functionality for no records found
***************************************************************************************************/


CREATE PROCEDURE stage.Rpt_NextYearEmployeeBenefitEnrollments 
(@AdministrationID int, @EmployersID int, @GroupID int) 
AS

Declare @tmp table(EmployeeName varchar(100), SSN varchar(11), DateOfBirth smalldatetime, HireDate smalldatetime, CompanyName varchar(50), Name varchar(50), EligibilityClass varchar(50), PersonStatus varchar(50), BenefitName varchar(200), ProductType int, BenefitEffectiveDate smalldatetime, OptionName varchar(255), CoverageLevel varchar(50), CoverageAmount decimal(18,2), PayPeriodCost decimal(18,2))

Insert into @tmp(EmployeeName, SSN, DateOfBirth, HireDate, CompanyName, Name, EligibilityClass, PersonStatus, BenefitName, BenefitEffectiveDate, OptionName, CoverageLevel, CoverageAmount, PayPeriodCost )
SELECT	Persons.LastName + ', ' + Persons.FirstName AS EmployeeName,
		Persons.SSN,
		Persons.DateOfBirth,
		Persons.HireDate,
		(SELECT Employers.Name FROM Employers WHERE Employers.EmployersID = @EmployersID) AS CompanyName, 
		EmployersLocation.Name, 
		Classes.ClassName AS EligibilityClass, 
		--eePersonStatus.Description AS PersonStatus,
		ES.PersonStatusName  AS PersonStatus,
		NextYearProducts.ProductName AS BenefitName,
		NextYearPersonCoverage.CoverageChangeDate AS BenefitEffectiveDate,  
		NextYearOptions.OptionName,
		NextYearOptionsCvgLevels.CoverageName AS CoverageLevel ,
		CASE 
			WHEN NextYearPersonCoverage.Volume = 0.0 THEN Null 
			ELSE  NextYearPersonCoverage.Volume 
		End AS CoverageAmount,
		CASE NextYearPersonCoverage.TaxFlag 
			WHEN '0' THEN NextYearPersonCoverage.PayPeriodCostPost
			WHEN '1' THEN NextYearPersonCoverage.PayPeriodCostPre
			WHEN '2' THEN NextYearPersonCoverage.PayPeriodCostPost
		END AS PayPeriodCost  
FROM 		
		Persons	
		--INNER JOIN eePersonStatus ON Persons.eePersonStatusID = eePersonStatus.eePersonStatusID 
		INNER JOIN EmployerPersonStatus ES ON Persons.eePersonStatusID = ES.eePersonStatusID --8/7/02
			AND ES.EmployersID = Persons.EmployersID 
		INNER JOIN EmployersLocation ON EmployersLocation.EmployersLocationID = Persons.EmployersLocationID 
		INNER JOIN Classes ON Persons.eeClassID = Classes.eeClassID AND Classes.EmployersID = Persons.EmployersID 
		INNER JOIN NextYearPersonCoverage ON Persons.PersonsID = NextYearPersonCoverage.PersonsID
		INNER JOIN NextYearProducts ON NextYearPersonCoverage.ProductsID = NextYearProducts.ProductsID 
		INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = NextYearPersonCoverage.OptionsID
		LEFT JOIN NextYearOptionsCvgLevels ON NextYearOptionsCvgLevels.eeCoverageLevelsID = NextYearPersonCoverage.eeCoverageLevelsID
		AND NextYearOptionsCvgLevels.OptionsID = NextYearOptions.OptionsID 
WHERE 	
		-- Persons.TerminationDate IS NULL
		Persons.EmployersLocationID IN (SELECT EmpLocationAdmin.EmployersLocationID FROM EmpLocationAdmin WHERE EmpLocationAdmin.AdministrationID = @AdministrationID)
		AND Persons.EmployersID = @EmployersID
		--AND (NextYearPersonCoverage.CoverageEndDate > NextYearPersonCoverage.CoverageChangeDate OR NextYearPersonCoverage.CoverageEndDate IS NULL) -- 11/6/2002	
		AND ((NextYearPersonCoverage.CoverageEndDate > NextYearPersonCoverage.CoverageChangeDate  AND NextYearPersonCoverage.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR NextYearPersonCoverage.CoverageEndDate IS NULL) -- 11/7/2002

UNION

SELECT	Persons.LastName + ', ' + Persons.FirstName AS EmployeeName,
		Persons.SSN,
		Persons.DateOfBirth,
		Persons.HireDate,
		(SELECT Employers.Name FROM Employers WHERE Employers.EmployersID = @EmployersID) AS CompanyName, 
		EmployersLocation.Name, 
		Classes.ClassName AS EligibilityClass, 
		--eePersonStatus.Description AS PersonStatus,
		ES.PersonStatusName  AS PersonStatus,
		NextYearProducts.ProductName AS BenefitName,
		PPC.CoverageChangeDate AS BenefitEffectiveDate,  
		NextYearOptions.OptionName,
		NextYearOptionsCvgLevels.CoverageName AS CoverageLevel ,
		CASE 
			WHEN PPC.Volume = 0.0 THEN Null 
			ELSE  PPC.Volume 
		End AS CoverageAmount,
		CASE PPC.TaxFlag 
			WHEN '0' THEN PPC.PayPeriodCostPost
			WHEN '1' THEN PPC.PayPeriodCostPre
			WHEN '2' THEN PPC.PayPeriodCostPost
		END AS PayPeriodCost  
FROM 		
		Persons	
		--INNER JOIN eePersonStatus ON Persons.eePersonStatusID = eePersonStatus.eePersonStatusID 
		INNER JOIN EmployerPersonStatus ES ON Persons.eePersonStatusID = ES.eePersonStatusID AND ES.EmployersID = Persons.EmployersID --8/7/02
		INNER JOIN EmployersLocation ON EmployersLocation.EmployersLocationID = Persons.EmployersLocationID 
		INNER JOIN Classes ON Persons.eeClassID = Classes.eeClassID AND Classes.EmployersID = Persons.EmployersID 
		INNER JOIN NextYearPendingPersCoverage PPC ON Persons.PersonsID = PPC.PersonsID
		INNER JOIN NextYearProducts ON PPC.ProductsID = NextYearProducts.ProductsID 
		INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = PPC.OptionsID
		LEFT JOIN NextYearOptionsCvgLevels ON NextYearOptionsCvgLevels.eeCoverageLevelsID = PPC.eeCoverageLevelsID AND NextYearOptionsCvgLevels.OptionsID = NextYearOptions.OptionsID 
WHERE 	
		-- Persons.TerminationDate IS NULL
		Persons.EmployersLocationID IN (SELECT EmpLocationAdmin.EmployersLocationID FROM EmpLocationAdmin WHERE EmpLocationAdmin.AdministrationID = @AdministrationID)
		AND Persons.EmployersID = @EmployersID
		--AND (PPC.CoverageEndDate > PPC.CoverageChangeDate OR PPC.CoverageEndDate IS NULL) -- 11/6/2002	
		AND ((PPC.CoverageEndDate > PPC.CoverageChangeDate  AND PPC.CoverageEndDate > NextYearProducts.ProductPlanStartDate) OR PPC.CoverageEndDate IS NULL) -- 11/7/2002 
		AND PPC.eeApprovalFlagID = 1 
	

If (select count(*) from @tmp) = 0
	Select 	''[EmployeeName], ''[SSN], ''[DateOfBirth], ''[HireDate], 'No Records Found'[CompanyName], ''[Name], ''[EligibilityClass],''[PersonStatus], ''[BenefitName], ''[ProductType], ''[BenefitEffectiveDate], ''[OptionName], ''[CoverageLevel], ''[CoverageAmount], ''[PayPeriodCost]
else
	select * from @tmp

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

