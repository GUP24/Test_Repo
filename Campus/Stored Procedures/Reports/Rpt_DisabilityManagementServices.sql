if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_DisabilityManagementServices]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_DisabilityManagementServices]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



/**************************************************************************************************
FOR:		Disability Management Services
CAMPUS VERSION:	4.5 
DATE CREATED:	[12/7/01] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Summary of employees eligible for Disability Management Services by location	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/18/2002	Jchospail	Incorporate changes for version 4.5; Added EmployersID and GroupID parameters to the stored procedure. 
				OrgField Values come from PersonOrgValue instead of Persons table.
8/7/2002	Jchospail	LEFT JOIN with PersonOrgValue tables and again LEFT JOIN with orgvalue table 
3/20/2003	sdarisipudi	Modified for Ver5.0; changed 'Accounting Code' to 'Accounting Codes'
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_DisabilityManagementServices 
(@AdministrationID int, @RunDate DateTime,@EmployersID int, @GroupID int) 
WITH ENCRYPTION
AS


SET NOCOUNT ON


IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT 	DISTINCT EmployersLocation.EmployerKey AS Location,
		COUNT(Persons.PersonsID) AS CoverageCount,
		CAST(2.25 AS MONEY) AS Fee,
		CAST(2.25 AS MONEY) * COUNT(Persons.PersonsID) AS TotalCost 
FROM 
		Persons
	 	INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		--INNER JOIN OrgFieldsValues ON Persons.OrgField3ID = OrgFieldsValues.OrgFieldID
		--INNER JOIN  PersonOrgValue ON Persons.PersonsID = PersonOrgValue.PersonsID
		--INNER JOIN OrgFieldsValues ON PersonOrgValue.OrgField3ID = OrgFieldsValues.OrgFieldID
		LEFT JOIN  PersonOrgValue ON Persons.PersonsID = PersonOrgValue.PersonsID
		LEFT JOIN OrgFieldsValues ON PersonOrgValue.OrgField3ID = OrgFieldsValues.OrgFieldID
WHERE 	
		(Persons.TerminationDate IS NULL OR Persons.TerminationDate >= @RunDate)
		AND EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND OrgFieldsValues.OrgFieldLabel = 'Accounting Codes'  --  "Account Group"
		AND OrgFieldsValues.EmployerKey = '1'  --  "Employee"
		AND Persons.EmployersID = @EmployersID

GROUP BY 	EmployersLocation.EmployerKey












GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_DisabilityManagementServices]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_DisabilityManagementServices]  TO [Campus_Reports]
GO
