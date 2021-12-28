CREATE PROCEDURE stage.sp_DataIO_ESO_TrackChanges_bSwift_NISD_S10_Port_Convert      
        (        
          @intClientID  int,         
          @intJobID   int,        
          @intJobRunLogID  int,        
          @intTestMode  int,        
          @intAuditMode  int,        
          @intTrackChanges int        
        )        
      
      
AS      
      
      
/******************************************************************      
Purpose : This proc will run Job ESO track change logic for the Northside S10 Port/Convert file      
      
Inputs  :   ClientID      
   JobID      
   JobRunLogID      
   TestMode      
   AuditMode      
   TrackChanges      
        
Returns :   None      
      
Authors : Bobby Viall    06/14/2011      
      
History : Bobby Viall    10/28/2011      
    Changed field MC.[EnrollmentStatusCode] to MC.[ElectionTypeCode]      
   Bobby Viall    11/14/2011      
    added SA.[mapErrorCode] IS NULL to get correct salary for 'Salary and Current Supp Life Volume Update for terms' section      
   Patrick Killalea 05/14/2012    
    added join to MemberCoverage table to 'Event Logic - Retirees' as per ISD in QC#153404  
  
	lsh 7/5/16 - QC #204831 - Commented out assignment of SpouseVolLIFECurrentElection within Event Logic - Spouse Life 

	Scott Powell - Task0195639 - Update Spouse and Child PlanID's 

      
Notes :      
      
*******************************************************************/      
      
DECLARE @intError    int      
DECLARE @varMessage    varchar(255)      
DECLARE @varSPName    varchar(50)      
DECLARE @varStoredProc   varchar(200)      
DECLARE @varLogMsg    varchar(200)      
      
DECLARE @varParamList   varchar (200)      
DECLARE @varLog     varchar(255)      
DECLARE @varInterfaceSPName  varchar(50)      
DECLARE @varLogComment   varchar(255)      
      
SET NOCOUNT ON      
      
SET @varStoredProc = 'sp_DataIO_ESO_TrackChanges_bSwift_NISD_S10_Port_Convert'      
      
      
/********************************************************************************************      
   Event Indicator Logic Section         
********************************************************************************************/      
      
      
/*************************************************************************      
  Field D,  Master Field #111 - Event      
*************************************************************************/       

SET @varLogMsg = 'Event Logic - Terms'      
      
UPDATE DO      
SET  [Event]   = CASE       
        WHEN MA.[TerminationReason] IN ('1','6','7','8','9','10','11','12','13','14','15','16','18','19','21') THEN 'T'       
        WHEN MA.[TerminationReason] = '4' THEN 'D'  -- Death      
        WHEN MA.[TerminationReason] = '2' THEN 'R'  -- Retirement      
       END,      
  [ActionFlag] = 'T',      
  [mapActionCode] = 'T'      
FROM DataIOESO AS DO      
INNER JOIN DataIOMember ME      
 ON  ME.[mapJobID]     = DO.[mapJobID]      
 AND ME.[mapClientID]   = DO.[mapClientID]      
 AND ME.[MemberID]    = DO.[MemberID]      
 AND ME.[mapDirectionFlag]  = 0      
-- AND ME.[EmploymentStatusCode] = '0'      
INNER JOIN DataIOMemberAdditionalInfo MA      
 ON  MA.[mapJobID]     = ME.[mapJobID]      
 AND MA.[mapClientID]   = ME.[mapClientID]      
 AND MA.[MemberID]    = ME.[MemberID]      
 AND MA.[mapDirectionFlag]  = ME.[mapDirectionFlag]      
--INNER JOIN ArchiveDataIOESO AS ADO         
-- ON ADO.[mapJobID]    = DO.[mapJobID]      
-- AND ADO.[MemberID]    = DO.[MemberID]      
-- AND ADO.[MemberStatusCode]   IN ('1','3')      
-- AND ISNULL(DO.[mapActionCode],'')  != ISNULL(ADO.[mapActionCode],'')      
WHERE DO.[mapJobID]     = @intJobID      
 --AND DO.[ActionFlag]    = 'T'      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
       
       
