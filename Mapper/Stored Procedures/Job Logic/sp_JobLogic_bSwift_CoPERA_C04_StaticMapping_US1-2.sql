create PROCEDURE stage.[sp_JobLogic_bSwift_CoPERA_C04_StaticMapping_US1-2]


AS

/******************************************************************
Purpose :	Performs static Mapper on UserStory 1 and 2
                Once confirmed this SP will be removed from RT
                and replaced with Dynamic Mapping
Returns : 

Authors :	Richard W Collins		QC #204842	03/29/2016

History:	

Notes:      

*******************************************************************/

BEGIN



DECLARE @intClientID INT = 7029
DECLARE @intEmployersID INT = 7029
DECLARE @intJobID INT = 2395
DECLARE @intJobsID INT = 2395
DECLARE @intSystemID INT = 1
DECLARE @intJobRunLogID INT = 51672
DECLARE @intFileLoadLogID INT = 51672
DECLARE @dteJobRunDate DATETIME = '03/29/2016'
DECLARE @varGeneric varchar(255) = ''
DECLARE @varPolicyNumber varchar (50) = ''
DECLARE @varPlanYear varchar (25) = ''

 
INSERT INTO AppPersonCoverageSync
(
	 mapEmployersID
	,mapJobsID
	,mapFileLoadLogID
	,AppPersonRecordID
	,PersonsCoverageID
	,PersonsID
	,ProductsID
	,OptionsID
	,EmployersID
	,eeCoverageLevelsID
	,CoverageBeginDate
	,CoverageChangeDate
	,CoverageEndDate
	,TerminationAssignmentDate
	,ProductStartDate
	,CarrierStartDate
	,CarrierTerminationDate
	,ProdOptCovTerminationDate
	,CoverageCostChangeDate
	,PseudoSSN
	,eeElectionTypeID
	,eeEventID
	,EventDate
	,PCPName1
	,PCPName2
	,EstPCP1Patient
	,EstPCP2Patient
	,AssignmentDate
	,GoalAmount
	,PayPeriodCostPre
	,PayPeriodCostPost
	,MonthlyCostPre
	,MonthlyCostPost
	,MonthlyPremium
	,Volume
	,EmployerKey
	,eeApprovalFlagID
	,ApprovedBy
	,ApprovalDate
	,RejectionReason
	,ProofDocument
	,ProofSubmissionDate
	,ProofRequiredDate
	,Rate
	,RatePer
	,PendingFlag
	,SaveOrder
	,TaxFlag
	,BillingCode
	,ReasonID
	,ReasonText
	,PriorCoverageMonth
	,DataChangeDate
	,AuditLogonID
	,FlexCreditRecordID
	,ExcessCreditRecordID
	,Credits
	,OriginalVolume
	,VolumeAge
	,ChangeComment
	,ChangeFlag
)

SELECT DISTINCT 
	 APC.mapEmployersID
	,APC.mapJobsID
	,APC.mapFileLoadLogID
	,APC.AppPersonRecordID
	,APC.PersonsCoverageID
	,APC.PersonsID
	,APC.ProductsID
	,APC.OptionsID
	,APC.EmployersID
	,APC.eeCoverageLevelsID
	,APC.CoverageBeginDate
	,APC.CoverageChangeDate
	,APC.CoverageEndDate
	,APC.TerminationAssignmentDate
	,APC.ProductStartDate
	,APC.CarrierStartDate
	,APC.CarrierTerminationDate
	,APC.ProdOptCovTerminationDate
	,APC.CoverageCostChangeDate
	,APC.PseudoSSN
	,APC.eeElectionTypeID
	,APC.eeEventID
	,APC.EventDate
	,APC.PCPName1
	,APC.PCPName2
	,APC.EstPCP1Patient
	,APC.EstPCP2Patient
	,APC.AssignmentDate
	,APC.GoalAmount
	,APC.PayPeriodCostPre
	,APC.PayPeriodCostPost
	,APC.MonthlyCostPre
	,APC.MonthlyCostPost
	,APC.MonthlyPremium
	,APC.Volume
	,APC.EmployerKey
	,4
	,APC.ApprovedBy
	,APC.ApprovalDate
	,'closed'
	,APC.ProofDocument
	,APC.ProofSubmissionDate
	,APC.ProofRequiredDate
	,APC.Rate
	,APC.RatePer
	,APC.PendingFlag
	,APC.SaveOrder
	,APC.TaxFlag
	,APC.BillingCode
	,APC.ReasonID
	,APC.ReasonText
	,APC.PriorCoverageMonth
	,GETDATE()
	,-99
	,APC.FlexCreditRecordID
	,APC.ExcessCreditRecordID
	,APC.Credits
	,APC.OriginalVolume
	,APC.VolumeAge
	,APC.ChangeComment
	,'UR'
