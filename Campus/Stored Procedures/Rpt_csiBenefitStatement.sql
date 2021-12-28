if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_csiBenefitStatement]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_csiBenefitStatement]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


CREATE PROCEDURE dbo.Rpt_csiBenefitStatement (@AdministrationID int, @EmployersID int,@NextYear int, @EmployeesID int ) AS

declare @sql varchar(3000), @WhereEmployee varchar(100), @Year varchar(8)
 

--DECLARE @EmployersID int

--SET @EmployersID =  (SELECT DISTINCT EmployersLocation.EmployersID  FROM EmployersLocation WHERE EmployersLocation.EmployersLocationID IN (SELECT EmpLocationAdmin.EmployersLocationID FROM EmpLocationAdmin WHERE EmpLocationAdmin.AdministrationID = @AdministrationID))

IF @EmployeesID like 0
	Set  @WhereEmployee =""
else
	Set @WhereEmployee =" and Persons.PersonsID="+ cast(@EmployeesID as varchar(8))


IF @NextYear=1
	Set @Year="NextYear"
else
	Set @Year=""


SET @Sql="SELECT
Persons.FirstName, 
Persons.FirstName + ',  ' + Persons. LastName+'  '+isnull((Persons.MiddleName),'')  AS EmployeeName,
Persons.MiddleName,
Persons.LastName,
Persons.SSN,
Persons.Address as PersonsAddress1,
Persons.Address2 as PersonsAddress2,
Persons.Address,+'  '+ Persons.Address2 as FullAddress,
EmployersLocation.address as EmployersAddress1,
EmployersLocation.address2 as EmployersAddress2,
EmployersLocation.state as EmployersState,
EmployersLocation.city as EmployersCity,
EmployersLocation.zip as EmployersZip,
Persons.City,
Persons.State,
Persons.Zip,
(SELECT Employers.Name FROM Employers WHERE Employers.EmployersID = "+cast(@EmployersID as VarChar(8)) +") AS CompanyName, 
year("+@Year+"Products.ProductPlanStartDate)  AS NextYearPlanStartYear, 
(SELECT Employers.EmployerURL FROM Employers WHERE Employers.EmployersID ="+ cast(@EmployersID as VarChar(8))+") AS EmployerURL, "
+@Year+"Products.ProductName AS BenefitName, "
+@Year+"PersonCoverage.CoverageBeginDate AS BenefitEffectiveDate, "
+@Year+"Options.OptionName,
eeCoverageLevels.CoverageLevelDescription AS CoverageLevel, "
+@Year+"PersonCoverage.Volume AS Volume,
("+@Year+"PersonCoverage.MonthlyCostPre+"+@Year+"PersonCoverage.MonthlyCostPost)*12 AS EmployeeAnnualCost, 
Case When "+@Year+"PersonCoverage.MonthlyPremium=0 then 0 
          else ("+@Year+"PersonCoverage.MonthlyPremium-"+@Year+"PersonCoverage.MonthlyCostPre-MonthlyCostPost)*12 
END
AS EmployerAnnualCost, 
NextYearSalaries.Salary1Value as AnnualSalary--there is no Salary table for this year


FROM 	(Persons 
	 INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID 
	INNER JOIN NextYearSalaries ON Persons.PersonsID= NextYearSalaries.PersonsID) 
	INNER JOIN ("+@Year+"PersonCoverage
	INNER JOIN "+@Year+"Products ON "+@Year+"PersonCoverage.ProductsID = "+@Year+"Products.ProductsID
	 INNER JOIN "+@Year+"Options ON "+@Year+"Options.OptionsID = "+@Year+"PersonCoverage.OptionsID 
	LEFT JOIN eeCoverageLevels ON eeCoverageLevels.eeCoverageLevelsID = "+@Year+"PersonCoverage.eeCoverageLevelsID)
	ON Persons.PersonsID = "+@Year+"PersonCoverage.PersonsID 

WHERE 	Persons.TerminationDate IS NULL
	AND Persons.eePersonStatusID = 14
	AND Persons.EmployersLocationID IN (SELECT EmpLocationAdmin.EmployersLocationID FROM EmpLocationAdmin WHERE EmpLocationAdmin.AdministrationID = "+cast(@AdministrationID as varchar(8))+")
	AND "+@Year+"PersonCoverage.CoverageEndDate IS NULL
	And "+@Year+"Options.OptOutFlag = 0
	AND "+@Year+"Products.eeProductTypeID!=10 "
	+@WhereEmployee+

" ORDER BY EmployeeName, "+@Year+"PersonCoverage.PersonsCoverageID"


Print @Sql
Exec (@Sql)























































GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


