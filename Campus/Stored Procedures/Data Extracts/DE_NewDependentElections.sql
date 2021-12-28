if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[DE_NewDependentElections]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_NewDependentElections]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/**************************************************************************************************
DATE CREATED:	[10/03/2007] 
AUTHOR: 		[Carlis Knight]
DESCRIPTION:	TD #7589 - List of New Dependent Elections for a date range	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________

***************************************************************************************************/

CREATE PROCEDURE dbo.DE_NewDependentElections 
	@EmployersID int, 
	@AdministrationID int, 
	@Period int,
	@begDate smalldatetime = Null, 
	@endDate smalldatetime = Null

AS

SET NOCOUNT ON

--DECLARE @EmployersID int, @begDate smalldatetime, @endDate smalldatetime, @AdministrationID int, @Period int
--SELECT	@EmployersID = 1, @begDate = '10/1/2007', @endDate = '11/1/2007', @AdministrationID = 3, @Period = 2

CREATE TABLE #tmpNewDepCoverage (
		LocationName varchar(50),
		SSN varchar(11),
		EmployerKey varchar(30),
		EELastName varchar(50),
		EEFirstName varchar(50),
		ClassName varchar(50),
		ProductName varchar(50),
		OptionName varchar(255),
		CoverageName varchar(50),
		DepFirstName varchar(50),
		DepLastName varchar(50),
		DateOfBirth smalldatetime,
		RelationshipName varchar(50)
								)

IF @Period = 1
	BEGIN
		INSERT	INTO #tmpNewDepCoverage
		SELECT	DISTINCT
				el.Name ,
				p.SSN,
				p.EmployerKey,
				p.LastName ,
				p.FirstName ,
				c.ClassName ,
				prod.ProductName ,
				o.OptionName ,
				ocl.CoverageName ,
				d.FirstName ,
				d.LastName,
				d.DateOfBirth ,
				dr.RelationShipName 
		FROM	Persons p
				INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
				INNER JOIN Classes c ON p.EmployersID = c.EmployersID AND p.eeClassID = c.eeClassID 
				INNER JOIN AppPersonCoverage apc ON p.PersonsID = apc.PersonsID
				INNER JOIN AppDependentCoverage adc ON apc.PersonsCoverageID = adc.PersonsCoverageID
				INNER JOIN Dependents d ON adc.DependentsID = d.DependentsID
				INNER JOIN Products prod ON apc.ProductsID = prod.ProductsID
				INNER JOIN Options o ON apc.OptionsID = o.OptionsID
				INNER JOIN OptionsCoverageLevels ocl ON apc.EmployersID = ocl.EmployersID AND apc.OptionsID = ocl.OptionsID AND apc.eeCoverageLevelsID = ocl.eeCoverageLevelsID
				INNER JOIN EmployerDependentRelation dr ON d.EmployersID = dr.EmployersID AND d.eeDependentRelationID = dr.eeDependentRelationID
				INNER JOIN EmpLocationAdmin ela ON p.EmployersLocationID = ela.EmployersLocationID
		WHERE	p.EmployersID = @EmployersID
				AND adc.CoverageBeginDate BETWEEN @begDate AND @endDate
				AND ela.AdministrationID = @AdministrationID
				AND (adc.CoverageEndDate IS NULL OR adc.CoverageEndDate > adc.CoverageBeginDate)

		INSERT	INTO #tmpNewDepCoverage
		SELECT	DISTINCT
				el.Name ,
				p.SSN,
				p.EmployerKey,
				p.LastName ,
				p.FirstName ,
				c.ClassName ,
				prod.ProductName ,
				o.OptionName ,
				ocl.CoverageName ,
				d.FirstName ,
				d.LastName ,
				d.DateOfBirth ,
				dr.RelationShipName 
		FROM	Persons p
				INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
				INNER JOIN Classes c ON p.EmployersID = c.EmployersID AND p.eeClassID = c.eeClassID 
				INNER JOIN PersonCoverage pc ON p.PersonsID = pc.PersonsID
				INNER JOIN DependentCoverage dc ON pc.PersonsCoverageID = dc.PersonsCoverageID
				INNER JOIN Dependents d ON dc.DependentsID = d.DependentsID
				INNER JOIN Products prod ON pc.ProductsID = prod.ProductsID
				INNER JOIN Options o ON pc.OptionsID = o.OptionsID
				INNER JOIN OptionsCoverageLevels ocl ON pc.EmployersID = ocl.EmployersID AND pc.OptionsID = ocl.OptionsID AND pc.eeCoverageLevelsID = ocl.eeCoverageLevelsID
				INNER JOIN EmployerDependentRelation dr ON d.EmployersID = dr.EmployersID AND d.eeDependentRelationID = dr.eeDependentRelationID
				INNER JOIN EmpLocationAdmin ela ON p.EmployersLocationID = ela.EmployersLocationID
		WHERE	p.EmployersID = @EmployersID
				AND dc.CoverageBeginDate BETWEEN @begDate AND @endDate
				AND ela.AdministrationID = @AdministrationID
				AND (dc.CoverageEndDate IS NULL OR dc.CoverageEndDate > dc.CoverageBeginDate)
	END
