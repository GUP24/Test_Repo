if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_OENegativeOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_OENegativeOptions]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		OENegativeOptions
CAMPUS VERSION: 4.5
DATE CREATED:	10/9/00
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
05/25/2001	PKUMAR		eeCampus (Tenet)
06/07/02	Subhash		Procedure Encrypted
				Modified Select query for new table changes to NextYearProducts EOI_Salary_Flag & EOI_NewHireMax
********************************************************************************/
CREATE PROCEDURE dbo.stp_OENegativeOptions
(
@vOptionsID int,  @vProductsID int, @vEmployersID int
)
WITH ENCRYPTION
 AS

SELECT 	NextYearEmpNegOptions.EmployersID, NextYearEmpNegOptions.ProductsID, NextYearOptions.OptionsID, 
	NextYearOptions.OptionName, NextYearOptions.OptionProcessOrder, NextYearOptions.HomeZipEligibiltyType, 
	NextYearOptions.WorkZipEligibilityType, NextYearOptions.LocationZipEligibilityType, 
    	NextYearOptions.LockInMonths, NextYearOptions.LockOutMonths, NextYearOptions.SalaryMultiple, 
	NextYearOptions.FlatAmount, NextYearOptions.EOI_Step_Limit, NextYearOptions.MaximumStep, 
	NextYearOptions.OptOutFlag, NextYearOptions.PCP1Flag, NextYearOptions.PCP2Flag, NextYearOptions.CarrierLink, 
    	NextYearOptions.PhysicianFindLink, NextYearProducts.eeProductTypeID, NextYearProducts.ProductName, 
	NextYearProducts.MaxProdVolumeCombinedID, NextYearProducts.GuaranteedIssue, NextYearProducts.MaximumVolume, 
	NextYearProducts.MinimumVolume, NextYearProducts.SalaryTypesID, NextYearProducts.RoundingSalaryRuleID, 
	NextYearProducts.RoundingVolumeRuleID, NextYearProducts.RoundingCostRuleID, NextYearOptions.AgeReduceRuleID, 
    	NextYearOptions.CostAgeReduceRuleID, NextYearProducts.ProductView, NextYearProducts.ViewCostFlag, NextYearProducts.Prorate, 
	NextYearProducts.TaxBasis, NextYearProducts.ApplyMaxSalaryFlag, NextYearProducts.MaxSalary, NextYearProducts.ProductOrder, 
	NextYearProducts.EOIProcessFlag, NextYearProducts.DependentCheckFlag, NextYearOptions.DependencyProductFlag,
    	NextYearOptions.OptionProcessOrder, NextYearOptions.SegmentedCoverageAmountRuleID, NextYearOptions.SegmentedCoverageAmountFlag, 
    	NextYearProducts.ShowVolumeFlag, NextYearOptions.CreditCostFlag
FROM 	NextYearEmpNegOptions INNER JOIN NextYearProducts ON NextYearEmpNegOptions.ProductsID = NextYearProducts.ProductsID
    	AND NextYearEmpNegOptions.EmployersID = NextYearProducts.EmployersID INNER JOIN NextYearOptions ON 
    	NextYearEmpNegOptions.NegativeOptionsID = NextYearOptions.OptionsID AND NextYearEmpNegOptions.EmployersID = NextYearOptions.EmployersID
Where 	NextYearEmpNegOptions.EmployersID = @vEmployersID And NextYearEmpNegOptions.ProductsID = @vProductsID
    	And NextYearEmpNegOptions.OptionsID = @vOptionsID
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_OENegativeOptions]  TO [public]
GO

GRANT  EXECUTE  ON [dbo].[stp_OENegativeOptions]  TO [eeCampus]
GO


