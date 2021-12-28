SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON

GO

/**************************************************************************************************
FOR:		MultiLevel Coverage History View
DATE CREATED:	[7/23/12]
AUTHOR: 	[Carlis]
DESCRIPTION:	History of person multilevel coverage records
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
***************************************************************************************************/

-- Test Data
--DECLARE  @SSN varchar(11),@EmployersID int,@PersonsID int,@LastName varchar(50),@EmployerKey varchar(30),@FirstName varchar(50)
--SELECT @PersonsID = 719475, @EmployersID = 98
-- End Test Data

CREATE  PROCEDURE [dbo].Rpt_PersonsLevelCoverageHistory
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
		plch.LevelFlag,
		ol.LevelName,
		plch.LevelAmount,
		plch.HistoryDataChangeDate,
		(SELECT
			CASE 	WHEN (SELECT Persons.PersonsID FROM Persons WHERE Persons.LogonID = plch.AuditLogonID) IS NOT NULL THEN
				(SELECT CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END FROM Persons WHERE Persons.LogonID = plch.AuditLogonID)
			ELSE
				CASE 	WHEN (SELECT Administration.AdministrationID FROM Administration WHERE Administration.LogonID = plch.AuditLogonID) IS NOT NULL THEN
					(SELECT CASE WHEN Administration.MiddleName IS NULL THEN Administration.LastName + ', ' + Administration.FirstName ELSE Administration.LastName + ', ' + Administration.FirstName + ' ' + Administration.MiddleName END FROM Administration WHERE Administration.LogonID = plch.AuditLogonID)
				When ( plch.AuditLogonID in (-5,-9)) then 'System Process'
				When (plch.AuditLogonID  = -99) then 'Inbound interface feed'
				When (plch.AuditLogonID < 0 and plch.AuditLogonID not in (-5,-9,-99)) then 'System Admin'
				Else 'Unknown'
				END
			END
		) AS ChangedBy
FROM	PersonsLevelCoverageHistory plch
		INNER JOIN  OptionsLevels ol ON ol.OptionsLevelsID = plch.OptionsLevelsID
		INNER JOIN Persons p ON p.PersonsID = plch.PersonsID
WHERE	p.EmployersID = @EmployersID
		AND p.SSN = CASE WHEN LEN(@SSN) = 11 THEN @SSN ELSE p.SSN END
 		AND p.PersonsID = CASE WHEN @PersonsID > 0 THEN @PersonsID ELSE p.PersonsID END
		AND p.LastName = CASE WHEN LEN(@LastName) > 0 THEN @LastName ELSE p.LastName END
		AND p.FirstName = CASE WHEN LEN(@FirstName) > 0 THEN @FirstName ELSE p.FirstName END
		AND (p.EmployerKey IS NULL OR p.EmployerKey = CASE WHEN p.EmployerKey IS NULL THEN p.EmployerKey WHEN LEN(@EmployerKey) > 0 THEN @EmployerKey ELSE p.EmployerKey END)
ORDER BY plch.LevelFlag,plch.HistoryDataChangeDate
