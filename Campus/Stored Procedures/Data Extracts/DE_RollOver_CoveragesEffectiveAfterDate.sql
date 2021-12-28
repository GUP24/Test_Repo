if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[DE_RollOver_CoveragesEffectiveAfterDate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_RollOver_CoveragesEffectiveAfterDate]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE Procedure dbo.DE_RollOver_CoveragesEffectiveAfterDate 
    	@EmployersID int, 
	@AdministrationID int,
    	@DateToCheck smalldatetime
AS

/*************************************************************************************
    Year End RollOver - Reporting 
    Coverages with effective date after given date parameter 
        (for the 2002 rollover, data given should be 1/1/2002)

Carlis Knight	1/10/2006	Convert to data extract
***************************************************************************************/

SET NOCOUNT ON

SELECT 	nypc.PersonsCoverageID, p.PersonsID, p.LastName + ', ' + p.FirstName as 'Person Name', p.SSN, 
	r.ProductName, o.OptionName, nypc.CoverageChangeDate, 'Cov' AS [Coverage], nypc.DatachangeDate, p.HireDate, 
	v.EmployersEventName
FROM 	NextYearPersonCoverage nypc
	INNER JOIN Persons p ON p.PersonsID = nypc.PersonsID
	INNER JOIN NextYearProducts r ON nypc.ProductsID = r.ProductsID
	INNER JOIN NextYearOptions o ON nypc.OptionsID = o.OptionsID
	INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
	INNER JOIN EmployersEvents v ON nypc.eeEventID = v.eeEventsID and nypc.EmployersID = v.EmployersID
	INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID
WHERE 	datediff(day, @DateToCheck, nypc.CoverageChangeDate) > 0
	AND p.EmployersID = @EmployersID
	AND ela.AdministrationID = @AdministrationID

UNION 

SELECT 	nypc.PersonsCoverageID, p.PersonsID, p.LastName + ', ' + p.FirstName as 'Person Name', p.SSN, 
	r.ProductName, o.OptionName, nypc.CoverageChangeDate, 'Pending' AS [Coverage], nypc.DatachangeDate, p.HireDate, 
	v.EmployersEventName
FROM 	NextYearPendingPersCoverage nypc
	INNER JOIN Persons p ON p.PersonsID = nypc.PersonsID
	INNER JOIN NextYearProducts r ON nypc.ProductsID = r.ProductsID
	INNER JOIN NextYearOptions o ON nypc.OptionsID = o.OptionsID
	INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
	INNER JOIN EmployersEvents v ON nypc.eeEventID = v.eeEventsID and nypc.EmployersID = v.EmployersID
	INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID
WHERE 	datediff(day, @DateToCheck, nypc.CoverageChangeDate) > 0
	AND p.EmployersID = @EmployersID
	AND ela.AdministrationID = @AdministrationID

UNION 

SELECT 	nydc.PersonsCoverageID, p.PersonsID, p.LastName + ', ' + p.FirstName as 'Person Name', p.SSN, 
	r.ProductName, o.OptionName, nydc.CoverageChangeDate, 'Dependent' + d.FirstName + d.LastName AS [Coverage], 
	nypc.DatachangeDate, p.HireDate, v.EmployersEventName
FROM 	NextYearDependentCoverage nydc
 	INNER JOIN NextYearPersonCoverage nypc ON nydc.PersonsCoverageID = nypc.PersonsCoverageID
	INNER JOIN Dependents d ON nydc.DependentsID = d.DependentsID
	INNER JOIN Persons p ON p.PersonsID = nypc.PersonsID
	INNER JOIN NextYearProducts r ON nypc.ProductsID = r.ProductsID
	INNER JOIN NextYearOptions o ON nypc.OptionsID = o.OptionsID
	INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
	INNER JOIN EmployersEvents v ON nypc.eeEventID = v.eeEventsID and nypc.EmployersID = v.EmployersID
	INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID
WHERE datediff(day, @DateToCheck, nypc.CoverageChangeDate) > 0
	AND p.EmployersID = @EmployersID
	AND ela.AdministrationID = @AdministrationID
ORDER BY 'Person Name', nypc.PersonsCoverageID
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