SET @varLogMsg = 'Event Logic - Retirees'      
      
UPDATE DO      
SET  [Event]   = 'T',      
  [ActionFlag] = 'T',      
  [mapActionCode] = 'T'      
FROM DataIOESO AS DO      
INNER JOIN DataIOMember ME      
 ON  ME.[mapJobID]     = DO.[mapJobID]      
 AND ME.[mapClientID]   = DO.[mapClientID]      
 AND ME.[MemberID]    = DO.[MemberID]      
 AND ME.[mapDirectionFlag]  = 0      
 AND ME.[EmploymentStatusCode] = '3'      
INNER JOIN DataIOMemberAdditionalInfo MA      
 ON  MA.[mapJobID]     = ME.[mapJobID]      
 AND MA.[mapClientID]   = ME.[mapClientID]      
 AND MA.[MemberID]    = ME.[MemberID]      
 AND MA.[mapDirectionFlag]  = ME.[mapDirectionFlag]      
--INNER JOIN ArchiveDataIOESO AS ADO         
-- ON ADO.[mapJobID]    = DO.[mapJobID]      
-- AND ADO.[MemberID]    = DO.[MemberID]      
-- AND ADO.[MemberStatusCode]   IN ('1','3')      
-- AND ISNULL(DO.[mapActionCode],'')  != ISNULL(ADO.[mapActionCode],'')      
INNER JOIN DataIOMemberCoverage MC      
 ON  MC.[mapJobID]     = DO.[mapJobID]      
 AND MC.[mapClientID]   = DO.[mapClientID]      
 AND MC.[MemberID]    = DO.[MemberID]      
 AND MC.[mapDirectionFlag]  = 0      
 AND MC.[PendingCoverageFlag] = 0      
 AND MC.[PlanID] IN ('68758','68790','68791','69111')      
 AND MC.[ElectionTypeCode]  IN ('27')    
WHERE DO.[mapJobID]     = @intJobID      
 --AND DO.[ActionFlag]    = 'T'      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
      
      
-- Event Logic for non-terms      
-- For determining Event I or V, EE Life takes precedence over Spouse and Dependent/child Life, Spouse Life takes precedence over Child Life       
       
SET @varLogMsg = 'Event Logic - Child Life'      
      
UPDATE DO      
SET  [Event]       = 'I',      
  [ActionFlag]     = 'TD',      
  [mapActionCode]     = 'TD'--,      
  --[ChildVolLIFECurrentElection] = ADO.[ChildVolLIFECurrentElection],      
  --[SpouseVolLIFECurrentElection]  = CASE WHEN MCc.CoverageEndDate IS NOT NULL THEN ADO.[SpouseVolLIFECurrentElection] END      
FROM DataIOESO AS DO      
INNER JOIN DataIOMember ME      
 ON  ME.[mapJobID]     = DO.[mapJobID]      
 AND ME.[mapClientID]   = DO.[mapClientID]      
 AND ME.[MemberID]    = DO.[MemberID]      
 AND ME.[mapDirectionFlag]  = 0      
INNER JOIN DataIOMemberAdditionalInfo MA      
 ON  MA.[mapJobID]     = ME.[mapJobID]      
 AND MA.[mapClientID]   = ME.[mapClientID]      
 AND MA.[MemberID]    = ME.[MemberID]      
 AND MA.[mapDirectionFlag]  = MA.[mapDirectionFlag]      
INNER JOIN DataIOMemberCoverage MC      
 ON  MC.[mapJobID]     = DO.[mapJobID]      
 AND MC.[mapClientID]   = DO.[mapClientID]      
 AND MC.[MemberID]    = DO.[MemberID]      
 AND MC.[mapDirectionFlag]  = 0      
 AND MC.[PendingCoverageFlag] = 0      
 AND MC.[PlanID]     = '218073'      
 AND MC.[ElectionTypeCode]  IN ('5','47','109')      
