if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_StateDependentLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_StateDependentLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		StateDependentLife
CAMPUS VERSION:	1.0 (Last revised on 7/19/02)
DATE CREATED:	[2/21/02] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Summarize by state of residence	the cost of Dependent Life volume
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/19/2002	Jchospail	version 4.5;Added EmployersID and GroupID parameters to the stored procedure. 
				OrgField Values come from PersonOrgValue instead of Persons table.
8/7/2002	Jchospail	LEFT JOIN with PersonOrgValue  tables and again LEFT JOIN with orgvalue table table.
4/11/2003	sdarisipudi	Modified for Ver5.0; Changed 'Accounting Code' to 'Accounting Codes'
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_StateDependentLife 
(@AdministrationID int, @RunDate DateTime, @EmployersID int, @GroupID int) 
WITH ENCRYPTION
AS

IF @RunDate IS NULL SET @RunDate = GETDATE()

SELECT 
		Products.ProductName,
		P.State,
		EmployersLocation.Name AS Location,
		PersonCoverage.PersonsCoverageID,
		0 AS EmployerCost,
		((CASE 	PersonCoverage.TaxFlag 
			WHEN '1' THEN MonthlyCostPre
			ELSE MonthlyCostPost END) * 12) 
		AS EmployeeCost								
FROM 	
		Persons P 
		INNER JOIN EmployersLocation ON P.EmployersLocationID = EmployersLocation.EmployersLocationID
 		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
		--INNER JOIN OrgFieldsValues ON P.OrgField3ID = OrgFieldsValues.OrgFieldID
		--INNER JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
		--INNER JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID
		INNER JOIN PersonCoverage ON P.PersonsID = PersonCoverage.PersonsID
		INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID
		INNER JOIN Options ON Options.OptionsID = PersonCoverage.OptionsID AND Options.EmployersID = PersonCoverage.EmployersID AND Options.ProductsID = PersonCoverage.ProductsID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
		LEFT JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID
WHERE 		
		EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PersonCoverage.CoverageEndDate IS NULL OR PersonCoverage.CoverageEndDate >= @RunDate)
		AND PersonCoverage.CoverageChangeDate <= @RunDate --jchospail 4/29/2002
		AND Products.EmployerKey = '14'  --  Product is Dependent Life
		AND Options.OptOutFlag <> 1  --  None of the options selected are declined
		AND OrgFieldsValues.OrgFieldLabel = 'Accounting Codes'  --  "Account Group"
		AND OrgFieldsValues.EmployerKey IN ('1','2')  --  "Employee" or "Agent"
		AND P.EmployersID = @EmployersID -- restrict count to specific employer

ORDER BY P.State,
	 Location












GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_StateDependentLife]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_StateDependentLife]  TO [Campus_Reports]
GO
