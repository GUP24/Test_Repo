CREATE PROCEDURE stage.sp_JobLogic_bSwift_HOV_C01_ANSI_834_BCBSMI_Medical    
      (      
       @intClientID    as int,       
       @intJobID      as int,    
       @intSystemID  as int,    
       @intJobRunLogID  as int,    
       @intTestMode    as int,      
       @intAuditMode    as int,      
       @intTrackChanges as int      
      )      
    
    
AS    
    
/******************************************************************    
Purpose : This Proc will run job-specific logic for the 834_BATL data feed from **Employer** to **Carrier**    
    
Inputs  :   ClientID    
   JobID    
   TestMode    
   AuditMode    
   TrackChanges    
      
Returns :   None    
    
Authors : Bobby Viall   12/07/2010    
    
History : Bobby Viall   10/06/2011    
     Tightened joins for multiple PlanIDs within the same BenefitID    
    
Notes :      
    
*******************************************************************/    
    
DECLARE @intError    int    
DECLARE @varMessage    varchar(255)    
DECLARE @varSPName    varchar(50)    
    
DECLARE @numIsaRecordID   numeric    
DECLARE @numGsRecordID   numeric    
DECLARE @numStRecordID   numeric    
DECLARE @num1000C    numeric    
    
DECLARE @varIsaID    varchar(15)    
DECLARE @varGsID    varchar(15)    
DECLARE @varStID    varchar(15)    
    
DECLARE @varBGN08    varchar(2)    
    
DECLARE @varStoredProc   varchar(200)    
DECLARE @varLogMsg    varchar(500)    
DECLARE @vcRegValue    varchar(255)    
    
/*    
 DECLARE @intClientID  int    
 DECLARE @intJobID   int    
 DECLARE @intJobRunLogID  int    
 DECLARE @intTestMode  int    
 DECLARE @intAuditMode  int    
 DECLARE @intTrackChanges int    
    
 SET  @intClientID  = 7001    
 SET  @intJobID    = 1433    
 SET  @intJobRunLogID  = -1    
 SET  @intTestMode   = 1    
 SET  @intAuditMode  = 0    
 SET  @intTrackChanges = 0    
*/    
    
    
SET @varStoredProc = 'sp_JobLogic_bSwift_HOV_C01_ANSI_834_BCBSMI_Medical'    
     
     
SET @varLogMsg = 'sp_834_GetInterchangeCtrlNumber'     
    
EXEC sp_834_DataIO_GetInterchangeCtrlNumber  @intClientID,     
            @intJobID,    
            @intJobRunLogID,     
            @varIsaID OUTPUT           
         
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
     
     
SET @varGsID = '1'    
SET @varStID = '0001'    
    
IF @intAuditMode IS NULL    
 BEGIN    
  SET @intError = 2    
  GOTO ERRORHANDLER    
 END    
    
SET @varBGN08 = ''    
IF @intAuditMode = 1    
 SET @varBGN08 = '4'    
ELSE    
 IF @intAuditMode = 0    
  SET @varBGN08 = '2'    
      
    
/*******************************    
  ISA    
*******************************/    
SET @varLogMsg = '834 Header Mapping'      
    
EXEC @numIsaRecordID = sp_834_DataIO_InsertISA @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,    
            @varISA01 = '00',     
            @varISA02 = '          ',     
            @varISA03 = '00',     
            @varISA04 = '          ',     
            @varISA05 = '30',     
            @varISA06 = '01-0278678',     
            @varISA07 = '30',     
            @varISA08 = '382069753',     
            @varISA11 = 'U',     
            @varISA12 = '00401',     
            @varISA13 = @varIsaID,     
            @varISA14 = '0',     
            @varISA16 = ':'    
    
    
/************************    
 GS    
************************/    
EXEC @numGsRecordID = sp_834_DataIO_InsertGS @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,    
            @varGS01   = 'BE',     
            @varGS02   = '01-0278678',     
            @varGS03   = '382069753',     
            @varGS06   = @varGsID,     
            @varGS07   = 'X',     
            @varGS08   = '004010X095A1',     
            @numIsaRecordID  = @numIsaRecordID,     
            @numParentRecordID = @numIsaRecordID    
     
    
