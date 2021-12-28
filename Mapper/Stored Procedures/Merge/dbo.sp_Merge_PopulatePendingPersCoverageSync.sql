CREATE PROCEDURE stage.sp_Merge_PopulatePendingPersCoverageSync      
(      
 @intEmployersID as int,       
 @intJobsID  as int,      
 @intLogLoadID as int      
)      
      
AS       
      
/******************************************************************      
Purpose :   This stored procedure populate the PendingPersCoverageSync      
   table from PendingPersCoverage50 table. PendingPersCoverageSync      
   will be used to mass merge data into campus.      
         
      
Inputs  : @intEmployersID      
   @intJobsID      
   @intLogLoadID      
        
Returns :   None      
      
Authors :   Jeremy Gannaway  07/22/2010  QC#91134      
      
History :       
      
*******************************************************************/        
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
      
DECLARE @varLogMsg    varchar(200)      
DECLARE @varStoredProc   varchar(200)     
     
SET @varStoredProc = 'sp_Merge_PopulatePendingPersCoverageSync'      
      
/******************************************************************      
 Insert records into PersonsSync      
******************************************************************/      
      
SET @varLogMsg = 'Insert into PendingPersCoverageSync'      
      
INSERT INTO PendingPersCoverageSync      
(      
 mapEmployersID,      
 mapJobsID,      
 mapFileLoadLogID,      
 PendingPersRecordID,      
 PersonsCoverageID,      
 PersonsID,      
 ProductsID,      
 OptionsID,      
 EmployersID,      
 eeCoverageLevelsID,      
 CoverageBeginDate,      
 CoverageChangeDate,      
 CoverageEndDate,      
 TerminationAssignmentDate,      
 ProductStartDate,      
 CarrierStartDate,      
 CarrierTerminationDate,      
 ProdOptCovTerminationDate,      
 CoverageCostChangeDate,      
 PseudoSSN,      
 eeElectionTypeID,      
 eeEventID,      
 EventDate,      
 PCPName1,      
 PCPName2,      
 EstPCP1Patient,      
 EstPCP2Patient,      
 AssignmentDate,      
 PayPeriodCostPre,      
 PayPeriodCostPost,      
 GoalAmount,      
 MonthlyCostPre,      
 MonthlyCostPost,      
 MonthlyPremium,      
 Volume,      
 EmployerKey,      
 eeApprovalFlagID,      
 ApprovedBy,      
 ApprovalDate,      
 RejectionReason,      
 ProofDocument,      
 ProofSubmissionDate,      
 ProofRequiredDate,      
 Rate,      
 RatePer,      
 ProcessFlag,      
 TaxFlag,      
 BillingCode,      
 ReasonID,      
 ReasonText,      
 AppPersonRecordID,      
 PriorCoverageMonth,      
 DataChangeDate,      
 AuditLogonID,      
 ChangeFlag      
)      
SELECT DISTINCT      
 PPC50.mapEmployersID,      
 PPC50.mapJobsID,      
 PPC50.mapFileLoadLogID,      
 PPC50.PendingPersRecordID,      
 PPC50.PersonsCoverageID,      
 PPC50.PersonsID,      
 PPC50.ProductsID,      
 PPC50.OptionsID,      
 PPC50.EmployersID,      
 PPC50.eeCoverageLevelsID,      
 PPC50.CoverageBeginDate,      
 PPC50.CoverageChangeDate,      
 PPC50.CoverageEndDate,      
 PPC50.TerminationAssignmentDate,      
 PPC50.ProductStartDate,      
 PPC50.CarrierStartDate,      
 PPC50.CarrierTerminationDate,      
 PPC50.ProdOptCovTerminationDate,      
 PPC50.CoverageCostChangeDate,      
 PPC50.PseudoSSN,      
 PPC50.eeElectionTypeID,      
 PPC50.eeEventID,      
 PPC50.EventDate,      
 PPC50.PCPName1,      
 PPC50.PCPName2,      
 PPC50.EstPCP1Patient,      
 PPC50.EstPCP2Patient,      
 PPC50.AssignmentDate,      
 PPC50.PayPeriodCostPre,      
 PPC50.PayPeriodCostPost,      
 PPC50.GoalAmount,      
 PPC50.MonthlyCostPre,      
 PPC50.MonthlyCostPost,      
 PPC50.MonthlyPremium,      
 PPC50.Volume,      
 PPC50.EmployerKey,      
 PPC50.eeApprovalFlagID,      
 PPC50.ApprovedBy,      
 PPC50.ApprovalDate,      
 PPC50.RejectionReason,      
 PPC50.ProofDocument,    
 PPC50.ProofSubmissionDate,      
 PPC50.ProofRequiredDate,      
 PPC50.Rate,      
 PPC50.RatePer,      
 PPC50.ProcessFlag,      
 PPC50.TaxFlag,      
 PPC50.BillingCode,      
 PPC50.ReasonID,      
 PPC50.ReasonText,      
 PPC50.AppPersonRecordID,      
 PPC50.PriorCoverageMonth,   
 PPC50.DataChangeDate,      
 PPC50.AuditLogonID,      
 PPC50.ChangeFlag      
FROM PendingPersCoverage50 AS PPC50      
WHERE PPC50.mapJobsID = @intJobsID     
 AND PPC50.mapEmployersID = @intEmployersID     
 AND PPC50.mapFileLoadLogID = @intLogLoadID     
 AND PPC50.ChangeFlag IN ('I', 'U')      
      
IF @@ERROR != 0     
 BEGIN            
  SET  @intError = 1            
  GOTO  ERRORHANDLER            
 END      
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert into PendingPersCoverageSync', 1, -1, @@ERROR        
      
RETURN      
      
ERRORHANDLER:      
 --Get the SP Name      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 1 THEN 'Error There was a Problem populating PendingPersCoverageSync'      
   END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 

go
dba.stagetodbo
go
