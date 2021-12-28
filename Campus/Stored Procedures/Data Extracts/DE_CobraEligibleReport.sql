/**************************************************************************************************
FOR:		Cobra Eligible Report
CAMPUS VERSION:	4.5 
DATE CREATED:	[8/9/2002] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	List COBRA eligible benefits that have been terminated	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
_________________________________________________________________________________
9/3/2002	Jchospail	ttweb #2432
3/27/2003	sdarisipudi	Modified for Ver5.0 and converted to Standard Report.
8/12/2003	pphillips	TTWEB 4843. Modified to return dependent information from Dependents
				and DependentsCoverages tables since the back-end process
				does not place DependentsID in PersonDependentCobraCoverage
				table for all events.
8/20/2003	pphillips	TTWEB 4843.  Changed Where clauses so that PD.RecordStatusFlag = 0 instead of
				PD.RecordStatusFlag <> 1.
9/19/2003	pphillips	TTWEB 4843.  Removed join condition for eeCoverageLevelID between PersonCoverage
				and PersonDependentCobraCoverage and made AppDependent 
				and DependentCoverage joins, LEFT Joins.
4/7/2005	sdarisipudi	#3700: New changes included to display the records that need to send and sent
				btw date range, date on which the record been sent.
9/17/2009	Carlis		Convert to data extract.
***************************************************************************************************/

CREATE PROCEDURE stage.DE_CobraEligibleReport
	@FromDate DateTime, 
	@ToDate DateTime, 
	@AdminID int, 
	@EmployersID int

AS

CREATE TABLE #COBRA
		(
		[Employee/Dependent] varchar(9),
		[Employee Name] varchar(100),
		[Dependent Name] varchar(100),
		[Relation Name] varchar(50),
		[Employee SSN] varchar(11),
		[Dependent SSN] varchar(11),
		DOB DateTime,
		[Dependent DOB] DateTime,
		[Hire Date] DateTime,
		[Term Date] DateTime,
		Address1 varchar(50),
		Address2 varchar(50),
		City varchar(40),
		State varchar(2),
		Zip varchar (10),
		Benefit varchar(50),
		[Coverage Type] varchar(306),
		[Coverage Amount] float, 
		[Effective Date] DateTime, 
		[End Date] DateTime,
		[EE Status] varchar(50),
		Event varchar(100),
		Location varchar(50),
		[Send Date] DateTime
		)	

SET NOCOUNT ON

INSERT INTO 	#COBRA --Insert For Emp only 
SELECT	DISTINCT
		'Employee', 	
		P.LastName + ', ' + P.FirstName ,
		NULL,
		'Self',
		P.SSN,
		NULL,
		P.DateOfBirth,
		NULL,
		P.HireDate,
		P.TerminationDate,
		P.Address,
		P.Address2,
		P.City,
		P.State,
		P.Zip,
		Products.ProductName,
		CASE 
			WHEN OC.eeCoverageLevelsID IS NULL THEN Options.OptionName
			ELSE Options.OptionName + ' ' + OC.CoverageName
		END ,
		PC.Volume, 
		PC.CoverageChangeDate, 		
		PD.CoverageEndDate,
		ES.Description ,
		EE.EmployersEventName,
		EL.Name,
		PD.SendToCobraDate
FROM		
		Persons P
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN eePersonStatus ES ON ES.eePersonStatusID = P.eePersonStatusID
		INNER JOIN PersonDependentCobraCoverage PD ON P.PersonsID = PD.PersonsID
		INNER JOIN eeEvents ON eeEvents.eeEventsID = PD.eeEventsID
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PD.eeEventsID AND EE.EmployersID = P.EmployersID
		INNER JOIN Products ON PD.ProductsID = Products.ProductsID
		INNER JOIN Options ON PD.OptionsID = Options.OptionsID
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PD.eeCoverageLevelsID AND OC.OptionsID = Options.OptionsID 
		INNER JOIN PersonCoverage PC ON PC.PersonsID = PD.PersonsID AND PC.ProductsID = PD.ProductsID AND PC.OptionsID = PD.OptionsID
WHERE	
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID
		AND (PD.CoverageEndDate >= @FromDate AND PD.CoverageEndDate <= @ToDate) 
		AND PD.RecordStatusFlag = 0
		AND PD.SendStatusFlag in (0,1)
		AND Options.OptOutFlag <> 1 -- ttweb 2432

INSERT INTO 	#COBRA  -- Insert for dependents only
SELECT	Distinct
		'Dependent', 	
		P.LastName + ', ' + P.FirstName ,
		D.LastName + ', ' + D.FirstName,
		ED.RelationShipName,
		P.SSN,
		D.SSN,
		P.DateOfBirth,
		D.DateOfBirth,
		P.HireDate,
		P.TerminationDate,
		P.Address,
		P.Address2,
		P.City,
		P.State,
		P.Zip,
		Products.ProductName,
		CASE 
			WHEN OC.eeCoverageLevelsID IS NULL THEN Options.OptionName
			ELSE Options.OptionName + ' ' + OC.CoverageName
		END ,
		NULL, 
		DC.CoverageChangeDate, 	
		PD.CoverageEndDate,
		ES.Description ,
		EE.EmployersEventName,
		EL.Name,
		PD.SendToCobraDate
FROM		
		Persons P
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID 
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID 
		INNER JOIN eePersonStatus ES ON ES.eePersonStatusID = P.eePersonStatusID 
		INNER JOIN PersonDependentCobraCoverage PD ON P.PersonsID = PD.PersonsID 
		INNER JOIN eeEvents ON eeEvents.eeEventsID = PD.eeEventsID 
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PD.eeEventsID AND EE.EmployersID = P.EmployersID 
		INNER JOIN Products ON PD.ProductsID = Products.ProductsID 
		INNER JOIN Options ON PD.OptionsID = Options.OptionsID 
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PD.eeCoverageLevelsID AND OC.OptionsID = Options.OptionsID	
		LEFT JOIN PersonCoverage PCov ON PCov.PersonsID = PD.PersonsID AND PCov.OptionsID = PD.OptionsID 
  		LEFT JOIN DependentCoverage DC ON PCov.PersonsCoverageID = DC.PersonsCoverageID 
			AND DC.eeEventID = PD.eeEventsID AND DC.CoverageEndDate = PD.CoverageEndDate AND DC.EventDate = PD.EventDate
  		LEFT JOIN AppDependentCoverage ADC ON PCov.PersonsCoverageID = ADC.PersonsCoverageID 
			AND ADC.eeEventID = PD.eeEventsID AND ADC.CoverageEndDate = PD.CoverageEndDate AND ADC.EventDate = PD.EventDate
		INNER JOIN
			(Dependents D  
			INNER JOIN EmployerDependentRelation ED ON ED.eeDependentRelationID = D.eeDependentRelationID)
			 ON 
			D.DependentsID = Coalesce(PD.DependentsID,DC.DependentsID,ADC.DependentsID) AND 
			ED.EmployersID = P.EmployersID 

WHERE	
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID
		AND (PD.CoverageEndDate >= @FromDate AND PD.CoverageEndDate <= @ToDate) 
		AND PD.RecordStatusFlag = 0
		AND PD.SendStatusFlag in (0,1) 
		AND Options.OptOutFlag <> 1 -- ttweb 2432

SELECT * FROM #COBRA
DROP TABLE 	#COBRA
GO