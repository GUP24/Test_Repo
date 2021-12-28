CREATE PROCEDURE stage.sp_JobLogic_DataIO_ESO_Standard_Pending_EOI    
        (      
          @intClientID  as int,       
          @intJobID   as int,        
          @intSystemID  as int,      
          @intJobRunLogID  as int,      
          @intTestMode  as int,      
          @intAuditMode  as int,      
          @intTrackChanges as int      
        )      
    
    
AS    
  --EXEC   
    
/******************************************************************    
Purpose : This Proc will run Job Standard ESO job logic for Pending EOI files to ESO    
    
Inputs  :   ClientID    
   JobID    
   SystemID    
   JobRunLogID    
   TestMode    
   AuditMode    
   TrackChanges    
      
Returns :   None    
    
Authors : Bobby Viall    03/02/2011    
    
History : Patrick Killalea 10/17/2012  
   Added code to only pull data that has a mapErrorCode of NULL when pulling from the MemberCoverage table - QC#168305  
    
Notes :      
    
Sample :    
    
DECLARE @intClientID  int    
DECLARE @intJobID   int    
DECLARE @intJobRunLogID  int    
DECLARE @intTestMode  int    
DECLARE @intAuditMode  int    
DECLARE @intTrackChanges int    
    
SET  @intClientID  = xx    
SET  @intJobID    = xxx    
SET  @intJobRunLogID  = -1    
SET  @intTestMode   = 1    
SET  @intAuditMode  = 0    
SET  @intTrackChanges = 0    
    
    
EXEC  [dbo].[sp_JobLogic_DataIO_ESO_Standard_Pending_EOI] @intClientID,     
              @intJobID,    
              @intJobRunLogID,    
              @intTestMode,    
              @intAuditMode,    
              @intTrackChanges    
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
    
DECLARE @vcRegValue    varchar(255)      
DECLARE @intArchiveLoadLogID int    
    
/*    
 DECLARE @intClientID  int    
 DECLARE @intJobID   int    
 DECLARE @intJobRunLogID  int    
 DECLARE @intTestMode  int    
 DECLARE @intAuditMode  int    
 DECLARE @intTrackChanges int    
    
 SET  @intClientID  = xx    
 SET  @intJobID    = xxx    
 SET  @intJobRunLogID  = -1    
 SET  @intTestMode   = 1    
 SET  @intAuditMode  = 0    
 SET  @intTrackChanges = 0    
*/    
    
    
SET NOCOUNT ON    
    
SET @varStoredProc = 'sp_JobLogic_DataIO_ESO_Standard_Pending_EOI'    
    
    
/*************************************************************************    
 Get Job Registry Key Value for ESO_ConsolidatePendingPersCoverage    
 TD #3532    
*************************************************************************/    
/*    
SET @varLogMsg = 'DataIO_ESO_ConsolidatePendingPersCoverage'    
    
EXEC sp_mapGetDBRegValue @intClientID,     
       @intJobID,     
       'DataIO_ESO_ConsolidatePendingPersCoverage',    
       @vcRegValue OUTPUT    
    
IF ISNUMERIC(@vcRegValue) = 1     
BEGIN    
 DECLARE @dteForSP   datetime    
 SET @dteForSP = DATEADD(d,CAST(@vcRegValue as int),GetDate())    
    
 DELETE PC    
 FROM PendingPersCoverage66 PC    
 WHERE PC.[mapJobID] = @intJobID    
 AND  PC.[CoverageChangeDate] > @dteForSP    
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
END    
*/    
    
    
/*************************************************************************    
 Clear out PersonCoverage66 for those     
 products / options not in the ESO configuration    
*************************************************************************/    
/*    
SET @varLogMsg = 'Clear out PersonCoverage66 non-configured ESO'    
    
DELETE PC    
FROM PersonCoverage66 PC    
  INNER JOIN camProducts    AS PROD    
   ON  PROD.[ClientID]   = PC.[ClientID]    
   AND PROD.[ProductsID]    =  PC.[ProductsID]    
  INNER JOIN camOptions    AS OPT    
   ON  OPT.[ClientID]   = PC.[ClientID]    
   AND OPT.[ProductsID]    =  PC.[ProductsID]    
   AND OPT.[OptionsID]    =  PC.[OptionsID]    
  LEFT JOIN mapJobsESOConfig Config    
   ON Config.[mapJobID]   = PC.[mapJobID]    
   AND Config.[ProductBAFFCode] = PROD.[EmployerKey]    
   AND Config.[OptionBAFFCode]  = OPT.[EmployerKey]       
WHERE PC.[mapJobID] = @intJobID    
AND  Config.[ProductBAFFCode] IS NULL    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
*/    
    
    
/*************************************************************************    
 CLIENT SPECIFIC TABLES    
 Move the information to the CLIENT SPECIFIC TABLES    
*************************************************************************/    
/*    
SET @varLogMsg = 'Dynamic Mapping'    
    
EXEC sp_br_DynamicMapping @intClientID,     
       @intJobID,     
       @intJobRunLogID,     
       1    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
*/    
    
    
/*************************************************************************    
  DEFAULT LOGIC FOR EVENT       
*************************************************************************/    
    
