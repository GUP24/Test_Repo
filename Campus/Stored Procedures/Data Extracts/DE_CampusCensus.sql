if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[DE_CampusCensus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_CampusCensus]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		DE_CampusCensus
CAMPUS VERSION:	5.5 
DATE CREATED:	[04/29/2004] 
AUTHOR: 	[Al LaMontagne]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/29/2004	Al LaMontagne	Created
***************************************************************************************************/


CREATE PROCEDURE dbo.DE_CampusCensus 
(@AdminID int, @EmployersID int, @GroupID int, @IncludeTerms int)

AS
--declare @AdminID int, @EmployersID int, @GroupID int, @TermDate datetime

--select @AdminID = 1, @EmployersID = 1, @GroupID = 1
--set @IncludeTerms = 0
Declare @Cmd varchar(4000)

Set @Cmd = 'SELECT	P.LastName AS [Last Name],
		P.FirstName AS [First Name],
		P.MiddleName AS [Middle Name],
		CASE P.eeGenderID 
			WHEN "1" THEN "M"
			WHEN "2" THEN "F"
			ELSE "U"
		END AS Gender,
		P.SSN AS [SSN],
		Convert(varchar, P.DateOfBirth, 101) AS [Birth Date],	
		EM.MaritalStatusName AS [Marital Status],	
		P.Address AS [Address1],
		P.Address2 AS [Address2],
		P.City AS [City],
		P.State AS [State],
		P.Zip AS [Zip],
		P.HomePhone AS [Home Phone],
		EPS.PersonStatusName AS [Person Status],
		Convert(varchar, P.HireDate, 101) AS [Hire Date],
		Convert(varchar, P.AdjustedHireDate, 101) AS [Adj Hire Date],
		Convert(varchar, P.ClassDate, 101) AS [Class Date],
		Convert(varchar, P.TerminationDate, 101) AS [Termination Date],
		Convert(varchar, P.RetirementDate, 101) AS [Retire Date],
		Convert(varchar, P.LeaveOfAbsenceDate, 101) AS [LOA Date],
		Convert(varchar, P.LTDDate, 101) AS [LTD Date],
		EC.ClassName AS [Class],
		EL.Name AS [Location],
		P.Title AS [Title],
		P.Department AS [Department],
		P.Email AS [Email],
		CASE P.HandicapStatus 
			WHEN "0" THEN "Not Handicap"
			WHEN "1" THEN "Handicap"
			ELSE "Unknown"
		END AS [Handicap],
		PC.PayCycleName AS [Pay Cycle],
		PS.Salary1Value AS Salary1,
		PS.Salary2Value AS Salary2,
		PS.Salary3Value AS Salary3,
		PS.Salary4Value AS Salary4,
		PS.Salary5Value AS Salary5,
		PS.Salary6Value AS Salary6,
		PS.Salary7Value AS Salary7,
		PI.InfoField1 AS Info1,
		PI.InfoField2 AS Info2,
		PI.InfoField3 AS Info3,
		PI.InfoField4 AS Info4,
		PI.InfoField5 AS Info5,
		PI.InfoField6 AS Info6,
		PI.InfoField7 AS Info7,
		PI.InfoField8 AS Info8
	FROM		
		Persons	 P
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		INNER JOIN EmployerPersonStatus EPS ON EPS.eePersonStatusID = P.eePersonStatusID
			AND EPS.EmployersID = P.EmployersID
		INNER JOIN Classes EC ON EC.eeClassID = P.eeClassID
			AND EC.EmployersID = P.EmployersID
		INNER JOIN eeMaritalStatus EM ON EM.eeMaritalStatusID = P.eeMaritalStatusID
		INNER JOIN EmployersLocation EL ON EL.EmployersID = P.EmployersID
			AND EL.EmployersLocationID = P.EmployersLocationID
		INNER JOIN PayCycle PC ON PC.EmployersID = P.EmployersID
			AND PC.PayCycleID = P.PayCycleID 
		LEFT OUTER  JOIN PersonSalaryValue PS ON PS.PersonsID = P.PersonsID
		LEFT OUTER  JOIN PersonInfoValue PI ON PI.PersonsID = P.PersonsID
	WHERE		
		EA.AdministrationID = "' + ltrim(@AdminID) + '" AND P.EmployersID = "' 
		+ ltrim(@EmployersID) + '" '	

If @IncludeTerms = 0 set @Cmd = @Cmd + 'AND P.TerminationDate IS NULL '

Set @Cmd = @Cmd + 'ORDER BY P.LastName, P.FirstName, P.MiddleName '

Exec(@Cmd)


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[DE_CampusCensus]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[DE_CampusCensus]  TO [Campus_Reports]
GO

