CREATE PROCEDURE stage.sp_TCS_JobLogic_Huntington_Ingalls_L01_LTD_Extract  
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
Purpose : This Proc will run job-specific logic for the Huntington  
   Ingalls L01  
  
Inputs  :   ClientID  
   JobID  
   TestMode  
   AuditMode  
   TrackChanges  
    
Returns :   None  
  
Authors : Jeremy Gannaway   02/24/2010  
  
History:   
  
Notes:    
  
*******************************************************************/  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
  
DECLARE @varStoredProc   varchar(200)  
DECLARE @varLogMsg    varchar(500)  
  
DECLARE @vcRegValue    varchar(255)    
DECLARE @intArchiveLoadLogID int  
  
DECLARE @key     varchar(30)  
  
/*  
 DECLARE @intClientID  int  
 DECLARE @intJobID   int  
 DECLARE @intJobRunLogID  int  
 DECLARE @intTestMode  int  
 DECLARE @intAuditMode  int  
 DECLARE @intTrackChanges int  
  
 SET  @intClientID  = 20028  
 SET  @intJobID    = 1492  
 SET  @intJobRunLogID  = -1  
 SET  @intTestMode   = 1  
 SET  @intAuditMode  = 0  
 SET  @intTrackChanges = 0  
*/  
  
  
SET @varStoredProc = 'sp_TCS_JobLogic_Huntington_Ingalls_L01_LTD_Extract'   
  
/******************************************************************  
  Get Reporting Period Dates  
*******************************************************************/  
   
SET @varLogMsg = 'Get Reporting Period Dates'   
  
SET @vcRegValue = NULL  
  
DECLARE @ReportingStartDate DATETIME  
DECLARE @ReportingEndDate DATETIME  
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'BASPeriodWeeksAgo',  
       @vcRegValue OUTPUT  
         
IF (@vcRegValue IS NULL)  
BEGIN  
 SET @ReportingStartDate = DATEADD(dd, -1, ((DATEADD(WEEK, DATEDIFF(WEEK, 0, CURRENT_TIMESTAMP) - 1,0))))   
END  
ELSE  
BEGIN  
 DECLARE @intTmp int  
 SET @intTmp = @vcRegValue  
   
 SET @ReportingStartDate = DATEADD(dd, -1, ((DATEADD(WEEK, DATEDIFF(WEEK, 0, CURRENT_TIMESTAMP) - @intTmp,0))))   
END  
  
SET @ReportingEndDate = DATEADD(dd, 7, @ReportingStartDate)  
SET @ReportingEndDate = DATEADD(ms, -2, @ReportingEndDate)  
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END   
   
/******************************************************************  
  Header Record Mapping  
*******************************************************************/  
   
SET @varLogMsg = 'Header Record Mapping'  
  
SELECT @key = convert(varchar, getdate(), 121)  
  
SELECT @key = REPLACE(@key, '-','')  
SELECT @key = REPLACE(@key, ' ','')  
SELECT @key = REPLACE(@key, ':','')  
SELECT @key = REPLACE(@key, '.','')  
  
INSERT INTO DataIOGeneric  
  ([mapJobID]  
  ,[mapJobRunLogID]  
  ,[mapDirectionFlag]  
  ,[mapSystemID]  
  ,[mapClientID]  
  ,[mapRecordType]  
  ,[mapActionCode]  
  ,[mapErrorCode]  
    
  ,[KeyField1]  
  ,[KeyField2]  
  ,[KeyField3]  
  ,[Field1]  
  ,[Field2]  
  ,[Field3]  
  ,[Field4]  
  ,[Field5])  
SELECT DISTINCT  
   @intJobID           -- [mapJobID]  
  ,@intJobRunLogID         -- [mapJobRunLogID]  
  ,0             -- [mapDirectionFlag]  
  ,@intSystemID          -- [mapSystemID]  
  ,@intClientID          -- [mapClientID]  
  ,'HD'            -- [mapRecordType]  
  ,NULL            -- [mapActionCode]  
  ,NULL            -- [mapErrorCode]  
    
  ,@key            -- KeyField1 (SubscriberID)  
  ,@key            -- KeyField2 (ClaimID)  
  ,@key            -- KeyField3 (ClaimPaymentID)  
 ,'H'            -- RECORD_TYPE  
  ,REPLACE(CONVERT(varchar, GetDate(), 101), '/', '') -- CREATE_DATE  
  ,REPLACE(CONVERT(varchar, DATEADD(d, -6, @ReportingEndDate), 101), '/', '') -- REPORTING_BEGIN_DATE  
  ,REPLACE(CONVERT(varchar, @ReportingEndDate, 101), '/', '') -- REPORTING_END_DATE  
  ,NULL            -- FILLER  
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END   
  