/*************************************************************************    
 Get Job Registry Key Value for DataIO_ESO_PEOI_Err_NoPendingVol    
*************************************************************************/    
    
EXEC sp_mapGetDBRegValue @intClientID,     
       @intJobID,     
       'DataIO_ESO_PEOI_UseDefaultEventLogic',    
       @vcRegValue OUTPUT    
    
    
    
DECLARE @intNextYear as int    
    
IF(@vcRegValue = '1')    
BEGIN    
 SELECT @intNextYear = [NextYearMode]    
 FROM mapJobsPrefs    
 WHERE mapJobsID = @intJobID    
    
 IF(@intNextYear = 1)    
 BEGIN    
  SET @varLogMsg = 'Set Default Event Indicator for Annual Enrollment'    
    
  UPDATE DO    
  SET  Event = 'A'    
  FROM DataIOESO DO    
  WHERE DO.[mapJobID] = @intJobID    
      
  IF @@ERROR != 0     
  BEGIN    
   SET  @intError = 10    
   GOTO  ERRORHANDLER    
  END    
       
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
 END    
 ELSE    
 BEGIN    
  SET @varLogMsg = 'Set Default Event Indicator for Ongoing Enrollment'    
    
  UPDATE DO    
  SET  Event = 'O'    
  FROM DataIOESO DO    
  WHERE DO.[mapJobID] = @intJobID    
      
  IF @@ERROR != 0     
  BEGIN    
   SET  @intError = 10    
   GOTO  ERRORHANDLER    
  END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
 END    
    
END    
    
    
    
/*************************************************************************    
  DEFAULT LOGIC FOR STANDARD PENDING EOI      
  Products 14, 16 and 18       
*************************************************************************/    
    
/*************************************************************************    
 Get Job Registry Key Value for DataIO_ESO_PEOI_Err_NoPendingVol    
*************************************************************************/    
    
EXEC sp_mapGetDBRegValue @intClientID,     
       @intJobID,     
       'DataIO_ESO_PEOI_UseDefaultProductLogic',    
       @vcRegValue OUTPUT    
    
