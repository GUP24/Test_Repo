if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[DE_RollOver_PersonsWCurrYearAndNoNextYear]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_RollOver_PersonsWCurrYearAndNoNextYear]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE Procedure dbo.DE_RollOver_PersonsWCurrYearAndNoNextYear 
	@EmployersID int,
	@AdministrationID int
AS 

/*************************************************************************************
Year End RollOver - Reporting 
Employees with Current Year coverage, but NO Next Year Coverage

    		10/08/2002    	updating to v4.5
    		1/24/2003 	added oeschedule check on update part to make sure i am updating only products included 
				in rollover
Carlis Knight	1/10/2006	Converting to data extract	
***************************************************************************************/

SET NOCOUNT ON

--Test Data Section
--DECLARE @EmployersID int,@AdministrationID int
--SELECT	@EmployersID = 32,@AdministrationID = 44
--End Test Data

CREATE TABLE #Coverage(
	OptOut char(1),
	ProductPlanEndDate smalldatetime,
	PersonsID int,
	FirstName varchar(50),
	LastName varchar(50),
	HireDate smalldatetime, 
	LocationName varchar(50), 
	ClassName varchar(50), 
	PersonStatusName varchar(50),
	ProductName varchar(50), 
	OptionName varchar(255), 
	CoverageChangeDate smalldatetime, 
	CoverageEndDate smalldatetime, 
	DataChangedate smalldatetime, 
	Eligibility varchar(10),
	TerminationDate smalldatetime)

INSERT	INTO #Coverage
SELECT	DISTINCT CASE o.OptOutFlag WHEN 0 THEN 'N' ELSE 'Y' END,
	prd.productplanenddate, p.PersonsID, p.FirstName, p.LastName, p.HireDate, el.Name, c.ClassName, 
	eps.PersonStatusName, prd.ProductName, o.OptionName, pc.CoverageChangeDate, pc.CoverageEndDate, 
	pc.DataChangedate, (CASE WHEN co.eeClassID IS NULL THEN 'ineligible' ELSE 'eligible' END), p.TerminationDate
FROM	Persons p
	INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
	INNER JOIN PersonCoverage pc ON p.PersonsID = pc.PersonsID
	INNER JOIN Products prd ON pc.ProductsID = prd.ProductsID
	INNER JOIN Options o ON pc.optionsid = o.optionsid
	INNER JOIN Classes c ON p.eeClassID = c.eeClassID 
		and p.EmployersID = c.EmployersID
	INNER JOIN EmployerPersonStatus eps ON p.eePersonStatusID = eps.eePersonStatusID 
		and p.EmployersID = eps.EmployersID
	INNER JOIN OESchedules os ON p.employersid = os.employersid 
		and p.EmployersLocationID = os.EmployersLocationID 
		and p.eeClassID = os.eeClassID
	INNER JOIN OEScheduleProducts op ON pc.ProductsID = op.ProductsID 
		and op.OESchedulesID = os.OESchedulesID
	LEFT JOIN nextyearpersoncoverage nypc ON pc.personsid = nypc.personsid 
		and pc.productsid = nypc.productsid
	LEFT JOIN nextyearpendingperscoverage nyppc ON pc.personsid = nyppc.personsid 
		and pc.productsid = nyppc.productsid
	LEFT JOIN NextYearClassesOptions co ON p.eeClassID = co.eeClassID 
		and pc.ProductsID = co.ProductsID
	INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID
WHERE	p.EmployersID = @EmployersID
	and ela.AdministrationID = @AdministrationID
	and (pc.CoverageEndDate IS NULL or pc.CoverageEndDate > prd.ProductPlanEndDate)
	and nypc.productsid IS NULL
	and nyppc.productsid IS NULL

INSERT	INTO #Coverage
SELECT	DISTINCT CASE o.OptOutFlag WHEN 0 THEN 'N' ELSE 'Y' END,
	prd.productplanenddate, p.PersonsID, p.FirstName, p.LastName, p.HireDate, el.Name, c.ClassName, 
	eps.PersonStatusName, prd.ProductName, o.OptionName, pc.CoverageChangeDate, pc.CoverageEndDate, 
	pc.DataChangedate, (CASE WHEN co.eeClassID IS NULL THEN 'ineligible' ELSE 'eligible' END), p.TerminationDate
