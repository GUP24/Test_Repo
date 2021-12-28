SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON

GO

/**************************************************************************************************
FOR:		Employee History View
DATE CREATED:	[7/23/12]
AUTHOR: 	[Carlis]
DESCRIPTION:	History of a Person
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
***************************************************************************************************/

-- Test Data
--DECLARE  @SSN varchar(11),@EmployersID int,@PersonsID int,@LastName varchar(50),@EmployerKey varchar(30),@FirstName varchar(50)
--SELECT @PersonsID = 719475, @EmployersID = 98
-- End Test Data

CREATE  PROCEDURE [dbo].Rpt_PersonHistory
	@EmployersID int,
	@SSN varchar(11),
	@PersonsID int,
	@LastName varchar(50),
	@FirstName varchar(50),
	@EmployerKey varchar(30)

AS

SET NOCOUNT ON

SELECT DISTINCT	
	PH.LastName, 
	PH.FirstName,
	PH.MiddleName,
	PH.NameSuffix,
	PH.Email,
	PH.Address,
	PH.Address2,
	PH.City, 
	PH.State,
	PH.Zip,
	PH.AddressChangeDate,
	PH.SSN,
	PH.EmployersID,
	PH.PersonsID,
	PH.HCEFlag,
	PH.DateOfBirth,
	eeGender.GenderName,
	eeMaritalStatus.MaritalStatusName,
	PH.Title,
	PH.HireDate,
	PH.AdjustedHireDate,
	PH.eePersonStatusID,
	EmployerPersonStatus.PersonStatusName,
	PH.eeClassID,
	Classes.ClassName,
	PH.ClassDate,
	PH.EmployersLocationID,
	EmployersLocation.Name AS Location,
	PH.LocationChangeDate,
	PH.PayCycleID,
	PayCycle.PayCycleName,
	PayCycle.NbOfPayChecks,
	PH.LeaveofAbsenceDate,
	PH.LeaveofAbsenceReturnDate,
	PH.LTDDate,
	PH.LTDReturnDate,
	PH.TerminationDate,
	PH.LastTerminationDate,
	PH.TerminationReason,
	PH.RetirementDate,
	PH.DeathDate,
	PH.HistoryDataChangeDate AS ChangeDate,
	(SELECT
		CASE 	WHEN (SELECT Persons.PersonsID FROM Persons WHERE Persons.LogonID = PH.AuditLogonID) IS NOT NULL THEN
			(SELECT CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END FROM Persons WHERE Persons.LogonID = PH.AuditLogonID)
		ELSE
			CASE 	WHEN (SELECT Administration.AdministrationID FROM Administration WHERE Administration.LogonID = PH.AuditLogonID) IS NOT NULL THEN
				(SELECT CASE WHEN Administration.MiddleName IS NULL THEN Administration.LastName + ', ' + Administration.FirstName ELSE Administration.LastName + ', ' + Administration.FirstName + ' ' + Administration.MiddleName END FROM Administration WHERE Administration.LogonID = PH.AuditLogonID)
			When ( PH.AuditLogonID in (-5,-9)) then 'System Process'
			When (PH.AuditLogonID  = -99) then 'Inbound interface feed'
			When (PH.AuditLogonID < 0 and PH.AuditLogonID not in (-5,-9,-99)) then 'System Admin'
			Else 'Unknown'
			END
		END
	) AS ChangedBy
FROM 	PersonsHistory PH
		INNER JOIN EmployersLocation ON PH.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmployerPersonStatus ON EmployerPersonStatus.eePersonStatusID = PH.eePersonStatusID
			AND EmployerPersonStatus.employersID = PH.employersID
		LEFT JOIN PayCycle ON PayCycle.PayCycleID = PH.PayCycleID
		INNER JOIN Classes ON Classes.eeClassID = PH.eeClassID  AND Classes.EmployersID = PH.EmployersID
		INNER JOIN eeGender ON eeGender.eeGenderID = PH.eeGenderID
		INNER JOIN eeMaritalStatus ON eeMaritalStatus.eeMaritalStatusID = PH.eeMaritalStatusID
WHERE	ph.EmployersID = @EmployersID
		AND ph.SSN = CASE WHEN LEN(@SSN) = 11 THEN @SSN ELSE ph.SSN END
 		AND ph.PersonsID = CASE WHEN @PersonsID > 0 THEN @PersonsID ELSE ph.PersonsID END
		AND ph.LastName = CASE WHEN LEN(@LastName) > 0 THEN @LastName ELSE ph.LastName END
		AND ph.FirstName = CASE WHEN LEN(@FirstName) > 0 THEN @FirstName ELSE ph.FirstName END
		AND (ph.EmployerKey IS NULL OR ph.EmployerKey = CASE WHEN ph.EmployerKey IS NULL THEN ph.EmployerKey WHEN LEN(@EmployerKey) > 0 THEN @EmployerKey ELSE ph.EmployerKey END)
ORDER BY  	PH.HistoryDataChangeDate Desc