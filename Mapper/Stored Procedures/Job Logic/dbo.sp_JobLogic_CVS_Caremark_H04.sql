CREATE PROCEDURE [STAGE].[sp_JobLogic_CVS_Caremark_H04]             
(            
 @intEmployersID  as int,               
 @intJobsID   as int,              
 @intLogLoadID  as int,              
 @intTestMode  as int,              
 @intAuditMode  as int,              
 @intTrackChanges as int              
)            
            
AS            
            
/******************************************************************            
Purpose : This Proc will perform customized LOA load logic per the        
    ISD for CVS/Caremark job 1400      
            
Inputs  : EmployersID            
    JobID            
    TestMode            
    NextYearMode            
    TrackChanges            
    AuditMode            
    mapFileLoadLogID            
              
Returns : None            
            
Authors : Jeremy Gannaway  QC#91134  07/22/2010        
            
History :           
          
Notes   :              
            
Sample  :            
            
 DECLARE @intEmployersID int            
 DECLARE @intJobsID   int            
 DECLARE @intTestMode  int            
 DECLARE @intNextYearMode   int            
 DECLARE @intTrackChanges   int            
 DECLARE @intAuditMode  int            
 DECLARE @intLogLoadID  int            
          
         
 SET  @intEmployersID = 131            
 SET  @intJobsID  = 1400            
 SET  @intTestMode  = 1            
 SET  @intNextYearMode  = 0            
 SET  @intTrackChanges  = 1            
 SET  @intAuditMode  = 1            
 SET  @intLogLoadID  = -1            
            
 EXEC sp_JobLogic_CVS_Caremark_H04 @intEmployersID, @intJobsID, @intTestMode,       
  @intNextYearMode, @intTrackChanges, @intAuditMode, @intLogLoadID            
*******************************************************************/            
DECLARE @intError    int            
DECLARE @varMessage    varchar(255)            
DECLARE @varSPName    varchar(50)      
DECLARE @varStoredProc   varchar(200)            
DECLARE @varLogMsg    varchar(200)    
DECLARE @varPlanYearStartDate varchar(10)
          
SET NOCOUNT ON            
            
SET @varStoredProc = 'sp_JobLogic_CVS_Caremark_H04'            

/*************************************************************************            
 Get Job Registry Value - ecPlanYearStartDate    
*************************************************************************/            
SET @varLogMsg = 'Get Job Registry Value - ecPlanYearStartDate'            
     
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ecPlanYearStartDate', @varPlanYearStartDate output          
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
             
/*************************************************************************            
 CUSTOM CONVERSIONS -- Status & SSN      
*************************************************************************/            
SET @varLogMsg = 'CUSTOM CONVERSIONS -- Status & SSN'            
            
UPDATE DI            
 SET EmpStatus =       
  CASE              
   WHEN EmpStatus = 'A' THEN '14'             
   WHEN EmpStatus in ('L','P') THEN '4'            
   ELSE '0'       
  END,      
 SSN =       
  CASE       
   WHEN SUBSTRING(DI.[SSN], 4,1) <> '-' AND SUBSTRING(DI.[SSN], 7,1) <> '-'      
    THEN LEFT(DI.[SSN], 3) + '-' + SUBSTRING(DI.[SSN], 4, 2) + '-' + RIGHT(DI.[SSN], 4)      
   ELSE SSN      
  END             
FROM DataInCVSLOA DI              
WHERE DI.[mapJobsID] = @intJobsID           
           
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR              
            
/*************************************************************************            
 Edit Check - Employee Status ID      
*************************************************************************/           
SET @varLogMsg = 'Edit Check - Employee Status ID'            
          
EXEC sp_ec_MisMatchCondition_CVSH04_eePersonStatusID @intJobsID, '1', 0          
      
IF @@ERROR != 0             
 BEGIN            
  SET  @intError = 1            
  GOTO  ERRORHANDLER            
 END               
            
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg            
      
/*************************************************************************            
 Edit Check - Employee Not In Campus           
*************************************************************************/         
      
SET @varLogMsg = 'Edit Check - Employee Not In Campus'   
      
EXEC sp_ec_Employee_Not_in_Campus @intJobsID, 'DataInCVSLOA', 'SSN'      
    
UPDATE ME    
SET ErrorType = 'E'    
FROM mapErrors ME    
WHERE mapJobsID = @intJobsID       
            
