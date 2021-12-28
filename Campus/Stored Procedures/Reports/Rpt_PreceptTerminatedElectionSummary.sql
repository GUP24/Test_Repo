if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_PreceptTerminatedElectionSummary]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PreceptTerminatedElectionSummary]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Rpt_PreceptTerminatedElectionSummary
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[Date] 
AUTHOR: 	[JChospail]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_PreceptTerminatedElectionSummary 
(@FromDate DateTime, @ToDate DateTime , @AdminID int , @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

CREATE TABLE #TEMP(
			PersonsID int,
			PersonFlag int,
			PersLastName varchar(50),
			PersFirstName varchar(50),
			PersMiddleName varchar (15),
			LastName varchar(50),
			FirstName varchar(50),
			MiddleName varchar (15),
			[Employee SSN] varchar(11),
			[Dependent SSN] varchar(11),
			[Relationship code] varchar(50),
			DOB DateTime,
			Gender char,
			State varchar(2),
			Zip varchar(10),
			Salary1 float,
			Salary2 float,
			[Hire Date] SmallDateTime,
			[Term Date] SmallDateTime,		
			[Effective Date] DateTime,
			[Plan Description] varchar(50),
			[Election] varchar(255),
			[Network Provider] varchar(100),
			Coverage varchar(50),
			[Elected Amount] float,
			[Requested Amount] float,
			[Employee Monthly Cost] float,
			[Employer Monthly Cost] float				
			)

SET NOCOUNT ON

INSERT INTO 	#TEMP		
SELECT	P.PersonsID,
		1,
		P.LastName,
		P.FirstName,
		P.MiddleName,
		P.LastName,
		P.FirstName,
		P.MiddleName,
		P.SSN,
		NULL,
		'Self',
		P.DateOfBirth,	
		CASE P.eeGenderID 
			WHEN '1' THEN 'M'
			WHEN '2' THEN 'F'
		END AS Gender,
		P.State,
		P.Zip,
		PS.Salary1Value,
		PS.Salary2Value,
		P.HireDate,
		P.TerminationDate,
		PC.CoverageChangeDate,
		PR.ProductName,
		O.OptionName,
		PC.PCPName1,
		OC.CoverageName,
		PC.Volume,
		(	
			Select  		TOP 1 (PP.Volume )
			From 		PendingPersCoverage PP 
			Where 		PP.PersonsCoverageID = PC.PersonsCoverageID
			Order By  	PP.DataChangeDate Desc	

		) AS PendingVolume,
		CASE PC.TaxFlag 
			WHEN '1' THEN PC.MonthlyCostPre
			ELSE	PC.MonthlyCostPost
		END,
		ISNULL(PC.MonthlyPremium,0) 
		
FROM		
		Persons	 P
		INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
			AND PC.EmployersID = P.EmployersID
		INNER JOIN Products PR ON PR.ProductsID = PC.ProductsID
			AND PR.EmployersID = PC.EmployersID
		INNER JOIN Options O ON O.OptionsID = PC.OptionsID
			AND O.EmployersID = PC.EmployersID
			AND O.ProductsID = PC.ProductsID
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PC.eeEventID
			AND EE.EmployersID = PC.EmployersID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
			AND EA.EmployersID = P.EmployersID
		LEFT JOIN PersonSalaryValue PS ON PS.PersonsID = P.PersonsID
			AND PS.EmployersID = P.EmployersID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
		LEFT JOIN OrgFieldsValues O1 ON O1.OrgFieldID = PO.OrgField1ID
			AND O1.EmployersID = PO.EmployersID
		LEFT JOIN OrgFieldsValues O2 ON O2.OrgFieldID = PO.OrgField2ID
			AND O2.EmployersID = PO.EmployersID
		LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
			AND OC.OptionsID = O.OptionsID
			AND OC.EmployersID = PC.EmployersID
		
WHERE		
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID	
		AND (P.TerminationDate >= @FromDate AND P.TerminationDate <= @ToDate)
				
INSERT INTO 	#TEMP
SELECT	P.PersonsID,
		0,
		P.LastName,
		P.FirstName,
		P.MiddleName,
		D.LastName,
		D.FirstName,
		D.MiddleName,
		P.SSN,
		D.SSN,
		ED.RelationShipName,
		D.DateOfBirth,	
		CASE D.eeGenderID 
			WHEN '1' THEN 'M'
			WHEN '2' THEN 'F'
			ELSE NULL
		END AS Gender,
		CASE D.SameAddressAsPerson 
			WHEN '1' THEN P.State
			ELSE D.State
		END,
		CASE D.SameAddressAsPerson 
			WHEN '1' THEN P.Zip
			ELSE D.Zip
		END,
		NULL,
		NULL,
		NULL,
		CASE P.TerminationDate
			WHEN NULL THEN DCH.CoverageEndDate
			ELSE	P.TerminationDate
		END AS TerminationDate,
		DCH.CoverageChangeDate,
		PR.ProductName,
		O.OptionName,
		PC.PCPName1,
		OC.CoverageName,
		NULL,
		NULL,
		NULL,
		NULL
FROM 
		Persons P 
		INNER JOIN PersonCoverage PC ON PC.PersonsID = P.PersonsID
			AND PC.EmployersID = P.EmployersID
		INNER JOIN Dependents D ON P.PersonsID = D.PersonsID
			--AND D.EmployersID = P.EmployersID
		INNER JOIN DependentCoverage DCH ON DCH.DependentsID = D.DependentsID
			AND D.DependentsID = DCH.DependentsID
			AND DCH.PersonsCoverageID = PC.PersonsCoverageID
			--AND DCH.EmployersID = PC.EmployersID
		INNER JOIN EmployerDependentRelation ED ON ED.eeDependentRelationID = D.eeDependentRelationID
			AND ED.EmployersID = P.EmployersID
		INNER JOIN eeDependentStatus DS ON DS.eeDependentStatusID = D.eeDependentStatusID
		INNER JOIN Products PR ON PR.ProductsID = PC.ProductsID
			AND PR.EmployersID = PC.EmployersID
		INNER JOIN Options O ON O.OptionsID = PC.OptionsID
			AND O.ProductsID = PC.ProductsID
			AND O.EmployersID = PC.EmployersID
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PC.eeEventID
			AND EE.EmployersID = PC.EmployersID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
			AND EA.EmployersID = P.EmployersID
		LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
			AND OC.OptionsID = O.OptionsID
			AND OC.EmployersID = O.EmployersID
WHERE		
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID	
		AND((P.TerminationDate >= @FromDate AND P.TerminationDate <= @ToDate) OR (DCH.CoverageEndDate >=@FromDate AND DCH.CoverageEndDate <= @ToDate))
		
SET NOCOUNT OFF

SELECT 	* 
FROM 		#TEMP
--ORDER BY	PersonsID,PersonFlag desc ,LastName,FirstName,MiddleName,[Employee SSN]
ORDER BY	PersLastName,PersFirstName,PersMiddleName,[Employee SSN],PersonFlag desc

DROP TABLE #TEMP












































GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PreceptTerminatedElectionSummary]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PreceptTerminatedElectionSummary]  TO [Campus_Reports]
GO

