if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_Top50GroupLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_Top50GroupLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		Top50GroupLife
CAMPUS VERSION:	1.0 (Last revised on 7/19/02)
DATE CREATED:	[1/17/02] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	List the people with the 50 highest salaries in the company
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/19/2002	Jchospail	version 4.5;Added EmployersID and GroupID parameters to the stored procedure. 
				OrgField Values come from PersonOrgValue instead of Persons table. Also Salary now comes from PersonSalaryValue table.
				changed date range selection according to spec 
8/7/2002	Jchospail	LEFT JOIN with PersonOrgValue and PersonSalaryValue tables and again LEFT JOIN with orgvalue table
4/11/2003	sdarisipudi	Modified for Ver5.0; Changed 'Accounting Code' to 'Accounting Codes'
***************************************************************************************************/
 

CREATE PROCEDURE dbo.Rpt_Top50GroupLife 
(@AdministrationID int ,@RunDate DateTime, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT TOP 50

P.SSN,
P.LastName,
P.FirstName,
eeGender.GenderName,
PS.Salary1Value,
P.DateOfBirth,
CASE WHEN ((DATEPART(mm, P.DateOfBirth) > DATEPART(mm, GETDATE()))) OR ((DATEPART(mm, P.DateOfBirth) = DATEPART(mm, GETDATE())) AND (DATEPART(dd, P.DateOfBirth) > DATEPART(dd, GETDATE())))
			THEN (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, GETDATE() - 365) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
				ELSE (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, GETDATE()) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
		END AS Age,
PersonCoverage.Volume,
CAST(50000 AS MONEY) AS BasicCoverage,
CASE WHEN (PersonCoverage.Volume - CAST(50000 AS MONEY)) < 0 THEN 0 ELSE (PersonCoverage.Volume - CAST(50000 AS MONEY)) END AS ExcessCoverage

FROM 	Persons P INNER JOIN eeGender ON P.eeGenderID = eeGender.eeGenderID
	INNER JOIN PersonCoverage ON PersonCoverage.PersonsID = P.PersonsID
	INNER JOIN EmployersLocation ON P.EmployersLocationID = EmployersLocation.EmployersLocationID
	INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
	--INNER JOIN PersonSalaryValue PS ON PS.PersonsID = P.PersonsID
	--INNER JOIN OrgFieldsValues ON P.OrgField3ID = OrgFieldsValues.OrgFieldID
	--INNER JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
	--INNER JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID	
	INNER JOIN Products ON Products.ProductsID = PersonCoverage.ProductsID AND Products.EmployersID = PersonCoverage.EmployersID
	LEFT JOIN PersonSalaryValue PS ON PS.PersonsID = P.PersonsID	
	LEFT JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
	LEFT JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID	
WHERE 
	EmpLocationAdmin.AdministrationID = @AdministrationID
	--AND PersonCoverage.CoverageBeginDate <= @RunDate
	AND PersonCoverage.CoverageChangeDate <= @RunDate
	AND (PersonCoverage.CoverageEndDate >= @RunDate OR PersonCoverage.CoverageEndDate IS NULL)
	AND EmployersLocation.EmployerKey IN ('PXP','PLI') 
	AND Products.EmployerKey = '13'	 --  Product is "Group Life"
	AND OrgFieldsValues.OrgFieldLabel = 'Accounting Codes'  --  Account Group  
	AND OrgFieldsValues.EmployerKey = '1'  --  "Employee"
	AND P.EmployersID = @EmployersID

ORDER BY PS.Salary1Value DESC,
	 P.LastName, 
	 P.FirstName











GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_Top50GroupLife]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_Top50GroupLife]  TO [Campus_Reports]
GO

