if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_PreceptEESummary]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PreceptEESummary]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		Rpt_PreceptEESummary
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[Date] 
AUTHOR: 	[]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_PreceptEESummary 
(@AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SELECT	P.LastName,
		P.FirstName,
		P.MiddleName,
		P.SSN AS[Employee SSN],
		P.DateOfBirth AS [DOB],	
		CASE P.eeGenderID 
			WHEN '1' THEN 'M'
			WHEN '2' THEN 'F'
		END AS Gender,	
		EM.MaritalStatusName AS [Marital Status],	
		P.Address AS [Address1],
		P.Address2 AS [Address2],
		P.City,
		P.State,
		P.Zip,
		P.HomePhone AS [Home Phone],
		P.Email,
		EPS.PersonStatusName AS [Employee Status],
		P.HireDate AS [Hire Date],
		P.AdjustedHireDate AS [Rehire Date],
		PS.Salary1Value AS Salary1,
		PS.Salary2Value AS Salary2
FROM		
		Persons	 P
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployerPersonStatus EPS ON EPS.eePersonStatusID = P.eePersonStatusID
			AND EPS.EmployersID = P.EmployersID
		INNER JOIN eeMaritalStatus EM ON EM.eeMaritalStatusID = P.eeMaritalStatusID
		LEFT OUTER  JOIN PersonSalaryValue PS ON PS.PersonsID = P.PersonsID
WHERE		
		EA.AdministrationID = @AdminID
		AND P.EmployersID = @EmployersID	
		
ORDER BY	P.LastName,P.FirstName,P.MiddleName









GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PreceptEESummary]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PreceptEESummary]  TO [Campus_Reports]
GO