LEFT JOIN DataIOMemberCoverage MCc      
 ON  MCc.[mapJobID]     = DO.[mapJobID]      
 AND MCc.[mapClientID]   = DO.[mapClientID]      
 AND MCc.[MemberID]    = DO.[MemberID]      
 AND MCc.[mapDirectionFlag]  = 0      
 AND MCc.[PendingCoverageFlag] = 0      
 AND MCc.[PlanID]    = '218074'      
--INNER JOIN ArchiveDataIOESO AS ADO         
-- ON ADO.[mapJobID]    = DO.[mapJobID]      
-- AND ADO.[MemberID]    = DO.[MemberID]      
-- AND ADO.[mapDirectionFlag]  = DO.[mapDirectionFlag]      
WHERE DO.[mapJobID]     = @intJobID      
 AND DO.[MemberStatusCode]  = '1'      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
      
      
SET @varLogMsg = 'Event Logic - Spouse Life'      
      
/* lsh 7/5/16 - QC #204831 - Commented out assignment of SpouseVolLIFECurrentElection below */

UPDATE DO      
SET  [Event]       = CASE       
            WHEN MC.[ElectionTypeCode] IN ('4','23','103','105') THEN 'V'      
            ELSE 'I'       
           END,      
  [ActionFlag]      = 'T',      
  [mapActionCode]     = 'T'--,      
--  [SpouseVolLIFECurrentElection]  = ADO.[SpouseVolLIFECurrentElection],      
  --[ChildVolLIFECurrentElection]  = CASE WHEN MCc.CoverageEndDate IS NOT NULL THEN ADO.[ChildVolLIFECurrentElection] END      
FROM DataIOESO AS DO      
INNER JOIN DataIOMember ME      
 ON  ME.[mapJobID]     = DO.[mapJobID]      
 AND ME.[mapClientID]   = DO.[mapClientID]      
 AND ME.[MemberID]    = DO.[MemberID]      
 AND ME.[mapDirectionFlag]  = 0      
 AND ME.[EmploymentStatusCode] = '1'      
INNER JOIN DataIOMemberAdditionalInfo MA      
 ON  MA.[mapJobID]     = ME.[mapJobID]      
 AND MA.[mapClientID]   = ME.[mapClientID]      
 AND MA.[MemberID]    = ME.[MemberID]      
 AND MA.[mapDirectionFlag]  = MA.[mapDirectionFlag]      
INNER JOIN DataIOMemberCoverage MC      
 ON  MC.[mapJobID]     = DO.[mapJobID]      
 AND MC.[mapClientID]   = DO.[mapClientID]      
 AND MC.[MemberID]    = DO.[MemberID]      
 AND MC.[mapDirectionFlag]  = 0      
 AND MC.[PendingCoverageFlag] = 0      
AND MC.[PlanID]     = '218074'      
LEFT JOIN DataIOMemberCoverage MCc      
 ON  MCc.[mapJobID]     = DO.[mapJobID]      
 AND MCc.[mapClientID]   = DO.[mapClientID]      
 AND MCc.[MemberID]    = DO.[MemberID]      
 AND MCc.[mapDirectionFlag]  = 0      
 AND MCc.[PendingCoverageFlag] = 0      
 AND MCc.[PlanID]    = '218073'      
--INNER JOIN ArchiveDataIOESO AS ADO         
-- ON ADO.[mapJobID]    = DO.[mapJobID]      
-- AND ADO.[MemberID]    = DO.[MemberID]      
-- AND ADO.[mapDirectionFlag]  = DO.[mapDirectionFlag]      
-- AND ADO.[MemberStatusCode]   = '1'      
WHERE DO.[mapJobID]     = @intJobID      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
      
      
SET @varLogMsg = 'Event Logic - EE Life'      
      
UPDATE DO      
SET  [Event]      = 'I'      
FROM DataIOESO AS DO      
INNER JOIN DataIOMember ME      
 ON  ME.[mapJobID]     = DO.[mapJobID]      
 AND ME.[mapClientID]   = DO.[mapClientID]      
 AND ME.[MemberID]    = DO.[MemberID]      
 AND ME.[mapDirectionFlag]  = 0      
 AND ME.[EmploymentStatusCode] = '1'      