/***********************    
 ST    
***********************/    
EXEC @numStRecordID = sp_834_DataIO_InsertST @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,    
            @varST02   = @varStID,     
            @numIsaRecordID  = @numIsaRecordID,     
            @numGsRecordID  = @numGsRecordID,     
            @numParentRecordID = @numGsRecordID    
    
    
/*********************    
 BGN    
*********************/    
EXEC sp_834_DataIO_InsertBGN     @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,    
            @varBGN01   = '00',     
            @varBGN08   = @varBGN08,     
            @intSendTimeCode = 1,     
            @numIsaRecordID  = @numIsaRecordID,     
            @numGsRecordID  = @numGsRecordID,     
            @numStRecordID  = @numStRecordID,     
            @numParentRecordID = @numStRecordID    
     
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
    
    
/*********************    
 REF    
*********************/    
SET @varLogMsg = '834 Transaction Set Policy'     
    
EXEC sp_834_DataIO_InsertREF_TransactionSetPolicyNumber  @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,     
               @varREF02   = 'HLT',     
               @numIsaRecordID  = @numIsaRecordID,     
               @numGsRecordID  = @numGsRecordID,     
               @numStRecordID  = @numStRecordID,     
               @numParentRecordID = @numStRecordID          
    
           
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
     
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
    
                 
/************************************    
 DTP - File Effective Date    
************************************/    
SET  @varLogMsg = '834 File Effective Date'    
    
DECLARE @varCurrentDate DateTime    
SET  @varCurrentDate = CONVERT(varchar, GETDATE(), 112)    
    
EXEC sp_834_DataIO_InsertDTP_FileEffectiveDate  @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,    
             @varDTP01   = '007',    
             @varDTP03   = @varCurrentDate,    
             @numIsaRecordID  = @numIsaRecordID,     
             @numGsRecordID   = @numGsRecordID,     
             @numStRecordID   = @numStRecordID,     
             @numParentRecordID  = @numStRecordID    
    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc,  @varLogMsg           
    
    
/*************************************    
 1000 A - Sponsor Name    
*************************************/    
SET @varLogMsg = '834 Loop 1000 Mapping'    
    
EXEC sp_834_DataIO_InsertN1_1000A_SponsorName @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,     
            'P5',     --@varN101,     
            'HOV Services',  --@varN102,     
            'FI',     --@varN103,     
            '38-3384800',   --@varN104,     
            @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID    
     
             
/*************************************    
 1000 B - Payer Name    
*************************************/    
EXEC sp_834_DataIO_InsertN1_1000B_PayerName  @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,     
            'IN',       --@varN101,     
            'BCBS MI(NASCO)',   --@varN102,     
            'FI',      --@varN103,     
            '382069753',    --@varN104,     
            @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID    
         
    
/*************************************    
 1000 C - TPA / Broker Name    
*************************************/    
EXEC @num1000C = sp_834_DataIO_InsertN1_1000C_TPABrokerName  @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,     
                'TV',      --@varN101,     
                'UNUM',      --@varN102,     
                'FI',      --@varN103,     
                '01-0278678',    --@varN104,     
                @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg           
    
           
/************************************************    
 ***************************************    
  Insert the Dynamic Mapping Group 1    
 ***************************************    
************************************************/    
SET @varLogMsg = 'Dynamic Mapping'    
    
EXEC sp_br_DataIO_DynamicMapping @intClientID,     
         @intJobID,    
         @intSystemID,     
         @intJobRunLogID,     
         1    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
    
/*************************************************************************    
  834 Conversions    
*************************************************************************/    
SET @varLogMsg = '834 Conversions for Job'    
    
EXEC sp_834_DataIO_Conversion  @intJobID    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
    
/*************************************************************************    
 834 Field Conversions    
*************************************************************************/    
SET @varLogMsg = '834 Field Conversions'    
    
EXEC sp_834_DataIO_FieldConversion @intClientID, @intJobID, @intJobRunLogID    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
    
/*************************************************************************    
 Pre track changes Job Logic  (normally all custom logic done HERE)    
*************************************************************************/    
SET @varLogMsg = '834 Pre Track Changes Job Logic'    
    
