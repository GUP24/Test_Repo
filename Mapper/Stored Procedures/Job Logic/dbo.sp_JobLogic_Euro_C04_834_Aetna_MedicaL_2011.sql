CREATE PROCEDURE stage.sp_JobLogic_Euro_C04_834_Aetna_Medical_2011    
 (      
  @intEmployersID   as int,       
  @intJobsID      as int,      
  @intLogLoadID    as int,      
  @intTestMode    as int,      
  @intAuditMode    as int,      
  @intTrackChanges as int      
 )      
    
    
AS    
    
/******************************************************************    
Purpose : This Proc will run Job specific logic for the 834 data feed from **Employer** to **Carrier**    
    
Inputs  :   EmployersID    
   JobID    
   LoadLogID    
   TestMode    
   AuditMode    
   TrackChanges    
      
Returns :   None    
    
Authors : Gaye Finn   11/20/2010 QC#108593    
    
History:     
    
Notes:      
    
Sample:    
    
DECLARE @intEmployersID  int    
DECLARE @intJobsID   int    
DECLARE @intLogLoadID  int    
DECLARE @intTestMode  int    
DECLARE @intAuditMode  int    
DECLARE @intTrackChanges int    
    
SET  @intEmployersID  = 45    
SET  @intJobsID    = 1448    
SET  @intLogLoadID   = -1    
SET  @intTestMode   = 1    
SET  @intAuditMode  = 0    
SET  @intTrackChanges = 0    
    
EXEC  [dbo].[sp_JobLogic_Euro_C04_834_Aetna_Medical_2011] @intEmployersID,     
           @intJobsID,    
           @intLogLoadID,    
           @intTestMode,    
           @intAuditMode,    
           @intTrackChanges    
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
DECLARE @varLogMsg    varchar(200)    
    
DECLARE @intFileLoadLogID  int    
    
    
    
/*    
 DECLARE @intEmployersID  int    
 DECLARE @intJobsID   int    
 DECLARE @intLogLoadID  int    
 DECLARE @intTestMode  int    
 DECLARE @intAuditMode  int    
 DECLARE @intTrackChanges int    
    
 SET  @intEmployersID  = 45    
 SET  @intJobsID    = 1448    
 SET  @intLogLoadID   = -1    
 SET  @intTestMode   = 1    
 SET  @intAuditMode  = 0    
 SET  @intTrackChanges = 0    
*/    
    
    
SET NOCOUNT ON    
    
BEGIN TRY    
    
SET @intFileLoadLogID = @intLogLoadID    
    
SET @varStoredProc = 'sp_JobLogic_Euro_C04_834_Aetna_Medical_2011'    
    
SET @varLogMsg = 'sp_834_GetInterchangeCtrlNumber'     
    
EXEC sp_834_GetInterchangeCtrlNumber  @intEmployersID,     
          @intJobsID,     
          @varIsaID OUTPUT           
         
    
     
SET @varGsID = '1'    
SET @varStID = '0001'    
    
IF @intAuditMode IS NULL    
 BEGIN    
  SET @intError = 2    
     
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
    
EXEC @numIsaRecordID = sp_834_InsertISA @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,     
          @varISA01 = '00',     
          @varISA02 = '          ',     
          @varISA03 = '00',     
          @varISA04 = '          ',     
          @varISA05 = '30',     
          @varISA06 = '010278678',     
          @varISA07 = 'ZZ',     
          @varISA08 = '042064683',     
          @varISA11 = 'U',     
          @varISA12 = '00401',     
          @varISA13 = @varIsaID,     
          @varISA14 = '0',     
          @varISA16 = '>'    
    
    
/************************    
 GS    
************************/    
EXEC @numGsRecordID = sp_834_InsertGS @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,     
          @varGS01 = 'BE',     
          @varGS02 = '479724',     
          @varGS03 = 'EURO RSCG',     
          @varGS06 = @varGsID,     
          @varGS07 = 'X',     
          @varGS08 = '004010X095A1',     
          @numIsaRecordID = @numIsaRecordID,     
          @numParentRecordID = @numIsaRecordID    
     
    
    
    
/***********************    
 ST    
***********************/    
EXEC @numStRecordID = sp_834_InsertST @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,     
          @varST02 = @varStID,     
          @numIsaRecordID = @numIsaRecordID,     
          @numGsRecordID = @numGsRecordID,     
          @numParentRecordID = @numGsRecordID    
    
    
/*********************    
 BGN    
*********************/    
EXEC sp_834_InsertBGN     @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,     
          @varBGN01 = '00',     
          @varBGN08 = @varBGN08,     
          @intSendTimeCode = 1,     
          @numIsaRecordID = @numIsaRecordID,     
          @numGsRecordID = @numGsRecordID,     
          @numStRecordID = @numStRecordID,     
          @numParentRecordID = @numStRecordID    
     
    
    
    
