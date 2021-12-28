/**************************************************************************************************
FOR:		EmployeeTerminationReport 
CAMPUS VERSION:	x.x 
DATE CREATED:	[Date] 
AUTHOR: 	[Author]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/29/2002	JChospail 	ttweb #2388
3/26/2003	sdarisipudi	Modified for Ver5.0 and added logic for future coverage dates
4/02/2003	sdarisipudi	ttweb #4195; Option name & Cov Name shown
1/10/2008	Subhash		Field length(s) are changed to their actual DB filed length(s)
10/30/2009	Carlis 		Functionality for no records found
***************************************************************************************************/


CREATE PROCEDURE stage.Rpt_EmployeeTerminationReport 
(@FromDate DateTime, @ToDate DateTime, @LocationID int, @EmployersID int, @GroupID int)

AS

CREATE TABLE #TEMP (
		PersonsID int,
		IsDependent int,
		Name varchar(100),
		DepName varchar(100),
		SSN varchar(11),
		DepSSN varchar(11),
		DOB DateTime,
		Relation varchar(50),
		HireDate DateTime,
		TermDate DateTime,
		Product varchar(50),
		CoverageType varchar(305),
		Volume decimal(18,2),
		CoverageEffectiveDate DateTime,
		CoverageEndDate DateTime,
		CoverageAmount decimal(18,2), 
		CobraFlag varchar(4),
		Location varchar(50),
		Address varchar(50),
		Address2 varchar(50),
		State varchar(2),
		City varchar(40),
		Zip varchar (10),
		Employer varchar(50)
			)

SET NOCOUNT ON

INSERT INTO	#TEMP
SELECT	P.PersonsID,
		0,
		P.LastName + ',  ' + P.FirstName AS [Employee Name],
		' ',
		P.SSN AS [Employee SSN],
		' ',
		P.DateOfBirth AS [Employee DOB],
		'Self',
		P.HireDate,
		P.TerminationDate,
		Products.ProductName AS Benefit,
		CASE 
			WHEN PC.eeCoverageLevelsID IS NULL OR PC.eeCoverageLevelsID = 0 THEN Options.OptionName 
			ELSE Options.OptionName + ' - ' + OC.CoverageName 
		END AS [Coverage Type],
		PC.Volume, 
		PC.CoverageChangeDate AS [Effective Date],
		PC.CoverageEndDate AS [Coverage End Date],
		CASE PC.TaxFlag
			WHEN '1' THEN PC.PayPeriodCostPre 
			Else PC.PayPeriodCostPost 
		END, 
		CASE Products.Cobra_Flag
			WHEN '1' THEN 'Yes' 
			ELSE 'No'
		END AS Cobra,
		EL.Name,
		P.Address,
		P.Address2,
		P.State,
		P.City,
		P.Zip,
		Employers.Name	
FROM
		Persons P 
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID AND OC.OptionsID = Options.OptionsID
WHERE
		P.TerminationDate >= @FromDate
		AND P.TerminationDate <= @ToDate
		AND EL.EmployersLocationID = @LocationID
		AND P.EmployersID = @EmployersID

INSERT INTO	#TEMP
SELECT	P.PersonsID,
		1,
		P.LastName + ', ' + P.FirstName AS [Employee Name],
		D.LastName + ', ' + D.FirstName AS [Dependent Name],		
		P.SSN AS [Employee SSN],
		D.SSN AS [Dependent SSN],		
		D.DateOfBirth AS [Dependent DOB],
		ED.RelationshipName AS [Rel Name],
		NULL,
		NULL,
		Products.ProductName AS Benefit,
		CASE 
			WHEN PC.eeCoverageLevelsID IS NULL OR PC.eeCoverageLevelsID = 0 THEN Options.OptionName 
			ELSE Options.OptionName  + ' - ' + OC.CoverageName
		END AS [Coverage Type],
		PC.Volume, 
		PC.CoverageChangeDate AS [Effective Date],
		PC.CoverageEndDate AS [Coverage End Date],
		NULL, 
		CASE Products.Cobra_Flag
			WHEN '1' THEN 'Yes'
			ELSE 'No'
		END AS Cobra,
		EL.Name,
		P.Address,
		P.Address2,
		P.State,
		P.City,
		P.Zip,
		Employers.Name		
		
FROM
		Persons P 
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
			AND OC.OptionsID = Options.OptionsID
		INNER JOIN 
		(Dependents D
		INNER JOIN DependentCoverage DC ON DC.DependentsID = D.DependentsID
		INNER JOIN EmployerDependentRelation ED ON  D.eeDependentRelationID = ED.eeDependentRelationID) ON DC.PersonsCoverageID = PC.PersonsCoverageID 
							AND D.PersonsID = P.PersonsID
							AND ED.EmployersID = P.EmployersID