--*** Update REF02 for every subscriber ***--    
UPDATE rf    
SET  REF02_Reference_Ident = CASE mc.[PlanID]    
          WHEN '66500' THEN CASE me.[State]    
                WHEN 'GA' THEN '75433 2006'    
                ELSE '75433 2000'    
               END    
          WHEN '66501' THEN CASE me.[State]    
                WHEN 'GA' THEN '75433 4106'    
                ELSE '75433 4000'    
               END    
         END    
FROM DataIO834REF rf    
INNER JOIN DataIOMember me    
 ON me.mapJobID      = rf.mapJobID    
 AND me.mapClientID     = rf.mapClientID    
 AND me.mapDirectionFlag    = rf.mapDirectionFlag    
 AND me.MemberID      = rf.MemberID    
 AND me.RelationCode     = '1'    
 AND rf.IsSubscriber     = 1    
 AND rf.REF01_Reference_Ident_Qual = '1L'    
INNER JOIN DataIOMemberCoverage mc    
 ON me.mapJobID      = mc.mapJobID    
 AND me.mapClientID     = mc.mapClientID    
 AND me.mapDirectionFlag    = mc.mapDirectionFlag    
 AND me.MemberID      = mc.MemberID    
 AND rf.OptionBAFFCode    = mc.PlanID    
WHERE rf.mapJobID      = @intJobID    
 AND rf.mapClientID     = @intClientID    
 AND rf.mapDirectionFlag    = 0    
 AND mc.PlanID      IN ('66500','66501')    
 AND mc.mapErrorCode     IS NULL    
 AND rf.IncludeInFile    = 1    
    
    
--*** Update REF02 for subscribers with dependents with RelationCode = 8 ***--    
UPDATE rf    
SET  REF02_Reference_Ident = CASE mc.[PlanID]    
          WHEN '66500' THEN CASE me.[State]    
                WHEN 'GA' THEN '75433 2008'    
                ELSE '75433 2004'    
               END    
          WHEN '66501' THEN CASE me.[State]    
                WHEN 'GA' THEN '75433 4108'    
                ELSE '75433 4006'    
               END    
         END    
FROM DataIO834REF rf    
INNER JOIN DataIOMember me    
 ON me.mapJobID      = rf.mapJobID    
 AND me.mapClientID     = rf.mapClientID    
 AND me.mapDirectionFlag    = rf.mapDirectionFlag    
 AND me.MemberID      = rf.MemberID    
 AND me.RelationCode     = '1'    
 AND rf.IsSubscriber     = 1    
 AND rf.REF01_Reference_Ident_Qual = '1L'    
INNER JOIN DataIOMember de    
 ON de.mapJobID      = me.mapJobID    
 AND de.mapClientID     = me.mapClientID    
 AND de.mapDirectionFlag    = me.mapDirectionFlag    
 AND de.SubscriberID     = me.SubscriberID    
 AND de.RelationCode     = '8'    
INNER JOIN DataIOMemberCoverage mc    
 ON me.mapJobID      = mc.mapJobID    
 AND me.mapClientID     = mc.mapClientID    
 AND me.mapDirectionFlag    = mc.mapDirectionFlag    
 AND me.MemberID      = mc.MemberID    
 AND rf.OptionBAFFCode    = mc.PlanID    
WHERE rf.mapJobID      = @intJobID    
 AND rf.mapClientID     = @intClientID    
 AND rf.mapDirectionFlag    = 0    
 AND mc.PlanID      IN ('66500','66501')    
 AND mc.mapErrorCode     IS NULL    
 AND rf.IncludeInFile    = 1    
    
    
--*** Update REF02 for every dependent ***--    
UPDATE rf    
SET  REF02_Reference_Ident = CASE mc.[PlanID]    
          WHEN '66500' THEN CASE     
                WHEN me.[State] = 'GA' THEN CASE de.[RelationCode]    
                        WHEN '8' THEN '75433 2008'    
                        ELSE '75433 2006'    
                       END    
                WHEN me.[State] !='GA' THEN CASE de.[RelationCode]    
                        WHEN '8' THEN '75433 2004'    
                        ELSE '75433 2000'    
                       END    
               END    
          WHEN '66501' THEN CASE     
                WHEN me.[State] = 'GA' THEN CASE de.[RelationCode]    
                        WHEN '8' THEN '75433 4108'    
                        ELSE '75433 4106'    
                       END    
                WHEN me.[State] !='GA' THEN CASE de.[RelationCode]    
                        WHEN '8' THEN '75433 4006'    
                        ELSE '75433 4000'    
                       END    
               END    
         END    
