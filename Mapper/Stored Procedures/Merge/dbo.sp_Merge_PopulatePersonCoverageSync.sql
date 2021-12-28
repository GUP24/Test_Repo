CREATE PROCEDURE stage.sp_Merge_PopulatePersonCoverageSync    
(      
  @intEmployersID as int,       
  @intJobsID   as int,      
  @intLogLoadID  as int      
)      
      
AS       
      
/******************************************************************      
Purpose : This stored procedure populate the PersonCoverageSync      
    table from PersonCoverage50 table. PersonCoverageSync      
    will be used to mass merge data into campus.      
         
      
Inputs  : @intEmployersID      
    @intJobsID      
    @intLogLoadID      
        
Returns : None      
      
Authors : Jeremy Gannaway  07/22/2010  QC#91134      
    
History :       
      
*******************************************************************/      
      
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
      
DECLARE @varLogMsg  varchar(200)      
      
DECLARE @varStoredProc  varchar(200)      
    
SET @varStoredProc = 'sp_Merge_PopulatePersonCoverageSync'      
      
/******************************************************************      
 Insert records into PersonsSync      
******************************************************************/      
SET @varLogMsg = 'Insert into PersonCoverageSync'      
      
INSERT INTO PersonCoverageSync      
(      
 mapEmployersID,      
 mapJobsID,      
 mapFileLoadLogID,      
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
 Rate,      
 RatePer,      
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
 PC50.mapEmployersID,      
 PC50.mapJobsID,      
 PC50.mapFileLoadLogID,      
 PC50.PersonsCoverageID,      
 PC50.PersonsID,      
 PC50.ProductsID,      
 PC50.OptionsID,      
 PC50.EmployersID,      
 PC50.eeCoverageLevelsID,      
 PC50.CoverageBeginDate,      
 PC50.CoverageChangeDate,      
 PC50.CoverageEndDate,      
 PC50.TerminationAssignmentDate,      
 PC50.ProductStartDate,      
 PC50.CarrierStartDate,      
 PC50.CarrierTerminationDate,      
 PC50.ProdOptCovTerminationDate,      
 PC50.CoverageCostChangeDate,      
 PC50.PseudoSSN,      
 PC50.eeElectionTypeID,      
 PC50.eeEventID,      
 PC50.EventDate,      
 PC50.PCPName1,      
 PC50.PCPName2,      
 PC50.EstPCP1Patient,      
 PC50.EstPCP2Patient,      
 PC50.AssignmentDate,      
 PC50.PayPeriodCostPre,      
 PC50.PayPeriodCostPost,      
 PC50.GoalAmount,      
 PC50.MonthlyCostPre,      
 PC50.MonthlyCostPost,      
 PC50.MonthlyPremium,      
 PC50.Volume,      
 PC50.EmployerKey,      
 PC50.Rate,      
 PC50.RatePer,      
 PC50.TaxFlag,      
 PC50.BillingCode,      
 PC50.ReasonID,      
 PC50.ReasonText,      
 PC50.PriorCoverageMonth,      
 PC50.DataChangeDate,      
 PC50.AuditLogonID,      
 PC50.ChangeFlag      
FROM PersonCoverage50 AS PC50      
 WHERE PC50.mapJobsID = @intJobsID     
  AND  PC50.mapEmployersID = @intEmployersID     
  AND  PC50.mapFileLoadLogID = @intLogLoadID     
  AND  PC50.ChangeFlag IN ('I', 'U')      
      
IF @@ERROR != 0           
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END     
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert into PersonCoverageSync', 1, -1, @@ERROR        
      
RETURN      
      
ERRORHANDLER:      
 --Get the SP Name      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 1 THEN 'Error There was a Problem populating PersonCoverageSync'      
   END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 

go
dba.stagetodbo
go
