SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON

GO

/**************************************************************************************************
FOR:		Employee OrgField History View
DATE CREATED:	[7/23/12]
AUTHOR: 	[Carlis]
DESCRIPTION:	History of a Persons OrgFields
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
***************************************************************************************************/

-- Test Data
--DECLARE  @SSN varchar(11),@EmployersID int,@PersonsID int,@LastName varchar(50),@EmployerKey varchar(30),@FirstName varchar(50)
--SELECT @PersonsID = 111306, @EmployersID = 24
-- End Test Data

CREATE  PROCEDURE [dbo].Rpt_PersonOrgFieldHistory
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
	po.OrgField1ID,
	o1.OrgFieldLabel [OrgField1Label],
	o1.OrgFieldValue [OrgField1Value],
	po.OrgField2ID,
	o2.OrgFieldLabel [OrgField2Label],
	o2.OrgFieldValue [OrgField2Value],
	po.OrgField3ID,
	o3.OrgFieldLabel [OrgField3Label],
	o3.OrgFieldValue [OrgField3Value],
	po.OrgField4ID,
	o4.OrgFieldLabel [OrgField4Label],
	o4.OrgFieldValue [OrgField4Value],
	po.OrgField5ID,
	o5.OrgFieldLabel [OrgField5Label],
	o5.OrgFieldValue [OrgField5Value],
	po.OrgField6ID,
	o6.OrgFieldLabel [OrgField6Label],
	o6.OrgFieldValue [OrgField6Value],
	po.OrgField7ID,
	o7.OrgFieldLabel [OrgField7Label],
	o7.OrgFieldValue [OrgField7Value],
	po.OrgField8ID,
	o8.OrgFieldLabel [OrgField8Label],
	o8.OrgFieldValue [OrgField8Value],
	po.OrgField9ID,
	o9.OrgFieldLabel [OrgField9Label],
	o9.OrgFieldValue [OrgField9Value],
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
		INNER JOIN PersonOrgValueHistory po ON p.PersonsID = po.PersonsID
		LEFT OUTER JOIN OrgFieldsValues o1 ON po.OrgField1ID = o1.OrgFieldID
		LEFT OUTER JOIN OrgFieldsValues o2 ON po.OrgField2ID = o2.OrgFieldID
		LEFT OUTER JOIN OrgFieldsValues o3 ON po.OrgField3ID = o3.OrgFieldID
		LEFT OUTER JOIN OrgFieldsValues o4 ON po.OrgField4ID = o4.OrgFieldID
		LEFT OUTER JOIN OrgFieldsValues o5 ON po.OrgField5ID = o5.OrgFieldID
		LEFT OUTER JOIN OrgFieldsValues o6 ON po.OrgField6ID = o6.OrgFieldID
		LEFT OUTER JOIN OrgFieldsValues o7 ON po.OrgField7ID = o7.OrgFieldID
		LEFT OUTER JOIN OrgFieldsValues o8 ON po.OrgField8ID = o8.OrgFieldID
		LEFT OUTER JOIN OrgFieldsValues o9 ON po.OrgField9ID = o9.OrgFieldID
WHERE	p.EmployersID = @EmployersID
		AND p.SSN = CASE WHEN LEN(@SSN) = 11 THEN @SSN ELSE p.SSN END
 		AND p.PersonsID = CASE WHEN @PersonsID > 0 THEN @PersonsID ELSE p.PersonsID END
		AND p.LastName = CASE WHEN LEN(@LastName) > 0 THEN @LastName ELSE p.LastName END
		AND p.FirstName = CASE WHEN LEN(@FirstName) > 0 THEN @FirstName ELSE p.FirstName END
		AND (p.EmployerKey IS NULL OR p.EmployerKey = CASE WHEN p.EmployerKey IS NULL THEN p.EmployerKey WHEN LEN(@EmployerKey) > 0 THEN @EmployerKey ELSE p.EmployerKey END)
ORDER BY  	po.HistoryDataChangeDate Desc

