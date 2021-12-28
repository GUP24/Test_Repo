SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		History of Beneficiary
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[3/18/02] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/6/02		JChospail	Remove restriction by Admin logic as PersonsID is unique accross companies
				Join BeneficiaryCoveragePercentsHistory with Persons table and products table instead of PersonCoverage table
4/16/2003	sdarisipudi	Modified for Ver5.0; 
9/5/2003	pphillips	Per TTWEB #4368 Added sort on UpdateDate field.
09/08/2004	yogesh		changed the logon name text to 'System Process' if AuditLogonID in (-5,-9) 
													' Interface Load' if AuditLogonID = -99
													'System Admin' for all other AuditLogonID's
6/10/2009	Carlis		Handle null middle names
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_BeneficiaryHistoryReview 
(@PersonsID int, @AdministrationID int, @ProductsID int)

AS
SET NOCOUNT ON

SELECT 	Dependents.LastName,
		Dependents.FirstName,
		IsNull(Dependents.MiddleName,'')[MiddleName],
		BCPH.DependentsID,
		Products.ProductName,
		CASE BCPH.IsPrimary WHEN 0 THEN 'Primary' ELSE 'Contingent' END AS 'Primary/Contingent',
		BCPH.Percentage,
		BCPH.AssignmentDate,
		BCPH.HistoryDataChangeDate AS ChangeDate,
		(SELECT 
		CASE 	WHEN (SELECT Persons.PersonsID FROM Persons WHERE Persons.LogonID = BCPH.AuditLogonID) IS NOT NULL THEN
		(SELECT CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END FROM Persons WHERE Persons.LogonID = BCPH.AuditLogonID)
		ELSE
		CASE 	WHEN (SELECT Administration.AdministrationID FROM Administration WHERE Administration.LogonID = BCPH.AuditLogonID) IS NOT NULL THEN
			(SELECT CASE WHEN Administration.MiddleName IS NULL THEN Administration.LastName + ', ' + Administration.FirstName ELSE Administration.LastName + ', ' + Administration.FirstName + ' ' + Administration.MiddleName END FROM Administration WHERE Administration.LogonID = BCPH.AuditLogonID) 
			When ( BCPH.AuditLogonID in (-5,-9)) then 'System Process'
			When (BCPH.AuditLogonID  = -99) then 'Inbound interface feed'
			When (BCPH.AuditLogonID < 0 and BCPH.AuditLogonID not in (-5,-9,-99)) then 'System Admin'
			Else 'Unknown'
			END
		END) AS ChangedBy, 
		BCPH.EmployerKey
		
FROM 		Persons 
		INNER JOIN PersonCoverage ON Persons.PersonsID = PersonCoverage.PersonsID
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID
		INNER JOIN Dependents ON Dependents.PersonsID = Persons.PersonsID
		INNER JOIN BeneficiaryCoveragePercentsHistory BCPH ON Persons.PersonsID = BCPH.PersonsID AND Dependents.DependentsID = BCPH.DependentsID AND BCPH.ProductsID = PersonCoverage.ProductsID

WHERE 	Persons.PersonsID = @PersonsID
		AND PersonCoverage.ProductsID = @ProductsID
		AND BCPH.IsPrimary IN (1,0) 
ORDER BY 	BCPH.HistoryDataChangeDate DESC, BCPH.UpdateNumber DESC

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