IF(@vcRegValue = '1')    
 BEGIN    
  /*************************************************************************    
    Master Field #39    
    Supplemental Employee Life - Requested Volume    
  *************************************************************************/    
  SET @varLogMsg = 'Default - EmployeeVolLIFERequestedElection - MF #39'    
    
  UPDATE DO    
  SET  DO.[EmployeeVolLIFERequestedElection] = ISNULL(MC.ChoiceAmt1,'0')    
  FROM  DataIOESO DO    
  LEFT JOIN DataIOMemberCoverage MC    
   ON  MC.[mapJobID]     = DO.[mapJobID]    
   AND MC.[mapClientID]   = DO.[mapClientID]    
   AND MC.[MemberID]    = DO.[MemberID]    
 AND MC.[mapDirectionFlag]  = 0    
   AND MC.[PendingCoverageFlag] = 2    
   AND MC.[BenefitID]    = '110'    
   --AND PPC.[eeElectionTypeID]  != 16 -- No dependency EOI records    
  --INNER JOIN camProducts AS PROD    
  -- ON  PROD.[ClientID]    = PPC.[ClientID]    
  -- AND PROD.[ProductsID]    = PPC.[ProductsID]    
  -- AND PROD.[EmployerKey]   = '110' --'14'    
  --INNER JOIN camOptions AS OPT    
  -- ON  OPT.[ClientID]     = PPC.[ClientID]    
  -- AND OPT.[ProductsID]    = PPC.[ProductsID]    
  -- AND OPT.[OptionsID]    = PPC.[OptionsID]    
  -- AND OPT.[OptOutFlag]   = 0    
  --LEFT JOIN AppPersonCoverageCampus APC    
  -- ON APC.[PersonsID]    = PPC.[PersonsID]    
  -- AND APC.[AppPersonRecordID]  = PPC.[AppPersonRecordID]    
  WHERE DO.[mapJobID]     = @intJobID    
 AND MC.[mapErrorCode] IS NULL   
  -- AND ISNULL(APC.[eeApprovalFlagID],0) != 2 -- Disallow Pending Record if Approved Coverage record is rejected    
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
  /*************************************************************************    
    Master Field #92    
    Supplemental Spouse Life - Requested Volume    
  *************************************************************************/    
  SET @varLogMsg = 'Default - SpouseVolLIFERequestedElection - MF #92'    
    
  UPDATE DO    
  SET  DO.[SpouseVolLIFERequestedElection] = ISNULL(MC.ChoiceAmt1,'0')    
  FROM  DataIOESO DO    
  LEFT JOIN DataIOMemberCoverage MC    
   ON  MC.[mapJobID]     = DO.[mapJobID]    
   AND MC.[mapClientID]   = DO.[mapClientID]    
   AND MC.[MemberID]    = DO.[MemberID]    
   AND MC.[mapDirectionFlag]  = 0    
   AND MC.[PendingCoverageFlag] = 2    
   AND MC.[BenefitID]    = '111'       
  WHERE DO.[mapJobID]     = @intJobID  
 AND MC.[mapErrorCode] IS NULL       
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
    
  /*************************************************************************    
    Master Field #102    
    Supplemental Child Life - Requested Volume    
  *************************************************************************/    
  SET @varLogMsg = 'Default - ChildVolLIFERequestedElection - MF #102'    
    
  UPDATE DO    
  SET  DO.[ChildVolLIFERequestedElection] = ISNULL(MC.ChoiceAmt1,'0')    
  FROM  DataIOESO DO    
  LEFT JOIN DataIOMemberCoverage MC    
   ON  MC.[mapJobID]     = DO.[mapJobID]    
   AND MC.[mapClientID]   = DO.[mapClientID]    
   AND MC.[MemberID]    = DO.[MemberID]    
   AND MC.[mapDirectionFlag]  = 0    
   AND MC.[PendingCoverageFlag] = 2    
   AND MC.[BenefitID]    = '113'        
  WHERE DO.[mapJobID]     = @intJobID      
 AND MC.[mapErrorCode] IS NULL   
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
    
  /*************************************************************************    
    Master Field #38    
    Supplemental Employee Life - Current Volume    
  *************************************************************************/    
  SET @varLogMsg = 'Default - EmployeeVolLIFECurrentElection - MF #38'    
    
  UPDATE DO    
  SET  [EmployeeVolLIFECurrentElection] = ISNULL(MC.[ChoiceAmt1],'0')    
  FROM DataIOESO DO    
  LEFT JOIN DataIOMemberCoverage MC    
   ON  MC.[mapJobID]     = DO.[mapJobID]    
   AND MC.[mapClientID]   = DO.[mapClientID]    
   AND MC.[MemberID]    = DO.[MemberID]    
   AND MC.[mapDirectionFlag]  = 0    
   AND MC.[PendingCoverageFlag] = 0    
   AND MC.[BenefitID]    = '110'    
  --INNER JOIN DataIOMemberCoverage PC  -- PendingCoverage    
  -- ON  PC.[mapJobID]     = DO.[mapJobID]    
  -- AND PC.[mapClientID]   = DO.[mapClientID]    
  -- AND PC.[MemberID]    = DO.[MemberID]    
  -- AND PC.[mapDirectionFlag]  = 0    
  -- AND PC.[PendingCoverageFlag] != 0    
  -- AND PC.[BenefitID]    = '110'        
  WHERE DO.[mapJobID] = @intJobID      
 AND MC.[mapErrorCode] IS NULL    
  --AND  ISNULL(APC.[eeApprovalFlagID],0) != 2 -- Disallow Pending Record if Approved Coverage record is rejected    
   --AND ISNULL([EmployeeVolLIFERequestedElection],'0') != '0' -- Suppress Current Election if no Requested Election    
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
    
  /*************************************************************************    
    Master Field #91    
    Supplemental Spouse Life - Current Volume    
  *************************************************************************/    
  SET @varLogMsg = 'Default - SpouseVolLIFECurrentElection - MF #91'    
    
  UPDATE DO    
  SET  [SpouseVolLIFECurrentElection]  = ISNULL(MC.[ChoiceAmt1],'0')    
  FROM DataIOESO DO    
  LEFT JOIN DataIOMemberCoverage MC    
   ON  MC.[mapJobID]     = DO.[mapJobID]    
   AND MC.[mapClientID]   = DO.[mapClientID]    
   AND MC.[MemberID]    = DO.[MemberID]    
   AND MC.[mapDirectionFlag]  = 0    
   AND MC.[PendingCoverageFlag] = 0    
   AND MC.[BenefitID]    = '111'    
  --INNER JOIN DataIOMemberCoverage PC  -- PendingCoverage    
  -- ON  PC.[mapJobID]     = DO.[mapJobID]    
  -- AND PC.[mapClientID]   = DO.[mapClientID]    
  -- AND PC.[MemberID]    = DO.[MemberID]    
  -- AND PC.[mapDirectionFlag]  = 0    
  -- AND PC.[PendingCoverageFlag] != 0    
  -- AND PC.[BenefitID]    = '111'          
  WHERE DO.[mapJobID] = @intJobID      
 AND MC.[mapErrorCode] IS NULL   
  --AND  ISNULL(APC.[eeApprovalFlagID],0) != 2 -- Disallow Pending Record if Approved Coverage record is rejected    
   --AND ISNULL([SpouseVolLIFERequestedElection],'0') != '0' -- Suppress Current Election if no Requested Election    
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
    
  /*************************************************************************    
    Master Field #101    
    Supplemental Child Life - Current Volume    
  *************************************************************************/    
    
  SET @varLogMsg = 'Default - ChildVolLIFECurrentElection - MF #101'    
    
  UPDATE DO    
  SET  [ChildVolLIFECurrentElection]  = ISNULL(MC.[ChoiceAmt1],'0')    
  FROM DataIOESO DO    
  LEFT JOIN DataIOMemberCoverage MC    
   ON  MC.[mapJobID]     = DO.[mapJobID]    
   AND MC.[mapClientID]   = DO.[mapClientID]    
   AND MC.[MemberID]    = DO.[MemberID]    
   AND MC.[mapDirectionFlag]  = 0    
   AND MC.[PendingCoverageFlag] = 0    
   AND MC.[BenefitID]    = '113'    
  --INNER JOIN DataIOMemberCoverage PC  -- PendingCoverage    
  -- ON  PC.[mapJobID]     = DO.[mapJobID]    
  -- AND PC.[mapClientID]   = DO.[mapClientID]    
  -- AND PC.[MemberID]    = DO.[MemberID]    
  -- AND PC.[mapDirectionFlag]  = 0    
  -- AND PC.[PendingCoverageFlag] != 0    
  -- AND PC.[BenefitID]    = '113'           
  WHERE DO.[mapJobID] = @intJobID      
 AND MC.[mapErrorCode] IS NULL   
  --AND  ISNULL(APC.[eeApprovalFlagID],0) != 2 -- Disallow Pending Record if Approved Coverage record is rejected    
   --AND ISNULL([ChildVolLIFERequestedElection],'0') != '0' -- Suppress Current Election if no Requested Election    
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR       
    
    
  /*************************************************************************    
    Suppress Current Election if no Requested Election    
  *************************************************************************/    
    
  SET @varLogMsg = 'Default - Suppress Employee Current Election if no Requested Election'    
    
  UPDATE DataIOESO    
  SET  [EmployeeVolLIFECurrentElection]  = '0'    
  WHERE [mapJobID]       = @intJobID    
   AND [EmployeeVolLIFERequestedElection] = '0'    
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
      
    
  SET @varLogMsg = 'Default - Suppress Spouse Current Election if no Requested Election'    
    
  UPDATE DataIOESO    
  SET  [SpouseVolLIFECurrentElection]   = '0'    
  WHERE [mapJobID]       = @intJobID    
   AND [SpouseVolLIFERequestedElection] = '0'    
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
      
    
  SET @varLogMsg = 'Default - Suppress Child Current Election if no Requested Election'    
    
  UPDATE DataIOESO    
  SET  [ChildVolLIFECurrentElection]  = '0'    
  WHERE [mapJobID]      = @intJobID    
   AND [ChildVolLIFERequestedElection] = '0'    
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
    
  /*************************************************************************    
    EE, SP, CH Amounts to be Underwritten    
  *************************************************************************/    
  SET @varLogMsg = 'EE, SP, CH Amounts to be Underwritten'    
    
  UPDATE DO    
  SET  DO.[EmployeeVolLIFEUwtCoverage] = CAST(ISNULL(DO.[EmployeeVolLIFERequestedElection],0) as decimal(18,2)) - CAST(ISNULL(DO.[EmployeeVolLIFECurrentElection],0) as decimal(18,2)),    
    DO.[SpouseVolLIFEUwtCoverage]  = CAST(ISNULL(DO.[SpouseVolLIFERequestedElection],0) as decimal(18,2))  - CAST(ISNULL(DO.[SpouseVolLIFECurrentElection],0) as decimal(18,2)),    
    DO.[ChildVolLIFEUwtCoverage]  = CAST(ISNULL(DO.[ChildVolLIFERequestedElection],0) as decimal(18,2))   - CAST(ISNULL(DO.[ChildVolLIFECurrentElection],0) as decimal(18,2))    
  FROM  DataIOESO DO    
  WHERE DO.[mapJobID]      = @intJobID     
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
    
    
  /*************************************************************************    
   Set any Negative EELifeAmtToBeUnderwritten to Zero    
  *************************************************************************/    
  SET @varLogMsg = 'EE - Set any Negative EmployeeVolLIFEUwtCoverage to zero'    
    
  UPDATE DO    
  SET  DO.[EmployeeVolLIFEUwtCoverage] = '0'    
  FROM DataIOESO DO    
  WHERE Cast(DO.[EmployeeVolLIFEUwtCoverage] as Decimal(18,2)) < 0    
   AND DO.[mapJobID]     = @intJobID    
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
    
  /*************************************************************************    
   Set any Negative SPLifeAmtToBeUnderwritten to Zero    
  *************************************************************************/    
  SET @varLogMsg = 'SP - Set any Negative SpouseVolLIFEUwtCoverage to zero'    
    
  UPDATE DO    
  SET  DO.[SpouseVolLIFEUwtCoverage] = '0'    
  FROM DataIOESO DO    
  WHERE Cast(DO.[SpouseVolLIFEUwtCoverage] as Decimal(18,2)) < 0    
   AND DO.[mapJobID]     = @intJobID    
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
    
  /*************************************************************************    
   Set any Negative CHLifeAmtToBeUnderwritten to Zero    
  *************************************************************************/    
  SET @varLogMsg = 'CH - Set any Negative ChildVolLIFEUwtCoverage to zero'    
    
  UPDATE DO    
  SET  DO.[ChildVolLIFEUwtCoverage] = '0'    
  FROM DataIOESO DO    
  WHERE Cast(DO.[ChildVolLIFEUwtCoverage] as Decimal(18,2)) < 0    
   AND DO.[mapJobID]     = @intJobID    
    
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
   END    
      
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
 END    
    
