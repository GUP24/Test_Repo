if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_MedicalASOFees]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_MedicalASOFees]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/********************************************************************************
*								*	     
*	CREATED BY:     Wil Wong				*
*								*
*	DATE:		12/7/01			            	*
*								*
*	VERSION:	1.0 (Last revised on 7/19/02)		*
*								*
*	DATABASE:	4.5					*	
*								*
*	PURPOSE:  	Calculate UHC ASO fees.		*
*								*
********************************************************************************/

/********* MODIFICATION HISTORY*******/	

-- Modified By Jchospail on 7/19/2002
-- Incorporate changes for version 4.5
-- Added EmployersID and GroupID parameters to the stored procedure. 
-- pphillips 9/26/2003. Per TTWEB #4970.  Added logic to join PersonCoverage and 
--	Persons tables on EmployersID field.  Also changed the order of the 
--	parameters to match the ReportsParameters table.

CREATE PROCEDURE dbo.Rpt_MedicalASOFees (@RunDate DateTime, @AdministrationID int, @EmployersID int, @GroupID int)  AS

SET NOCOUNT ON

IF @RunDate IS NULL
	SET @RunDate = GETDATE()

SELECT 	DISTINCT Options.OptionName, 
		CAST(ISNULL(PC.MonthlyPremium,0)  AS MONEY) AS Fee,
		COUNT(PC.PersonsCoverageID) AS CoveredParticipants,
		CAST(ISNULL(PC.MonthlyPremium,0)  AS MONEY)  * COUNT(PC.PersonsCoverageID) AS TotalCost

FROM 		Persons 	INNER JOIN EmployersLocation ON Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = Persons.EmployersLocationID
		INNER JOIN (PersonCoverage PC INNER JOIN Products ON Products.ProductsID = PC.ProductsID AND Products.EmployersID = PC.EmployersID INNER JOIN Options ON PC.OptionsID = Options.OptionsID AND PC.ProductsID = Options.ProductsID AND PC.EmployersID = Options.EmployersID) ON Persons.PersonsID = PC.PersonsID AND PC.EmployersID = Persons.EmployersID

WHERE 	EmpLocationAdmin.AdministrationID = @AdministrationID  --  Only counts coverages in the locations that are accessible to the administrator
		AND (PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= @RunDate)
		AND PC.CoverageChangeDate <=  @RunDate -- jchospail 4/29/2002
		AND Products.EmployerKey = '1'  --  Product is "Medical" 
		AND Options.EmployerKey IN ('1','5','2','3','4','10','11','16','14','15','17','18')-- Options are "UHC PPO 500", "UHC EPO", "UHC PPO 1000", "UHC OOA 500", "UHC OOA 1000", "UHC 65 500", "UHC 65 1000", "UHC EPO - Dependents Only", "UHC PPO 500 - Dependents Only", "UHC PPO 1000 - Dependents Only", "UHC OOA 500 - Dependents Only", and "UNC OOA 1000 - Dependents Only"
		AND Persons.EmployersID = @EmployersID--restrict records to the specific employer
	
GROUP BY 	Options.OptionName,
	 	PC.MonthlyPremium

ORDER BY 	Options.OptionName, 
		Fee












GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_MedicalASOFees]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_MedicalASOFees]  TO [Campus_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_MedicalASOFees]  TO [configuser]
GO

