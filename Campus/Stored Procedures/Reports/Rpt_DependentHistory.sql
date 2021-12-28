SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON

GO

/**************************************************************************************************
FOR:		Dependent History View
DATE CREATED:	[7/23/12]
AUTHOR: 	[Carlis]
DESCRIPTION:	History of a Person
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
***************************************************************************************************/
-- Test Data
--DECLARE  @SSN varchar(11),@EmployersID int,@PersonsID int,@LastName varchar(50),@EmployerKey varchar(30),@FirstName varchar(50)
--SELECT @ssn = '002-42-8053', @EmployersID = 24
-- End Test Data

CREATE  PROCEDURE [dbo].Rpt_DependentHistory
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
		edr.RelationshipName,
		eeGender.GenderName,
		d.Address,
		d.Address2,
		d.City,
		d.State,
		d.Zip,
		d.PersonsID,
		d.DateOfBirth,
		eeDependentStatus.DependentStatusName,
		d.HistoryDataChangeDate AS ChangeDate,
		(SELECT
			CASE 	WHEN (SELECT Persons.PersonsID FROM Persons WHERE Persons.LogonID = d.AuditLogonID) IS NOT NULL THEN
				(SELECT CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END FROM Persons WHERE Persons.LogonID = d.AuditLogonID)
			ELSE
				CASE 	WHEN (SELECT Administration.AdministrationID FROM Administration WHERE Administration.LogonID = d.AuditLogonID) IS NOT NULL THEN
					(SELECT CASE WHEN Administration.MiddleName IS NULL THEN Administration.LastName + ', ' + Administration.FirstName ELSE Administration.LastName + ', ' + Administration.FirstName + ' ' + Administration.MiddleName END FROM Administration WHERE Administration.LogonID = d.AuditLogonID)
				When ( d.AuditLogonID in (-5,-9)) then 'System Process'
				When (d.AuditLogonID  = -99) then 'Inbound interface feed'
				When (d.AuditLogonID < 0 and d.AuditLogonID not in (-5,-9,-99)) then 'System Admin'
				Else 'Unknown'
				END
			END
		) AS ChangedBy

FROM	DependentsHistory d
		INNER JOIN Persons p ON p.PersonsID = d.PersonsID
		INNER JOIN EmployerDependentRelation edr ON d.eeDependentRelationID = edr.eeDependentRelationID and p.EmployersID = edr.EmployersID
		INNER JOIN eeGender ON eeGender.eeGenderID = d.eeGenderID
		INNER JOIN eeDependentStatus ON d.eeDependentStatusID = eeDependentStatus.eeDependentStatusID
WHERE	p.EmployersID = @EmployersID
		AND p.SSN = CASE WHEN LEN(@SSN) = 11 THEN @SSN ELSE p.SSN END
 		AND p.PersonsID = CASE WHEN @PersonsID > 0 THEN @PersonsID ELSE p.PersonsID END
		AND p.LastName = CASE WHEN LEN(@LastName) > 0 THEN @LastName ELSE p.LastName END
		AND p.FirstName = CASE WHEN LEN(@FirstName) > 0 THEN @FirstName ELSE p.FirstName END
		AND (p.EmployerKey IS NULL OR p.EmployerKey = CASE WHEN p.EmployerKey IS NULL THEN p.EmployerKey WHEN LEN(@EmployerKey) > 0 THEN @EmployerKey ELSE p.EmployerKey END)
		AND d.IsBeneficiary IN (2,3)
ORDER BY p.PersonsID,d.DependentsID,d.historydatachangedate