FROM DataIO834REF rf    
INNER JOIN DataIOMember de    
 ON de.mapJobID      = rf.mapJobID    
 AND de.mapClientID     = rf.mapClientID    
 AND de.mapDirectionFlag    = rf.mapDirectionFlag    
 AND de.MemberID      = rf.MemberID    
 AND de.RelationCode     != '1'    
 AND rf.IsSubscriber     != 1    
 AND rf.REF01_Reference_Ident_Qual = '1L'    
INNER JOIN DataIOMember me    
 ON me.mapJobID      = de.mapJobID    
 AND me.mapClientID     = de.mapClientID    
 AND me.mapDirectionFlag    = de.mapDirectionFlag    
 AND me.SubscriberID     = de.SubscriberID    
 AND me.RelationCode     = '1'    
INNER JOIN DataIOMemberCoverage mc    
 ON me.mapJobID      = mc.mapJobID    
 AND me.mapClientID     = mc.mapClientID    
 AND me.mapDirectionFlag    = mc.mapDirectionFlag    
 AND me.MemberID      = mc.MemberID    
 AND rf.OptionBAFFCode    = mc.PlanID    
INNER JOIN DataIOMemberCoverage dc    
 ON de.mapJobID      = dc.mapJobID    
 AND de.mapClientID     = dc.mapClientID    
 AND de.mapDirectionFlag    = dc.mapDirectionFlag    
 AND de.MemberID      = dc.MemberID    
 AND mc.PlanID      = dc.PlanID    
WHERE rf.mapJobID      = @intJobID    
 AND rf.mapClientID     = @intClientID    
 AND rf.mapDirectionFlag    = 0    
 AND mc.PlanID      IN ('66500','66501')    
 AND mc.mapErrorCode     IS NULL    
 AND rf.IncludeInFile    = 1    
    
    
    
    
--*** Update HD04 for every subscriber ***--    
UPDATE rf    
SET  HD04_Plan_Cvrg_Description = CASE mc.[PlanID]    
           WHEN '66500' THEN CASE me.[State]    
                 WHEN 'GA' THEN '75433 2006 201'    
                 ELSE '75433 2000 200'    
                END    
           WHEN '66501' THEN CASE me.[State]    
                 WHEN 'GA' THEN CASE mc.[TierID]    
                      WHEN '1' THEN '75433 4106 041'    
                      ELSE '75433 4106 051'    
                     END    
                 ELSE CASE mc.[TierID]    
                    WHEN '1' THEN '75433 4000 040'    
                    ELSE '75433 4000 050'    
                   END    
                END    
          END    
FROM DataIO834HD rf    
INNER JOIN DataIOMember me    
 ON me.mapJobID      = rf.mapJobID    
 AND me.mapClientID     = rf.mapClientID    
 AND me.mapDirectionFlag    = rf.mapDirectionFlag    
 AND me.MemberID      = rf.MemberID    
 AND me.RelationCode     = '1'    
 AND rf.IsSubscriber     = 1    
 AND rf.HD03_Insurance_Line_Code  = 'HLT'    
INNER JOIN DataIOMemberCoverage mc    
 ON me.mapJobID      = mc.mapJobID    
 AND me.mapClientID     = mc.mapClientID    
 AND me.mapDirectionFlag    = mc.mapDirectionFlag    
 AND me.MemberID      = mc.MemberID    
 AND rf.OptionBAFFCode    = mc.PlanID    
WHERE rf.mapJobID      = @intJobID    
 AND rf.mapClientID     = @intClientID    
 AND rf.mapDirectionFlag    = 0    
 AND mc.PlanID      IN ('66500','66501')    
 AND mc.mapErrorCode     IS NULL    
 AND rf.IncludeInFile    = 1    
    
    
