if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_SummaryPendingBenefitsbyProduct]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_SummaryPendingBenefitsbyProduct]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
-----------------------------------------------------------
-- Type: Stored Procedure
-- Name: Stp_SummaryPendingBenefitsbyProduct
-----------------------------------------------------------


CREATE PROCEDURE dbo.Stp_SummaryPendingBenefitsbyProduct
(
@intPersonsID int,
@intProductsID int,
@intEmployersID int
)

AS

/********************************************************************************
FOR:		This Sp will return all pending request for Person and product
CAMPUS VERSION: 5.0
DATE CREATED:	10/28/2002
AUTHOR: 	Pradeep kumar

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   	[Your Name]     [Description of Change]
2/2/2005	Carlis Knight	Spec 65-07 - Add eeApprovalFlagID = 3
********************************************************************************/

--Begin Test Data
--Declare @intPersonsID int,@intProductsID int,@intEmployersID int
--Select @intPersonsID =1,@intProductsID =4,@intEmployersID=1
--End Test Data
SELECT 	OCL.CoverageName, O.OptionName, EE.ProofRequired, P.ProductLongName, P.eeProductTypeID, P.ShowVolumeFlag, P.ViewCostFlag, 
    	APC.AppPersonRecordID, APC.PersonsCoverageID, APC.ProductsID, APC.OptionsID, APC.eeCoverageLevelsID, APC.eeEventID, 
    	APC.GoalAmount, APC.PayPeriodCostPre, APC.PayPeriodCostPost, APC.MonthlyCostPre, APC.MonthlyCostPost, APC.MonthlyPremium, 
    	APC.Volume, APC.eeApprovalFlagID, APC.TaxFlag, APC.Rate, APC.ProofSubmissionDate, APC.ProofDocument, APC.ProofRequiredDate, 
    	APC.AuditLogonID, APC.CoverageBeginDate, APC.CoverageChangeDate, APC.CoverageEndDate, 2 as TableFlag, APC.EventDate,
    	APC.ApprovedBy, APC.ApprovalDate, APC.RejectionReason, 0 as ProcessFlag
FROM 	OptionsCoverageLevels OCL 
	RIGHT OUTER JOIN  Options O 
		INNER JOIN AppPersonCoverage APC 
			INNER JOIN EmployersEvents EE ON APC.eeEventID = EE.eeEventsID AND APC.EmployersID = EE.EmployersID
     			ON O.OptionsID = APC.OptionsID AND O.ProductsID = APC.ProductsID AND O.EmployersID = APC.EmployersID 
		INNER JOIN Products P ON APC.ProductsID = P.ProductsID AND APC.EmployersID = P.EmployersID 
		ON OCL.OptionsID = APC.OptionsID AND OCL.eeCoverageLevelsID = APC.eeCoverageLevelsID
WHERE 	APC.ProductsID = @intProductsID 
	AND APC.eeApprovalFlagID IN (2,3) 
	AND APC.EmployersID = @intEmployersID 
	AND APC.PersonsID = @intPersonsiD
Union
SELECT 	OCL.CoverageName, O.OptionName, EE.ProofRequired, P.ProductLongName, P.eeProductTypeID, P.ShowVolumeFlag, P.ViewCostFlag, 
    	APC.PendingPersrecordID as AppPersonRecordID, APC.PersonsCoverageID, APC.ProductsID, APC.OptionsID, APC.eeCoverageLevelsID, APC.eeEventID, 
    	APC.GoalAmount, APC.PayPeriodCostPre, APC.PayPeriodCostPost, APC.MonthlyCostPre, APC.MonthlyCostPost, APC.MonthlyPremium, 
    	APC.Volume, APC.eeApprovalFlagID, APC.TaxFlag, APC.Rate, APC.ProofSubmissionDate, APC.ProofDocument, APC.ProofRequiredDate, 
    	APC.AuditLogonID, APC.CoverageBeginDate, APC.CoverageChangeDate, APC.CoverageEndDate, 3 as TableFlag, APC.EventDate,
    	APC.ApprovedBy, APC.ApprovalDate, APC.RejectionReason, APC.ProcessFlag
FROM 	OptionsCoverageLevels OCL 
	RIGHT OUTER JOIN  Options O 
		INNER JOIN PendingPersCoverage APC 
			INNER JOIN EmployersEvents EE ON APC.eeEventID = EE.eeEventsID AND APC.EmployersID = EE.EmployersID
     			ON O.OptionsID = APC.OptionsID AND O.ProductsID = APC.ProductsID AND O.EmployersID = APC.EmployersID 
		INNER JOIN Products P ON APC.ProductsID = P.ProductsID AND APC.EmployersID = P.EmployersID 
		ON OCL.OptionsID = APC.OptionsID AND OCL.eeCoverageLevelsID = APC.eeCoverageLevelsID
WHERE 	APC.ProductsID = @intProductsID 
	AND  APC.eeApprovalFlagID IN (2,3) 
	AND APC.EmployersID = @intEmployersID 
	AND APC.PersonsID = @intPersonsid

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
