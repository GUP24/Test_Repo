if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_CampusCensus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_CampusCensus]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		Rpt_CampusCensus
CAMPUS VERSION:	5.5 
DATE CREATED:	[04/29/2004] 
AUTHOR: 	[Al LaMontagne]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/29/2004	Al LaMontagne	Created
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_CampusCensus 
(@AdminID int, @EmployersID int, @GroupID int, @TermDate datetime)

AS
--declare @AdminID int, @EmployersID int, @GroupID int, @TermDate datetime

--select @AdminID = 1, @EmployersID = 1, @GroupID = 1
--set @TermDate = '05/04/2004 09:15:00'
Declare @Cmd varchar(4000)

Set @Cmd = 'SELECT	P.LastName,
		P.FirstName,
		P.MiddleName,
		P.SSN AS[Employee SSN],
		P.DateOfBirth AS [DOB],	
		CASE P.eeGenderID 
			WHEN "1" THEN "M"
			WHEN "2" THEN "F"
			ELSE "U"
		END AS Gender,	
		EM.MaritalStatusName AS [Marital Status],	
		P.Address AS [Address1],
		P.Address2 AS [Address2],
		P.City,
		P.State,
		P.Zip,
		P.HomePhone,
		EPS.PersonStatusName AS [Employee Status],
		P.HireDate AS [Hire Date],
		P.ClassDate AS [Class Date],
		P.AdjustedHireDate AS [Rehire Date],
		P.TerminationDate AS [Termination Date],
		EC.ClassName AS [Employee Class],
		EL.Name AS [Location Name],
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
		LEFT OUTER  JOIN PersonSalaryValue PS ON PS.PersonsID = P.PersonsID
		LEFT OUTER  JOIN PersonInfoValue PI ON PI.PersonsID = P.PersonsID
	WHERE		
		EA.AdministrationID = "' + ltrim(@AdminID) + '" AND P.EmployersID = "' 
		+ ltrim(@EmployersID) + '" '	

If @TermDate != '' set @Cmd = @Cmd + 'AND ((P.TerminationDate >= "' + ltrim(@TermDate) 
	+ '") OR (P.TerminationDate IS NULL)) '

Set @Cmd = @Cmd + 'ORDER BY	P.LastName,P.FirstName,P.MiddleName'

Exec(@Cmd)


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_CampusCensus]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_CampusCensus]  TO [Campus_Reports]
GO