/******************************************************************  
  Detail Record Mapping  
*******************************************************************/  
   
SET @varLogMsg = 'Detail Record Mapping'   
  
INSERT INTO DataIOGeneric  
  ([mapJobID]  
  ,[mapJobRunLogID]  
  ,[mapDirectionFlag]  
  ,[mapSystemID]  
  ,[mapClientID]  
  ,[mapRecordType]  
  ,[mapActionCode]  
  ,[mapErrorCode]  
    
  ,[KeyField1]  
  ,[KeyField2]  
  ,[KeyField3]  
  ,[Field1]  
  ,[Field2]  
  ,[Field3]  
  ,[Field4]  
  ,[Field5]  
  ,[Field6]  
  ,[Field7]  
  ,[Field8]  
  ,[Field9]  
  ,[Field10]  
  ,[Field11]  
  ,[Field12]  
  ,[Field13]  
  ,[Field14]  
  ,[Field15]  
  ,[Field16])  
SELECT DISTINCT  
   @intJobID           -- [mapJobID]  
  ,@intJobRunLogID         -- [mapJobRunLogID]  
  ,0             -- [mapDirectionFlag]  
  ,@intSystemID          -- [mapSystemID]  
  ,@intClientID          -- [mapClientID]  
  ,'DT'            -- [mapRecordType]  
  ,NULL            -- [mapActionCode]  
  ,NULL            -- [mapErrorCode]  
    
  ,IA.SubscriberID         -- KeyField1 (SubscriberID)  
  ,IA.ClaimID           -- KeyField2 (ClaimID)  
  ,IA.PolicyID          -- KeyField3 (PolicyID)  
  ,CASE            -- EMPLOYEE_SSN  
    WHEN LTRIM(RTRIM(ME.SSN)) = '' OR ME.SSN IS NULL THEN '000000000'  
    ELSE REPLACE(ME.SSN,'-','')  
  END  
  ,NULL            -- EMPLOYEE_ID  
  ,ME.NameLast          -- EMPLOYEE_LAST_NAME  
  ,ME.NameFirst          -- EMPLOYEE_FIRST_NAME  
  ,NULL            -- LAST_DAY_WORKED  
  ,NULL            -- DISABILITY_DATE  
  ,NULL            -- STATUS_DATE  
  ,NULL            -- STATUS  
  ,NULL            -- STATUS_REASON  
  ,NULL            -- LTD_BEGIN_DATE  
  ,NULL            -- FILLER_1  
  ,IA.PolicyID          -- POLICY_NUMBER  
  ,IA.DivisionID          -- DIVISION  
  ,NULL            -- PEG_CODE  
  ,NULL            -- CHOICE_CODE  
  ,NULL            -- FILLER_2  
FROM DataIOIndividualAgreement IA  
 INNER JOIN DataIOMember ME  
  ON IA.SubscriberID = ME.SubscriberID  
  AND IA.mapJobID = ME.mapJobID  
  AND IA.mapDirectionFlag = ME.mapDirectionFlag  
