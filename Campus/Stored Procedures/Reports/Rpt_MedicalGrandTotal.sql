if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_MedicalGrandTotal]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_MedicalGrandTotal]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/********************************************************************************
*								*	     
*	CREATED BY:     Wil Wong				*
*								*
*	DATE:		3/5/02				            	*
*								*
*	VERSION:	1.1 (Last revised on 7/18/02)		*
*								*	
*	DATABASE:	4.5					*
*								*
*	PURPOSE:  	Display ASO fees for 			*
*			UHC Medical plans			*
*								*
********************************************************************************/

/********* MODIFICATION HISTORY*******/	

-- Modified By Jchospail on 7/18/2002
-- Incorporate changes for version 4.5
-- Added EmployersID and GroupID parameters to the stored procedure. OrgField Values come from PersonOrgValue instead of Persons table.

--Modified by Jchospail on 8/7/2002
--LEFT JOIN with PersonOrgValue  tables and again LEFT JOIN with orgvalue table table.

CREATE PROCEDURE dbo.Rpt_MedicalGrandTotal (@AdministrationID int, @RunDate DateTime, @EmployersID int, @GroupID int)  AS

SET NOCOUNT ON

IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT 	DISTINCT Products.ProductName,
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
		ON Persons.PersonsID = PC.PersonsID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID
		LEFT JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID)
WHERE 		
		EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate)
		AND PC.CoverageChangeDate <=  @RunDate -- jchospail 4/29/2002
		AND (Products.EmployerKey = '1' AND Options.EmployerKey IN ('1', '5', '2', '3', '4', '10', '11', '16', '14', '15', '17', '18'))   --  Product is "Medical" and Options are "UHC PPO 500", "UHC EPO", "UHC PPO 1000", "UHC OOA 500", "UHC OOA 1000", "UHC 65 500", "UHC 65 1000", "UHC EPO - Dependents Only", "UHC PPO 500 - Dependents Only", "UHC PPO 1000 - Dependents Only", "UHC OOA 500 - Dependents Only", "UHC OOA 1000 - Dependents Only"
		AND Options.OptOutFlag <> 1
		AND Persons.EmployersID = @EmployersID

GROUP BY 	Products.ProductName,
		Options.OptionName,	
		CAST(ISNULL(PC.MonthlyPremium,0) AS MONEY)

ORDER BY 	Products.ProductName,
		Options.OptionName, 
		Fee











GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_MedicalGrandTotal]  TO [Config]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_MedicalGrandTotal]  TO [configuser]
GO