WHERE
		P.TerminationDate >= @FromDate
		AND P.TerminationDate <= @ToDate
		AND EL.EmployersLocationID = @LocationID
		AND P.EmployersID = @EmployersID

-- for future dates
INSERT INTO	#TEMP
SELECT	P.PersonsID,
		0,
		P.LastName + ',  ' + P.FirstName AS [Employee Name],
		' ',
		P.SSN AS [Employee SSN],
		' ',
		P.DateOfBirth AS [Employee DOB],
		'Self',
		P.HireDate,
		P.TerminationDate,
		Products.ProductName AS Benefit,
		CASE 
			WHEN APC.eeCoverageLevelsID IS NULL OR APC.eeCoverageLevelsID = 0 THEN Options.OptionName 
			ELSE Options.OptionName  + ' - ' + OC.CoverageName
		END AS [Coverage Type],
		APC.Volume, 
		APC.CoverageChangeDate AS [Effective Date],
		APC.CoverageEndDate AS [Coverage End Date],
		CASE APC.TaxFlag
			WHEN '1' THEN APC.PayPeriodCostPre 
			Else APC.PayPeriodCostPost 
		END, 
		CASE Products.Cobra_Flag
			WHEN '1' THEN 'Yes' 
			ELSE 'No'
		END AS Cobra,
		EL.Name,
		P.Address,
		P.Address2,
		P.State,
		P.City,
		P.Zip,
		Employers.Name	
FROM
		Persons P 
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN AppPersonCoverage APC ON P.PersonsID = APC.PersonsID
		INNER JOIN Products ON Products.ProductsID = APC.ProductsID
		INNER JOIN Options ON Options.OptionsID = APC.OptionsID
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = APC.eeCoverageLevelsID
			AND OC.OptionsID = Options.OptionsID
WHERE
		P.TerminationDate >= @FromDate
		AND P.TerminationDate <= @ToDate
		AND EL.EmployersLocationID = @LocationID
		AND P.EmployersID = @EmployersID
		AND APC.CoverageChangeDate >= @FromDate 
		AND APC.CoverageChangeDate <= @ToDate 
		AND APC.eeApprovalFlagID = 1


INSERT INTO	#TEMP
SELECT	P.PersonsID,
		1,
		P.LastName + ', ' + P.FirstName AS [Employee Name],
		D.LastName + ', ' + D.FirstName AS [Dependent Name],		
		P.SSN AS [Employee SSN],
		D.SSN AS [Dependent SSN],		
		D.DateOfBirth AS [Dependent DOB],
		ED.RelationshipName AS [Rel Name],
		NULL,
		NULL,
		Products.ProductName AS Benefit,
		CASE 
			WHEN APC.eeCoverageLevelsID IS NULL OR APC.eeCoverageLevelsID = 0 THEN Options.OptionName 
			ELSE Options.OptionName  + ' - ' + OC.CoverageName
		END AS [Coverage Type],
		APC.Volume, 
		APC.CoverageChangeDate AS [Effective Date],
		APC.CoverageEndDate AS [Coverage End Date],
		NULL, 
		CASE Products.Cobra_Flag
			WHEN '1' THEN 'Yes'
			ELSE 'No'
		END AS Cobra,
		EL.Name,
		P.Address,
		P.Address2,
		P.State,
		P.City,
		P.Zip,
		Employers.Name		
		
FROM
		Persons P 
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN AppPersonCoverage APC ON P.PersonsID = APC.PersonsID
		INNER JOIN Products ON Products.ProductsID = APC.ProductsID
		INNER JOIN Options ON Options.OptionsID = APC.OptionsID
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = APC.eeCoverageLevelsID
			AND OC.OptionsID = Options.OptionsID
		INNER JOIN 
		(Dependents D
		INNER JOIN AppDependentCoverage ADC ON ADC.DependentsID = D.DependentsID
		INNER JOIN EmployerDependentRelation ED ON  D.eeDependentRelationID = ED.eeDependentRelationID) ON ADC.PersonsCoverageID = APC.PersonsCoverageID 
							AND D.PersonsID = P.PersonsID
							AND ED.EmployersID = P.EmployersID
WHERE
		P.TerminationDate >= @FromDate
		AND P.TerminationDate <= @ToDate
		AND EL.EmployersLocationID = @LocationID
		AND P.EmployersID = @EmployersID
		AND APC.CoverageChangeDate >= @FromDate 
		AND APC.CoverageChangeDate <= @ToDate 
		AND APC.eeApprovalFlagID = 1

if ((SELECT count(*) FROM #TEMP) = 0)
	BEGIN
		INSERT INTO #TEMP (Employer) Values ('No Records Found')
		SELECT * FROM #TEMP
	END
else
	SELECT * FROM #TEMP		

DROP 	TABLE 	#TEMP