FROM AppPersonCoverageCampus APC
  INNER JOIN CarCamperaC04ScratchLookupAll C
    ON C.mapjobid = APC.mapJobsID
    AND C.Personsid = APC.PersonsID
WHERE APC.mapJobsID = @intJobID
AND pending0Enrollid is null
and pending1Enrollid is null
and pending2Enrollid is null

END






INSERT INTO PendingPersCoverageSync
(
	 mapEmployersID
	,mapJobsID
	,mapFileLoadLogID
	,PendingPersRecordID
	,PersonsCoverageID
	,PersonsID
	,ProductsID
	,OptionsID
	,EmployersID
	,eeCoverageLevelsID
	,CoverageBeginDate
	,CoverageChangeDate
	,CoverageEndDate
	,TerminationAssignmentDate
	,ProductStartDate
	,CarrierStartDate
	,CarrierTerminationDate
	,ProdOptCovTerminationDate
	,CoverageCostChangeDate
	,PseudoSSN
	,eeElectionTypeID
	,eeEventID
	,EventDate
	,PCPName1
	,PCPName2
	,EstPCP1Patient
	,EstPCP2Patient
	,AssignmentDate
	,PayPeriodCostPre
	,PayPeriodCostPost
	,GoalAmount
	,MonthlyCostPre
	,MonthlyCostPost
	,MonthlyPremium
	,Volume
	,EmployerKey
	,eeApprovalFlagID
	,ApprovedBy
	,ApprovalDate
	,RejectionReason
	,ProofDocument
	,ProofSubmissionDate
	,ProofRequiredDate
	,Rate
	,RatePer
	,ProcessFlag
	,TaxFlag
	,BillingCode
	,ReasonID
	,ReasonText
	,AppPersonRecordID
	,PriorCoverageMonth
	,DataChangeDate
	,AuditLogonID
	,OriginalVolume
	,VolumeAge
	,ChangeFlag
)
 
SELECT DISTINCT 
	 PPC.mapEmployersID
	,PPC.mapJobsID
	,PPC.mapFileLoadLogID
	,PPC.PendingPersRecordID
	,PPC.PersonsCoverageID
	,PPC.PersonsID
	,PPC.ProductsID
	,PPC.OptionsID
	,PPC.EmployersID
	,PPC.eeCoverageLevelsID
	,PPC.CoverageBeginDate
	,PPC.CoverageChangeDate
	,PPC.CoverageEndDate
	,PPC.TerminationAssignmentDate
	,PPC.ProductStartDate
	,PPC.CarrierStartDate
	,PPC.CarrierTerminationDate
	,PPC.ProdOptCovTerminationDate
	,PPC.CoverageCostChangeDate
	,PPC.PseudoSSN
	,PPC.eeElectionTypeID
	,PPC.eeEventID
	,PPC.EventDate
	,PPC.PCPName1
	,PPC.PCPName2
	,PPC.EstPCP1Patient
	,PPC.EstPCP2Patient
	,PPC.AssignmentDate
	,PPC.PayPeriodCostPre
	,PPC.PayPeriodCostPost
	,PPC.GoalAmount
	,PPC.MonthlyCostPre
	,PPC.MonthlyCostPost
	,PPC.MonthlyPremium
	,PPC.Volume
	,PPC.EmployerKey
	,4
	,PPC.ApprovedBy
	,PPC.ApprovalDate
	,'closed'
	,PPC.ProofDocument
	,PPC.ProofSubmissionDate
	,PPC.ProofRequiredDate
	,PPC.Rate
	,PPC.RatePer
	,PPC.ProcessFlag
	,PPC.TaxFlag
	,PPC.BillingCode
	,PPC.ReasonID
	,PPC.ReasonText
	,PPC.AppPersonRecordID
	,PPC.PriorCoverageMonth
	,GetDate()
	,-99
	,PPC.OriginalVolume
	,PPC.VolumeAge
	,'UR'
FROM PendingPersCoverageCampus PPC
  INNER JOIN CarCamperaC04ScratchLookupAll C
    ON C.mapjobid = PPC.mapJobsID
    AND C.Personsid = PPC.PersonsID
WHERE PPC.mapJobsID = @intJobID
AND pending0Enrollid is null
and pending1Enrollid is null
and pending2Enrollid is null




go
dba.stagetodbo
go
