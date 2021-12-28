SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON

GO

/**************************************************************************************************
FOR:		Employee InfoField History View
DATE CREATED:	[7/23/12]
AUTHOR: 	[Carlis]
DESCRIPTION:	History of a Persons Info Fields
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
***************************************************************************************************/

-- Test Data
--DECLARE  @SSN varchar(11),@EmployersID int,@PersonsID int,@LastName varchar(50),@EmployerKey varchar(30),@FirstName varchar(50)
--SELECT @PersonsID = 126864, @EmployersID = 35
-- End Test Data

CREATE  PROCEDURE [dbo].Rpt_PersonInfoValueHistory
	@EmployersID int,
	@SSN varchar(11),
	@PersonsID int,
	@LastName varchar(50),
	@FirstName varchar(50),
	@EmployerKey varchar(30)

AS

SET NOCOUNT ON

SELECT DISTINCT	
	p.LastName, 
	p.FirstName,
	p.SSN,
	po.InfoField1,
	o1.InfoField1Label,
	po.InfoField2,
	o1.InfoField2Label,
	po.InfoField3,
	o1.InfoField3Label,
	po.InfoField4,
	o1.InfoField4Label,
	po.InfoField5,
	o1.InfoField5Label,
	po.InfoField6,
	o1.InfoField6Label,
	po.InfoField7,
	o1.InfoField7Label,
	po.InfoField8,
	o1.InfoField8Label,
	po.HistoryDataChangeDate AS ChangeDate,
	(SELECT
		CASE 	WHEN (SELECT Persons.PersonsID FROM Persons WHERE Persons.LogonID = p.AuditLogonID) IS NOT NULL THEN
			(SELECT CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END FROM Persons WHERE Persons.LogonID = p.AuditLogonID)
		ELSE
			CASE 	WHEN (SELECT Administration.AdministrationID FROM Administration WHERE Administration.LogonID = p.AuditLogonID) IS NOT NULL THEN
				(SELECT CASE WHEN Administration.MiddleName IS NULL THEN Administration.LastName + ', ' + Administration.FirstName ELSE Administration.LastName + ', ' + Administration.FirstName + ' ' + Administration.MiddleName END FROM Administration WHERE Administration.LogonID = p.AuditLogonID)
			When ( p.AuditLogonID in (-5,-9)) then 'System Process'
			When (p.AuditLogonID  = -99) then 'Inbound interface feed'
			When (p.AuditLogonID < 0 and p.AuditLogonID not in (-5,-9,-99)) then 'System Admin'
			Else 'Unknown'
			END
		END
	) AS ChangedBy
FROM 	Persons p
		INNER JOIN PersonInfoValueHistory po ON p.PersonsID = po.PersonsID
		LEFT OUTER JOIN EmployerInfoLabel o1 ON po.EmployersID = o1.EmployersID
WHERE	p.EmployersID = @EmployersID
		AND p.SSN = CASE WHEN LEN(@SSN) = 11 THEN @SSN ELSE p.SSN END
 		AND p.PersonsID = CASE WHEN @PersonsID > 0 THEN @PersonsID ELSE p.PersonsID END
		AND p.LastName = CASE WHEN LEN(@LastName) > 0 THEN @LastName ELSE p.LastName END
		AND p.FirstName = CASE WHEN LEN(@FirstName) > 0 THEN @FirstName ELSE p.FirstName END
		AND (p.EmployerKey IS NULL OR p.EmployerKey = CASE WHEN p.EmployerKey IS NULL THEN p.EmployerKey WHEN LEN(@EmployerKey) > 0 THEN @EmployerKey ELSE p.EmployerKey END)
ORDER BY  	po.HistoryDataChangeDate Desc

