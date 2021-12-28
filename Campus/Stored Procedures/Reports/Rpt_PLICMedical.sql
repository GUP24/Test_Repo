if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_PLICMedical]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PLICMedical]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		Rpt_PLICMedical
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[12/7/01] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	Display ASO fees for UHC Medical plans
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/17/2002	kb		changed the line below, updated the EmployerKey filter 
7/18/2002	Jchospail	Incorporate changes for version 4.5
				Added EmployersID and GroupID parameters to the stored procedure. OrgField Values come from PersonOrgValue instead of Persons table.
8/7/2002	Jchospail	LEFT JOIN with PersonOrgValue  tables and again LEFT JOIN with orgvalue table table.
1/11/2003	sdarisipudi	Report split from MedicalAndDental to Dental Report for PLIC #3479
4/23/2003	sdarisipudi	Changed to V5.0
9/24/2003	pphillips	per TTWEB #4970.  Added join condition for employersid between 
				personscoverage and persons.
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_PLICMedical
(@AdministrationID int, @RunDate DateTime, @EmployersID int, @GroupID int) 
WITH ENCRYPTION
AS

SET NOCOUNT ON

IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT 	DISTINCT EmployersLocation.EmployerKey AS Location,
		OrgFieldsValues.OrgFieldValue AS AccountGroup,
		Products.ProductName,
		Options.OptionName, 
		COUNT(PC.PersonsCoverageID) AS CoverageCount,
		CAST(ISNULL(PC.MonthlyPremium,0) AS MONEY) AS Fee,
		SUM(CAST(ISNULL(PC.MonthlyPremium,0) AS MONEY)) AS TotalCost

FROM 		(Persons INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		--INNER JOIN OrgFieldsValues ON Persons.OrgField3ID = OrgFieldsValues.OrgFieldID)
		--INNER JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID
		--INNER JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID)
		INNER JOIN (PersonCoverage PC INNER JOIN Products ON PC.ProductsID = Products.ProductsID AND PC.EmployersID = Products.EmployersID 
		INNER JOIN Options ON Options.OptionsID = PC.OptionsID AND Options.EmployersID = PC.EmployersID AND Options.ProductsID = PC.ProductsID) 
		ON Persons.PersonsID = PC.PersonsID AND Persons.EmployersID = PC.EmployersID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID
		LEFT JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID)
WHERE 		
		EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate)
		AND PC.CoverageChangeDate <=  @RunDate -- jchospail 4/29/2002
		AND (Products.EmployerKey = '1' AND Options.EmployerKey IN ('1', '5', '2', '3', '4', '10', '11', '16', '14', '15', '17', '18'))   --  Product is "Medical" and Options are "UHC PPO 500", "UHC EPO", "UHC PPO 1000", "UHC OOA 500", "UHC OOA 1000", "UHC 65 500", "UHC 65 1000", "UHC EPO - Dependents Only", "UHC PPO 500 - Dependents Only", "UHC PPO 1000 - Dependents Only", "UHC OOA 500 - Dependents Only", "UHC OOA 1000 - Dependents Only"
		AND Options.OptOutFlag <> 1
		AND Persons.EmployersID = @EmployersID
GROUP BY 	
		EmployersLocation.EmployerKey,
		OrgFieldsValues.OrgFieldValue,
		Products.ProductName,
		Options.OptionName,
		CAST(ISNULL(PC.MonthlyPremium,0) AS MONEY) 

ORDER BY 	Location, 
		Products.ProductName,
		Options.OptionName, 
		Fee
















GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PLICMedical]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_PLICMedical]  TO [Campus_Reports]
GO