IF @@ERROR != 0             
 BEGIN            
  SET  @intError = 1            
  GOTO  ERRORHANDLER            
 END               
            
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg       

/*************************************************************************        
 Edit Check - Future Effective End Dates  
*************************************************************************/       

SET @varLogMsg = 'Edit Check - Future Effective End Dates'        
      
EXEC sp_ec_IllogicalDateCondition_CVSH04_EndDate @intJobsID, '1', 0      
  
IF @@ERROR != 0         
 BEGIN        
  SET  @intError = 1        
  GOTO  ERRORHANDLER        
 END           
        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 

/*************************************************************************        
 Edit Check - Plan Year Start Date 
*************************************************************************/       

SET @varLogMsg = 'Edit Check - Plan Year Start Date'        
      
EXEC sp_ec_IllogicalDateCondition_CVSH04_PlanYearStartDate @intJobsID, '1', @varPlanYearStartDate 
  
IF @@ERROR != 0         
 BEGIN        
  SET  @intError = 1        
  GOTO  ERRORHANDLER        
 END           
        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 

/*************************************************************************        
 Add Back Valid Dates from Errored Out Records
 
 Because records contain dates for multiple coverages (products), when
 there is an error found from the two edit checks above (Future
 Effective End Dates and Plan Year Start Date) then there could be valid
 dates in the record as well.  Below we are adding back those valid dates
 by inserting a new record (without a errorflag) that does not include the 
 invalid dates.  To determine if the date is valid or not, we use the logic
 from the edit checks (see the case statements below, also note that 
 the effective date logic is different from the end date logic).
*************************************************************************/       

SET @varLogMsg = 'Add Back Valid Dates from Errored Out Records'        
      