INNER JOIN DataIOMemberAdditionalInfo MA      
 ON  MA.[mapJobID]     = ME.[mapJobID]      
 AND MA.[mapClientID]   = ME.[mapClientID]      
 AND MA.[MemberID]    = ME.[MemberID]      
 AND MA.[mapDirectionFlag]  = MA.[mapDirectionFlag]      
INNER JOIN DataIOMemberCoverage MC      
 ON  MC.[mapJobID]     = DO.[mapJobID]      
 AND MC.[mapClientID]   = DO.[mapClientID]      
 AND MC.[MemberID]    = DO.[MemberID]      
 AND MC.[mapDirectionFlag]  = 0      
 AND MC.[PendingCoverageFlag] = 0      
 AND MC.[PlanID]     IN ('68758','68790','68791','69111')      
 AND MC.[ElectionTypeCode]  IN ('6','7','112')      
--INNER JOIN ArchiveDataIOESO AS ADO         
-- ON ADO.[mapJobID]    = DO.[mapJobID]      
-- AND ADO.[MemberID]    = DO.[MemberID]      
-- AND ADO.[mapDirectionFlag]  = DO.[mapDirectionFlag]      
-- AND ADO.[MemberStatusCode]   = '1'      
-- AND ISNULL(DO.[mapActionCode],'')  != ISNULL(ADO.[mapActionCode],'')      
WHERE DO.[mapJobID]     = @intJobID      
 AND DO.[ActionFlag]    = 'T'       
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
       
