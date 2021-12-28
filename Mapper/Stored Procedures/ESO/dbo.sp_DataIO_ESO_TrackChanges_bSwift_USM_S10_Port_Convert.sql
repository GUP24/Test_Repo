CREATE PROCEDURE stage.sp_DataIO_ESO_TrackChanges_bSwift_USM_S10_Port_Convert      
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
Purpose : This proc will run Job ESO track change logic for the       
   USM_S10_Port_Convert      
      
Inputs  :   ClientID      
   JobID      
   JobRunLogID      
   TestMode      
   AuditMode      
   TrackChanges      
        
Returns :   None      
      
Authors : Bobby Viall    08/31/2011  QC#134089      
      
History : Jeremy Gannaway   09/12/2011  QC#134089      
    -Replaced PlanIds per QC      
   Bobby Viall    11/14/2011      
    -added SA.[mapErrorCode] IS NULL to get correct salary for 'Salary and Current Supp Life Volume Update for terms' section      
   Patrick Killalea 14/Feb/2014    
    -Commented out line of code which was checking the Status of an employee in the archive QC#188909   
   Scott Powell  02/06/2017 QC#207195 
	- Replaced PlanID values with Registry Entries 
      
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
      
SET @varStoredProc = 'sp_DataIO_ESO_TrackChanges_bSwift_USM_S10_Port_Convert'      
      
      
/********************************************************************************************      
   Event Indicator Logic Section         
********************************************************************************************/      
      
      
/*************************************************************************      
  Field D,  Master Field #111 - Event      
*************************************************************************/       
       
SET @varLogMsg = 'Event Logic - Terms'      
      
UPDATE DO      
SET  [Event]   = CASE       
        WHEN MA.[TerminationReason] = '1' THEN 'T'      
       END
	 --  ,      
  --[ActionFlag] = 'T'
  --,      
  --[mapActionCode] = 'T'      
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
 AND MA.[mapDirectionFlag]  = ME.[mapDirectionFlag]      
WHERE DO.[mapJobID]     = @intJobID      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
      
      
-- Event Logic for non-terms      
-- For determining Event I or V, EE Life takes precedence over Spouse and Dependent/child Life, Spouse Life takes precedence over Child Life       
       
SET @varLogMsg = 'Event Logic - Child Life'      
      
UPDATE DO      
SET  [Event]   = 'I',      
  [ActionFlag]     = 'TD',      
  [mapActionCode]     = 'TD'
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
 AND MA.[mapDirectionFlag]  = ME.[mapDirectionFlag]    
INNER JOIN mapJobsRegistry MJRCH
 on		MJRCH.[mapJobsID] = @intJobID
 and	MJRCH.[KeyValue] = 'SuppCH' 
INNER JOIN mapJobsRegistry MJRSP
 on		MJRSP.[mapJobsID] = @intJobID
 and	MJRSP.[KeyValue] = 'SuppSP' 
INNER JOIN DataIOMemberCoverage MC      
 ON  MC.[mapJobID]     = DO.[mapJobID]      
 AND MC.[mapClientID]   = DO.[mapClientID]      
 AND MC.[MemberID]    = DO.[MemberID]      
 AND MC.[mapDirectionFlag]  = 0      
 AND MC.[PendingCoverageFlag] = 0      
 AND MC.[PlanID]     = MJRCH.[Value]      
 AND MC.[ElectionTypeCode]  IN ('47','109')      
LEFT JOIN DataIOMemberCoverage MCc      
 ON  MCc.[mapJobID]     = DO.[mapJobID]      
 AND MCc.[mapClientID]   = DO.[mapClientID]      
 AND MCc.[MemberID]    = DO.[MemberID]      
 AND MCc.[mapDirectionFlag]  = 0      
 AND MCc.[PendingCoverageFlag] = 0
 AND MCc.[PlanID]     = MJRSP.[Value]            
WHERE DO.[mapJobID]     = @intJobID      
 AND DO.[MemberStatusCode]  = '1'      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
      
      
SET @varLogMsg = 'Event Logic - Spouse Life'      
      
UPDATE DO      
SET  [Event]       = 'V'
--,      
--  [ActionFlag]      = 'T'
  --,      
  --[mapActionCode]     = 'T'--,      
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
 AND MA.[mapDirectionFlag]  = ME.[mapDirectionFlag]   
INNER JOIN mapJobsRegistry MJRCH
 on		MJRCH.[mapJobsID] = @intJobID
 and	MJRCH.[KeyValue] = 'SuppCH' 
INNER JOIN mapJobsRegistry MJRSP
 on		MJRSP.[mapJobsID] = @intJobID
 and	MJRSP.[KeyValue] = 'SuppSP'    
INNER JOIN DataIOMemberCoverage MC      
 ON  MC.[mapJobID]     = DO.[mapJobID]      
 AND MC.[mapClientID]   = DO.[mapClientID]      
 AND MC.[MemberID]    = DO.[MemberID]      
 AND MC.[mapDirectionFlag]  = 0      
 AND MC.[PendingCoverageFlag] = 0      
 AND MC.[PlanID]     = MJRSP.[Value]   
 AND MC.[ElectionTypeCode]  IN ('23','105')      
