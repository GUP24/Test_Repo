CREATE PROCEDURE stage.sp_JobLogic_Plane_Halifax_C01_834_EyeMed  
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
Purpose : This Proc will run Job specific logic for the 834 data feed from Halifax  
  to EyeMed Vision for Plane.Biz  
  
Inputs  :   EmployersID  
   JobID  
   LoadLogID  
   TestMode  
   AuditMode  
   TrackChanges  
    
Returns :   None  
  
Authors : Gopala     10/21/2013  
  
History:   
  
Notes:    
  
Sample:  
  
DECLARE @intEmployersID  int  
DECLARE @intJobsID  int  
DECLARE @intLogLoadID  int  
DECLARE @intTestMode  int  
DECLARE @intAuditMode  int  
DECLARE @intTrackChanges int  
  
SET  @intEmployersID  = 10021  
SET  @intJobsID    = 3158  
SET  @intLogLoadID   = -1  
SET  @intTestMode   = 1  
SET  @intAuditMode  = 0  
SET  @intTrackChanges = 0  
  
EXEC  [dbo].[sp_JobLogic_Plane_Halifax_C01_834_EyeMed] @intEmployersID,   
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
  
 SET  @intEmployersID  = 10021  
 SET  @intJobsID    = 3158  
 SET  @intLogLoadID   = -1  
 SET  @intTestMode   = 1  
 SET  @intAuditMode  = 1  
 SET  @intTrackChanges = 0  
*/  
  
  
SET NOCOUNT ON  
  
SET @intFileLoadLogID = @intLogLoadID  
  
SET @varStoredProc = 'sp_JobLogic_Plane_Halifax_C01_834_EyeMed'  
  
SET @varLogMsg = 'sp_834_GetInterchangeCtrlNumber'   
  
EXEC sp_834_GetInterchangeCtrlNumber  @intEmployersID,   
          @intJobsID,   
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
  
EXEC @numIsaRecordID = sp_834_InsertISA @intEmployersID, @intJobsID, @intLogLoadID, 0, --@intTestMode,   
          @varISA01 = '00',   
          @varISA02 = '          ',   
          @varISA03 = '00',   
          @varISA04 = '          ',   
          @varISA05 = '30',   
          @varISA06 = '59-3222299',   
          @varISA07 = '30',   
          @varISA08 = '311656473',   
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
          @varGS02 = '59-3222299',   
          @varGS03 = '311656473',   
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
   
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
  
EXEC sp_dp_LogDataProcessorState   @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg    
  
  
/*********************  
 BGN  
*********************/  
/*  
SET @varLogMsg = '834 Transaction Set Policy'   
  
EXEC sp_834_InsertREF_TransactionSetPolicyNumber @intEmployersID, @intJobsID,   
             @intLogLoadID, @intTestMode,   
             @varREF02 = '000000000000PM056110001',   
             @numIsaRecordID = @numIsaRecordID,   
             @numGsRecordID = @numGsRecordID,   
             @numStRecordID = @numStRecordID,   
             @numParentRecordID = @numStRecordID        
  
         
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
   
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg          
*/  
               
/******************  
 DTP - File Effective Date  
******************/  
SET @varLogMsg = '834 File Effective Date'  
  
DECLARE @varCurrentDate DateTime  
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)  
  
EXEC sp_834_InsertDTP_FileEffectiveDate  @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,  
           @varDTP01  = '007',  
           -- @varDTP03  = '20000101',  
           @varDTP03  = @varCurrentDate,  
           @numIsaRecordID  = @numIsaRecordID,   
           @numGsRecordID   = @numGsRecordID,   
           @numStRecordID   = @numStRecordID,   
           @numParentRecordID  = @numStRecordID  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg         
  
  
/*******************  
 1000 A - Sponsor Name  
*******************/  
SET @varLogMsg = '834 Loop 1000 Mapping'  
  
EXEC sp_834_InsertN1_1000A_SponsorName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
          'P5',    --@varN101,   
          'Halifax',   --@varN102,   
          'FI',    --@varN103,   
          '59-3222299',   --@varN104,   
          @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
   
           
/*******************  
 1000 B - Payer Name  
*******************/  
EXEC sp_834_InsertN1_1000B_PayerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
          'IN',    --@varN101,   
          'EyeMed Vision Care', --@varN102,   
          'FI',   --@varN103,   
          '311656473',  --@varN104,   
          @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
       
  
/*******************  
 1000 C - TPA / Broker Name  
*******************/  
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
              'TV',   --@varN101,   
              'UNUM Plane.Biz', --@varN102,   
              'FI',   --@varN103,   
              '010278678',  --@varN104,   
              @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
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
  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  
  
  
/*************************************************************************  
  834 Conversions  
*************************************************************************/  
SET @varLogMsg = '834 Conversions for Job'  
  