/********************************************************************************************      
   END Event Indicator Logic Section         
********************************************************************************************/      
      
      
/********************************************************************************************      
   Termination Date Logic         
********************************************************************************************/       
      
 /*************************************************************************      
   Termination Date - Termination      
 *************************************************************************/      
 SET @varLogMsg = 'Employee Termination Date - Event T - Termination'      
      
 UPDATE DO      
 SET  [TerminationDate]   = P.[TerminationDate]      
 FROM DataIOESO AS DO      
 INNER JOIN DataIOMember P      
  ON P.[mapJobID]   = DO.[mapJobID]      
  AND P.[MemberID]   = DO.[MemberID]      
  AND P.[mapDirectionFlag] = DO.[mapDirectionFlag]      
 WHERE DO.[mapJobID]    = @intJobID      
  AND DO.[Event]    = 'T'      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
      
      
 /*************************************************************************      
   Termination Date - Death      
 *************************************************************************/      
 SET @varLogMsg = 'Employee Termination Date - Event D - Death'      
      
 UPDATE DO      
 SET  [TerminationDate]   = P.[DeathDate]      
 FROM DataIOESO AS DO      
 INNER JOIN DataIOMember P      
  ON P.[mapJobID]   = DO.[mapJobID]      
  AND P.[MemberID]   = DO.[MemberID]      
  AND P.[mapDirectionFlag] = DO.[mapDirectionFlag]      
 WHERE DO.[mapJobID]    = @intJobID      
  AND DO.[Event]    = 'D'      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
      
 /*************************************************************************      
   Termination Date - Retirement      
 *************************************************************************/      
 SET @varLogMsg = 'Employee Termination Date - Event R - Retirement'      
      
 UPDATE DO      
 SET  [TerminationDate]   = P.[RetirementDate]      
 FROM DataIOESO AS DO      
 INNER JOIN DataIOMember P      
  ON P.[mapJobID]   = DO.[mapJobID]      
  AND P.[MemberID]   = DO.[MemberID]      
  AND P.[mapDirectionFlag] = DO.[mapDirectionFlag]      
 WHERE DO.[mapJobID]    = @intJobID      
  AND DO.[Event]    = 'R'      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
      
 /*************************************************************************      
   Termination Date - Ineligible      
 *************************************************************************/      
 SET @varLogMsg = 'Employee Termination Date - Event I - Ineligible'      
      
 UPDATE DO      
 SET  [TerminationDate]    = MC.[TerminationDate]      
 FROM DataIOESO AS DO      
 INNER JOIN DataIOMemberCoverage MC      
  ON  MC.[mapJobID]     = DO.[mapJobID]      
  AND MC.[mapClientID]   = DO.[mapClientID]      
  AND MC.[MemberID]    = DO.[MemberID]      
  AND MC.[mapDirectionFlag]  = 0      
  AND MC.[PendingCoverageFlag] = 0      
  AND MC.[PlanID]     IN ('68758','68790','68791','69111')      
 WHERE DO.[mapJobID]     = @intJobID      
  AND DO.[Event]     = 'I'      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
      
 /*************************************************************************      
   Termination Date - Ineligible dependents      
 *************************************************************************/      
 SET @varLogMsg = 'Employee Termination Date - Event I - Ineligible Dependents'      
      
 UPDATE DO      
 SET  [TerminationDate]    = MC.[TerminationDate]      
 FROM DataIOESO AS DO      
 INNER JOIN DataIOMemberCoverage MC      
  ON  MC.[mapJobID]     = DO.[mapJobID]      
  AND MC.[mapClientID]   = DO.[mapClientID]      
  AND MC.[MemberID]    = DO.[MemberID]      
  AND MC.[mapDirectionFlag]  = 0      
  AND MC.[PendingCoverageFlag] = 0      
  AND MC.[PlanID]     = '218073'         
 WHERE DO.[mapJobID]     = @intJobID      
  AND DO.[Event]     = 'I'      
  AND DO.[ActionFlag]    = 'TD'      
      
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR       
        
 /*************************************************************************      
   Termination Date - Divorce      
 *************************************************************************/      
 SET @varLogMsg = 'Employee Termination Date - Event V - Divorce'      
      
 UPDATE DO      
 SET  [TerminationDate]    = MC.[TerminationDate]      
 FROM DataIOESO AS DO      
 INNER JOIN DataIOMemberCoverage MC      
  ON  MC.[mapJobID]     = DO.[mapJobID]      
  AND MC.[mapClientID]   = DO.[mapClientID]      
  AND MC.[MemberID]    = DO.[MemberID]      
  AND MC.[mapDirectionFlag]  = 0      
  AND MC.[PendingCoverageFlag] = 0      
  AND MC.[PlanID]     = '218074'      
 WHERE DO.[mapJobID]     = @intJobID      
  AND DO.[Event]     = 'V'      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
      
      