WHERE IA.mapJobID = @intJobID  
 AND IA.mapDirectionFlag = 0    
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END   
   
 /******************************************************************  
   EmployeeID Mapping  
 *******************************************************************/  
    
 SET @varLogMsg = 'EmployeeID Mapping'   
  
 UPDATE D  
 SET Field2 = CASE  
   WHEN CI.EmployeeID IS NULL OR LTRIM(RTRIM(CI.EmployeeID)) = '' THEN '00000000000000000000'  
   ELSE CI.EmployeeID  
  END  
 FROM DataIOGeneric D  
  INNER JOIN DataIOInsuredClaimInfo CI  
   ON D.KeyField1 = CI.SubscriberID  
   AND D.KeyField2 = CI.ClaimID  
   AND D.mapJobID = CI.mapJobID  
   AND D.mapDirectionFlag = CI.mapDirectionFlag  
 WHERE D.mapJobID = @intJobID  
  AND D.mapDirectionFlag = 0  
  AND D.mapRecordType = 'DT'  
  
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
 IF @@ERROR != 0     
  BEGIN    
   SET @intError = 1    
   GOTO ERRORHANDLER    
  END   
  
 /******************************************************************  
LastWorkDate and DisabilityBeginDate Mapping  
 *******************************************************************/  
    
 SET @varLogMsg = 'LastWorkDate and DisabilityBeginDate Mapping'  
  
 UPDATE D  
 SET Field5 = CASE  
   WHEN CI.LastWorkDate IS NULL THEN '00000000'   
   ELSE REPLACE(CONVERT(varchar, CI.LastWorkDate, 101), '/', '')  
  END,  
  Field6 = CASE  
   WHEN CI.DisabilityBeginDate IS NULL THEN '00000000'  
   ELSE REPLACE(CONVERT(varchar, CI.DisabilityBeginDate, 101), '/', '')  
  END  
 FROM DataIOGeneric D  
  INNER JOIN DataIOClaimantInfo CI  
   ON D.KeyField1 = CI.SubscriberID  
   AND D.KeyField2 = CI.ClaimID  
   AND D.mapJobID = CI.mapJobID  
   AND D.mapDirectionFlag = CI.mapDirectionFlag  
 WHERE D.mapJobID = @intJobID  
  AND D.mapDirectionFlag = 0  
  AND D.mapRecordType = 'DT'  
    
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
 IF @@ERROR != 0     
  BEGIN    
   SET @intError = 1    
   GOTO ERRORHANDLER    
  END   
  
 /******************************************************************  
   StatusDate, Status, and StatusReason Mapping  
 *******************************************************************/  
    
 SET @varLogMsg = 'StatusDate, Status, and StatusReason Mapping'   
  
 UPDATE D  
 SET Field7 = CASE   
   WHEN CS.ClaimStatusEventCode = 'CL' AND LTRIM(RTRIM(CS.ClaimStatusTypeCode)) = 'TERM' THEN REPLACE(CONVERT(varchar, CS.ClaimStatusEffectiveDate, 101), '/', '')  
   ELSE '00000000'  
  END,  
  Field8 = CASE   
     WHEN M.OCICurrentStatus = 'Open' THEN 'OP'  
     WHEN M.OCICurrentStatus = 'Closed' THEN 'CL'  
     END,  
  Field9 = M.OCIStatusReason  
 FROM DataIOGeneric D  
  INNER JOIN DataIOClaimStatus CS  
   ON D.KeyField1 = CS.SubscriberID  
   AND D.KeyField2 = CS.ClaimID  
   AND D.mapJobID = CS.mapJobID  
   AND D.mapDirectionFlag = CS.mapDirectionFlag  
  INNER JOIN carOCIBASClaimStatusMapping M  
   ON M.BASEventCode = CS.ClaimStatusEventCode  
   AND M.BASTypeCode = CS.ClaimStatusTypeCode  
   AND M.BASReasonCode = CS.ClaimStatusReasonCode  
 WHERE D.mapJobID = @intJobID  
  AND D.mapDirectionFlag = 0  
  AND D.mapRecordType = 'DT'  
    
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
 IF @@ERROR != 0     
  BEGIN    
   SET @intError = 1    
   GOTO ERRORHANDLER    
  END   
  
 /******************************************************************  
   LTDBeginDate Mapping  
 *******************************************************************/  
    
 SET @varLogMsg = 'LTDBeginDate Mapping'   
    
 UPDATE D  
 SET Field10 = CASE   
   WHEN LTD.UserEliminationPeriodEndDate IS NULL AND LTD.PlanEliminationPeriodEndDate IS NULL THEN '00000000'  
   WHEN LTD.UserEliminationPeriodEndDate IS NULL THEN REPLACE(CONVERT(varchar, DATEADD(d, 1, LTD.PlanEliminationPeriodEndDate), 101), '/', '')  
   ELSE REPLACE(CONVERT(varchar, DATEADD(d, 1, LTD.UserEliminationPeriodEndDate), 101), '/', '')  
  END  
 FROM DataIOGeneric D  
  INNER JOIN DataIOLTDClaimCoverage LTD  
   ON D.KeyField1 = LTD.SubscriberID  
   AND D.KeyField2 = LTD.ClaimID  
   AND D.mapJobID = LTD.mapJobID  
   AND D.mapDirectionFlag = LTD.mapDirectionFlag  
 WHERE D.mapJobID = @intJobID  
  AND D.mapDirectionFlag = 0  
  AND D.mapRecordType = 'DT'  
    
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
 IF @@ERROR != 0     
  BEGIN    
   SET @intError = 1    
   GOTO ERRORHANDLER    
  END   
  
 /******************************************************************  
   PEG and ChoiceID Mapping  
 *******************************************************************/  
    
 SET @varLogMsg = 'PEG and ChoiceID Mapping'   
     
 UPDATE D  
 SET Field14 = CASE   
   WHEN IP.EligibilityGroupLabelCode IS NULL OR LTRIM(RTRIM(IP.EligibilityGroupLabelCode)) = '' THEN '000'  
   ELSE IP.EligibilityGroupLabelCode  
  END,  
  Field15 = CASE   
   WHEN IP.ChoiceID IS NULL OR LTRIM(RTRIM(IP.ChoiceID)) = '' THEN '00'     
   ELSE REPLACE(STR(IP.ChoiceID, 2), ' ', '0')     
  END  
 FROM DataIOGeneric D  
  INNER JOIN DataIOIndividualPlan IP  
   ON D.KeyField1 = IP.SubscriberID  
   AND D.KeyField2 = IP.ClaimID  
   AND D.mapJobID = IP.mapJobID  
   AND D.mapDirectionFlag = IP.mapDirectionFlag  
 WHERE D.mapJobID = @intJobID  
  AND D.mapDirectionFlag = 0  
  AND D.mapRecordType = 'DT'  
    
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
 IF @@ERROR != 0     
  BEGIN    
   SET @intError = 1    
   GOTO ERRORHANDLER    
  END   
  
