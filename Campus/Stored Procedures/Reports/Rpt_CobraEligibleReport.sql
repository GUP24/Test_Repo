if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_CobraEligibleReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_CobraEligibleReport]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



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
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_CobraEligibleReport
(@FromDate DateTime, @ToDate DateTime, @AdminID int, @EmployersID int, @GroupID int)

AS

CREATE TABLE #COBRA
		(
		IsDependent varchar(3),
		EmpName varchar(100),
		DepName varchar(100),
		[Rel Name] varchar(50),
		SSN varchar(11),
		DepSSN varchar(11),
		DOB DateTime,
		DepDOB DateTime,
		HireDate DateTime,
		TerminationDate DateTime,
		Address1 varchar(50),
		Address2 varchar(50),
		City varchar(40),
		State varchar(2),
		Zip varchar (10),
		Benefit varchar(50),
		CoverageType varchar(306),
		CoverageAmount float, 
		CoverageChangeDate DateTime, 
		CoverageEndDate DateTime,
		EEStatus varchar(50),
		EventName varchar(100),
		Location varchar(50),
		Employer varchar(50),
		SendDate DateTime
		)	

SET NOCOUNT ON

INSERT INTO 	#COBRA --Insert For Emp only 
SELECT	DISTINCT
		'Emp', 	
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
		Employers.Name,
		PD.SendToCobraDate
FROM		
		Persons P
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN eePersonStatus ES ON ES.eePersonStatusID = P.eePersonStatusID
		INNER JOIN PersonDependentCobraCoverage PD ON P.PersonsID = PD.PersonsID
		INNER JOIN eeEvents ON eeEvents.eeEventsID = PD.eeEventsID
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PD.eeEventsID AND EE.EmployersID = P.EmployersID
		INNER JOIN Products ON PD.ProductsID = Products.ProductsID
		INNER JOIN Options ON PD.OptionsID = Options.OptionsID
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PD.eeCoverageLevelsID AND OC.OptionsID = Options.OptionsID 
		INNER JOIN PersonCoverage PC ON PC.PersonsID = PD.PersonsID AND PC.ProductsID = PD.ProductsID AND PC.OptionsID = PD.OptionsID
--		AND PC.eeCoverageLevelsID = PD.eeCoverageLevelsID 
WHERE	
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID
		AND (PD.CoverageEndDate >= @FromDate AND PD.CoverageEndDate <= @ToDate) 
--		AND eeEvents.eeEventsID <> '36'  Event not Termination (Removed 8/12/2003)
		AND PD.RecordStatusFlag = 0
		AND PD.SendStatusFlag in (0,1)
		AND Options.OptOutFlag <> 1 -- ttweb 2432

INSERT INTO 	#COBRA  -- Insert for dependents only
SELECT	Distinct
		'Dep', 	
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
		Employers.Name,
		PD.SendToCobraDate
FROM		
		Persons P
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID 
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID 
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID 
		INNER JOIN eePersonStatus ES ON ES.eePersonStatusID = P.eePersonStatusID 
		INNER JOIN PersonDependentCobraCoverage PD ON P.PersonsID = PD.PersonsID 
		INNER JOIN eeEvents ON eeEvents.eeEventsID = PD.eeEventsID 
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PD.eeEventsID AND EE.EmployersID = P.EmployersID 
		INNER JOIN Products ON PD.ProductsID = Products.ProductsID 
		INNER JOIN Options ON PD.OptionsID = Options.OptionsID 
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PD.eeCoverageLevelsID AND OC.OptionsID = Options.OptionsID	
		LEFT JOIN PersonCoverage PCov ON PCov.PersonsID = PD.PersonsID AND PCov.OptionsID = PD.OptionsID 
--		AND PCov.eeCoverageLevelsID = PD.eeCoverageLevelsID 
  		LEFT JOIN DependentCoverage DC ON PCov.PersonsCoverageID = DC.PersonsCoverageID 
-- (Removed 8/12/2003)		AND PD.DependentsID = DC.DependentsID
			AND DC.eeEventID = PD.eeEventsID AND DC.CoverageEndDate = PD.CoverageEndDate AND DC.EventDate = PD.EventDate
  		LEFT JOIN AppDependentCoverage ADC ON PCov.PersonsCoverageID = ADC.PersonsCoverageID 
			AND ADC.eeEventID = PD.eeEventsID AND ADC.CoverageEndDate = PD.CoverageEndDate AND ADC.EventDate = PD.EventDate
		INNER JOIN
			(Dependents D  
			INNER JOIN EmployerDependentRelation ED ON ED.eeDependentRelationID = D.eeDependentRelationID)
			 ON 
--			D.DependentsID = CASE WHEN PD.DependentsID IS NULL THEN DC.DependentsID ELSE PD.DependentsID END AND 
			D.DependentsID = Coalesce(PD.DependentsID,DC.DependentsID,ADC.DependentsID) AND 
			ED.EmployersID = P.EmployersID 