EXEC sp_834_Conversion  @intJobsID  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  
  
  
/*************************************************************************  
 834 Field Conversions  
*************************************************************************/  
SET @varLogMsg = '834 Field Conversions'  
  
EXEC sp_834_FieldConversion @intEmployersID, @intJobsID  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  
  
/*************************************************************************      
 Pre track changes Job Logic  (normally all custom logic done HERE)      
*************************************************************************/      
      
SET @varLogMsg = '834 Pre Track Changes Job Logic'      
      
DECLARE @intPbBeforeElections  int        
        
EXEC sp_mapGetDBRegValue          
    @intEmployersID,         
    @intJobsID,         
    'pbBeforeElections',           
    @intPbBeforeElections OUTPUT        
        
IF(ISNULL(@intPbBeforeElections,'') = '1')        
BEGIN        
  UPDATE  DTP348        
  SET  DTP03_Date_Time_Period    = '20140101'        
  FROM DataOut834DTP DTP348        
  WHERE DTP348.mapJobsID     = @intJobsID        
  AND  DTP348.DTP01_Date_Time_Qualifier = '348'        
  AND  DTP348.IncludeInFile    = 1      
   
 UPDATE  DTP349  
 SET  DTP03_Date_Time_Period    = '20141231'  
 FROM DataOut834DTP DTP349  
 WHERE DTP349.mapJobsID     = @intJobsID  
 AND  DTP349.DTP01_Date_Time_Qualifier = '349'  
 AND  DTP349.IncludeInFile    = 1  
 AND  DTP349.OptionBAFFCode    = '99'  
END        
  
ELSE         
  
BEGIN        
  UPDATE  DTP348        
  SET  DTP03_Date_Time_Period    = '20150101'        
  FROM DataOut834DTP DTP348        
  WHERE DTP348.mapJobsID     = @intJobsID        
  AND  DTP348.DTP01_Date_Time_Qualifier = '348'        
  AND  DTP348.IncludeInFile    = 1      
       AND  DTP348.OptionBAFFCode  <> '99'  
    
  UPDATE  DTP348        
  SET  DTP03_Date_Time_Period    = '20140101'        
  FROM DataOut834DTP DTP348        
  WHERE DTP348.mapJobsID     = @intJobsID        
  AND  DTP348.DTP01_Date_Time_Qualifier = '348'        
  AND  DTP348.IncludeInFile    = 1      
       AND  DTP348.OptionBAFFCode  = '99'  
  
 UPDATE  DTP349  
 SET  DTP03_Date_Time_Period    = '20141231'  
 FROM DataOut834DTP DTP349  
 WHERE DTP349.mapJobsID     = @intJobsID  
 AND  DTP349.DTP01_Date_Time_Qualifier = '349'  
 AND  DTP349.IncludeInFile    = 1  
 AND  DTP349.OptionBAFFCode    = '99'  
  
END        
  
  
/************************  
HD05 logic   
*************************/  
  
/*  
  UPDATE  HD        
  SET  HD05_Coverage_Level_Code    =   
    CASE   
     WHEN BAFFEC.CoverageLevelsID = '2' AND BAFFDE.DependentRelationID = '2' THEN 'ESP'  
     WHEN BAFFEC.CoverageLevelsID = '3' AND BAFFDE.DependentRelationID = '1' THEN 'ECH'  
     WHEN BAFFEC.CoverageLevelsID = '4' THEN 'FAM'  
     ELSE 'EMP'  
    END  
  FROM DataOut834HD HD    
    INNER JOIN DataOutSingleBAFFEmployees BAFFEM      
     ON  HD.[mapJobsID] = BAFFEM.[mapJobsID]      
     AND HD.[PersonsID] = BAFFEM.[PersonsID]      
   INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC     
    ON BAFFEM.mapJobsID = BAFFEC.mapJobsID    
    AND BAFFEM.MapperID = BAFFEC.MapperID    
    AND BAFFEC.ProductsID = '7'  
   INNER JOIN DataOutSingleBAFFDependents BAFFDE       
    ON BAFFEM.mapJobsID = BAFFDE.mapJobsID    
    AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID    
   INNER JOIN DataOutSingleBAFFDependentCoverage BAFFDC    
    ON BAFFDE.mapJobsID = BAFFDC.mapJobsID    
    AND BAFFDE.MapperID = BAFFDC.MapperID    
    AND BAFFDC.ProductsID = '7'   
  WHERE HD.mapJobsID     = @intJobsID        
  AND   HD.IncludeInFile    = 1      
*/  
  
/*************************************************************************  
 834 Track Changes  
*************************************************************************/  
SET @varLogMsg = '834 Track Changes'   
  
