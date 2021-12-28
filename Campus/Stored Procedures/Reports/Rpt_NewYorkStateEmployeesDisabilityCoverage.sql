if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_NewYorkStateEmployeesDisabilityCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_NewYorkStateEmployeesDisabilityCoverage]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		Not EnrolledR eport
CAMPUS VERSION:	4.5
DATE CREATED:	[12/7/01] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Calculate a fee of $.40 per employees for each full-time and part-time employee working in State of New York
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/18/2002	Jchospail	version 4.5; Added EmployersID and GroupID parameters and OrgValues 
				For Person comes From PersonOrgValue Table instead of Persons table.
8/7/2002	Jchospail	LEFT JOIN with PersonOrgValue  tables and again LEFT JOIN with orgvalue table 
4/11/2003	sdarisipudi	Modified for Ver5.0; changed 'Accounting Code' to 'Accounting Codes'
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_NewYorkStateEmployeesDisabilityCoverage 
(@AdministrationID int, @RunDate DateTime, @EmployersID int, @GroupID int) 
WITH ENCRYPTION
AS

SET NOCOUNT ON

IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT 		DISTINCT EmployersLocation.EmployerKey AS Location,
		COUNT(Persons.PersonsID) AS CoverageCount,
		CAST(0.40 AS MONEY) AS Fee,
		CAST(0.40 AS MONEY) * COUNT(Persons.PersonsID) AS TotalCost

FROM 		Persons 	INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		INNER JOIN Classes ON Classes.eeClassID = Persons.eeClassID  AND Classes.EmployersID = Persons.EmployersID
		--INNER JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID
		--INNER JOIN OrgFieldsValues O1 ON Persons.OrgField3ID = O1.OrgFieldID	
		--INNER JOIN OrgFieldsValues O2 ON Persons.OrgField6ID = O2.OrgFieldID	
		--INNER JOIN OrgFieldsValues O1 ON PO.OrgField3ID = O1.OrgFieldID	
		--INNER JOIN OrgFieldsValues O2 ON PO.OrgField6ID = O2.OrgFieldID	
		LEFT  JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID
		LEFT JOIN OrgFieldsValues O1 ON PO.OrgField3ID = O1.OrgFieldID	
		LEFT JOIN OrgFieldsValues O2 ON PO.OrgField6ID = O2.OrgFieldID	

WHERE 		EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND ((Persons.TerminationDate IS NULL AND Persons.eePersonStatusID = 14) OR Persons.TerminationDate >= @RunDate)
		AND (Persons.State = 'NY' OR O2.EmployerKey = 'NY')  -- Employee works or lives in NY
		AND O1.Employerkey = '1'  --  "Employee"
		AND O1.OrgFieldLabel = 'Accounting Codes'  --  Account Group  
		AND Classes.EmployerKey IN ('1','2','3') --  Class is "Full Time Employees", "Part Time Employees - Subsidized", and "Part Time Employees - Unsubsidized"
		AND Persons.EmployersID = @EmployersID
		AND Persons.HireDate <= @RunDate -- JChospail added on 7/26/02 ttweb 1923
		
GROUP BY 	EmployersLocation.EmployerKey,
		O1.OrgFieldValue

ORDER BY 	Location, 
		Fee












GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_NewYorkStateEmployeesDisabilityCoverage]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_NewYorkStateEmployeesDisabilityCoverage]  TO [Campus_Reports]
GO