LEFT JOIN DataIOMemberCoverage MCc      
 ON  MCc.[mapJobID]     = DO.[mapJobID]      
 AND MCc.[mapClientID]   = DO.[mapClientID]      
 AND MCc.[MemberID]    = DO.[MemberID]      
 AND MCc.[mapDirectionFlag]  = 0      
 AND MCc.[PendingCoverageFlag] = 0      
 AND MCc.[PlanID]    = MJRCH.[Value]      
WHERE DO.[mapJobID]     = @intJobID      
      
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
 INNER JOIN mapJobsRegistry MJREE
 ON		MJREE.[mapJobsID] = @intJobID
 AND	MJREE.[KeyValue] = 'SuppEE'   
 INNER JOIN DataIOMemberCoverage MC      
  ON  MC.[mapJobID]     = DO.[mapJobID]      
  AND MC.[mapClientID]   = DO.[mapClientID]      
  AND MC.[MemberID]    = DO.[MemberID]      
  AND MC.[mapDirectionFlag]  = 0      
  AND MC.[PendingCoverageFlag] = 0      
  AND MC.[PlanID]     = MJREE.[Value]      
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
 INNER JOIN mapJobsRegistry MJRCH
 on		MJRCH.[mapJobsID] = @intJobID
 and	MJRCH.[KeyValue] = 'SuppCH'      
 INNER JOIN DataIOMemberCoverage MC      
  ON  MC.[mapJobID]     = DO.[mapJobID]      
  AND MC.[mapClientID]   = DO.[mapClientID]      
  AND MC.[MemberID]    = DO.[MemberID]      
  AND MC.[mapDirectionFlag]  = 0      
  AND MC.[PendingCoverageFlag] = 0      
  AND MC.[PlanID]     = MJRCH.[Value]         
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
 INNER JOIN mapJobsRegistry MJRSP
  on	MJRSP.[mapJobsID] = @intJobID
  and	MJRSP.[KeyValue] = 'SuppSP'      
 INNER JOIN DataIOMemberCoverage MC      
  ON  MC.[mapJobID]     = DO.[mapJobID]      
  AND MC.[mapClientID]   = DO.[mapClientID]      
  AND MC.[MemberID]    = DO.[MemberID]      
  AND MC.[mapDirectionFlag]  = 0      
  AND MC.[PendingCoverageFlag] = 0      
  AND MC.[PlanID]     = MJRSP.[Value]      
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
   Field AF,  Master Field #33  - EmployeeBasicLIFELossofCoverageDate      
 *************************************************************************/      
 SET @varLogMsg = 'Field AF, Master Field #33 - EmployeeBasicLIFELossofCoverageDate'      
      
 UPDATE DO      
 SET  [EmployeeBasicLIFELossofCoverageDate] = MC.[CoverageEndDate]      
 FROM DataIOESO AS DO 
 INNER JOIN mapJobsRegistry MJREE
  ON	MJREE.[mapJobsID] = @intJobID
  AND	MJREE.[KeyValue] = 'SuppEE'        
 INNER JOIN DataIOMemberCoverage MC      
  ON  MC.[mapJobID]     = DO.[mapJobID]      
  AND MC.[mapClientID]   = DO.[mapClientID]      
  AND MC.[MemberID]    = DO.[MemberID]      
  AND MC.[mapDirectionFlag]  = 0      
  AND MC.[PendingCoverageFlag] = 0      
  AND MC.[PlanID]		= MJREE.[Value]
 WHERE DO.[mapJobID]     = @intJobID      
  AND DO.[ActionFlag]    IN ('T','TD')      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
      
 /*************************************************************************      
   Remove Employee Coverages for Dependent over age Event Indicators      
 *************************************************************************/      
 SET @varLogMsg = 'Remove Employee Coverages for Dep over age Event Indicators'      
      
 UPDATE DO      
 SET  [EmployeeBasicLIFECoverage]   = NULL,      
   [EmployeeBasicLIFEEffectiveDate]  = NULL,      
   [EmployeeVolLIFECurrentElection]  = NULL,      
   [EmployeeVolADDCurrentElection]  = NULL,      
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
   [EmployeeBasicLIFEEffectiveDate]  = NULL,      
   [EmployeeVolLIFECurrentElection]  = NULL,      
   [EmployeeVolADDCurrentElection]  = NULL      
 FROM DataIOESO DO      
 WHERE DO.[mapJobID]       = @intJobID      
  AND DO.[ActionFlag]      = 'T'      
  AND DO.[Event]       IN ('D','V')  -- D = Death, V = Divorce      
       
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
         
/********************************************************************************************      
   END Custom Date Logic         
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
  --AND DO.[ActionFlag] = 'T'      
  AND DO.[ErrorFlag] IS NULL      
  AND ISNULL(DO.[EmployeeVolLIFECurrentElection],'0')  = '0'      
  AND ISNULL(DO.[SpouseVolLIFECurrentElection],'0')  = '0'      
  AND ISNULL(DO.[ChildVolLIFECurrentElection],'0')  = '0'      
  --AND ISNULL(DO.[EmployeeBasicLIFECoverage],'0')   = '0'      
  --AND ISNULL(DO.[EmployeeBasicADDCoverage],'0')   = '0'      
  --AND ISNULL(DO.[EmployeeVolADDCurrentElection],'0')  = '0'      
  --AND ISNULL(DO.[MiscField2],'0')       = '0'      
       
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
      
 /*************************************************************************      
   Do not sent records with no Event Indicators      
 *************************************************************************/        
 SET @varLogMsg = 'Error #2 - Do not send records with no Event Indicators'      
      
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