FROM	Persons p
	INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
	INNER JOIN AppPersonCoverage pc ON p.PersonsID = pc.PersonsID
	INNER JOIN Products prd ON pc.ProductsID = prd.ProductsID
	INNER JOIN Options o ON pc.optionsid = o.optionsid
	INNER JOIN Classes c ON p.eeClassID = c.eeClassID 
		and p.EmployersID = c.EmployersID
	INNER JOIN EmployerPersonStatus eps ON p.eePersonStatusID = eps.eePersonStatusID 
		and p.EmployersID = eps.EmployersID
	INNER JOIN OESchedules os ON p.employersid = os.employersid 
		and p.EmployersLocationID = os.EmployersLocationID 
		and p.eeClassID = os.eeClassID
	INNER JOIN OEScheduleProducts op ON pc.ProductsID = op.ProductsID 
		and op.OESchedulesID = os.OESchedulesID
	LEFT JOIN nextyearpersoncoverage nypc ON pc.personsid = nypc.personsid 
		and pc.productsid = nypc.productsid
	LEFT JOIN nextyearpendingperscoverage nyppc ON pc.personsid = nyppc.personsid 
		and pc.productsid = nyppc.productsid
	LEFT JOIN NextYearClassesOptions co ON p.eeClassID = co.eeClassID 
		and pc.ProductsID = co.ProductsID
	INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID
WHERE	p.EmployersID = @EmployersID
	and ela.AdministrationID = @AdministrationID
	and (pc.CoverageEndDate IS NULL or pc.CoverageEndDate > prd.ProductPlanEndDate)
	and nypc.productsid IS NULL
	and nyppc.productsid IS NULL

INSERT	INTO #Coverage
SELECT	DISTINCT CASE o.OptOutFlag WHEN 0 THEN 'N' ELSE 'Y' END,
	prd.productplanenddate, p.PersonsID, p.FirstName, p.LastName, p.HireDate, el.Name, c.ClassName, 
	eps.PersonStatusName, prd.ProductName, o.OptionName, pc.CoverageChangeDate, pc.CoverageEndDate, 
	pc.DataChangedate, (CASE WHEN co.eeClassID IS NULL THEN 'ineligible' ELSE 'eligible' END), p.TerminationDate
FROM	Persons p
	INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
	INNER JOIN PendingPersCoverage pc ON p.PersonsID = pc.PersonsID
	INNER JOIN Products prd ON pc.ProductsID = prd.ProductsID
	INNER JOIN Options o ON pc.optionsid = o.optionsid
	INNER JOIN Classes c ON p.eeClassID = c.eeClassID 
		and p.EmployersID = c.EmployersID
	INNER JOIN EmployerPersonStatus eps ON p.eePersonStatusID = eps.eePersonStatusID 
		and p.EmployersID = eps.EmployersID
	INNER JOIN OESchedules os ON p.employersid = os.employersid 
		and p.EmployersLocationID = os.EmployersLocationID 
		and p.eeClassID = os.eeClassID
	INNER JOIN OEScheduleProducts op ON pc.ProductsID = op.ProductsID 
		and op.OESchedulesID = os.OESchedulesID
	LEFT JOIN nextyearpersoncoverage nypc ON pc.personsid = nypc.personsid 
		and pc.productsid = nypc.productsid
	LEFT JOIN nextyearpendingperscoverage nyppc ON pc.personsid = nyppc.personsid 
		and pc.productsid = nyppc.productsid
	LEFT JOIN NextYearClassesOptions co ON p.eeClassID = co.eeClassID 
		and pc.ProductsID = co.ProductsID
	INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID
WHERE	p.EmployersID = @EmployersID
	and ela.AdministrationID = @AdministrationID
	and (pc.CoverageEndDate IS NULL or pc.CoverageEndDate > prd.ProductPlanEndDate)
	and nypc.productsid IS NULL
	and nyppc.productsid IS NULL

SELECT	OptOut AS [Opt_Out],
	ProductPlanEndDate AS [Plan_End_Date],
	PersonsID AS [PersonsID],
	FirstName AS [First_Name],
	LastName AS [Last_Name],
	HireDate AS [Hire_Date], 
	LocationName AS [Location], 
	ClassName AS [Class_Name], 
	PersonStatusName AS [Person_Status],
	ProductName AS [Product_Name], 
	OptionName AS [Option_Name], 
	CoverageChangeDate AS [Effective_Date], 
	CoverageEndDate AS [End_Date], 
	DataChangedate AS [DataChangeDate], 
	Eligibility AS [NY_Eligibility],
	TerminationDate AS [Termination_Date]
FROM	#Coverage
order by LastName, FirstName, ProductName 

DROP TABLE #Coverage
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