ELSE
		INSERT	INTO #tmpNewDepCoverage
		SELECT	DISTINCT
				el.Name ,
				p.SSN,
				p.EmployerKey,
				p.LastName ,
				p.FirstName ,
				c.ClassName ,
				nyprod.ProductName ,
				nyo.OptionName ,
				nyocl.CoverageName ,
				d.FirstName ,
				d.LastName ,
				d.DateOfBirth ,
				dr.RelationShipName 
		FROM	Persons p
				INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
				INNER JOIN Classes c ON p.EmployersID = c.EmployersID AND p.eeClassID = c.eeClassID 
				INNER JOIN NextYearPersonCoverage nypc ON p.PersonsID = nypc.PersonsID
				INNER JOIN NextYearDependentCoverage nydc ON nypc.PersonsCoverageID = nydc.PersonsCoverageID
				INNER JOIN Dependents d ON nydc.DependentsID = d.DependentsID
				INNER JOIN NextYearProducts nyprod ON nypc.ProductsID = nyprod.ProductsID
				INNER JOIN NextYearOptions nyo ON nypc.OptionsID = nyo.OptionsID
				INNER JOIN NextYearOptionsCvgLevels nyocl ON nypc.EmployersID = nyocl.EmployersID AND nypc.OptionsID = nyocl.OptionsID AND nypc.eeCoverageLevelsID = nyocl.eeCoverageLevelsID
				INNER JOIN EmployerDependentRelation dr ON d.EmployersID = dr.EmployersID AND d.eeDependentRelationID = dr.eeDependentRelationID
				INNER JOIN EmpLocationAdmin ela ON p.EmployersLocationID = ela.EmployersLocationID
				LEFT OUTER JOIN (AppPersonCoverage apc				
					INNER JOIN AppDependentCoverage adc ON apc.PersonsCoverageID = adc.PersonsCoverageID)
					ON		nypc.PersonsID = apc.PersonsID 
						AND d.DependentsID = adc.DependentsID
						AND	nypc.OptionsID = apc.OptionsID 
						AND adc.CoverageBeginDate <= nydc.CoverageBeginDate 
						AND adc.CoverageEndDate IS NULL 
				LEFT OUTER JOIN (PersonCoverage pc				
					INNER JOIN DependentCoverage dc ON pc.PersonsCoverageID = dc.PersonsCoverageID)
					ON		nypc.PersonsID = pc.PersonsID 
						AND d.DependentsID = dc.DependentsID
						AND	nypc.OptionsID = pc.OptionsID 
						AND dc.CoverageBeginDate <= nydc.CoverageBeginDate 
						AND dc.CoverageEndDate IS NULL 
		WHERE	p.EmployersID = @EmployersID
				AND ela.AdministrationID = @AdministrationID
				AND dc.PersonsCoverageID IS NULL
				AND adc.PersonsCoverageID IS NULL
				AND nydc.CoverageEndDate IS NULL

SELECT	DISTINCT
		LocationName AS [Location Name],
		SSN,
		EmployerKey,
		EELastName AS [EE Last Name],
		EEFirstName AS [EE First Name],
		ClassName AS [EE Class Name],
		ProductName AS [Product Name],
		OptionName AS [Option Name],
		CoverageName AS [CoverageLevel Name],
		DepFirstName AS [Newly Covered Dependent First Name],
		DepLastName AS [Newly Covered Dependent Last Name],
		DateOfBirth AS [Newly Covered Dependent Date of Birth],
		RelationShipName AS [Newly Covered Dependent Relationship]
FROM	#tmpNewDepCoverage
ORDER BY SSN

DROP TABLE #tmpNewDepCoverage
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