EXEC sp_dp_LogDataProcessorState   @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg      
    
    
/*********************    
 BGN    
*********************/    
SET @varLogMsg = '834 Transaction Set Policy'     
    
EXEC sp_834_InsertREF_TransactionSetPolicyNumber @intEmployersID, @intJobsID,     
             @intLogLoadID, @intTestMode,     
             @varREF02 = '0479724',     
             @numIsaRecordID = @numIsaRecordID,     
             @numGsRecordID = @numGsRecordID,     
             @numStRecordID = @numStRecordID,     
             @numParentRecordID = @numStRecordID          
    
           
    
     
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg            
    
    
    
                 
/******************    
 DTP - File Effective Date    
******************/    
SET @varLogMsg = '834 File Effective Date'    
    
DECLARE @varCurrentDate DateTime    
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)    
    
EXEC sp_834_InsertDTP_FileEffectiveDate  @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,    
           @varDTP01  = '303',    
           -- @varDTP03  = '20000101',    
           @varDTP03  = @varCurrentDate,    
           @numIsaRecordID  = @numIsaRecordID,     
           @numGsRecordID   = @numGsRecordID,     
           @numStRecordID   = @numStRecordID,     
           @numParentRecordID  = @numStRecordID    
    
    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg           
    
    
/*******************    
 1000 A - Sponsor Name    
*******************/    
SET @varLogMsg = '834 Loop 1000 Mapping'    
    
EXEC sp_834_InsertN1_1000A_SponsorName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,     
          'P5',        --@varN101,     
          'EURO RSCG MVBMS PARTNERS',  --@varN102,     
          'ZZ',        --@varN103,     
          '13-2590823',      --@varN104,     
          @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID    
     
             
/*******************    
 1000 B - Payer Name    
*******************/    
EXEC sp_834_InsertN1_1000B_PayerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,     
          'IN',    --@varN101,     
          'AETNA',  --@varN102,     
          'FI',   --@varN103,     
          '953402799', --@varN104,     
          @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID    
         
    
/*******************    
 1000 C - TPA / Broker Name    
*******************/    
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,     
              'TV',   --@varN101,     
              'UNUM CAMPUS', --@varN102,     
              'FI',   --@varN103,     
              '010278678',  --@varN104,     
              @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID    
    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg           
    
    
           
/************************************************    
 ***************************************    
  Insert the Dynamic Mapping Group 1    
 ***************************************    
************************************************/    
SET @varLogMsg = 'Dynamic Mapping'    
    
EXEC sp_br_DynamicMapping @intEmployersID,     
       @intJobsID,     
       @intLogLoadID,     
       1    
    
    
    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg    
    
    
       
/*************************************************************************    
  834 Conversions    
*************************************************************************/    
SET @varLogMsg = '834 Conversions for Job'    
    
EXEC sp_834_Conversion  @intJobsID    
    
    
    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg    
    
    
/*************************************************************************    
 834 Field Conversions    
*************************************************************************/    
SET @varLogMsg = '834 Field Conversions'    
    
EXEC sp_834_FieldConversion @intEmployersID, @intJobsID    
    
    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg    
    
    
/*************************************************************************    
 Pre track changes Job Logic  (normally all custom logic done HERE)    
*************************************************************************/    
SET @varLogMsg = '834 Pre Track Changes Job Logic'    
    
    
-- 303 Maintenance Effective      
--  (The greatest date of CoverageBeginDate, CoverageChangeDate, CoverageEndDate for Subscriber and all dependents.      
--  E.g. if dependent A’s CoverageBeginDate is greatest date of all the dates for Subscriber and other dependents,     
--  then populate dependent A’s CoverageBeginDate for all members for this element.)    
    
SET @varLogMsg = '834 Pre TC - Loop 2000 Update DTP303 - Create TEMP Table'    
    
create table #tDTP303    
(    
 mapJobsID int,    
    PersonsID int,    
 DTP01_Date_Time_Qualifier varchar(30),     
 mapSegmentID int,    
 IncludeInFile tinyint,     
 DTP03_Date_Time_Period varchar(35)    
     
)    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1    
    
SET @varLogMsg = '834 Pre TC - Loop 2000 Update DTP303 - Populate TEMP Table'    
    
