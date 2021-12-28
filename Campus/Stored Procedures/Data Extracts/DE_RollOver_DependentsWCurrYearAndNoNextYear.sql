if exists (SELECT * FROM dbo.sysobjects WHERE id = object_id(N'[dbo].[DE_RollOver_DependentsWCurrYearAndNoNextYear]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_RollOver_DependentsWCurrYearAndNoNextYear]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE Procedure dbo.DE_RollOver_DependentsWCurrYearAndNoNextYear
    	@EmployersID int, 
    	@AdministrationID int

AS 

/*************************************************************************************
Year End RollOver - Reporting 
Dependents with Current Year coverage, but NO Next Year Coverage for the same product

Carlis Knight	1/10/2005	Convert to a data extract
***************************************************************************************/

SET NOCOUNT ON

--Test Data Section
--DECLARE @EmployersID int, @AdministrationID int
--SELECT 	@EmployersID = 32, @AdministrationID = 44
--End Test Data Section

CREATE TABLE #CurrCov (
	DependentsID int, 
	DependentFirstName varchar(50),
	DependentLastName varchar(50),
	PersonsID int, 
	PersonFirstName varchar(50),
	PersonLastName varchar(50),
	ProductsID int,
	ProductName varchar(50), 
	OptionName varchar(255), 
	eeCoverageLevelsID int, 
	CoverageChangeDate smalldatetime, 
	CoverageEndDate smalldatetime, 
	DataChange smalldatetime, 
	PlanEndDate smalldatetime,
	RelationshipName varchar(50),
	CoverageName varchar(50))

INSERT 	INTO #CurrCov
SELECT 	d.DependentsID, d.FirstName, d.LastName, p.PersonsID, p.FirstName, p.LastName, 
	pc.ProductsID, ProductName, OptionName, pc.eeCoverageLevelsID, pc.CoverageChangeDate, pc.CoverageEndDate, 
	pc.DataChangeDate, r.ProductPlanEndDate, edp.RelationshipName, CoverageName
FROM 	Dependents d
	INNER JOIN Persons p ON d.PersonsID = p.PersonsID
	INNER JOIN DependentCoverage dc on d.DependentsID = dc.DependentsID
	INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID 
	INNER JOIN Products r ON pc.ProductsID = r.ProductsID
	INNER JOIN Options o ON pc.OptionsID = o.OptionsID
	INNER JOIN (EmployersLocation el 
		INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
		ON p.EmployersLocationID = el.EmployersLocationID
	LEFT JOIN (NextYearDependentCoverage nydc
			INNER JOIN NextYearPersonCoverage nypc ON nydc.PersonsCoverageID = nypc.PersonsCoverageID)
		ON nydc.DependentsID = d.DependentsID and nypc.ProductsID = pc.ProductsID
	LEFT JOIN EmployerDependentRelation edp on d.eeDependentRelationID = edp.eeDependentRelationID
		AND d.EmployersID = edp.EmployersID
	LEFT OUTER JOIN OptionsCoverageLevels ocl on o.OptionsID = ocl.OptionsID 
		and pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID
WHERE 	p.eePersonStatusID = 14 
	and p.EmployersID = @EmployersID 
	and (pc.CoverageEndDate is null or pc.CoverageEndDate > r.ProductPlanEndDate)
	and (dc.CoverageEndDate is null or dc.CoverageEndDate > r.ProductPlanEndDate)
	and ela.AdministrationID = @AdministrationID
	and nydc.DependentCoveragesID IS NULL

INSERT 	INTO #CurrCov
SELECT 	d.DependentsID, d.FirstName, d.LastName, p.PersonsID, p.FirstName, p.LastName, 
	apc.ProductsID, ProductName, OptionName, apc.eeCoverageLevelsID, apc.CoverageChangeDate, apc.CoverageEndDate, 
	apc.DataChangeDate, r.ProductPlanEndDate, edp.RelationshipName, CoverageName
FROM 	Dependents d
	INNER JOIN Persons p ON d.PersonsID = p.PersonsID
	INNER JOIN AppDependentCoverage adc ON d.DependentsID = adc.DependentsID
	INNER JOIN AppPersonCoverage apc ON adc.PersonsCoverageID = apc.PersonsCoverageID
	INNER JOIN Products r ON apc.ProductsID = r.ProductsID
	INNER JOIN Options o ON apc.OptionsID = o.OptionsID
	INNER JOIN (EmployersLocation el 
		INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
		ON p.EmployersLocationID = el.EmployersLocationID
	LEFT JOIN (NextYearDependentCoverage nydc
			INNER JOIN NextYearPersonCoverage nypc ON nydc.PersonsCoverageID = nypc.PersonsCoverageID)
		ON nydc.DependentsID = d.DependentsID and nypc.ProductsID = apc.ProductsID
	LEFT JOIN EmployerDependentRelation edp on d.eeDependentRelationID = edp.eeDependentRelationID
		AND d.EmployersID = edp.EmployersID
	LEFT OUTER JOIN OptionsCoverageLevels ocl on o.OptionsID = ocl.OptionsID 
		and apc.eeCoverageLevelsID = ocl.eeCoverageLevelsID
WHERE 	p.eePersonStatusID = 14
	and p.EmployersID = @EmployersID
	and apc.ProductsID not in (SELECT ProductsID FROM #CurrCov WHERE DependentsID = d.DependentsID)
	and (apc.CoverageEndDate is null or apc.CoverageEndDate > r.ProductPlanEndDate)
	and (adc.CoverageEndDate is null or adc.CoverageEndDate > r.ProductPlanEndDate)
	and ela.AdministrationID = @AdministrationID
	and nydc.DependentCoveragesID IS NULL

SELECT 	t.PersonsID, 
	t.PersonFirstName, 
	t.PersonLastName, 
	t.DependentsID, 
	t.DependentFirstName, 
	t.DependentLastName,
	t.RelationshipName, 
	t.ProductName as [Current Product], 
	t.OptionName as [Current Option], 
	t.CoverageName as [Current Cov], 
	no.OptionName as [NextYear Option], 
	nocl.CoverageName as [NextYear Cov], 
	t.CoverageChangeDate, 
	t.CoverageEndDate, 
	t.DataChange, 
	t.PlanEndDate
FROM 	#CurrCov t
	LEFT OUTER JOIN NextYearPersonCoverage npc on t.PersonsID = npc.PersonsID 
		and t.ProductsID = npc.ProductsID  
	LEFT OUTER JOIN NextYearOptions no on npc.OptionsID = no.OptionsID 
	LEFT OUTER JOIN NextYearOptionsCvgLevels nocl on npc.OptionsID = nocl.OptionsID 
		and npc.eeCoverageLevelsID = nocl.eeCoverageLevelsID 
ORDER BY PersonLastName, PersonFirstName, t.personsid

DROP TABLE #CurrCov
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO