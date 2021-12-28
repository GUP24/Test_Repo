if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_BenefitHistoryView]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_BenefitHistoryView]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		History of Benefit
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[3/18/02] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/6/02		JChospail	Remove restriction by Admin logic as PersonsID is unique accross companies
				Include logic for post/pre tax
				Eventname should be from custom event table instead of system events table
4/16/2003	sdarisipudi	Modified for Ver5.0; 
09/02/2004	yogesh		changed the logon name text to 'System Process' if AuditLogonID in (-5,-9) 
													' Interface Load' if AuditLogonID = -99
													'System Admin' for all other AuditLogonID's

***************************************************************************************************/


CREATE PROCEDURE  dbo.Rpt_BenefitHistoryView 
(@PersonsID int, @AdministrationID int, @ProductsID int)

AS

set nocount on

SELECT 	DISTINCT 
		PCH.ProductsID,
		Products.ProductName,
		Options.OptionName,
		OptionsCoverageLevels.CoverageName,
		PCH.ProductStartDate,
		PCH.CarrierStartDate,
		PCH.CarrierTerminationDate,
		PCH.ProdOptCovTerminationDate,
		PCH.CoverageCostChangeDate,
		PCH.PseudoSSN,
		PCH.Rate,
		PCH.RatePer,
		PCH.TaxFlag,
		--PCH.eeCoverageLevelsID,
		PCH.Volume,
		PCH.GoalAmount,
		PCH.PayPeriodCostPre,
		PCH.PayPeriodCostPost,
		PCH.MonthlyCostPre, 
		PCH.MonthlyCostPost,
		PCH.MonthlyPremium,
		PCH.CoverageBeginDate,	
		PCH.CoverageEndDate,
		PCH.CoverageChangeDate,
		--eeEvents.EventName,
		EmployersEvents.EmployersEventName,
		PCH.EventDate,
		PCH.AssignmentDate,
		PCH.TerminationAssignmentDate,
		PCH.PriorCoverageMonth,
		PCH.HistoryDataChangeDate, 
		eeElectionType.ElectionName,
		CASE Products.COBRA_Flag WHEN 0 THEN 'No' ELSE 'Yes' END AS 'COBRA Eligible',
		(SELECT 
			CASE 	WHEN (SELECT Persons.PersonsID FROM Persons WHERE Persons.LogonID = PCH.AuditLogonID) IS NOT NULL THEN
				(SELECT CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END FROM Persons WHERE Persons.LogonID = PCH.AuditLogonID)
			ELSE
				CASE 	WHEN (SELECT Administration.AdministrationID FROM Administration WHERE Administration.LogonID = PCH.AuditLogonID) IS NOT NULL THEN
				(SELECT CASE WHEN Administration.MiddleName IS NULL THEN Administration.LastName + ', ' + Administration.FirstName ELSE Administration.LastName + ', ' + Administration.FirstName + ' ' + Administration.MiddleName END FROM Administration WHERE Administration.LogonID = PCH.AuditLogonID) 
				When ( PCH.AuditLogonID in (-5,-9)) then 'System Process'
				When (PCH.AuditLogonID  = -99) then 'Inbound interface feed'
				When (PCH.AuditLogonID < 0 and PCH.AuditLogonID not in (-5,-9,-99)) then 'System Admin'
				Else 'Unknown'
				END
		END) 
		AS ChangedBy, 
		PCH.EmployerKey,
		PCH.PCPName1,
		PCH.PCPName2,
		PCH.EstPCP1Patient,
		PCH.EstPCP2Patient,
		PCH.ReasonID,
		PCH.ReasonText,
		PCH.BillingCode,
		PCH.UpdateNumber


FROM 		Persons
		INNER JOIN PersonCoverageHistory PCH ON PCH.PersonsID = Persons.PersonsID
 		INNER JOIN Products ON PCH.ProductsID = Products.ProductsID
		INNER JOIN Options ON PCH.OptionsID = Options.OptionsID
		--INNER JOIN eeEvents ON PCH.eeEventID = eeEvents.eeEventsID
		INNER JOIN EmployersEvents ON EmployersEvents.eeEventsID = PCH.eeEventID -- 8/6/02
			AND EmployersEvents.EmployersID = PCH.EmployersID
		INNER JOIN eeElectionType ON eeElectionType.eeElectionTypeID = PCH.eeElectionTypeID
		LEFT JOIN OptionsCoverageLevels ON PCH.eeCoverageLevelsID = OptionsCoverageLevels.eeCoverageLevelsID AND PCH.OptionsID = OptionsCoverageLevels.OptionsID 

WHERE 	Persons.PersonsID = @PersonsID
		AND PCH.ProductsID = @ProductsID

ORDER BY	PCH.HistoryDataChangeDate DESC, PCH.UpdateNumber DESC

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