INSERT INTO DataInCVSLOA
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	LastName,
	FirstName,
	MidInitial,
	SSN,
	EmplID,
	EmpStatus,
	LOAStartDt,
	ReturnToWorkDt,
	BasCovEffDt,
	BasCovEndDt,
	BasADDCovEffDt,
	BasADDCovEndDt,
	SupCovEffDt,
	SupCovEndDt,	
	SuppADDCovEffDt,
	SuppADDCovEndDt,
	SupSpCovEffDt,
	SupSpCovEndDt,
	SupChCovEffDt,
	SupChCovEndDt,
	STD3ZEffDt,
	STD3ZEndDt,
	STD30EffDt,
	STD30EndDt,
	LTDEffDt,
	LTDEndDt
)
SELECT DISTINCT
	@intEmployersID,
	@intJobsID,
	@intLogLoadID,
	PersonsID,
	LastName,
	FirstName,
	MidInitial,
	SSN,
	EmplID,
	EmpStatus,
	LOAStartDt,
	ReturnToWorkDt,
	CASE WHEN Convert(datetime,BasCovEffDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN BasCovEffDt END,
	CASE WHEN Convert(datetime,BasCovEndDt) <= GETDATE() AND Convert(datetime,BasCovEndDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN BasCovEndDt END,	
	CASE WHEN Convert(datetime,BasADDCovEffDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN BasADDCovEffDt END,
	CASE WHEN Convert(datetime,BasADDCovEndDt) <= GETDATE() AND Convert(datetime,BasADDCovEndDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN BasADDCovEndDt END,
	CASE WHEN Convert(datetime,SupCovEffDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN SupCovEffDt END,	
	CASE WHEN Convert(datetime,SupCovEndDt) <= GETDATE() AND Convert(datetime,SupCovEndDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN SupCovEndDt END,	
	CASE WHEN Convert(datetime,SuppADDCovEffDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN SuppADDCovEffDt END,	
	CASE WHEN Convert(datetime,SuppADDCovEndDt) <= GETDATE() AND Convert(datetime,SuppADDCovEndDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN SuppADDCovEndDt END,	
	CASE WHEN Convert(datetime,SupSpCovEffDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN SupSpCovEffDt END,
	CASE WHEN Convert(datetime,SupSpCovEndDt) <= GETDATE() AND Convert(datetime,SupSpCovEndDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN SupSpCovEndDt END,	
	CASE WHEN Convert(datetime,SupChCovEffDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN SupChCovEffDt END,	
	CASE WHEN Convert(datetime,SupChCovEndDt) <= GETDATE() AND Convert(datetime,SupChCovEndDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN SupChCovEndDt END,	
	CASE WHEN Convert(datetime,STD3ZEffDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN STD3ZEffDt END,	
	CASE WHEN Convert(datetime,STD3ZEndDt) <= GETDATE() AND Convert(datetime,STD3ZEndDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN STD3ZEndDt END,	
	CASE WHEN Convert(datetime,STD30EffDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN STD30EffDt END,
	CASE WHEN Convert(datetime,STD30EndDt) <= GETDATE() AND Convert(datetime,STD30EndDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN STD30EndDt END,
	CASE WHEN Convert(datetime,LTDEffDt) >= Convert(datetime,@varPlanYearStartDate)
		THEN LTDEffDt END,
	CASE WHEN Convert(datetime,LTDEndDt) <= GETDATE() AND Convert(datetime,LTDEndDt) >= Convert(datetime,@varPlanYearStartDate )
		THEN LTDEndDt END
FROM DataInCVSLOA DI
WHERE DI.mapJobsID = @intJobsID
	AND DI.ErrorFlag IN (50072, 50073)
	
DELETE FROM DataInCVSLOA 
WHERE mapJobsID = @intJobsID
	AND ErrorFlag IS NULL
	AND BasCovEffDt IS NULL
	AND BasCovEndDt IS NULL
	AND BasADDCovEffDt IS NULL
	AND BasADDCovEndDt IS NULL
	AND SupCovEndDt IS NULL
	AND SupCovEffDt IS NULL
	AND SuppADDCovEffDt IS NULL
	AND SuppADDCovEndDt IS NULL
	AND SupSpCovEffDt IS NULL
	AND SupSpCovEndDt IS NULL
	AND SupChCovEffDt IS NULL
	AND SupChCovEndDt IS NULL
	AND STD3ZEffDt IS NULL
	AND STD3ZEndDt IS NULL
	AND STD30EffDt IS NULL
	AND STD30EndDt IS NULL
	AND LTDEffDt IS NULL
	AND LTDEndDt IS NULL
        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 

/*************************************************************************            
 Delete Tables for Job          
*************************************************************************/         
SET @varLogMsg = 'Delete Tables for Job'        
      
DELETE FROM PersonCoverage50
  WHERE mapEmployersID = @intEmployersID        
	AND mapJobsID = @intJobsID        
DELETE FROM PendingPersCoverage50   
  WHERE mapEmployersID = @intEmployersID        
	AND mapJobsID = @intJobsID      
DELETE FROM AppPersonCoverage50
  WHERE mapEmployersID = @intEmployersID        
	AND mapJobsID = @intJobsID 
      
IF @@ERROR != 0             
 BEGIN            
  SET  @intError = 1            
  GOTO  ERRORHANDLER            
 END               
            
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg       
      
/*************************************************************************            
 Get PersonsID          
*************************************************************************/        
SET @varLogMsg = 'Get PersonsID'      
      
UPDATE DI      
 SET PersonsID = PC.PersonsID      
FROM DataInCVSLOA DI      
 INNER JOIN PersonsCampus PC      
  ON DI.SSN = PC.SSN      
WHERE PC.mapEmployersID = @intEmployersID        
 AND PC.mapJobsID = @intJobsID        
 AND PC.mapFileLoadLogID = @intLogLoadID
        
IF @@ERROR != 0             
 BEGIN            
  SET  @intError = 1            
  GOTO  ERRORHANDLER            
 END               
            
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg       
   
/*************************************************************************            
 Populate PersonsCoverage50          
*************************************************************************/        
SET @varLogMsg = 'Populate PersonsCoverage50'         
        
INSERT INTO PersonCoverage50        
(        
 mapEmployersID,        
 mapJobsID,        
 mapFileLoadLogID,        
 PersonsCoverageID,        
 CampusPersonsCoverageID,        
 PersonsID,        
 CampusPersonsID,        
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
 ConfirmationFlag,        
 ConfirmationDateTime,        
 DataChangeDate,        
 AuditLogonID,        
 ChangeFlag        
)        
SELECT DISTINCT        
 @intEmployersID,        
 @intJobsID,        
 @intLogLoadID,        
 PCC.PersonsCoverageID,        
 PCC.CampusPersonsCoverageID,        
 PCC.PersonsID,        
 PCC.CampusPersonsID,        
 PCC.ProductsID,        
 PCC.OptionsID,        
 PCC.EmployersID,        
 PCC.eeCoverageLevelsID,        
 PCC.CoverageBeginDate,        
 PCC.CoverageChangeDate,        
 PCC.CoverageEndDate,        
 PCC.TerminationAssignmentDate,        
 PCC.ProductStartDate,        
 PCC.CarrierStartDate,        
 PCC.CarrierTerminationDate,        
 PCC.ProdOptCovTerminationDate,        
 PCC.CoverageCostChangeDate,        
 PCC.PseudoSSN,        
 PCC.eeElectionTypeID,        
 PCC.eeEventID,        
 PCC.EventDate,     
 PCC.PCPName1,        
 PCC.PCPName2,        
 PCC.EstPCP1Patient,        
 PCC.EstPCP2Patient,        
 PCC.AssignmentDate,        
 PCC.PayPeriodCostPre,        
 PCC.PayPeriodCostPost,        
 PCC.GoalAmount,        
 PCC.MonthlyCostPre,        
 PCC.MonthlyCostPost,        
 PCC.MonthlyPremium,        
 PCC.Volume,        
 PCC.EmployerKey,        
 PCC.Rate,        
 PCC.RatePer,        
 PCC.TaxFlag,        
 PCC.BillingCode,        
 PCC.ReasonID,        
 PCC.ReasonText,        
 PCC.PriorCoverageMonth,        
 PCC.ConfirmationFlag,        
 PCC.ConfirmationDateTime,        
 PCC.DataChangeDate,        
 PCC.AuditLogonID,        
 PCC.ChangeFlag        
FROM PersonCoverageCampus PCC        
 INNER JOIN DataInCVSLOA DI        
  ON DI.PersonsID = PCC.PersonsID     
WHERE PCC.mapEmployersID = @intEmployersID        
 AND PCC.mapJobsID = @intJobsID        
 AND PCC.mapFileLoadLogID = @intLogLoadID        
 AND DI.ErrorFlag IS NULL        

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1        
        
/*************************************************************************            
 Populate PendingPersCoverage50        
*************************************************************************/        
SET @varLogMsg = 'Populate PendingPersCoverage50'         
        
INSERT INTO PendingPersCoverage50        
(        
 mapEmployersID,        
 mapJobsID,        
 mapFileLoadLogID,        
 PendingPersRecordID,        
 PersonsCoverageID,        
 CampusPersonsCoverageID,        
 PersonsID,        
 CampusPersonsID,        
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
 ConfirmationFlag,        
 ConfirmationDateTime,        
 DataChangeDate,        
 AuditLogonID,        
 ChangeFlag        
)        
SELECT DISTINCT        
 @intEmployersID,        
 @intJobsID,        
 @intLogLoadID,        
 PPC.PendingPersRecordID,        
 PPC.PersonsCoverageID,        
 PPC.CampusPersonsCoverageID,        
 PPC.PersonsID,        
 PPC.CampusPersonsID,        
 PPC.ProductsID,        
 PPC.OptionsID,        
 PPC.EmployersID,        
 PPC.eeCoverageLevelsID,        
 PPC.CoverageBeginDate,        
 PPC.CoverageChangeDate,        
 PPC.CoverageEndDate,        
 PPC.TerminationAssignmentDate,        
 PPC.ProductStartDate,        
 PPC.CarrierStartDate,        
 PPC.CarrierTerminationDate,        
 PPC.ProdOptCovTerminationDate,        
 PPC.CoverageCostChangeDate,        
 PPC.PseudoSSN,        
 PPC.eeElectionTypeID,        
 PPC.eeEventID,        
 PPC.EventDate,        
 PPC.PCPName1,        
 PPC.PCPName2,        
 PPC.EstPCP1Patient,        
 PPC.EstPCP2Patient,        
 PPC.AssignmentDate,        
 PPC.PayPeriodCostPre,        
 PPC.PayPeriodCostPost,        
 PPC.GoalAmount,        
 PPC.MonthlyCostPre,        
 PPC.MonthlyCostPost,        
 PPC.MonthlyPremium,        
 PPC.Volume,        
 PPC.EmployerKey,        
 PPC.eeApprovalFlagID,        
 PPC.ApprovedBy,        
 PPC.ApprovalDate,        
 PPC.RejectionReason,        
 PPC.ProofDocument,        
 PPC.ProofSubmissionDate,        
 PPC.ProofRequiredDate,        
 PPC.Rate,        
 PPC.RatePer,        
 PPC.ProcessFlag,        
 PPC.TaxFlag,        
 PPC.BillingCode,        
 PPC.ReasonID,        
 PPC.ReasonText,        
 PPC.AppPersonRecordID,        
 PPC.PriorCoverageMonth,        
 PPC.ConfirmationFlag,        
 PPC.ConfirmationDateTime,        
 PPC.DataChangeDate,        
 PPC.AuditLogonID,        
 PPC.ChangeFlag        
FROM PendingPersCoverageCampus PPC        
 INNER JOIN DataInCVSLOA DI       
 ON DI.PersonsID = PPC.PersonsID        
WHERE PPC.mapEmployersID = @intEmployersID        
 AND PPC.mapJobsID = @intJobsID        
 AND PPC.mapFileLoadLogID = @intLogLoadID        
 AND DI.ErrorFlag IS NULL    
        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1        
     
/*************************************************************************            
 Populate AppPersonCoverage50          
*************************************************************************/        
SET @varLogMsg = 'Populate AppPersonCoverage50'         
        
INSERT INTO AppPersonCoverage50        
(        
 mapEmployersID,        
 mapJobsID,        
 mapFileLoadLogID,        
 AppPersonRecordID,        
 PersonsCoverageID,        
 CampusPersonsCoverageID,        
 PersonsID,        
 CampusPersonsID,        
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
 @intEmployersID,        
 @intJobsID,        
 @intLogLoadID,        
 APC.AppPersonRecordID,        
 APC.PersonsCoverageID,        
 APC.CampusPersonsCoverageID,        
 APC.PersonsID,        
 APC.CampusPersonsID,        
 APC.ProductsID,        
 APC.OptionsID,        
 APC.EmployersID,        
 APC.eeCoverageLevelsID,        
 APC.CoverageBeginDate,        
 APC.CoverageChangeDate,        
 APC.CoverageEndDate,        
 APC.TerminationAssignmentDate,        
 APC.ProductStartDate,        
 APC.CarrierStartDate,        
 APC.CarrierTerminationDate,        
 APC.ProdOptCovTerminationDate,        
 APC.CoverageCostChangeDate,        
 APC.PseudoSSN,        
 APC.eeElectionTypeID,        
 APC.eeEventID,        
 APC.EventDate,        
 APC.PCPName1,        
 APC.PCPName2,        
 APC.EstPCP1Patient,        
 APC.EstPCP2Patient,        
 APC.AssignmentDate,        
 APC.GoalAmount,        
 APC.PayPeriodCostPre,        
 APC.PayPeriodCostPost,        
 APC.MonthlyCostPre,        
 APC.MonthlyCostPost,        
 APC.MonthlyPremium,        
 APC.Volume,        
 APC.EmployerKey,        
 APC.eeApprovalFlagID,        
 APC.ApprovedBy,        
 APC.ApprovalDate,        
 APC.RejectionReason,        
 APC.ProofDocument,        
 APC.ProofSubmissionDate,        
 APC.ProofRequiredDate,        
 APC.Rate,        
 APC.RatePer,        
 APC.PendingFlag,        
 APC.SaveOrder,        
 APC.TaxFlag,        
 APC.BillingCode,        
 APC.ReasonID,        
 APC.ReasonText,        
 APC.PriorCoverageMonth,      
 APC.DataChangeDate,        
 APC.AuditLogonID,        
 APC.ChangeFlag        
FROM AppPersonCoverageCampus APC        
 INNER JOIN DataInCVSLOA DI          
 ON DI.PersonsID = APC.PersonsID        
WHERE APC.mapEmployersID = @intEmployersID        
 AND APC.mapJobsID = @intJobsID        
 AND APC.mapFileLoadLogID = @intLogLoadID        
 AND DI.ErrorFlag IS NULL    
        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1          
        
RETURN                
            
ERRORHANDLER:          
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

	
            
 -- Store the Error Message in the var            
 SELECT @varMessage =             
  CASE @intError            
   WHEN 1 THEN 'Error at ' + @varLogMsg            
   ELSE 'General Error at #' + Cast(@intError as varchar)            
  END            
            
 --This will Raise the Error with the SP Name :: Error Message Set Above            
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')            
      
/*************************************************************************            
 Log Error and Conclude Job Logging to mapDataProcessorMonitor            
*************************************************************************/            
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0                
       
 RAISERROR(@varMessage, 16, 1)               
       
 RETURN 