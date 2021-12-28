
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		History of Covered Dependents
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[3/19/02] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/5/02		JChospail	Also EventName should come from custom event table instead of eeEvents table
				Remove logic for selecting by AdministrationID as PersonsID is going to be unique across companies.
				Added Overage Flag
4/18/2003	sdarisipudi	Modified for Ver5.0; 
9/9/2003	pphillips	Per TTWEB #4368.  Added sort by UpdateNumber.
09/08/2004	yogesh		changed the logon name text to 'System Process' if AuditLogonID in (-5,-9) 
													' Interface Load' if AuditLogonID = -99
													'System Admin' for all other AuditLogonID's
12/3/2009	Subhash		Verificationflag field added to the output 0-'Unverified' 1- verified 2-Rejected QC#10394
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_CoveredDependentsHistoryView 
(@PersonsID int, @AdministrationID int, @ProductsID int)

AS
SET NOCOUNT ON
SELECT  DISTINCT Dependents.LastName,
	Dependents.FirstName,
	Dependents.MiddleName,
	DCH.DependentsID,
	Options.OptionName,
	DCH.ProductStartDate,
	DCH.PseudoSSN,
	DCH.PersonsCoverageID,
	DCH.CoverageBeginDate AS CoverageBegin,
	DCH.CoverageEndDate AS CoverageEnd,
	DCH.CoverageChangeDate AS CoverageChange,
	EmployersEvents.EmployersEventName,
	DCH.EventDate,
	DCH.AssignmentDate,
	DCH.TerminationAssignmentDate,
	DCH.PriorCoverageMonth,
	DCH.EstPCP1Patient,
	DCH.EstPCP2Patient,
	DCH.ReasonID,
	DCH.ReasonText,
	DCH.OverageCoverageFlag,
	DCH.HistoryDataChangeDate AS ChangeDate, --jchospail 5/14/2002
	(SELECT 
	CASE 	WHEN (SELECT Persons.PersonsID FROM Persons WHERE Persons.LogonID = DCH.AuditLogonID) IS NOT NULL THEN
		(SELECT CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END FROM Persons WHERE Persons.LogonID = DCH.AuditLogonID)
		ELSE
		CASE 	WHEN (SELECT Administration.AdministrationID FROM Administration WHERE Administration.LogonID = DCH.AuditLogonID) IS NOT NULL THEN
			(SELECT CASE WHEN Administration.MiddleName IS NULL THEN Administration.LastName + ', ' + Administration.FirstName ELSE Administration.LastName + ', ' + Administration.FirstName + ' ' + Administration.MiddleName END FROM Administration WHERE Administration.LogonID = DCH.AuditLogonID) 
			When ( DCH.AuditLogonID in (-5,-9)) then 'System Process'
			When (DCH.AuditLogonID  = -99) then 'Inbound interface feed'
			When (DCH.AuditLogonID < 0 and DCH.AuditLogonID not in (-5,-9,-99)) then 'System Admin'
			Else 'Unknown'
			END
	END) AS ChangedBy, 
	DCH.EmployerKey,
	DCH.PCPName1 AS PCPID,
	DCH.PCPName2 AS 'PCP-2 ID',
	CASE DCH.OverageCoverageFlag WHEN 0 THEN 'No' ELSE 'Yes' END AS Overage,
	eeElectionType.ElectionName AS ElectionType,
	CASE Dependents.VerificationFlag WHEN 0 THEN 'Unverified' 
		      WHEN 1 THEN 'Verified' 
		      WHEN 2 THEN 'Rejected' 
	END AS 'VerificationFlag',
	--DCH.UpdateNumber jchospail 4/25/02
	DCH.UpdateNumber 
	
FROM		Persons
	 	INNER JOIN PersonCoverage ON Persons.PersonsID = PersonCoverage.PersonsID
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID
		INNER JOIN Options ON Options.OptionsID = PersonCoverage.OptionsID
		INNER JOIN eeElectionType ON eeElectionType.eeElectionTypeID = PersonCoverage.eeElectionTypeID
		INNER JOIN Dependents ON Dependents.PersonsID = Persons.PersonsID
		INNER JOIN DependentCoverageHistory DCH ON PersonCoverage.PersonsCoverageID = DCH.PersonsCoverageID AND Dependents.DependentsID = DCH.DependentsID
		INNER JOIN EmployersEvents ON EmployersEvents.eeEventsID = DCH.eeEventID --jchospail 8/6/2002 take eventname from custom event table
			AND EmployersEvents.EmployersID = Persons.EmployersID

WHERE 	Persons.PersonsID = @PersonsID
		AND PersonCoverage.ProductsID = @ProductsID
		

ORDER BY  	UpdateNumber Desc  --DCH.HistoryDataChangeDate  DESC--jchospail 5/14/2002

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