/*************************************************************************    
  END DEFAULT LOGIC FOR STANDARD PENDING EOI      
  Products 14, 16 and 18       
*************************************************************************/    
    
    
    
/*************************************************************************    
 Execute ESO Job Specific Logic    
 Parameter List = @intClientID, @intJobID, @intJobRunLogID, @intTestMode, @intAuditMode     
 Execute this stored procedure once per Code Section    
*************************************************************************/    
SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intJobRunLogID as varchar) + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar
)  
    
         
SET  @varLog = 'Parameter list for sp_ESO_JobLogic :' + @varParamList    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varInterfaceSPName,@varLog    
    
EXEC sp_br_ExecuteJobLogic   @intClientID,     
        @intJobID,     
        'sp_ESO_JobLogic',       
        @varParamList,    
        @intError OUTPUT    
    
IF(@intError > 1)  -- 1 is the error for job logic SP not specified    
 BEGIN    
  SET  @intError = 8    
  GOTO ERRORHANDLER    
 END    
    
IF(@intError = -1)    
 BEGIN    
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varInterfaceSPName, 'DEBUG HALT prior to execution of JobLogic', 0, 0    
  RAISERROR('DEBUG HALT prior to execution of ESO JobLogic', 16, 1)    
  RETURN    
 END    
     
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varInterfaceSPName, 'Completed ESO Job Logic Stored Procedure'    
    
    
    
