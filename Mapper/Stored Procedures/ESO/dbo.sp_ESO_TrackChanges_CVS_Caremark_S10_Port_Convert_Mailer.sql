CREATE PROCEDURE stage.sp_ESO_TrackChanges_CVS_Caremark_S10_Port_Convert_Mailer  
        (    
          @intEmployersID  as int,     
          @intJobsID    as int,    
          @intLogLoadID  as int,    
          @intTestMode  as int,    
          @intAuditMode  as int,    
          @intTrackChanges  as int    
        )    
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will run Job ESO track change logic for the   
   CVS/Caremark S10 Port / Convert file  
  
Inputs  :   EmployersID  
   JobID  
   LoadLogID  
   TestMode  
   AuditMode  
   TrackChanges  
    
Returns :   None  
  
Authors : Richard W Collins  08/14/2009 TD#3556 (BAEDI) and ITG #111250  
  
History: Bobby Viall    09/24/2009 TD#3603 (BAEDI) - Update for LOA events  
  
   Gopala     10/27/2009 TD#3649 (BAEDI) - Added logic to error active employees with class<>29  
     
   Gopala     01/29/2010 TD#3744 (BAEDI) - Corrected eePersonStatusID for Death Status  
     
   Gopala     03/17/2010 TD#3795 (BAEDI) - Added additional ineligible classes  
     
   Bobby Viall    11/15/2010 QC #108365 (Business_Applications_qc) - Corrected 'Update EmployeeBasicLIFELossofCoverageDate'  
              logic by changing the [eePersonStatusID] criteria from 3 to 2  
  
   G Finn     01/13/2011 QC #113627 - Added additional ineligible classes  
Notes:    
  
Sample:  
  
DECLARE @intEmployersID  int  
DECLARE @intJobsID   int  
DECLARE @intLogLoadID  int  
DECLARE @intTestMode  int  
DECLARE @intAuditMode  int  
DECLARE @intTrackChanges int  
  
SET  @intEmployersID  = 131  
SET  @intJobsID    = 1331  
SET  @intLogLoadID   = -1  
SET  @intTestMode   = 1  
SET  @intAuditMode  = 0  
SET  @intTrackChanges = 0  
  
  
EXEC  [dbo].[sp_ESO_TrackChanges_CVS_Caremark_S10_Port_Convert_Mailer] @intEmployersID,   
                   @intJobsID,  
                   @intLogLoadID,  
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
/*  
 DECLARE @intEmployersID  int  
 DECLARE @intJobsID   int  
 DECLARE @intLogLoadID  int  
 DECLARE @intTestMode  int  
 DECLARE @intAuditMode  int  
 DECLARE @intTrackChanges int  
  
 SET  @intEmployersID  = 131  
 SET  @intJobsID    = 1331  
 SET  @intLogLoadID   = -1  
 SET  @intTestMode   = 1  
 SET  @intAuditMode  = 0  
 SET  @intTrackChanges = 0  
*/  
  
  
SET NOCOUNT ON  
  
SET @varStoredProc = 'sp_ESO_TrackChanges_CVS_Caremark_S10_Port_Convert_Mailer'  
  
/********************************************************************************************  
  
 Termination Date Logic  
     
********************************************************************************************/   
  
 /*************************************************************************  
  Update EmployeeBasicLIFELossofCoverageDate   
 *************************************************************************/    
 SET @varLogMsg = 'Update EmployeeBasicLIFELossofCoverageDate'   
--TD#3649  
 UPDATE DO  
 SET  EmployeeBasicLIFELossofCoverageDate =  PC.[CoverageEndDate],  
   TerminationDate = CASE P.[eePersonStatusID]  
         WHEN 1 THEN P.[TerminationDate]  
         WHEN 3.THEN P.[RetirementDate]  
         ELSE PC.[CoverageEndDate]  
         END  
 FROM DataOutESO AS DO  
   INNER JOIN ArchiveDataOutESO ADO  
    ON ADO.[mapJobsID]    = DO.[mapJobsID]  
    AND ADO.[PersonsID]    = DO.[PersonsID]  
   INNER JOIN Persons66 P  
    ON P.[mapJobsID]    = DO.[mapJobsID]  
    AND P.[PersonsID]    = DO.[PersonsID]  
   INNER JOIN PersonCoverageCampus AS PC  
    ON DO.[mapJobsID]     =  PC.[mapJobsID]  
    AND DO.[PersonsID]    =  PC.[PersonsID]  
   INNER JOIN camProducts   AS PROD   
    ON PROD.[EmployersID]   = PC.[EmployersID]  
    AND PROD.[ProductsID]   = PC.[ProductsID]  
    AND PROD.[EmployerKey]   = '13'  
   INNER JOIN camOptions   AS OPT  
    ON OPT.[OptionsID]    = PC.[OptionsID]  
    AND OPT.[OptOutFlag]    = 0  
 WHERE DO.[mapJobsID]    = @intJobsID  
 AND  P.[eePersonStatusID]  != 2  -- Do not set end date for death event  
 AND  DO.[ActionFlag]   = 'T'  
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  
  
  
/********************************************************************************************  
  
   END Termination Date Logic  
     
********************************************************************************************/   
  
  
  