/******************************************************************  
  Trailer Record Mapping  
*******************************************************************/  
   
SET @varLogMsg = 'Trailer Record Mapping'   
  
DECLARE @DetailRecords int  
  
SELECT @DetailRecords = COUNT(*)  
FROM DataIOGeneric  
WHERE mapJobID = @intJobID  
 AND mapJobRunLogID = @intJobRunLogID  
 AND mapRecordType = 'DT'  
 AND mapErrorCode IS NULL  
 AND mapDirectionFlag = 0  
  
SET @key = convert(varchar, getdate(), 121)  
  
SELECT @key = REPLACE(@key, '-','')  
SELECT @key = REPLACE(@key, ' ','')  
SELECT @key = REPLACE(@key, ':','')  
SELECT @key = REPLACE(@key, '.','')  
  
INSERT INTO DataIOGeneric  
  ([mapJobID]  
  ,[mapJobRunLogID]  
  ,[mapDirectionFlag]  
  ,[mapSystemID]  
  ,[mapClientID]  
  ,[mapRecordType]  
  ,[mapActionCode]  
  ,[mapErrorCode]  
    
  ,[KeyField1]  
  ,[KeyField2]  
  ,[KeyField3]  
  ,[Field1]  
  ,[Field2]  
  ,[Field3])  
SELECT   @intJobID           -- [mapJobID]  
  ,@intJobRunLogID         -- [mapJobRunLogID]  
  ,0             -- [mapDirectionFlag]  
  ,@intSystemID          -- [mapSystemID]  
  ,@intClientID          -- [mapClientID]  
  ,'TR'            -- [mapRecordType]  
  ,NULL            -- [mapActionCode]  
  ,NULL            -- [mapErrorCode]  
    
  ,@key            -- [KeyField1]  
  ,@key            -- [KeyField2]  
  ,@key            -- [KeyField3]  
  ,'T'            -- RECORD TYPE  
  ,STR(@DetailRecords, 8)        -- DETAIL RECORD COUNT  
  ,NULL            -- FILLER  
    
     
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END        
   
RETURN  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varStoredProc = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'  
   ELSE 'General Error at ' + Cast(@intError as varchar)  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