EXEC sp_TrackChanges_834_Standard @intEmployersID, @intJobsID, @intTestMode, @intLogLoadID, @intAuditMode  
       
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg       
  
  
/*************************************************************************  
 Post track changes Job Logic   
 (NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)  
*************************************************************************/  
  
SET @varLogMsg = '834 Post Track Changes Job Logic'  
  
  
/*  
 ** Error out records that do not have an Archived coverage record **  
 ** meaning: these people did not have prior coverage **  
*/  
/*  
Update HD    
 Set IncludeInFile = 188  
From DataOut834HD HD    
     left join ArchiveDataOut834HD AHD on hd.mapJobsID = ahd.mapJobsID  
    and hd.PersonsID = ahd.PersonsID  
Where HD.mapJobsID = @intJobsID        
and ahd.PersonsID is null  
  
Update DMG    
 Set IncludeInFile = 188   
From DataOut834DMG DMG    
Inner Join DataOut834HD HD    
 On HD.mapJobsId = DMG.mapJobsId    
 And HD.PersonsID = DMG.PersonsID    
Where DMG.mapJobsID = @intJobsID    
 And DMG.IncludeInFile = 1    
  and hd.IncludeInFile = 188    
   
Update DTP    
 Set IncludeInFile = 188   
From DataOut834DTP DTP    
Inner Join DataOut834HD HD    
 On HD.mapJobsId = DTP.mapJobsId    
 And HD.PersonsID = DTP.PersonsID    
Where DTP.mapJobsID = @intJobsID    
 And DTP.IncludeInFile = 1    
 and hd.IncludeInFile = 188    
   
Update INS    
 Set IncludeInFile = 188  
From DataOut834INS INS    
Inner Join DataOut834HD HD    
 On HD.mapJobsId = INS.mapJobsId    
 And HD.PersonsID = INS.PersonsID    
Where INS.mapJobsID = @intJobsID    
 And INS.IncludeInFile = 1  
  and hd.IncludeInFile = 188    
   
Update N3    
 Set IncludeInFile = 188   
From DataOut834N3 N3    
Inner Join DataOut834HD HD    
 On HD.mapJobsId = N3.mapJobsId    
 And HD.PersonsID = N3.PersonsID    
Where N3.mapJobsID = @intJobsID    
 And N3.IncludeInFile = 1    
 and hd.IncludeInFile = 188    
    
Update N4    
 Set IncludeInFile = 188   
From DataOut834N4 N4    
Inner Join DataOut834HD HD    
 On HD.mapJobsId = N4.mapJobsId    
 And HD.PersonsID = N4.PersonsID    
Where N4.mapJobsID = @intJobsID    
 And N4.IncludeInFile = 1    
 and hd.IncludeInFile = 188    
    
Update NM1    
 Set IncludeInFile = 188   
From DataOut834NM1 NM1    
Inner Join DataOut834HD HD    
 On HD.mapJobsId = NM1.mapJobsId    
 And HD.PersonsID = NM1.PersonsID    
Where NM1.mapJobsID = @intJobsID    
 And NM1.IncludeInFile = 1    
 and hd.IncludeInFile = 188    
    
Update REF    
 Set IncludeInFile = 188    
From DataOut834REF REF    
Inner Join DataOut834HD HD    
 On HD.mapJobsId = REF.mapJobsId    
 And HD.PersonsID = REF.PersonsID    
Where REF.mapJobsID = @intJobsID    
 And REF.IncludeInFile = 1    
 and hd.IncludeInFile = 188    
   
*/   
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  
  
  
  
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
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
   
  
/************************  
 GE  
************************/  
EXEC sp_834_InsertGE @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
      @varGE02  = @varGsID,   
      @numIsaRecordID = @numIsaRecordID,   
      @numGsRecordID  = @numGsRecordID,   
      @numParentRecordID = @numGsRecordID--@numIsaRecordID  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
   
  
/************************  
 IEA  
************************/  
EXEC sp_834_InsertIEA @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,  
      @varIEA02 = @varIsaID,  
      @numIsaRecordID = @numIsaRecordID  
  
Update dataout834iea    
 Set ParentRecordId = @numIsaRecordID    
From dataout834iea    
where mapjobsid = @intJobsID    
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg   
  
  
/************************  
Update the RecordID's (ParentRecordID)  
************************/  
SET @varLogMsg = '834 Update Linked RecordIDs'  
  
EXEC sp_834_Update_Linked_RecordID @intEmployersID,   
         @intJobsID,   
         8 --8 is the INS Loop  
  
       
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg    
  
  
/************************  
Update the Count for SE  
************************/  
SET @varLogMsg = '834 Update Count for SE'  
       
EXEC sp_834_UpdateCountForSE  @intEmployersID,   
         @intJobsID  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg   
  
  
RETURN  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 10 THEN 'Error There was a Problem with ' + @varLogMsg  
   ELSE 'General Error at ' + Cast(@intError as varchar)  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