INSERT INTO #tDTP303 (mapJobsID, PersonsID, DTP01_Date_Time_Qualifier, mapSegmentID, IncludeInFile, DTP03_Date_Time_Period)    
SELECT mapJobsID, PersonsID, DTP01_Date_Time_Qualifier, mapSegmentID, IncludeInFile, max(DTP03_Date_Time_Period)    
FROM  DataOut834DTP    
GROUP BY mapJobsID, PersonsID, DTP01_Date_Time_Qualifier, mapSegmentID, IncludeInFile    
HAVING mapJobsID     = @intJobsID    
 AND DTP01_Date_Time_Qualifier = '303'    
 AND mapSegmentID    = 14    
 AND IncludeInFile    = 1    
     
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1    
    
    
    
SET @varLogMsg = '834 Pre TC - Loop 2000 Update DTP303 - Update DTP03_Date_Time_Period'    
    
UPDATE  DO    
SET  DO.DTP03_Date_Time_Period = tmp.DTP03_Date_Time_Period    
FROM DataOut834DTP DO    
INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC     
 ON DO.mapJobsID   = BAFFEC.mapJobsID    
 AND DO.SubscriberMapperID = BAFFEC.MapperID    
INNER JOIN #tDTP303 tmp    
 ON DO.PersonsID   = tmp.PersonsID    
WHERE BAFFEC.mapJobsID    = @intJobsID     
 AND BAFFEC.ProductsID    = '1'    
 AND DO.DTP01_Date_Time_Qualifier = '303'    
 AND DO.mapSegmentID     = 14    
 AND DO.IncludeInFile    = 1    
    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1    
    
DROP TABLE #tDTP303    
    
    
    
-- 348 Benefit Begin     
--  (The greater of the CY PlanYearStartDate, CoverageBeginDate and the CoverageChangeDate for Subscriber and all dependents.     
--  E.g. if dependent A’s CoverageBeginDate is greatest date of all the dates for Subscriber and other dependents, then populate     
--  dependent A’s CoverageBeginDate for all members for this element.)    
    
SET @varLogMsg = '834 Pre TC - Loop 2300 Update DTP348 - Create TEMP Table'    
    
create table #tDTP348    
(    
 mapJobsID int,    
    PersonsID int,    
 DTP01_Date_Time_Qualifier varchar(30),     
 mapSegmentID int,    
 IncludeInFile tinyint,     
 DTP03_Date_Time_Period varchar(35)    
     
)    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1    
    
SET @varLogMsg = '834 Pre TC - Loop 2300 Update DTP348 - Populate TEMP Table'    
    
INSERT INTO #tDTP348 (mapJobsID, PersonsID, DTP01_Date_Time_Qualifier, mapSegmentID, IncludeInFile, DTP03_Date_Time_Period)    
SELECT mapJobsID, PersonsID, DTP01_Date_Time_Qualifier, mapSegmentID, IncludeInFile, max(DTP03_Date_Time_Period)    
FROM  DataOut834DTP    
GROUP BY mapJobsID, PersonsID, DTP01_Date_Time_Qualifier, mapSegmentID, IncludeInFile    
HAVING mapJobsID     = @intJobsID    
 AND DTP01_Date_Time_Qualifier = '348'    
 AND mapSegmentID    = 48    
 AND IncludeInFile    = 1    
     
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1    
    
    
SET @varLogMsg = '834 Pre TC - Loop 2300 Update DTP348 - Update DTP03_Date_Time_Period'    
    
    
UPDATE  DO    
SET  DO.DTP03_Date_Time_Period = tmp.DTP03_Date_Time_Period    
FROM DataOut834DTP DO    
INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC     
 ON DO.mapJobsID   = BAFFEC.mapJobsID    
 AND DO.SubscriberMapperID = BAFFEC.MapperID    
INNER JOIN #tDTP348 tmp    
 ON DO.PersonsID   = tmp.PersonsID    
WHERE BAFFEC.mapJobsID    = @intJobsID     
 AND BAFFEC.ProductsID    = '1'    
 AND DO.DTP01_Date_Time_Qualifier = '348'    
 AND DO.mapSegmentID     = 48    
 AND DO.IncludeInFile    = 1    
    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1    
    
DROP TABLE #tDTP348    
    
    
    
-- "If PCP code is equal to or less than 1, then do not send LX loop."    
SET @varLogMsg = '834 Pre TC - Loop 2310 - Exclude LX Section'    
    
UPDATE LX    
SET  IncludeInFile = 97    
FROM  DataOut834LX LX    
JOIN  DataOut834NM1 NM1    
 ON  LX.mapJobsID = NM1.mapJobsID     
 AND LX.MapperID  = NM1.MapperID    
