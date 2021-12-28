if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_MissingDependentSSN]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_MissingDependentSSN]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



/**************************************************************************************************
FOR:		Missing Dependent SSN
CAMPUS VERSION:	4.5 
DATE CREATED:	[6/21/2002] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	list all campus dependents who dont have a valid SSN
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/19/2002	Jchospail	Incorporate changes for version 4.5
				Added EmployersID and GroupID parameters to the stored procedure.
8/7/02		Jchospail	Person status should come from custom table
9/5/2002	Jchospail	ttweb #2451
3/30/2003	sdarisipudi	Modified for Ver5.0 
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_MissingDependentSSN 
(@AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SELECT EmployersLocation.Name AS Location,
	Employers.Name As EmployerName,
	ES.PersonStatusName AS Status,
	CASE WHEN P.MiddleName IS NULL THEN P.LastName + ', ' + P.FirstName
		ELSE P.LastName +  ', ' + P.FirstName + ', '+ P.MiddleName 
	END AS EmployeeName,
	P.SSN AS EmployeeSSN,
	P.Email,
	CASE WHEN D.MiddleName IS NULL THEN D.LastName + ', ' + D.FirstName
		ELSE D.LastName +  ', ' + D.FirstName + ', '+ D.MiddleName 
	END AS [Dep/Bene Name],
	D.SSN AS DependentSSN,
	CASE D.IsBeneficiary 
		WHEN 1 THEN 'Beneficiary'
		WHEN 2 THEN 'Dependent'
		WHEN 3 THEN 'Both'
		ELSE 'None'
	END AS [Dependent or Beneficiary]

FROM    Persons P INNER JOIN Dependents D	ON P.PersonsID = D.PersonsID
	INNER JOIN EmployerPersonStatus ES ON ES.eePersonStatusID = P.eePersonStatusID --8/7/02
		AND ES.EmployersID = P.EmployersID -- ttweb #2451
	INNER JOIN EmpLocationAdmin ON EmplocationAdmin.EmployersLocationID = P.EmployersLocationID
	INNER JOIN EmployersLocation  ON EmployersLocation.EmployersLocationID = EmpLocationAdmin.EmployersLocationID
	INNER JOIN Employers ON Employers.EmployersID = P.EmployersID

WHERE D.SSN IS NULL
	AND P.TerminationDate IS NULL
	AND EmplocationAdmin.AdministrationID = @AdminID
	AND P.EmployersID = @EmployersID
	















GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_MissingDependentSSN]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_MissingDependentSSN]  TO [Campus_Reports]
GO