/*************************************************************************    
 CONVERSION    
*************************************************************************/    
SET @varLogMsg = 'Conversions for ESO Table - PreTrackChanges '    
    
EXEC sp_DataIO_Conversion_ForJobTables @intClientID, @intJobID, @intJobRunLogID    
            
EXEC sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
    
    
/*************************************************************************    
BUSINESS RULES - ESO Formatting    
*************************************************************************/    
SET @varLogMsg = 'Business Rules - ESO Master Formatting Complete - PreTrackChanges'    
    
EXEC sp_br_DataIO_ESO_MasterFormatting  @intClientID, @intJobID, @intJobRunLogID    
    
EXEC sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
    
    
/***********************************************************    
UPDATE THE TERMINATION RECORDS    
***********************************************************/    
IF @intTrackChanges = 1     
 BEGIN    
  EXEC sp_mapGetDBRegValue @intClientID,     
         @intJobID,     
         'RestoreArchiveFromLoadLogID',    
         @vcRegValue OUTPUT    
           
  SET  @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)    
    
  DELETE FROM ArchiveDataIOESO WHERE mapJobId = @intJobID    
    
  IF @intArchiveLoadLogID <> -1    
   BEGIN    
    INSERT INTO ArchiveDataIOESO SELECT * FROM ArchiveDataIOESOHistory WHERE mapArchiveBeginLogID <= @intArchiveLoadLogID AND mapArchiveEndLogID >= @intArchiveLoadLogID AND mapJobId = @intJobID    
   END    
       
  /*********************************************    
    Flag the New Records with a N    
  *********************************************/    
  SET @varLogMsg = 'sp_DataIO_Change_Mark_New_Records - Overall record change'    
      
  -- Modified to use CompareChange flag > 0 and not CompareChange = 1    
  EXEC sp_DataIO_Change_Mark_New_Records_All @intClientID,     
             @intJobID,     
             @vcAdditionalClause = '',    
             @intAddBackTerm  = 0,    
             @intAddBackChange = 0    
    
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
               
  IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO ERRORHANDLER    
   END    
    
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1    
    
  /*************************************************************************    
   Default Product partial track changes logic    
  *************************************************************************/    
    
  EXEC sp_mapGetDBRegValue @intClientID,     
         @intJobID,     
         'DataIO_ESO_PEOI_UseDefaultTrackChangeLogic',    
         @vcRegValue OUTPUT    
    
    
  IF(@vcRegValue = '1')    
   BEGIN    
    
    /*************************************************************************    
     Set ActionFlags:    
         
     ActionFlag2 = EE Life    
     ActionFlag3 = SP Life    
     ActionFlag4 = CH Life    
    *************************************************************************/    
    DECLARE @intmapFileFormatsID as int    
    
    SELECT @intmapFileFormatsID = mapFileFormatsID    
    FROM mapJobsFileFormats    
    WHERE mapJobsID = @intJobID    
    
    
    -- Product -- Employee Life (EmployeeVolLIFEUwtCoverage)    
    SET @varLogMsg = 'sp_Change_Mark_New_Records_Per_Product ActionFlag2 - Field EmployeeVolLIFEUwtCoverage'    
        
    EXEC sp_DataIO_Change_Mark_New_Records_Per_Product @intClientID,     
                 @intJobID,     
                 @varmapActionCodeFieldName = 'ActionFlag2',  -- ActionFlag field Name    
                 @intCompareChangesFlag   = 2,     -- CompareChanges     
                 @intFileFormatsID   = @intmapFileFormatsID, -- mapFileFormatsID     
                 @intTablesID    = 1532,     -- mapTablesID     
                 @intAddBackTerm    = 0    
        
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR                    
    
    
    -- Product -- Spouse Life (SpouseVolLIFEUwtCoverage)    
    SET @varLogMsg = 'sp_Change_Mark_New_Records_Per_Product ActionFlag3 - Field SpouseVolLIFEUwtCoverage'    
        
    EXEC sp_DataIO_Change_Mark_New_Records_Per_Product @intClientID,     
                 @intJobID,     
                 @varmapActionCodeFieldName = 'ActionFlag3',  -- ActionFlag field Name    
                 @intCompareChangesFlag  = 3,     -- CompareChanges     
                 @intFileFormatsID   = @intmapFileFormatsID, -- mapFileFormatsID     
                 @intTablesID    = 1532,     -- mapTablesID     
                 @intAddBackTerm    = 0    
        
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR                                  
    
    
    -- Product -- Child Life (ChildVolLIFEUwtCoverage)    
    SET @varLogMsg = 'sp_Change_Mark_New_Records_Per_Product ActionFlag2 - Field ChildVolLIFEUwtCoverage'    
        
    EXEC sp_DataIO_Change_Mark_New_Records_Per_Product @intClientID,     
                 @intJobID,     
                 @varmapActionCodeFieldName = 'ActionFlag4',  -- ActionFlag field Name    
         @intCompareChangesFlag   = 4,     -- CompareChanges     
                 @intFileFormatsID   = @intmapFileFormatsID, -- mapFileFormatsID     
                 @intTablesID    = 1532,     -- mapTablesID     
                 @intAddBackTerm    = 0           
        
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR                                  
       
        
    -- Update ActionFlag based on Per-Product Changes    
    -- In order to report overall record change    
        
    -- Employee Life - If change resulted in zero Uwt Coverage then disregard    
        
    -- ActionFlag 2     
    SET @varLogMsg = 'ActionFlag2 Logic - NULL changes with zero UwtCoverage'    
        
    UPDATE DO    
    SET  ActionFlag2      = NULL    
    FROM DataIOESO DO    
    WHERE DO.[mapJobID]     = @intJobID    
     AND DO.[EmployeeVolLIFEUwtCoverage] = '0'    
     AND ISNULL(ActionFlag2,'')   IN ('C','N')    
    
    IF @@ERROR != 0     
     BEGIN    
      SET  @intError = 10    
      GOTO  ERRORHANDLER    
     END    
        
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR                                     
    
    
    SET @varLogMsg = 'ActionFlag3 Logic - NULL changes with zero UwtCoverage'    
        
    UPDATE DO    
    SET  ActionFlag3      = NULL    
    FROM DataIOESO DO    
    WHERE DO.[mapJobID]     = @intJobID    
     AND DO.[SpouseVolLIFEUwtCoverage] = '0'    
     AND ISNULL(ActionFlag3,'')   IN ('C','N')    
    
    IF @@ERROR != 0     
     BEGIN    
      SET  @intError = 10    
      GOTO  ERRORHANDLER    
     END    
        
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR                                         
    
    
    SET @varLogMsg = 'ActionFlag4 Logic - NULL changes with zero UwtCoverage'    
        
    UPDATE DO    
    SET  ActionFlag4      = NULL    
    FROM DataIOESO DO    
    WHERE DO.[mapJobID]     = @intJobID    
     AND DO.[ChildVolLIFEUwtCoverage] = '0'    
     AND ISNULL(ActionFlag4,'')   IN ('C','N')    
    
    IF @@ERROR != 0     
     BEGIN    
      SET  @intError = 10    
      GOTO  ERRORHANDLER    
     END    
        
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR                                             
    
       
    SET @varLogMsg = 'ActionFlag Logic Set based on ActionFlags 2,3,4'    
        
    UPDATE DO    
    SET  ActionFlag    = NULL,    
      mapActionCode   = NULL    
    FROM DataIOESO DO    
    WHERE DO.[mapJobID]   = @intJobID    
     AND ISNULL(ActionFlag2,'') NOT IN ('C','N')    
     AND ISNULL(ActionFlag3,'') NOT IN ('C','N')    
     AND ISNULL(ActionFlag4,'') NOT IN ('C','N')    
    
    IF @@ERROR != 0     
     BEGIN    
      SET  @intError = 10    
      GOTO  ERRORHANDLER    
     END    
        
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
    
   END    
    
  /*************************************************************************    
   Execute ESO Track Changes Specific Logic    
   Parameter List = @intClientID, @intJobID, @intJobRunLogID, @intTestMode, @intAuditMode    
    
   Execute this stored procedure once per Code Section    
  *************************************************************************/    
  SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intJobRunLogID as varchar) + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)    
    
  SET  @varLog = 'Parameter list for sp_ESO_TrackChanges_Logic :' + @varParamList    
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLog         
    
    
  EXEC sp_br_ExecuteJobLogic   @intClientID,     
          @intJobID,     
          'sp_ESO_TrackChanges_Logic',       
       @varParamList,    
          @intError OUTPUT    
    
  IF(@intError > 1)  -- 1 is the error for job logic SP not specified    
   BEGIN    
    SET @intError = 8    
    GOTO ERRORHANDLER    
   END    
    
  IF(@intError = -1)    
   BEGIN    
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'DEBUG HALT prior to execution of JobLogic', 0, 0    
    RAISERROR('DEBUG HALT prior to execution of ESO Track Changes Logic', 16, 1)    
    RETURN    
   END    
    
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varInterfaceSPName, 'Completed ESO Job Logic Stored Procedure'    
    
  /**********************************************************************************************     
   Error 98 - Remove records from file with no Pending Vol    
  **********************************************************************************************/    
      
      
  /*************************************************************************    
   Get Job Registry Key Value for DataIO_ESO_PEOI_Err_NoPendingVol    
  *************************************************************************/    
     
  EXEC sp_mapGetDBRegValue @intClientID,     
         @intJobID,     
         'DataIO_ESO_PEOI_Err_NoPendingVol',    
         @vcRegValue OUTPUT    
      
  IF(@vcRegValue = '1')    
   BEGIN    
    /*************************************************************************    
     Remove records from file with no Pending Vol    
    *************************************************************************/    
    SET @varLogMsg = 'Error 98 - Remove records from file with no Pending Vol'    
    
    UPDATE DO    
    SET  ErrorFlag         = '98',    
      mapErrorCode        = '98'    
    FROM DataIOESO DO    
    WHERE DO.[mapJobID]        = @intJobID    
     AND ISNULL(DO.[EmployeeVolLIFEUwtCoverage],'0') = '0'    
     AND ISNULL(DO.[SpouseVolLIFEUwtCoverage],'0') = '0'    
     AND ISNULL(DO.[ChildVolLIFEUwtCoverage],'0') = '0'    
    
    IF @@ERROR != 0     
     BEGIN    
      SET  @intError = 10    
      GOTO  ERRORHANDLER    
     END    
        
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
   END    
      
      
  SET @varLogMsg = 'Track Changes Logic'    
    
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1    
    
 END    
    
    
RETURN    
    
    
ERRORHANDLER:    
 --Get the SP name    
 SELECT @varSPName = object_name(@@procid)    
    
 -- Store the Error Message in the var    
 SELECT @varMessage =     
  CASE @intError    
   WHEN 10 THEN 'Error at: ' + @varLogMsg    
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