/********************************************************************************************      
   END Termination Date Logic         
********************************************************************************************/      
       
      
/********************************************************************************************      
   Custom Logic         
********************************************************************************************/       
      
 /*************************************************************************      
   Update Current Supp Life Volume for Terms      
 *************************************************************************/      
 SET @varLogMsg = 'Current Supp Life Volume Update for terms'      
      
 UPDATE DO      
 SET  [EmployeeVolLIFECurrentElection]  = ISNULL(MC.[CoverageAmount1],'0'),      
   [EmployeeVolADDCurrentElection]  = ISNULL(MC.[CoverageAmount1],'0')      
 FROM DataIOESO AS DO      
 INNER JOIN DataIOSalary SA      
  ON SA.[mapJobID]      = DO.[mapJobID]      
  AND SA.[MemberID]      = DO.[MemberID]      
  AND SA.[mapDirectionFlag]    = DO.[mapDirectionFlag]      
  AND SA.[SalaryName]      = 'annualSalary'      
  AND SA.[mapErrorCode]     IS NULL      
 INNER JOIN DataIOMemberCoverage MC      
  ON  MC.[mapJobID]       = DO.[mapJobID]      
  AND MC.[mapClientID]     = DO.[mapClientID]      
  AND MC.[MemberID]      = DO.[MemberID]      
  AND MC.[mapDirectionFlag]    = 0      
  AND MC.[PendingCoverageFlag]   = 0      
  AND MC.[PlanID]       = '68791'      
 WHERE DO.[mapJobID]       = @intJobID      
  AND DO.[ActionFlag]      = 'T'      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
      


 /*************************************************************************      
   Update Salary      
 *************************************************************************/      
 SET @varLogMsg = 'Update Salary'      
      
 UPDATE DO      
 SET  [Salary]       = ISNULL(SA.[SalaryValue], DO.[Salary])     
 FROM DataIOESO AS DO      
 INNER JOIN DataIOSalary SA      
  ON SA.[mapJobID]      = DO.[mapJobID]      
  AND SA.[MemberID]      = DO.[MemberID]      
  AND SA.[mapDirectionFlag]    = DO.[mapDirectionFlag]      
  AND SA.[SalaryName]      = 'annualSalary'      
  AND SA.[mapErrorCode]     IS NULL      
 INNER JOIN DataIOMemberCoverage MC      
  ON  MC.[mapJobID]       = DO.[mapJobID]      
  AND MC.[mapClientID]     = DO.[mapClientID]      
  AND MC.[MemberID]      = DO.[MemberID]      
  AND MC.[mapDirectionFlag]    = 0      
  AND MC.[PendingCoverageFlag]   = 0      
 WHERE DO.[mapJobID]       = @intJobID      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      



 /*************************************************************************      
   Field AF,  Master Field #33  - EmployeeBasicLIFELossofCoverageDate      
 *************************************************************************/      
 SET @varLogMsg = 'Field AF, Master Field #33 - EmployeeBasicLIFELossofCoverageDate'      
      
 UPDATE DO      
 SET  [EmployeeBasicLIFELossofCoverageDate]  = ISNULL(MC.[CoverageEndDate], DO.[TerminationDate])      
 FROM DataIOESO AS DO      
 INNER JOIN DataIOMemberCoverage MC      
  ON  MC.[mapJobID]     = DO.[mapJobID]      
  AND MC.[mapClientID]   = DO.[mapClientID]      
  AND MC.[MemberID]    = DO.[MemberID]      
  AND MC.[mapDirectionFlag]  = 0      
  AND MC.[PendingCoverageFlag] = 0      
  AND MC.[PlanID]     IN ('68758','68790','69111')       
 WHERE DO.[mapJobID]     = @intJobID      
  AND DO.[ActionFlag]    IN ('T','TD')      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
      
 /*************************************************************************      
   Remove Employee Coverages for Dependent over age Event Indicators      
 *************************************************************************/      
 SET @varLogMsg = 'Remove Employee Coverages for Dep over age Event Indicators'      
      
 UPDATE DO      
 SET  [EmployeeBasicLIFECoverage]   = NULL,      
   --[EmployeeBasicLIFEEffectiveDate]  = NULL, TD #3002      
   [EmployeeVolLIFECurrentElection]  = NULL,      
   [EmployeeVolADDCurrentElection]  = NULL,      
   [EmployeeBasicADDCoverage]   = NULL,      
   --[SpouseVolLIFECurrentElection]  = NULL,      
   [EmployeeVolLTDEffectiveDate]  = NULL,      
   [MiscField1]      = NULL,      
   [MiscField2]      = NULL,      
   [ActionFlag]      = 'T',      
   [mapActionCode]      = 'T'      
 FROM DataIOESO DO      
 WHERE DO.[mapJobID]       = @intJobID      
  AND DO.[ActionFlag]      = 'TD'      
  AND DO.[Event]       = 'I'        
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
      
 /*************************************************************************      
   Remove Employee Coverages for Death or Divorce Event Indicators      
 *************************************************************************/      
 SET @varLogMsg = 'Remove Employee Coverages for Death or Divorce Event Indicators'      
      
 UPDATE DO      
 SET  [EmployeeBasicLIFECoverage]   = NULL,       
   --[EmployeeBasicLIFEEffectiveDate]  = NULL, TD #3002      
   [EmployeeVolLIFECurrentElection]  = NULL,      
   [EmployeeVolADDCurrentElection]  = NULL,      
   [EmployeeBasicADDCoverage]   = NULL,      
   --[ChildVolLIFECurrentElection]  = NULL,      
   [EmployeeVolLTDEffectiveDate]  = NULL,      
   [MiscField1]      = NULL,      
   [MiscField2]      = NULL      
 FROM DataIOESO DO      
 WHERE DO.[mapJobID]       = @intJobID      
  AND DO.[ActionFlag]      = 'T'      
  AND DO.[Event]       IN ('D','V')  -- D = Death, V = Divorce      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
      
 /*************************************************************************      
   Remove LTD if Effective Date < 12 months prior to file run date      
   "In order to continue Long Term Disability, an individual must have CoverageBeginDate greater than or equal to 12 months before file creation date."      
 *************************************************************************/      
 SET @varLogMsg = 'Remove LTD if Effective Date < 12 months prior to file run date'      
      
 UPDATE DO      
 SET  [MiscField1]             = NULL,      
   [MiscField2]             = NULL,      
   [EmployeeVolLTDEffectiveDate]        = NULL      
 FROM DataIOESO DO      
 WHERE DO.[mapJobID]             = @intJobID      
  AND DO.[ActionFlag]            = 'T'      
  AND DATEDIFF(D, GETDATE(), DO.[EmployeeVolLTDEffectiveDate]) >= -365      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR       
      
 /*************************************************************************      
   Make Fields NULL if Zeros TD #3002      
 *************************************************************************/      
 SET @varLogMsg = 'Remove Employee Coverages if zeros'      
      
 UPDATE DO      
 SET  [EmployeeVolLIFECurrentElection]  = NULL      
 FROM DataIOESO DO      
 WHERE DO.[mapJobID]       = @intJobID      
  AND DO.[ActionFlag]      = 'T'      
  AND CAST(DO.[EmployeeVolLIFECurrentElection] as money) = 0      
       
 UPDATE DO      
 SET  [EmployeeVolADDCurrentElection]  = NULL      
 FROM DataIOESO DO      
 WHERE DO.[mapJobID]       = @intJobID      
  AND DO.[ActionFlag]      = 'T'      
  AND CAST(DO.[EmployeeVolADDCurrentElection] as money) = 0      
      
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR       
      
 /*************************************************************************      
   "If Salary is zero look back at the archive and pull the most recent salary amount"      
 *************************************************************************/      
 SET @varLogMsg = 'Update Zero Salaries'      
      
 UPDATE DO      
 SET  [Salary]     = ISNULL(ADO.[Salary], DO.[Salary])      
 FROM DataIOESO AS DO      
 INNER JOIN ArchiveDataIOESO AS ADO         
  ON ADO.[mapJobID]    = DO.[mapJobID]      
  AND ADO.[MemberID]    = DO.[MemberID]      
  AND ADO.[mapDirectionFlag]  = DO.[mapDirectionFlag]      
 WHERE DO.[mapJobID]     = @intJobID      
  AND DO.[ErrorFlag]    IS NULL      
  AND DO.[mapErrorCode]   IS NULL      
  AND CAST(DO.[Salary] AS money) = 0      
      
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
         
