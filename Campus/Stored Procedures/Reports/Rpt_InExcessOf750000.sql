if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_InExcessOf750000]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_InExcessOf750000]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		InExcessOf750000
VERSION:	1.1 (Last revised on 7/19/02)
DATE CREATED:	[12/7/01] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	From active group, report individuals with $750,000 of group life
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/19/2002	Jchospail	Incorporate changes for version 4.5; Added EmployersID and GroupID 
				parameters to the stored procedure. OrgField Values come from PersonOrgValue instead of Persons table.
8/7/2002	Jchospail	LEFT JOIN with PersonOrgValue  tables and again LEFT JOIN with orgvalue table
4/11/2003	sdarisipudi	Modified for Ver5.0; Change in 'Accounting Code' to 'Accounting Codes'
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_InExcessOf750000 
(@AdministrationID int, @RunDate DateTime, @EmployersID int, @GroupID int) 
WITH ENCRYPTION
AS

SET NOCOUNT ON


IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT 	750000 AS SevenHundredFiftyThousand, 
		EmployersLocation.EmployerKey AS Location, 
		OrgFieldsValues.OrgFieldValue AS AccountGroup,
		CASE Persons.eeGenderID WHEN 1 THEN 'M' ELSE 'F' END AS Sex,
		Persons.eeGenderID AS SexCode,
		DATEPART(yyyy, Persons.DateOfBirth) AS BirthYear,
		DATEDIFF(yyyy, Persons.DateOfBirth, '1/1/' + CAST(DATEPART(yyyy, @RunDate) AS VarChar)) AS Age,
		PC.Volume AS GLVolume,
		CAST(50000 AS MONEY) AS NonContributoryAmount,
		CAST(PC.Volume - 50000 AS MONEY) AS ContributoryAmount
	
		
FROM 		Persons INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		--INNER JOIN OrgFieldsValues ON Persons.OrgField3ID = OrgFieldsValues.OrgFieldID
		--INNER JOIN PersonOrgValue PO ON Persons.PersonsID = PO.PersonsID
		--INNER JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID
		INNER JOIN PersonCoverage PC ON Persons.PersonsID = PC.PersonsID
		INNER JOIN Products ON Products.ProductsID = PC.ProductsID AND Products.EmployersID = PC.EmployersID		
		LEFT JOIN PersonOrgValue PO ON Persons.PersonsID = PO.PersonsID
		LEFT JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID
WHERE 	
		EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate)
		AND PC.CoverageChangeDate <=  @RunDate -- jchospail 4/29/2002
		AND Products.EmployerKey = '13'  -- Product is "Group Life"
		AND PC.Volume >= 750000
		AND OrgFieldsValues.OrgFieldLabel = 'Accounting Codes'  --  "Account Group"
		AND OrgFieldsValues.EmployerKey IN ('1','2')  --  "Employee" or "Agent"
		AND Persons.EmployersID = @EmployersID -- restrict coverages for the specific company

GROUP BY 	Persons.SSN,
		EmployersLocation.EmployerKey,
		OrgFieldsValues.OrgFieldValue,
		PC.Volume,
		Persons.eeGenderID,
		Persons.DateOfBirth
		
ORDER BY 	GLVolume DESC,
		Location,
		AccountGroup









GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_InExcessOf750000]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_InExcessOf750000]  TO [Campus_Reports]
GO
