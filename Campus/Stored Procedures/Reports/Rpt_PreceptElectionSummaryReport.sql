if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_PreceptElectionSummaryReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PreceptElectionSummaryReport]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Rpt_PreceptElectionSummaryReport
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[Date] 
AUTHOR: 	[JChospail]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_PreceptElectionSummaryReport 
(@AdminID int , @EmployersID int, @GroupID int)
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
			MiddleName varchar(15),
			EmployeeSSN varchar(11),
			DependentSSN varchar(11),
			Relation varchar(50),
			HandicapStatus varchar(50),
			StudentStatus varchar(50),
			DOB DateTime,
			Gender char,
			State varchar(2),
			Zip varchar(10),
			Salary1 float,
			Salary2 float,
			ChangeDate DateTime,
			ProductName varchar(50),
			OptionName varchar(255),
			NetworkProvider varchar(100),
			PriorCoverage varchar(100),
			KeepCoverage varchar(100),
			CoverageLevel varchar(50),
			ElectedAmount float,
			PendingAmount float,
			EmployeeCost float,
			EmployerCost float,
			GoalAmount float,
			EventDate DateTime,
			EventName varchar(100)			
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
		CASE P.HandicapStatus
			WHEN	'1' THEN 'Handicap'
			ELSE 	NULL
		END ,
		NULL,
		P.DateOfBirth,	
		CASE P.eeGenderID 
			WHEN '1' THEN 'M'
			WHEN '2' THEN 'F'
		END AS Gender,
		P.State,
		P.Zip,
		PS.Salary1Value,
		PS.Salary2Value,
		PC.CoverageChangeDate,
		PR.ProductName,
		O.OptionName,
		PC.PCPName1,
		O1.OrgFieldValue,
		O2.OrgFieldValue,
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
		ISNULL(PC.MonthlyPremium,0) ,
		PC.GoalAmount,
		PC.EventDate,
		EE.EmployersEventName		
FROM		
		Persons	 P
		INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
			AND PC.EmployersID = P.EmployersID
		INNER JOIN Products PR ON PR.ProductsID = PC.ProductsID
			AND PR.EmployersID = PC.EmployersID
		INNER JOIN Options O ON O.OptionsID = PC.OptionsID
			AND O.EmployersID = PC.EmployersID
			AND O.ProductsID = PC.ProductsID
		INNER JOIN PersonSalaryValue PS ON PS.PersonsID = P.PersonsID
			AND PS.EmployersID = P.EmployersID
		INNER JOIN EmployersEvents EE ON EE.eeEventsID = PC.eeEventID
			AND EE.EmployersID = PC.EmployersID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
			AND EA.EmployersID = P.EmployersID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
		LEFT JOIN OrgFieldsValues O1 ON O1.OrgFieldID = PO.OrgField1ID
			AND O1.EmployersID = PO.EmployersID
		LEFT JOIN OrgFieldsValues O2 ON O2.OrgFieldID = PO.OrgField2ID
			AND O2.EmployersID = PO.EmployersID
		LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
			AND OC.OptionsID = O.OptionsID
			AND OC.EmployersID = PC.EmployersID
WHERE		
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID	
		AND (P.TerminationDate >= GetDate() OR P.TerminationDate IS NULL)
		AND (PC.CoverageEndDate >= GetDate() OR PC.CoverageEndDate IS NULL)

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
		CASE D.eeDependentStatusID
			WHEN	'2' THEN 'Handicap'
			ELSE 	NULL
		END ,
		CASE D.eeDependentStatusID
			WHEN	'3' THEN 'Student'
			WHEN	'4' THEN 'Handicap-Student'
			ELSE 	NULL
		END,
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

		DCH.CoverageChangeDate,
		PR.ProductName,
		O.OptionName,
		PC.PCPName1,
		NULL,
		NULL,
		OC.CoverageName,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		DCH.EventDate,
		EE.EmployersEventName	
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
		AND (P.TerminationDate >= GetDate() OR P.TerminationDate IS NULL)
		AND (PC.CoverageEndDate >= GetDate() OR PC.CoverageEndDate IS NULL)

SET NOCOUNT OFF

SELECT 	* 
FROM 		#TEMP
--ORDER BY	PersonsID,PersonFlag desc ,LastName,FirstName,MiddleName,EmployeeSSN
ORDER BY 	PersLastName,PersFirstName,PersMiddleName,EmployeeSSN,PersonFlag desc	

DROP TABLE #TEMP










































GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PreceptElectionSummaryReport]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PreceptElectionSummaryReport]  TO [Campus_Reports]
GO