/********************************************************************************************      
   END Custom Logic         
********************************************************************************************/        
      
      
/********************************************************************************************      
   Port Convert Elimination Logic         
********************************************************************************************/      
        
 /*************************************************************************      
   Do not sent records with all zero volumes      
 *************************************************************************/        
 SET @varLogMsg = 'Error #1 - Do not sent records with all zero volumes'      
      
 UPDATE DO      
 SET  [ErrorFlag]  = '1',      
   [mapErrorCode]  = '1'      
 FROM DataIOESO AS DO      
 WHERE DO.[mapJobID] = @intJobID      
  AND DO.[ActionFlag] = 'T'      
  AND DO.[ErrorFlag] IS NULL      
  AND ISNULL(DO.[EmployeeBasicLIFECoverage],'0')   = '0'      
  AND ISNULL(DO.[EmployeeVolLIFECurrentElection],'0')  = '0'      
  AND ISNULL(DO.[EmployeeBasicADDCoverage],'0')   = '0'      
  AND ISNULL(DO.[EmployeeVolADDCurrentElection],'0')  = '0'      
  AND ISNULL(DO.[SpouseVolLIFECurrentElection],'0')  = '0'      
  AND ISNULL(DO.[ChildVolLIFECurrentElection],'0')  = '0'      
  AND ISNULL(DO.[MiscField2],'0')       = '0'      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
      
 /*************************************************************************      
   Do not sent records with no Event Indicators      
 *************************************************************************/        
 SET @varLogMsg = 'Error #1 - Do not sent records no Event Indicators'      
      
 UPDATE DO      
 SET  [ErrorFlag]  = '2',      
   [mapErrorCode]  = '2'      
 FROM DataIOESO AS DO      
 WHERE DO.[mapJobID] = @intJobID      