WHERE	
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID
		AND (PD.CoverageEndDate >= @FromDate AND PD.CoverageEndDate <= @ToDate) 
--		AND eeEvents.eeEventsID <> '36'  Event not Termination (Removed 8/12/2003)
		AND PD.RecordStatusFlag = 0
		AND PD.SendStatusFlag in (0,1) 
		AND Options.OptOutFlag <> 1 -- ttweb 2432

/* Special processing for event 36 not required. 8/12/2003
INSERT INTO 	#COBRA --Insert For Emp Only
SELECT	DISTINCT
		'Emp', 	
		P.LastName + ', ' + P.FirstName ,
		NULL ,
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
		PCov.Volume, 
		PCov.CoverageChangeDate, 
		PD.CoverageEndDate,
		ES.Description ,
		EE.EmployersEventName,
		EL.Name,
		Employers.Name
FROM  		
		Persons P 
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN eePersonStatus ES ON ES.eePersonStatusID = P.eePersonStatusID
		INNER JOIN Personcoverage PC ON  PC.personsid = P.personsid
		INNER JOIN PersonDependentCobraCoverage PD on PD.personsid = P.personsid 
		INNER JOIN eeEvents ON eeEvents.eeEventsID = PD.eeEventsID
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PD.eeEventsID AND EE.EmployersID = P.EmployersID
		INNER JOIN Products ON Products.ProductsID = PD.ProductsID
		INNER JOIN Options ON Options.OptionsID = PD.OptionsID
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PD.eeCoverageLevelsID AND OC.OptionsID = Options.OptionsID 
		INNER JOIN PersonCoverage PCov ON PCov.PersonsID = PD.PersonsID AND PCov.ProductsID = PD.ProductsID AND PCov.OptionsID = PD.OptionsID AND PCov.eeCoverageLevelsID = PD.eeCoverageLevelsID 
WHERE 
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID
		AND (PD.CoverageEndDate >= @FromDate AND PD.CoverageEndDate <= @ToDate) 
		AND eeEvents.eeEventsID = '36'
		AND PD.RecordStatusFlag <> 1
		AND PD.SendStatusFlag = 0
		AND Options.OptOutFlag <> 1 -- ttweb 2432


INSERT INTO 	#COBRA --Insert For depenents Only
SELECT	DISTINCT
		'Dep', 	
		P.LastName + ', ' + P.FirstName ,
		D.LastName + ', ' + D.FirstName ,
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
		DCov.CoverageChangeDate, 
		PD.CoverageEndDate,
		ES.Description ,
		EE.EmployersEventName,
		EL.Name,
		Employers.Name
FROM  		
		Persons P 
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		INNER JOIN eePersonStatus ES ON ES.eePersonStatusID = P.eePersonStatusID
		INNER JOIN Personcoverage PC ON  PC.personsid = P.personsid
		INNER JOIN PersonDependentCobraCoverage PD on PD.personsid = P.personsid 
		INNER JOIN eeEvents ON eeEvents.eeEventsID = PD.eeEventsID
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PD.eeEventsID AND EE.EmployersID = P.EmployersID 
		INNER JOIN Products ON Products.ProductsID = PD.ProductsID
		INNER JOIN Options ON Options.OptionsID = PD.OptionsID
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PD.eeCoverageLevelsID AND OC.OptionsID = Options.OptionsID	
		INNER JOIN (	Dependents D 
				INNER JOIN EmployerDependentRelation ED ON ED.eeDependentRelationID = D.eeDependentRelationID
				INNER JOIN DependentCoverage DC ON DC.dependentsid = D.dependentsid 
				
			      ) ON PD.eeeventsid = DC.eeeventid AND PD.PersonsID = D.PersonsID
		AND DATEDIFF (YYYY,PD.EventDate, DC.EventDate) = 0
		AND DATEDIFF(MM,PD.EventDate, DC.EventDate) = 0
		AND DATEDIFF (DD,PD.EventDate, DC.EventDate) = 0
		AND PC.personscoverageid = DC.personscoverageid 
		AND ED.EmployersID = P.EmployersID
		AND OC.OptionsID = Options.OptionsID	
		INNER JOIN PersonCoverage PCov ON PCov.PersonsID = PD.PersonsID AND PCov.OptionsID = PD.OptionsID AND PCov.eeCoverageLevelsID = PD.eeCoverageLevelsID 
		INNER JOIN DependentCoverage DCov ON PCov.PersonsCoverageID = DCov.PersonsCoverageID AND PD.DependentsID = DCov.DependentsID 
WHERE 
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID
		AND (PD.CoverageEndDate >= @FromDate AND PD.CoverageEndDate <= @ToDate) 
		AND eeEvents.eeEventsID = '36'
		AND PD.RecordStatusFlag <> 1
		AND PD.SendStatusFlag = 0
		AND Options.OptOutFlag <> 1 -- ttweb 2432

*/
SET NOCOUNT OFF

SELECT	*
FROM		#COBRA

DROP TABLE 	#COBRA


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


