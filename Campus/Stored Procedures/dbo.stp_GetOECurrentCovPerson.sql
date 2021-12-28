
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetOECurrentCovPerson]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetOECurrentCovPerson]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_GetOECurrentCovPerson(
	@vUILogonID int,
	@vEmployersID int,
	@vProductsID int
)

AS

/********************************************************************************
FOR:		GetOECurrentCovPerson
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
		Tamara		NextYearOptions.OptionOrder was replased with NextYearOptions.OptionDisplayOrder
06/05/02	Subhash		Procedure Encrypted
02/05/2003	Pradeep		Add New Column ReasonID, Reason text.
06/15/2004	yogesh			changed code to handle Flex credit product type (it should be displayed as -ve)
09/13/2004	yogesh			added carrierlinkescription to the returning result set.
10/03/2004	Subhash		added nypc field selection to the query
********************************************************************************/
/*
SELECT 	nypc.ProductsID, nypc.OptionsID, nypc.eeCoverageLevelsID,  
	nypc.Volume,  nypc.CoverageBeginDate, nypc.CoverageChangeDate, 
	nypc.CoverageEndDate, 
	Case When nyp.eeProductTypeID = 12 then -nypc.PayPeriodCostPre Else nypc.PayPeriodCostPre End as PayPeriodCostPre,
	Case When nyp.eeProductTypeID = 12 then -nypc.PayPeriodCostPost Else nypc.PayPeriodCostPost End as PayPeriodCostPost, 
    	Case When nyp.eeProductTypeID = 12 then -nypc.MonthlyCostPre Else nypc.MonthlyCostPre End as MonthlyCostPre,
    	Case When nyp.eeProductTypeID = 12 then -nypc.MonthlyCostPost Else nypc.MonthlyCostPost End as MonthlyCostPost,
    	nypc.PersonsCoverageID, 
	nypc.TaxFlag, nyo.OptionName, nyo.OptionDisplayOrder, nyo.LockInMonths, 
	nyo.LockOutMonths, nyo.OptOutFlag, nyo.CarrierLink, nyo.EOI_Step_Limit, 
	nyp.eeProductTypeID, nyp.ProductName, nypc.DataChangeDate, nyp.eeProductTypeID, 
	nyp.ShowVolumeFlag, nyp.DependentFlag, nyp.TaxBasis, nypc.MonthlyPremium,
    	nyp.BeneficiaryFlag, nyo.PCP1Flag, nyocl.CoverageName,  nyp.ProductLongName, 
	nyp.ProductView, nyp.ViewCostFlag, nypc.ReasonID, nypc.ReasonText
FROM 	NextYearPersonCoverage nypc 
		INNER JOIN   NextYearOptions nyo ON  nypc.OptionsID = nyo.OptionsID   AND  nypc.EmployersID = nyo.EmployersID
     		INNER JOIN NextYearProducts nyp ON nypc.ProductsID = nyp.ProductsID  AND nypc.EmployersID = nyp.EmployersID 
     		LEFT OUTER JOIN NextYearOptionsCvgLevels nyocl ON  nypc.eeCoverageLevelsID = nyocl.eeCoverageLevelsID  AND  nypc.OptionsID = nyocl.OptionsID
WHERE (nypc.PersonsID = @vUILogonID) AND( nypc.EmployersID = @vEmployersID) AND (nypc.ProductsID = @vProductsID)
*/
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- THIS CODE WILL BE INCLUDED IN NEXT RELEASE AS REQUIRES OBJECT CHANGE
/**
set @vUILogonID = 206826
set @vEmployersID =24
set @vProductsID = 310
**/
/*
SELECT PC.*, PR.ProductName, OP.OptOutFlag, " & _
            "OP.OptionProcessOrder,PR.TaxBasis, OP.CarrierLink, OP.LockOutMonths, OP.LockInMonths, PC.PersonsCoverageID, OP.OptionDisplayOrder, " & _
            "OP.OptionName, PR.ShowVolumeFlag, PR.eeProductTypeID,  PC.eeApprovalFlagID, PR.ProductLongName, OC.CoverageName, PR.ProductView, PR.ViewCostFlag,PC.ProofDocument " & _
            "FROM NextYearPendingPersCoverage PC INNER JOIN NextYearOptions OP ON PC.OptionsID = OP.OptionsID AND PC.EmployersID = OP.EmployersID INNER " & _
            "Join NextYearProducts PR ON PC.ProductsID = PR.ProductsID AND PC.EmployersID = PR.EmployersID left outer  Join NextYearOptionsCvgLevels OC " & _
            "ON PC.eeCoverageLevelsID = OC.eeCoverageLevelsID  AND PC.OptionsID = OC.OptionsID WHERE (PC.PersonsCoverageID = " & CStr(vPersonsCoverageID) & ") "
select * from nextyearpendingperscoverage where 0=1
*/
SELECT 	nypc.ProductsID,
	nypc.OptionsID,
	nypc.eeCoverageLevelsID,  
	nypc.Volume,
	nypc.CoverageBeginDate,
	nypc.CoverageChangeDate, 
	nypc.CoverageEndDate, 
	Case When nyp.eeProductTypeID = 12 then -nypc.PayPeriodCostPre Else nypc.PayPeriodCostPre End as PayPeriodCostPre,
	Case When nyp.eeProductTypeID = 12 then -nypc.PayPeriodCostPost Else nypc.PayPeriodCostPost End as PayPeriodCostPost, 
    	Case When nyp.eeProductTypeID = 12 then -nypc.MonthlyCostPre Else nypc.MonthlyCostPre End as MonthlyCostPre,
    	Case When nyp.eeProductTypeID = 12 then -nypc.MonthlyCostPost Else nypc.MonthlyCostPost End as MonthlyCostPost,
    	nypc.PersonsCoverageID, 
	nypc.TaxFlag,
	nyo.OptionName,
	nyo.OptionDisplayOrder,
	nyo.LockInMonths, 
	nyo.LockOutMonths,
	nyo.OptOutFlag,
	nyo.CarrierLink,
	nyo.EOI_Step_Limit, 
	nyp.eeProductTypeID,
	nyp.ProductName,
	nypc.DataChangeDate,
	nyp.eeProductTypeID, 
	nyp.ShowVolumeFlag,
	nyp.DependentFlag,
	nyp.TaxBasis,
	nypc.MonthlyPremium,
    	nyp.BeneficiaryFlag,
	nyo.PCP1Flag,
	nyocl.CoverageName,
	nyp.ProductLongName, 
	nyp.ProductView,
	nyp.ViewCostFlag,
	nypc.ReasonID,
	nypc.ReasonText,
	nyp.ProductOrder,
	PendingFlag = 0,
	TableFlag = 1,
	Case When (Select count(*) from NextYearPendingPersCoverage 
			where PersonsID = @vUILogonID and EmployersID = @vEmployersID and ProductsID = @vProductsID and OptionsID = nypc.OptionsID) > 0 then 1 Else 0 End As PendingRecExists,
	nyo.CarrierLinkDescription,
	nyo.PhysicianFindLink,
	nypc.TerminationAssignmentDate,
	nypc.ProductStartDate,
	nypc.CarrierStartDate,
	nypc.CarrierTerminationDate,
	nypc.ProdOptCovTerminationDate,
	nypc.CoverageCostChangeDate,
	nypc.PseudoSSN,
	nypc.eeElectionTypeID,
	nypc.eeEventID,
	nypc.EventDate,
	nypc.PCPName1,
	nypc.PCPName2,
	nypc.EstPCP1Patient,
	nypc.EstPCP2Patient,
	nypc.AssignmentDate,
	nypc.GoalAmount,
	nypc.EmployerKey,
	1 As eeApprovalFlagID,
	NULL As ApprovedBy,
	NULL As ApprovalDate,
	NULL As ProofDocument,
	NULL As ProofSubmissionDate,
	NULL As ProofRequiredDate,
	nypc.Rate,
	nypc.RatePer,
	nypc.BillingCode,
	nypc.ConfirmationFlag,
	nypc.ConfirmationDateTime,
	nypc.PriorCoverageMonth,
	nypc.AuditLogonID,
	nypc.Credits,
	nypc.OriginalVolume,
	nypc.VolumeAge,
	nyo.OptionProcessOrder