--*** Update HD04 for subscribers with dependents with RelationCode = 8 ***--    
UPDATE rf    
SET  HD04_Plan_Cvrg_Description = CASE mc.[PlanID]    
           WHEN '66500' THEN CASE me.[State]    
                 WHEN 'GA' THEN '75433 2008 201'    
                 ELSE '75433 2004 200'    
                END    
           WHEN '66501' THEN CASE me.[State]    
                 WHEN 'GA' THEN CASE mc.[TierID]    
                      WHEN '1' THEN '75433 4108 041'    
                      ELSE '75433 4108 051'    
                     END    
                 ELSE CASE mc.[TierID]    
                    WHEN '1' THEN '75433 4006 040'    
                    ELSE '75433 4006 050'    
                   END    
                END    
          END    
FROM DataIO834HD rf    
INNER JOIN DataIOMember me    
 ON me.mapJobID      = rf.mapJobID    
 AND me.mapClientID     = rf.mapClientID    
 AND me.mapDirectionFlag    = rf.mapDirectionFlag    
 AND me.MemberID      = rf.MemberID    
 AND me.RelationCode     = '1'    
 AND rf.IsSubscriber     = 1    
 AND rf.HD03_Insurance_Line_Code  = 'HLT'    
INNER JOIN DataIOMember de    
 ON de.mapJobID      = me.mapJobID    
 AND de.mapClientID     = me.mapClientID    
 AND de.mapDirectionFlag    = me.mapDirectionFlag    
 AND de.SubscriberID     = me.SubscriberID    
 AND de.RelationCode     = '8'    
INNER JOIN DataIOMemberCoverage mc    
 ON me.mapJobID      = mc.mapJobID    
 AND me.mapClientID     = mc.mapClientID    
 AND me.mapDirectionFlag    = mc.mapDirectionFlag    
 AND me.MemberID      = mc.MemberID    
 AND rf.OptionBAFFCode    = mc.PlanID    
WHERE rf.mapJobID      = @intJobID    
 AND rf.mapClientID     = @intClientID    
 AND rf.mapDirectionFlag    = 0    
 AND mc.PlanID      IN ('66500','66501')    
 AND mc.mapErrorCode     IS NULL    
 AND rf.IncludeInFile    = 1    
    
    
--*** Update HD04 for every dependent ***--    
UPDATE rf    
SET  HD04_Plan_Cvrg_Description = CASE mc.[PlanID]    
           WHEN '66500' THEN CASE     
                 WHEN me.[State] = 'GA' THEN CASE de.[RelationCode]    
                         WHEN '8' THEN '75433 2008 201'    
                         ELSE '75433 2006 201'    
                        END    
                 WHEN me.[State] !='GA' THEN CASE de.[RelationCode]    
                         WHEN '8' THEN '75433 2004 200'    
                         ELSE '75433 2000 200'    
                        END    
                END    
           WHEN '66501' THEN CASE     
                 WHEN me.[State] = 'GA' THEN CASE mc.[TierID]    
                         WHEN '1' THEN CASE de.[RelationCode]    
                              WHEN '8' THEN '75433 4108 041'    
                              ELSE '75433 4106 041'    
                             END    
                         ELSE CASE de.[RelationCode]    
                            WHEN '8' THEN '75433 4108 051'    
                            ELSE '75433 4106 051'    
                           END    
                        END    
                            
                 WHEN me.[State] !='GA' THEN CASE mc.[TierID]    
                         WHEN '1' THEN CASE de.[RelationCode]    
                              WHEN '8' THEN '75433 4006 040'    
                              ELSE '75433 4000 040'    
                             END    
                         ELSE CASE de.[RelationCode]    
                            WHEN '8' THEN '75433 4006 050'    
                            ELSE '75433 4000 050'    
                           END    
                        END    
                END    
          END    
FROM DataIO834HD rf    
INNER JOIN DataIOMember de    
 ON de.mapJobID      = rf.mapJobID    
 AND de.mapClientID     = rf.mapClientID    
 AND de.mapDirectionFlag    = rf.mapDirectionFlag    
 AND de.MemberID      = rf.MemberID    
 AND de.RelationCode     != '1'    
 AND rf.IsSubscriber     != 1    
 AND rf.HD03_Insurance_Line_Code  = 'HLT'    