WHERE  NM1.mapJobsID     = @intJobsID    
 AND NM1.mapSegmentID    = 53    
 AND RTRIM(LTRIM(NM1.NM109_ID_Code)) <= '1'    
 AND LX.IncludeInFile    = 1    
    
UPDATE NM1    
SET  IncludeInFile = 97    
FROM  DataOut834LX LX    
JOIN  DataOut834NM1 NM1    
 ON LX.mapJobsID = NM1.mapJobsID     
 AND LX.MapperID  = NM1.MapperID    
WHERE  NM1.mapJobsID     = @intJobsID    
 AND NM1.mapSegmentID    = 53    
 AND RTRIM(LTRIM(NM1.NM109_ID_Code)) <= '1'    
 AND NM1.IncludeInFile    = 1     
    
    
     
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1    
    
    
-- 2300-HD04 Plan Coverage Description    
SET @varLogMsg = '834 Pre TC - Loop 2300 Update HD04 - Update HD04_Plan_Cvrg_Description'    
    
UPDATE DO    
SET  HD04_Plan_Cvrg_Description = car.HD04PlanCode    
FROM  DataOut834HD DO      
INNER JOIN DataOutSingleBAFFEmployees BAFFEM      
 ON BAFFEM.mapJobsID = DO.mapJobsID      
 AND BAFFEM.PersonsID = DO.PersonsID    
INNER JOIN carEuroC04PlanCodeMapping car    
 ON car.OrgField5Value  = BAFFEM.OrgField5    
 AND car.State    = BAFFEM.State    
 AND car.OptionCode   = DO.HD04_Plan_Cvrg_Description    
 AND ((car.CoverageLevelID = DO.CoverageLevelBaffCode AND car.CoverageLevelID IS NOT NULL) OR (car.CoverageLevelID IS NULL))    
WHERE  DO.mapJobsID   = @intJobsID      
AND  DO.mapSegmentID  = 47      
    
    
    
    
    
    
    
    
    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1    
    
    
SET @varLogMsg = '834 Pre Track Changes Job Logic'    
    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg    
    
/*************************************************************************    
 834 Track Changes    
*************************************************************************/    
SET @varLogMsg = '834 Track Changes'     
    
EXEC sp_TrackChanges_834_Standard @intEmployersID, @intJobsID, @intTestMode, @intLogLoadID, @intAuditMode    
    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg         
    
    
/*************************************************************************    
 Post track changes Job Logic     
 (NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)    
*************************************************************************/    
/*    
SET @varLogMsg = '834 Pre Track Changes Job Logic'    
    
    
    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg    
*/    
    
    
/************************    
 SE    
************************/    
SET @varLogMsg = '834 Trailer Records'    
    
EXEC sp_834_InsertSE @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,     
      @varSE02  = @varStID,     
      @numIsaRecordID = @numIsaRecordID,     
      @numGsRecordID  = @numGsRecordID,     
      @numStRecordID  = @numStRecordID,     
      @numParentRecordID = @numStRecordID--@numGsRecordID    
    
    
     
    
/************************    
 GE    
************************/    
EXEC sp_834_InsertGE @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,     
      @varGE02  = @varGsID,     
      @numIsaRecordID = @numIsaRecordID,     
      @numGsRecordID  = @numGsRecordID,     
      @numParentRecordID = @numGsRecordID--@numIsaRecordID    
    
    
    
/************************    
 IEA    
************************/    
EXEC sp_834_InsertIEA @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,    
      @varIEA02 = @varIsaID,    
      @numIsaRecordID = @numIsaRecordID    
    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg     
    
    
/************************    
Update the RecordID's (ParentRecordID)    
************************/    
SET @varLogMsg = '834 Update Linked RecordIDs'    
    
EXEC sp_834_Update_Linked_RecordID @intEmployersID,     
         @intJobsID,     
         8 --8 is the INS Loop    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg      
    
    
/************************    
Update the Count for SE    
************************/    
SET @varLogMsg = '834 Update Count for SE'    
         
EXEC sp_834_UpdateCountForSE  @intEmployersID,     
         @intJobsID    
    
    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg     
    
RETURN 
    
    
      
END TRY      
      
BEGIN CATCH      
    
      --Get the SP Name      
   SELECT @varSPName = OBJECT_NAME(@@PROCID)      
      
   -- Store the Error Message in the var      
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)      
         
   --This will Raise the Error with the SP Name :: Error Message Set Above      
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
         
   /*************************************************************************      
    Log Error and Conclude Job Logging to mapDataProcessorMonitor      
   *************************************************************************/      
   EXEC sp_dp_LogDataProcessorState @intJobSID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0      
         
         
   RAISERROR(@varMessage, 16, 1)      
    
END CATCH

go
dba.stagetodbo
go