/********************************************************************************************  
  
   Custom Error Logic  
     
********************************************************************************************/   
  
 /*************************************************************************  
   Error Records for Death Event  
 *************************************************************************/  
   
 SET @varLogMsg = 'Remove Death Records'  
   
 UPDATE DO  
 SET  ErrorFlag =  '1'  
 FROM DataOutESO AS DO  
   INNER JOIN ArchiveDataOutESO ADO  
    ON ADO.[mapJobsID]    = DO.[mapJobsID]  
    AND ADO.[PersonsID]    = DO.[PersonsID]  
   INNER JOIN Persons66 P  
    ON P.[mapJobsID]    = DO.[mapJobsID]  
    AND P.[PersonsID]    = DO.[PersonsID]  
 WHERE DO.[mapJobsID]  = @intJobsID  
 AND  P.[eePersonStatusID]  = 2 --TD #3744  
 AND  DO.[ActionFlag] = 'T'      
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR   
    
 /*************************************************************************  
   Error Records for eePersonStatusID = 14  
 *************************************************************************/  
-- added per TD#3649    
SET @varLogMsg = 'Error #96 - Error eePersonStatusID = 14'  
  
UPDATE DO  
SET  ErrorFlag = '96'  
FROM DataOutESO DO  
   INNER JOIN Persons66 P               
    ON P.[mapJobsID]    = DO.[mapJobsID]       
    AND P.[PersonsID]    = DO.[PersonsID]   
    AND P.[eePersonStatusID]   = 14  
--    AND P.[eeClassID]    <>  29  
    AND P.[eeClassID]    NOT IN (29, 31, 77, 79, 5, 11,2,30)  --QC #3795    --QC #113627  
WHERE DO.[mapJobsID]        = @intJobsID  
AND  DO.[ErrorFlag]        IS NULL  
AND  DO.[ActionFlag]        = 'T'  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR   
  
    
/********************************************************************************************  
  
   END Custom Error Logic  
     
********************************************************************************************/   
    
    
  
  
/********************************************************************************************  
  
   Port Convert Elimination Logic  
     
********************************************************************************************/   
  
    
SET @varLogMsg = 'Error #99 - Error records sent previously'  
  
UPDATE DO  
SET  ErrorFlag = '99'  
FROM DataOutESO DO  
  INNER JOIN ArchiveDataOutESO ADO  
   ON  DO.[mapJobsID]     = ADO.[mapJobsID]  
   AND DO.[PersonsID]     = ADO.[PersonsID]  
   AND DO.[ActionFlag]    = ADO.[ActionFlag]  
   AND DO.[ActionFlag]    = 'T'  
   AND ISNull(ADO.[ErrorFlag],'0') <> '97'  
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ErrorFlag] IS NULL  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
  
  
  
DECLARE @intSendNoTermsPastXDays as int  
   
EXEC sp_mapGetDBRegValue @intEmployersID,   
       @intJobsID,   
       'ESO_PC_SendNoTermsPastXDays',  
       @vcRegValue OUTPUT  
  
IF(ISNULL(@vcRegValue,'') != '')  
BEGIN  
  
 -- check to see that registry key is numeric  
 IF(ISNumeric(@vcRegValue) = 1)  
 BEGIN  
  
 SET @intSendNoTermsPastXDays = CAST(@vcRegValue as int)  
  
 -- SET @varLogMsg = 'Error #98 - Error records sent too many days in the past - Excluding LOA/STD'  
 SET @varLogMsg = 'Error #98 - Error records sent too many days in the past'  -- changed per TD#3603  
  
 UPDATE DO  
 SET  ErrorFlag = '98'  
 FROM DataOutESO DO  
 --  INNER JOIN Persons66 P             -- removed per TD#3603  
 --   ON P.[mapJobsID]    = DO.[mapJobsID]     -- removed per TD#3603  
 --   AND P.[PersonsID]    = DO.[PersonsID]     -- removed per TD#3603  
 WHERE DO.[mapJobsID] = @intJobsID  
 AND  DO.[ErrorFlag] IS NULL  
 AND  DO.[ActionFlag] = 'T'  
 -- AND  P.[eePersonStatusID] NOT IN (4,17)         -- removed per TD#3603  
 AND  DateDiff(d,CAST(DO.[EmployeeBasicLIFELossofCoverageDate] as datetime),getdate()) > @intSendNoTermsPastXDays  
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
 END  
  
END    
  
  
-- added per TD#3603    
SET @varLogMsg = 'Error #97 - Error null CoverageEndDate'  
  
UPDATE DO  
SET  ErrorFlag = '97'  
FROM DataOutESO DO  
WHERE DO.[mapJobsID]        = @intJobsID  
AND  DO.[EmployeeBasicLIFELossofCoverageDate] IS NULL  
AND  DO.[ErrorFlag]        IS NULL  
AND  DO.[ActionFlag]        = 'T'  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR   
  
  
/********************************************************************************************  
  
   END Port Convert Elimination Logic  
     
********************************************************************************************/   
  
  
  
/*************************************************************************  
BUSINESS RULES - ESO Formatting  
*************************************************************************/  
SET @varLogMsg = 'Business Rules - ESO Master Formatting Complete - Post Track Changes'  
  
EXEC sp_br_ESO_MasterFormatting  @intEmployersID, @intJobsID, @intLogLoadID  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
  
SET NOCOUNT OFF  
  
RETURN  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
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
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