--  AND DO.[ActionFlag] IS NOT NULL      
and do.mapActionCode is not null
  AND DO.[ErrorFlag] IS NULL      
  AND DO.[Event]  IS NULL      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      

-- UPDATE DO      
-- SET  [ErrorFlag]  = '3',      
--   [mapErrorCode]  = '3'      
-- FROM DataIOESO AS DO   
-- inner join dbo.DataIOMemberCoverage mc
--		on do.mapjobid = mc.mapjobid
--			and do.memberid = mc.memberid   
--			and mc.planid in ('68758','68790','69111') 
--			and mc.TerminationDate = '99991231'
-- WHERE DO.[mapJobID] = @intJobID      
--and do.mapActionCode is not null
--  AND DO.[mapErrorCode] IS NULL      


      
 /*************************************************************************      
   Do Not send records that have Medical opt outs      
 *************************************************************************/      
 /*      
 SET @varLogMsg = 'Error out Medical Opt Outs'      
      
 UPDATE DO      
 SET  [ErrorFlag]  = '3',      
   [mapErrorCode]  = '3'      
 FROM DataIOESO AS DO      
 INNER JOIN DataIOMemberCoverage MC      
  ON  MC.[mapJobID]     = DO.[mapJobID]      
  AND MC.[mapClientID]   = DO.[mapClientID]      
  AND MC.[MemberID]    = DO.[MemberID]      
  AND MC.[mapDirectionFlag]  = 0      
  AND MC.[PendingCoverageFlag] = 0      
  AND MC.[BenefitID]    = '1'      
   --INNER JOIN PersonCoverageCampus AS PC      
   -- ON PC.[mapJobID]    = DO.[mapJobID]      
   -- AND PC.[MemberID]    = DO.[MemberID]      
   --INNER JOIN camProducts   AS PROD       
   -- ON PROD.[ClientID]   = PC.[ClientID]      
   -- AND PROD.[ProductsID]   = PC.[ProductsID]      
   -- AND PROD.[EmployerKey]   = '1'      
   --INNER JOIN camOptions  AS OPT      
   -- ON OPT.[ClientID]   = PC.[ClientID]      
   -- AND OPT.[ProductsID]   = PC.[ProductsID]      
   -- AND OPT.[OptionsID]    = PC.[OptionsID]         
AND OPT.[OptOutFlag]   = '1'      
 WHERE DO.[mapJobID]  = @intJobID      
  AND DO.[ActionFlag] = 'T'      
  -- AND DO.[ErrorFlag] IS NULL      
      
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
*/      
/********************************************************************************************      
   END Port Convert Elimination Logic         
********************************************************************************************/       
      
      
      
SET NOCOUNT OFF      
      
RETURN      
      
      
ERRORHANDLER:      
 --Get the SP name      
 SELECT @varSPName = object_name(@@procid)      
      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 10 THEN 'Error at ' + @varLogMsg      
   ELSE 'General Error at #' + Cast(@intError as varchar)      
  END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
       
 /*************************************************************************      
  Log Error and Conclude Job Logging to mapDataProcessorMonitor      
 *************************************************************************/      
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0      
       
       
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 



go
dba.stagetodbo
go
