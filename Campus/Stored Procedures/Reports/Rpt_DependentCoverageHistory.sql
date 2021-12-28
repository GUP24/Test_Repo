SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON

GO

/**************************************************************************************************
FOR:		Dependent Coverage History View
DATE CREATED:	[7/23/12]
AUTHOR: 	[Carlis]
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
***************************************************************************************************/
-- Test Data
--DECLARE  @SSN varchar(11),@EmployersID int,@PersonsID int,@LastName varchar(50),@EmployerKey varchar(30),@FirstName varchar(50)
--SELECT @ssn = '002-42-8053', @EmployersID = 24
-- End Test Data

CREATE  PROCEDURE [dbo].Rpt_DependentCoverageHistory
	@EmployersID int,
	@SSN varchar(11),
	@PersonsID int,
	@LastName varchar(50),
	@FirstName varchar(50),
	@EmployerKey varchar(30)

AS

SET NOCOUNT ON
 
SELECT  p.SSN,
		p.FirstName,
		p.LastName,
		d.FirstName,
		d.LastName,
		d.MiddleName,
		d.SSN,
		dc.HistoryDataChangeDate,
		dc.eeEventID,
		ee.EmployersEventName,
		dc.EventDate,
		(SELECT
			CASE 	WHEN (SELECT Persons.PersonsID FROM Persons WHERE Persons.LogonID = dc.AuditLogonID) IS NOT NULL THEN
				(SELECT CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END FROM Persons WHERE Persons.LogonID = dc.AuditLogonID)
			ELSE
				CASE 	WHEN (SELECT Administration.AdministrationID FROM Administration WHERE Administration.LogonID = dc.AuditLogonID) IS NOT NULL THEN
					(SELECT CASE WHEN Administration.MiddleName IS NULL THEN Administration.LastName + ', ' + Administration.FirstName ELSE Administration.LastName + ', ' + Administration.FirstName + ' ' + Administration.MiddleName END FROM Administration WHERE Administration.LogonID = dc.AuditLogonID)
				When ( dc.AuditLogonID in (-5,-9)) then 'System Process'
				When (dc.AuditLogonID  = -99) then 'Inbound interface feed'
				When (dc.AuditLogonID < 0 and dc.AuditLogonID not in (-5,-9,-99)) then 'System Admin'
				Else 'Unknown'
				END
			END
		) AS ChangedBy,
		dc.ReasonText,
		dc.DataChangeDate,
		dc.AssignmentDate,
		pc.ProductsID,
		ProductName,
		dc.ProductStartDate,
		pr.ProductPlanStartDate,		
		pc.OptionsID,
		o.OptionName,
		o.OptionStartDate,
		o.OptionTerminationDate,
		pc.eeCoverageLevelsID,
		cl.CoverageLevelDescription,
		dc.CoverageBeginDate,
		dc.CoverageChangeDate,
		dc.CoverageEndDate,
		pc.ProdOptCovTerminationDate,
		pc.Volume,
		pc.OriginalVolume,
		pc.VolumeAge,
		pc.TerminationAssignmentDate,
		pc.eeElectionTypeID,
		et.ElectionName,
		pc.CoverageCostChangeDate,
		pc.MonthlyCostPre,
		pc.MonthlyCostPost,
		pc.PayPeriodCostPre,
		pc.PayPeriodCostPost,
		pc.MonthlyPremium,
		pc.Rate,
		pc.RatePer
FROM	DependentCoverageHistory dc
		INNER JOIN Dependents d ON dc.DependentsID = d.DependentsID
		INNER JOIN Persons p ON p.PersonsID = d.PersonsID
		INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID
		INNER JOIN EmployersEvents ee ON dc.eeEventID = ee.eeEventsID AND p.EmployersID = ee.EmployersID
		INNER JOIN Products pr ON pc.ProductsID = pr.ProductsID
		INNER JOIN Options o ON pc.OptionsID = o.OptionsID
		INNER JOIN eeCoverageLevels cl ON pc.eeCoverageLevelsID = cl.eeCoverageLevelsID
		INNER JOIN eeElectionType et ON pc.eeElectionTypeID = et.eeElectionTypeID
WHERE	p.EmployersID = @EmployersID
		AND p.SSN = CASE WHEN LEN(@SSN) = 11 THEN @SSN ELSE p.SSN END
 		AND p.PersonsID = CASE WHEN @PersonsID > 0 THEN @PersonsID ELSE p.PersonsID END
		AND p.LastName = CASE WHEN LEN(@LastName) > 0 THEN @LastName ELSE p.LastName END
		AND p.FirstName = CASE WHEN LEN(@FirstName) > 0 THEN @FirstName ELSE p.FirstName END
		AND (p.EmployerKey IS NULL OR p.EmployerKey = CASE WHEN p.EmployerKey IS NULL THEN p.EmployerKey WHEN LEN(@EmployerKey) > 0 THEN @EmployerKey ELSE p.EmployerKey END)
		AND d.IsBeneficiary IN (2,3)
ORDER BY p.PersonsID,dc.PersonsCoverageID,d.DependentsID,dc.historydatachangedate