CREATE PROCEDURE stage.sp_Merge_PopulateAppPersonCoverageSync    
(      
 @intEmployersID as int,       
 @intJobsID  as int,      
 @intLogLoadID as int      
)      
      
AS        
      
/******************************************************************      
Purpose : This stored procedure populate the AppPersonCoverageSync      
    table from AppPersonCoverage50 table. AppPersonCoverageSync      
    will be used to mass merge data into campus.           
      
Inputs  : @intEmployersID      
    @intJobsID      
    @intLogLoadID      
        
Returns : None      
      
Authors : Jeremy Gannaway  07/22/2010  QC#91134      
      
History:       
      
*******************************************************************/      
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
    
DECLARE @varLogMsg    varchar(200)      
DECLARE @varStoredProc   varchar(200)      
    
SET @varStoredProc = 'sp_Merge_PopulateAppPersonCoverageSync'      
      
/******************************************************************      
 Insert records into PersonsSync      
******************************************************************/      
SET @varLogMsg = 'Insert into AppPersonCoverageSync'      
      
INSERT INTO AppPersonCoverageSync      
(      
 mapEmployersID,      
 mapJobsID,      
 mapFileLoadLogID,      
 AppPersonRecordID,      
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
 GoalAmount,      
 PayPeriodCostPre,      
 PayPeriodCostPost,      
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
 PendingFlag,      
 SaveOrder,      
 TaxFlag,      
 BillingCode,      
 ReasonID,      
 ReasonText,      
 PriorCoverageMonth,      
 DataChangeDate,      
 AuditLogonID,      
 ChangeFlag      
)      
SELECT DISTINCT      
 APC50.mapEmployersID,      
 APC50.mapJobsID,      
 APC50.mapFileLoadLogID,      
 APC50.AppPersonRecordID,      
 APC50.PersonsCoverageID,      
 APC50.PersonsID,      
 APC50.ProductsID,      
 APC50.OptionsID,      
 APC50.EmployersID,      
 APC50.eeCoverageLevelsID,      
 APC50.CoverageBeginDate,      
 APC50.CoverageChangeDate,      
 APC50.CoverageEndDate,      
 APC50.TerminationAssignmentDate,      
 APC50.ProductStartDate,      
 APC50.CarrierStartDate,      
 APC50.CarrierTerminationDate,      
 APC50.ProdOptCovTerminationDate,      
 APC50.CoverageCostChangeDate,      
 APC50.PseudoSSN,      
 APC50.eeElectionTypeID,      
 APC50.eeEventID,      
 APC50.EventDate,      
 APC50.PCPName1,      
 APC50.PCPName2,      
 APC50.EstPCP1Patient,      
 APC50.EstPCP2Patient,      
 APC50.AssignmentDate,      
 APC50.GoalAmount,      
 APC50.PayPeriodCostPre,      
 APC50.PayPeriodCostPost,      
 APC50.MonthlyCostPre,      
 APC50.MonthlyCostPost,      
 APC50.MonthlyPremium,      
 APC50.Volume,      
 APC50.EmployerKey,      
 APC50.eeApprovalFlagID,      
 APC50.ApprovedBy,      
 APC50.ApprovalDate,      
 APC50.RejectionReason,      
 APC50.ProofDocument,      
 APC50.ProofSubmissionDate,      
 APC50.ProofRequiredDate,      
 APC50.Rate,      
 APC50.RatePer,      
 APC50.PendingFlag,      
 APC50.SaveOrder,      
 APC50.TaxFlag,      
 APC50.BillingCode,      
 APC50.ReasonID,      
 APC50.ReasonText,      
 APC50.PriorCoverageMonth,      
 APC50.DataChangeDate,      
 APC50.AuditLogonID,     
 APC50.ChangeFlag      
FROM AppPersonCoverage50 AS APC50      
WHERE APC50.mapJobsID = @intJobsID     
 AND APC50.mapEmployersID = @intEmployersID    
 AND APC50.mapFileLoadLogID = @intLogLoadID     
 AND APC50.ChangeFlag IN ('I', 'U')      
      
IF @@ERROR != 0             
 BEGIN            
  SET  @intError = 1            
  GOTO  ERRORHANDLER            
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert into AppPersonCoverageSync', 1, -1, @@ERROR      
      
RETURN      
      
ERRORHANDLER:      
 --Get the SP Name      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 1 THEN 'Error There was a Problem populating AppPersonCoverageSync'      
   END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 

go
dba.stagetodbo
go
