if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_RPOverrideChangeReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_RPOverrideChangeReport]
GO

SET QUOTED_IDENTIFIER OFF
GO
SET ANSI_NULLS ON 
GO

/**************************************************************************************************
FOR:		RP Override Change Report
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[02/26/2003] 
AUTHOR: 	[Sdarisipudi]
DESCRIPTION:	This report will display info for employees who have had a 
		change made to their override fileds within a date rage	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_RPOverrideChangeReport 
(@FromDate DateTime, @ToDate DateTime, @AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SELECT	EL.Name AS [Location], 
	Classes.ClassName, 
	P.SSN AS [Employee SSN], 
	P.LastName + ', ' + P.FirstName AS [Employee Name], 
	P.Address, 
	P.Address2, 
	P.City, 
	P.State, 
	P.Zip, 
	P.AddressChangeDate AS [Address Change Date], 
	CASE WHEN P.OverrideEligibilityFlag = 0 THEN "No"
		ELSE "Yes"
	END AS [Override Eligibility Flag], 
	P.OverrideZip AS [Override Zip], 
	POD.OrgDate2 AS [Override Change Date], 
	Employers.Name AS Employer
		
FROM	Persons P INNER JOIN 
	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID INNER JOIN 
	Employers ON Employers.EmployersID = P.EmployersID INNER JOIN 
	Classes ON Classes.eeClassID = P.eeClassID AND Classes.EmployersID = P.EmployersID INNER JOIN 
	EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID LEFT OUTER JOIN 
	PersonOrgDateValue POD ON POD.PersonsID = P.PersonsID 

WHERE	EA.AdministrationID = @AdminID 
	AND P.EmployersID = @EmployersID 
	AND (P.TerminationDate is NULL or P.TerminationDate >= getdate()) 
	AND POD.OrgDate2 >= @FromDate  
	AND POD.OrgDate2 <= @ToDate 

ORDER BY	Classes.ClassName, P.SSN 





GO
GRANT  EXECUTE  ON [dbo].[Rpt_RPOverrideChangeReport]  TO [Campus_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_RPOverrideChangeReport]  TO [eeCampus]
GO

SET QUOTED_IDENTIFIER OFF
GO
SET ANSI_NULLS ON 
GO