FROM 	NextYearPersonCoverage nypc 
	INNER JOIN   NextYearOptions nyo ON  nypc.OptionsID = nyo.OptionsID   AND  nypc.EmployersID = nyo.EmployersID
	INNER JOIN NextYearProducts nyp ON nypc.ProductsID = nyp.ProductsID  AND nypc.EmployersID = nyp.EmployersID 
	LEFT OUTER JOIN NextYearOptionsCvgLevels nyocl ON  nypc.eeCoverageLevelsID = nyocl.eeCoverageLevelsID  AND  nypc.OptionsID = nyocl.OptionsID
WHERE (nypc.PersonsID = @vUILogonID) AND( nypc.EmployersID = @vEmployersID) AND (nypc.ProductsID = @vProductsID) 
and datediff(day,getDate(),nyp.ProductPlanStartDate)>=0
--order by nyp.ProductOrder
UNION
SELECT 	nypc.ProductsID,
	nypc.OptionsID,
	nypc.eeCoverageLevelsID,  
	nypc.Volume,
	nypc.CoverageBeginDate,
	nypc.CoverageChangeDate, 
	nypc.CoverageEndDate, 
	Case When nyp.eeProductTypeID = 12 then -nypc.PayPeriodCostPre Else nypc.PayPeriodCostPre End as PayPeriodCostPre,
	Case When nyp.eeProductTypeID = 12 then -nypc.PayPeriodCostPost Else nypc.PayPeriodCostPost End as PayPeriodCostPost, 
    	Case When nyp.eeProductTypeID = 12 then -nypc.MonthlyCostPre Else nypc.MonthlyCostPre End as MonthlyCostPre,
    	Case When nyp.eeProductTypeID = 12 then -nypc.MonthlyCostPost Else nypc.MonthlyCostPost End as MonthlyCostPost,
    	nypc.PersonsCoverageID, 
	nypc.TaxFlag,
	nyo.OptionName,
	nyo.OptionDisplayOrder,
	nyo.LockInMonths, 
	nyo.LockOutMonths,
	nyo.OptOutFlag,
	nyo.CarrierLink,
	nyo.EOI_Step_Limit, 
	nyp.eeProductTypeID,
	nyp.ProductName,
	nypc.DataChangeDate,
	nyp.eeProductTypeID, 
	nyp.ShowVolumeFlag,
	nyp.DependentFlag,
	nyp.TaxBasis,
	nypc.MonthlyPremium,
    	nyp.BeneficiaryFlag,
	nyo.PCP1Flag,
	nyocl.CoverageName,
	nyp.ProductLongName, 
	nyp.ProductView,
	nyp.ViewCostFlag,
	nypc.ReasonID,
	nypc.ReasonText,
	nyp.ProductOrder,
	PendingFlag = 1,
	TableFlag = 3,
	PendingRecExists = -1,
	nyo.CarrierLinkDescription,
	nyo.PhysicianFindLink,
	nypc.TerminationAssignmentDate,
	nypc.ProductStartDate,
	nypc.CarrierStartDate,
	nypc.CarrierTerminationDate,
	nypc.ProdOptCovTerminationDate,
	nypc.CoverageCostChangeDate,
	nypc.PseudoSSN,
	nypc.eeElectionTypeID,
	nypc.eeEventID,
	nypc.EventDate,
	nypc.PCPName1,
	nypc.PCPName2,
	nypc.EstPCP1Patient,
	nypc.EstPCP2Patient,
	nypc.AssignmentDate,
	nypc.GoalAmount,
	nypc.EmployerKey,
	nypc.eeApprovalFlagID,
	nypc.ApprovedBy,
	nypc.ApprovalDate,
	nypc.ProofDocument,
	nypc.ProofSubmissionDate,
	nypc.ProofRequiredDate,
	nypc.Rate,
	nypc.RatePer,
	nypc.BillingCode,
	nypc.ConfirmationFlag,
	nypc.ConfirmationDateTime,
	nypc.PriorCoverageMonth,
	nypc.AuditLogonID,
	0 As credits,
	nypc.OriginalVolume,
	nypc.VolumeAge,
	nyo.OptionProcessOrder
FROM 	NextYearPendingPersCoverage nypc 
	INNER JOIN   NextYearOptions nyo ON  nypc.OptionsID = nyo.OptionsID   AND  nypc.EmployersID = nyo.EmployersID
	INNER JOIN NextYearProducts nyp ON nypc.ProductsID = nyp.ProductsID  AND nypc.EmployersID = nyp.EmployersID 
	LEFT OUTER JOIN NextYearOptionsCvgLevels nyocl ON  nypc.eeCoverageLevelsID = nyocl.eeCoverageLevelsID  AND  nypc.OptionsID = nyocl.OptionsID
WHERE (nypc.PersonsID = @vUILogonID) AND( nypc.EmployersID = @vEmployersID) AND (nypc.ProductsID = @vProductsID)
and datediff(day,getDate(),nyp.ProductPlanStartDate)>=0
order by nyp.ProductOrder,PendingFlag

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