INNER JOIN DataIOMember me    
 ON me.mapJobID      = de.mapJobID    
 AND me.mapClientID     = de.mapClientID    
 AND me.mapDirectionFlag    = de.mapDirectionFlag    
 AND me.SubscriberID     = de.SubscriberID    
 AND me.RelationCode     = '1'    
INNER JOIN DataIOMemberCoverage mc    
 ON me.mapJobID      = mc.mapJobID    
 AND me.mapClientID     = mc.mapClientID    
 AND me.mapDirectionFlag    = mc.mapDirectionFlag    
 AND me.MemberID      = mc.MemberID    
 AND rf.OptionBAFFCode    = mc.PlanID    
INNER JOIN DataIOMemberCoverage dc    
 ON de.mapJobID      = dc.mapJobID    
 AND de.mapClientID     = dc.mapClientID    
 AND de.mapDirectionFlag    = dc.mapDirectionFlag    
 AND de.MemberID      = dc.MemberID    
 AND mc.PlanID      = dc.PlanID    
WHERE rf.mapJobID      = @intJobID    
 AND rf.mapClientID     = @intClientID    
 AND rf.mapDirectionFlag    = 0    
 AND mc.PlanID      IN ('66500','66501')    
 AND mc.mapErrorCode     IS NULL    
 AND rf.IncludeInFile    = 1    
    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
    
/*************************************************************************    
 834 Track Changes    
*************************************************************************/    
SET @varLogMsg = '834 Track Changes'     
    
EXEC sp_TrackChanges_834_DataIO_Standard @intClientID, @intJobID, @intJobRunLogID, @intTestMode, @intAuditMode         
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg         
    
    
/*************************************************************************    
 Post track changes Job Logic     
 (NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)    
*************************************************************************/    
/*    
SET @varLogMsg = '834 Post Track Changes Job Logic'    
    
    
    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
*/    
    
    
/************************    
 SE    
************************/    
SET @varLogMsg = '834 Trailer Records'    
    
EXEC sp_834_DataIO_InsertSE  @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,     
        @varSE02    = @varStID,     
        @numIsaRecordID  = @numIsaRecordID,     
        @numGsRecordID   = @numGsRecordID,     
        @numStRecordID   = @numStRecordID,     
        @numParentRecordID = @numStRecordID --@numGsRecordID    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
     
    
/************************    
 GE    
************************/    
EXEC sp_834_DataIO_InsertGE  @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,     
        @varGE02    = @varGsID,     
        @numIsaRecordID  = @numIsaRecordID,     
        @numGsRecordID   = @numGsRecordID,     
        @numParentRecordID = @numGsRecordID --@numIsaRecordID    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
     
    
/************************    
 IEA    
************************/    
EXEC sp_834_DataIO_InsertIEA @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,    
        @varIEA02  = @varIsaID,    
        @numIsaRecordID = @numIsaRecordID    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
    
    
/************************************************    
 Update the RecordIDs (ParentRecordID)    
************************************************/    
SET @varLogMsg = '834 Update Linked RecordIDs'    
    
EXEC sp_834_DataIO_Update_Linked_RecordID @intClientID,     
           @intJobID,     
           208 -- 208 is the INS Loop    
         
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
    
    
/************************************************    
 Update the Count for SE    
************************************************/    
SET @varLogMsg = '834 Update Count for SE'    
         
EXEC sp_834_DataIO_UpdateCountForSE  @intClientID,     
          @intJobID    
    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
    
    
RETURN    
    
    
    
ERRORHANDLER:    
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

	
    
 -- Store the Error Message in the var    
 SELECT @varMessage =     
  CASE @intError    
   WHEN 10 THEN 'Error: There was a problem with ' + @varLogMsg + '.'    
   ELSE 'General Error at ' + Cast(@intError as varchar)    
  END    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
     
 /*************************************************************************    
  Log Error and Conclude Job Logging to mapDataProcessorMonitor    
 *************************************************************************/    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0    
     
     
 RAISERROR(@varMessage, 16, 1)    
    
 RETURN    