if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_DependentLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_DependentLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/********************************************************************************
*								*	     
*	CREATED BY:     Wil Wong				*
*								*
*	DATE:		12/7/01			            	*
*								*
*	VERSION	1.0 (Last Revised On 7/18/02)		*
*								*
*	DATABASE:	4.5					*	
*								*
*	PURPOSE:  	Summary of Dep. Life elections		*
*			by Account Group, option, and 		*
*			costs and counts			*
*								*
********************************************************************************/

/********* MODIFICATION HISTORY*******/	

-- Modified By Jchospail on 7/18/2002
-- Incorporate changes for version 4.5
-- Added EmployersID and GroupID parameters to the stored procedure. OrgField Values come from PersonOrgValue instead of Persons table.

-- Modified by Jchospail on 8/7/2002
-- LEFT JOIN with PersonOrgValue  tables and again LEFT JOIN with orgvalue table 

--Modified by Jchospail on 8/8/2002
--ttweb 2168 

CREATE PROCEDURE dbo.Rpt_DependentLife (@AdministrationID int, @RunDate DateTime,@EmployersID int, @GroupID int) AS

SET NOCOUNT ON

IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT 	--DISTINCT EmployersLocation.EmployerKey + ' ' + OrgFieldsValues.OrgFieldValue AS AccountGroup,
		DISTINCT 
		CASE
			WHEN OrgFieldsValues.OrgFieldValue IS NULL THEN EmployersLocation.EmployerKey
			ELSE EmployersLocation.EmployerKey + ' ' + OrgFieldsValues.OrgFieldValue
		END AS  AccountGroup, -- 8/8/02			
		Options.OptionName, 
		CAST(PC.MonthlyPremium AS MONEY) AS Fee,
		COUNT(PC.PersonsCoverageID) AS CoveredParticipants,
		CAST(PC.MonthlyPremium AS MONEY) * COUNT(PC.PersonsCoverageID) AS TotalCost

FROM 		Persons 	INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		--INNER JOIN OrgFieldsValues ON Persons.OrgField3ID = OrgFieldsValues.OrgFieldID
		--INNER JOIN PersonOrgValue PO ON Persons.PersonsID = PO.PersonsID
		--INNER JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID
		INNER JOIN (PersonCoverage PC INNER JOIN Products ON Products.ProductsID = PC.ProductsID AND Products.EmployersID = PC.EmployersID INNER JOIN Options ON PC.OptionsID = Options.OptionsID) ON Persons.PersonsID = PC.PersonsID
		LEFT  JOIN PersonOrgValue PO ON Persons.PersonsID = PO.PersonsID
		LEFT  JOIN OrgFieldsValues ON PO.OrgField3ID = OrgFieldsValues.OrgFieldID

WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate)
		AND PC.CoverageChangeDate <= @RunDate --jchospail 4/29/2002
		AND Products.EmployerKey = '14'  --  Product is "Dependent Life"
		AND Options.OptOutFlag <> 1
		AND Persons.EmployersID = @EmployersID

GROUP BY 	EmployersLocation.EmployerKey,
		OrgFieldsValues.OrgFieldValue,
		Options.OptionName,
		PC.MonthlyPremium

ORDER BY 	AccountGroup,
		Options.OptionName, 
		Fee













GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_DependentLife]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_DependentLife]  TO [Dev4_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_DependentLife]  TO [Config]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_DependentLife]  TO [configuser]
GO

