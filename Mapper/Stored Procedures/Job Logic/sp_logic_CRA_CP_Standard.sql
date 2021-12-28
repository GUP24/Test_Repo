--EXEC DBA.STAGETODBO                  
CREATE PROCEDURE stage.sp_logic_CRA_CP_Standard                  
      (                    
        @intClientID  int,          
        @intJobID    int,       
        @intJobQueueID int                 
      )                    
                  
                  
AS                  
                  
/******************************************************************                  
Purpose : This Proc will run logic for standard claims & payments                  
   files                  
                  
Inputs  :   ClientID                  
   JobID                  
   TestMode                  
   AuditMode                  
   TrackChanges                  
                    
Returns :   None                  
                  
Authors : Jeremy Gannaway   12/22/2010                    
                  
History: Jeremy Gannaway   05/07/2011                  
    - Added logic to compute ClaimValue                  
    - Added logic to compute Total Amount Paid                  
                  
  Gaye Corcoran    05/20/2011                
 - Added new CPPaymentsFrequency                 
              
Gaye Corcoran    05/26/2011                
 - Added new Component Code for Gross Benefit Amount (Payments)              
            
Gaye Corcoran    05/27/2011                
 - Added additional logging            
        
        
Gaye Corcoran    06/07/2011                
 - Changed Logic to compute COM Payments for Claim Value (as requested by Shawn)       
     
 Gaye Corcoran 02/19/2013    
     
 Changed Table names     
        
Notes:                    
                
                  
*******************************************************************/                  
                  
DECLARE @intError    int                  
DECLARE @varMessage    varchar(255)                  
DECLARE @varSPName    varchar(50)                  
                  
DECLARE @varStoredProc   varchar(200)                  
DECLARE @varLogMsg    varchar(500)                  
DECLARE @vcRegValue    varchar(255)                   
DECLARE @intPayFrequency  int                  
DECLARE @dtPayStart    datetime                  
DECLARE @dtPayEnd    datetime                  
DECLARE @runDate    datetime                  
DECLARE @historicFile   bit                  
/*                  
DECLARE @intClientID  int                  
DECLARE @intJobID   int                  
DECLARE @intJobQueueID  int                  
               
                  
SET  @intClientID  = 20024                  
SET  @intJobID    = 1482                  
SET  @intJobQueueID  = -1                  
               
                  
exec sp_logic_CRA_CP_Standard                
       @intClientID    ,                     
       @intJobID      ,                  
       @intJobQueueID  ,                  
                
*/                  
                  
                  
SET @varStoredProc = 'sp_logic_CRA_CP_Standard'                   
                  
/******************************************************************                  
  Set Run Date                  
*******************************************************************/                   
SET @varLogMsg = 'Set Run Date'                   
                  
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'JobRunDate',                  
       @vcRegValue OUTPUT                  
                         
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                  
BEGIN                  
 SET @runDate = GetDate()                  
END                  
ELSE                  
BEGIN                  
 SET @runDate = CONVERT(datetime, @vcRegValue)                  
END                  
             
SET @vcRegValue = NULL                  
                  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobQueueID, 0, @varSPName, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                      SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                  
                   
/******************************************************************                  
  Get History Flag                  
*******************************************************************/                   
SET @varLogMsg = 'Set Run Date'                   
                  
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'HistoricFile',                  
       @vcRegValue OUTPUT                  
                         
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)                  
BEGIN                  
 SET @historicFile = 0                  
END                  
ELSE                  
BEGIN                  
 IF(CONVERT(int, @vcRegValue) > 0)                  
  SET @historicFile = 1                  
 ELSE                  
  SET @historicFile = 0                  
END                  
                  
SET @vcRegValue = NULL                  
                  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobQueueID, 0, @varSPName, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                  
                  
/******************************************************************                  
  Get CPPaymentsFrequency Registry Value                  
*******************************************************************/                  
                   
SET @varLogMsg = 'Get CPPaymentsFrequency Registry Value'                   
                  
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'CPPaymentsFrequency',                  
       @vcRegValue OUTPUT                  
                         
IF (ISNUMERIC(@vcRegValue) = 1)                  
BEGIN                  
 SET @intPayFrequency = CONVERT(int, @vcRegValue)                  
                   
 IF (@intPayFrequency = 5) --Monthly                  
 BEGIN                  
  SET @dtPayStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate) - 1,0)                  
  SET @dtPayEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate),0)                  
  SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)                  
 END                  
 ELSE IF (@intPayFrequency = 7) --Quarterly                  
 BEGIN                  
  SET @dtPayStart = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @runDate) - 1,0)                  
  SET @dtPayEnd = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @runDate),0)                  
  SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)                  
 END                  
ELSE IF (@intPayFrequency = 10) --Semi Annual                
 BEGIN                  
  SET @dtPayStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate) - 6,0)                  
  SET @dtPayEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate),0)                  
  SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)                  
 END                  
 ELSE                  
 BEGIN                  
  SET @varLogMsg = 'Error - Expecting 5,7, or 10 as the value for the CPPaymentsFrequency Job Registry Key'                  
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobQueueID, 0, @varSPName, @varLogMsg                   
  RAISERROR(@varLogMsg, 16, 1)                  
  RETURN                  
 END                  
END                  
ELSE                  
BEGIN                  
 SET @varLogMsg = 'Error - Expecting numeric value for the CPPaymentsFrequency Job Registry Key'                  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobQueueID, 0, @varSPName, @varLogMsg                   
 RAISERROR(@varLogMsg, 16, 1)                  
 RETURN                  
END                  
                  
SET @vcRegValue = NULL                  
                  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                     
                  
/******************************************************************                  
  Claim Record Mapping                  
*******************************************************************/                  
                   
SET @varLogMsg = 'Claim Record Mapping - 1'                   
                  
INSERT INTO OUT_CRA_CP_Generic                  
  ([mapJobID]                  
  ,[mapJobQueueID]                  
         
              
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
  ,[Field14]            ,[Field15]                  
  ,[Field16]                  
  ,[Field17]                  
  ,[Field18]                  
  ,[Field19]                  
  ,[Field20]                  
  ,[Field21]                  
  ,[Field22]                  
  ,[Field23]                  
  ,[Field24]                  
  ,[Field25]                  
  ,[Field26]                  
  ,[Field27]                  
  ,[Field28]                  
  ,[Field29]                  
  ,[Field30]                  
  ,[Field31]                  
  ,[Field32]                  
  ,[Field33])                  
SELECT DISTINCT @intJobID         -- [mapJobID]                  
  ,@intJobQueueID         -- [mapJobQueueID]                  
            
  ,'CLM'            -- [mapRecordType]                  
  ,NULL            -- [mapActionCode]                  
  ,NULL            -- [mapErrorCode]                  
                    
  ,C.SubscriberID          -- [KeyField1]                  
  ,C.ClaimID           -- [KeyField2]                  
  ,IA.DivisionID          -- [KeyField3]                  
  ,CASE             -- Claimant Name                  
   WHEN LEN(RTRIM(ME.NameMiddle)) > 0 THEN RTRIM(ME.NameFirst) + ' ' + RTRIM(ME.NameMiddle) + ' ' + RTRIM(ME.NameLast)                   
   ELSE RTRIM(ME.NameFirst) + ' ' + RTRIM(ME.NameLast)                   
  END                  
  ,REPLACE(ME.SSN,'-','')        -- SSN                  
  ,IA.PolicyID          -- Policy Number                  
  ,IA.DivisionID          -- Division                  
  ,LEFT(ME.Zip, 5)         -- Zip                  
  ,CASE            -- Claim Number                     
   WHEN LEN(C.SourceSystemClaimID) > 9 THEN SUBSTRING(C.SourceSystemClaimID, 2, LEN(C.SourceSystemClaimID) - 1)                  
   ELSE REPLACE(STR(C.SourceSystemClaimID, 9), ' ','0')                  
  END                  
  ,CASE            -- Type of Benefit                  
   WHEN C.AdminAreaCode = 'SIL' THEN 'SILTD'                  
   WHEN C.AdminAreaCode = 'SIS' THEN 'SISTD'                  
   ELSE C.AdminAreaCode                  
  END                  
  ,NULL            -- Claim Value                  
  ,ME.GenderCode          -- Gender                  
  ,CONVERT(VARCHAR(10), ME.BirthDate, 101)   -- Date of Birth                  
  ,CONVERT(VARCHAR(10), CI.EmployeeHireDate, 101)  -- Date of Hire                  
  ,NULL            -- Customer Care Specialist                  
  ,CONVERT(VARCHAR(10), CLI.DisabilityBeginDate, 101) -- Disability Date                  
  ,CONVERT(VARCHAR(10), CLI.LastWorkDate, 101)  -- Date Last Worked                  
  ,CONVERT(VARCHAR(10), C.ClaimReceiveDate, 101)  -- Claim Received Date                  
  ,NULL          -- Last Payment Date                  
  ,M.OCICurrentStatus         -- Current Status                  
  ,NULL            -- Current Status Date                  
  ,M.OCIStatusReason         -- Status Reason                  
  ,NULL            -- Division - Name              
  ,CLI.PrimaryDiagnosisCode       -- ICD9 Code                  
  ,NULL            -- Commence Date                    
  ,CONVERT(VARCHAR(10), CLI.DisabilityCertifyEndDate, 101) -- Approved-thru Date                  
  ,CONVERT(VARCHAR(10), CLI.ClaimResolutionExpectedDate, 101)  -- Estimated Return to Work Date                  
  ,CLI.OccupationRelatedCode       -- Work Related                  
  ,CLI.WorkLevelCode         -- Work Type                  
  ,CONVERT(VARCHAR(10), CLI.FullTimeRTWDate, 101)  -- Date returned to work full duty                  
  ,CONVERT(VARCHAR(10), CLI.PartTimeRTWDate, 101)  -- Date returned to work modified duty                  
  ,ME.State           -- State of Residence                  
  ,NULL            -- Total Offsets                  
  ,NULL            -- SS Offsets                  
  ,'UNM'            -- Source                  
  ,NULL            -- Total Amount Paid                  
FROM TRANSFORM_CRA_CP_Claim C                  
 INNER JOIN TRANSFORM_CRA_CP_IndividualAgreement IA                  
  ON C.SubscriberID = IA.SubscriberID                  
  AND C.ClaimID = IA.ClaimID                  
  AND C.mapJobID = IA.mapJobID                   
 INNER JOIN TRANSFORM_CRA_CP_Member ME                  
  ON C.SubscriberID = ME.SubscriberID                  
  AND C.mapJobID = ME.mapJobID                  
 INNER JOIN TRANSFORM_CRA_CP_InsuredClaimInfo CI                  
  ON C.SubscriberID = CI.SubscriberID                  
  AND C.ClaimID = CI.ClaimID                  
  AND C.mapJobID = CI.mapJobID           INNER JOIN TRANSFORM_CRA_CP_ClaimantInfo CLI                  
  ON C.SubscriberID = CLI.SubscriberID                  
  AND C.ClaimID = CLI.ClaimID                  
  AND C.mapJobID = CLI.mapJobID                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimStatus CS                  
  ON C.SubscriberID = CS.SubscriberID                  
  AND C.ClaimID = CS.ClaimID                  
  AND C.mapJobID = CS.mapJobID                  
 INNER JOIN carOCIBASClaimStatusMapping M                  
  ON M.BASEventCode = CS.ClaimStatusEventCode                  
  AND M.BASTypeCode = CS.ClaimStatusTypeCode                  
  AND M.BASReasonCode = CS.ClaimStatusReasonCode                   
WHERE C.mapJobID = @intJobID                  
                    
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                         
                   
/******************************************************************                  
  Claim Record Mapping - 2 - Total Offsets                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Claim Record Mapping - 2 - Total Offsets'                   
                  
SELECT CPD.ClaimID, SUM(CPD.ComponentAmount) as Total INTO #TmpData1                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentDetail CPD                   
  ON D.KeyField1 = CPD.SubscriberID                  
  AND D.KeyField2 = CPD.ClaimID                  
  AND D.mapJobID = CPD.mapJobID                  
 INNER JOIN basComponentRefTable CRef                  
  ON CPD.ComponentCode = CRef.ComponentCode                  
  AND D.mapJobID = CRef.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
 AND CRef.ComponentCategoryCode = 'OFF'                  
 AND CPD.ComponentCode NOT IN ('ERPSS','ERFSS','PSS','FSS','SSR')       
GROUP BY CPD.ClaimID                  
                  
UPDATE D                  
SET Field30 = CONVERT(varchar, ISNULL(t.Total, 0))                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN #TmpData1 t                  
  ON D.KeyField2 = t.ClaimID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
                  
DROP TABLE #TmpData1                  
                    
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                         
                  
/******************************************************************                  
  Claim Record Mapping - 3 - SS Offsets                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Claim Record Mapping - 3 - SS Offsets'                   
                  
SELECT CPD.ClaimID, SUM(CPD.ComponentAmount) as Total INTO #TmpData2                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentDetail CPD                   
  ON D.KeyField1 = CPD.SubscriberID                  
  AND D.KeyField2 = CPD.ClaimID                  
  AND D.mapJobID = CPD.mapJobID                  
-- INNER JOIN basComponentRefTable CRef                  
--  ON CPD.ComponentCode = CRef.ComponentCode                  
--  AND D.mapJobID = CRef.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
 AND CPD.ComponentCode IN ('ERPSS','ERFSS','PSS','FSS','SSR')                  
GROUP BY CPD.ClaimID                  
                  
UPDATE D                  
SET Field31 = CONVERT(varchar, ISNULL(t.Total,0))                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN #TmpData2 t                  
  ON D.KeyField2 = t.ClaimID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
                  
DROP TABLE #TmpData2                  
                  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                     
                  
/******************************************************************                  
  Claim Record Mapping - 4 - Claim Value                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Claim Record Mapping - 4A - Claim Value - Create temp table to get latest ClaimPaymentStatusCode'                   
                  
--Create temp table to get latest ClaimPaymentStatusCode                  
SELECT ClaimID, ClaimPaymentID, MAX(PaymentStatusRecordCreateTimestamp) as MaxDate, CAST (NULL as nchar(8)) as ClaimPaymentStatusCode INTO #TmpClms                   
FROM TRANSFORM_CRA_CP_ClaimPaymentStatus                   
WHERE mapJobID = @intJobID                  
GROUP BY ClaimID, ClaimPaymentID                  
            
Create Index Idx_TmpClms on #TmpClms (ClaimId, ClaimPaymentId)            
                 
UPDATE #TmpClms                  
SET ClaimPaymentStatusCode = CPS.ClaimPaymentStatusCode                  
FROM TRANSFORM_CRA_CP_ClaimPaymentStatus CPS                  
 INNER JOIN #TmpClms t                  
  ON CPS.ClaimID = t.ClaimID                  
  AND CPS.ClaimPaymentID = t.ClaimPaymentID                  
  AND CPS.PaymentStatusRecordCreateTimestamp = t.MaxDate                  
WHERE CPS.mapJobID = @intJobID                  
            
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                 
            
            
            
SET @varLogMsg = 'Claim Record Mapping - 4B - Get a total of COM payments '               
                  
--Get a total of COM payments                  
SELECT CPD.ClaimID, CPD.ClaimPaymentID, SUM(ISNULL(CPD.ComponentAmount, 0)) as Total INTO #TmpClmPyms                    
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentDetail CPD                   
  ON D.KeyField1 = CPD.SubscriberID                  
  AND D.KeyField2 = CPD.ClaimID                  
  AND D.mapJobID = CPD.mapJobID                  
 INNER JOIN #TmpClms t                  
  ON CPD.ClaimID = t.ClaimID                  
  AND CPD.ClaimPaymentID = t.ClaimPaymentID                  
 INNER JOIN basComponentRefTable CRef                  
  ON CPD.ComponentCode = CRef.ComponentCode             
  AND D.mapJobID = CRef.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
 AND CRef.ComponentCategoryCode IN ('BEN','ADD')                   
 AND t.ClaimPaymentStatusCode IN ('SCOM','FCOM')                   
GROUP BY CPD.ClaimID, CPD.ClaimPaymentID                   
        
             
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                
            
            
SET @varLogMsg = 'Claim Record Mapping - 4C - subtract OVPRs  '               
            
                 
--subtract OVPRs that correspond to the SCOM/FCOMs above (OVPRs are subtracted later, so this prevents doing it twice)                  
SELECT CPD.ClaimID, CPD.ClaimPaymentID, SUM(ABS(ISNULL(CPD.ComponentAmount, 0))) as Total INTO #tmpOVPR                  
FROM #TmpClmPyms p                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentDetail CPD                  
  ON p.ClaimID = CPD.ClaimID                  
  AND p.ClaimPaymentID = CPD.ClaimPaymentID                  
WHERE CPD.mapJobID = @intJobID                  
AND CPD.ComponentCode IN ('OVPR')                  
GROUP BY CPD.ClaimID, CPD.ClaimPaymentID                  
                  
SELECT p.ClaimID, SUM(p.Total) - SUM(ISNULL(OVPR.Total, 0)) as Total INTO #TmpClmPyms2                  
FROM #TmpClmPyms p                  
 LEFT JOIN #tmpOVPR OVPR                  
  ON p.ClaimID = OVPR.ClaimID                  
  AND p.ClaimPaymentID = OVPR.ClaimPaymentID                  
GROUP BY p.ClaimID                  
                  
DROP TABLE #TmpClmPyms                  
DROP TABLE #tmpOVPR                  
            
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                
            
            
            
SET @varLogMsg = 'Claim Record Mapping - 4D - get gross benefit'               
            
--get gross benefit                  
SELECT CPD.ClaimID, SUM(ISNULL(CPD.ComponentAmount, 0)) as Total INTO #TmpData3                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentDetail CPD                   
  ON D.KeyField1 = CPD.SubscriberID                  
  AND D.KeyField2 = CPD.ClaimID                  
  AND D.mapJobID = CPD.mapJobID                  
 INNER JOIN #TmpClms t                  
  ON CPD.ClaimID = t.ClaimID                  
  AND CPD.ClaimPaymentID = t.ClaimPaymentID                  
 INNER JOIN basComponentRefTable CRef                  
  ON CPD.ComponentCode = CRef.ComponentCode             
 AND D.mapJobID = CRef.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'        
 AND CRef.ComponentCategoryCode IN ('BEN','ADD')                   
 AND t.ClaimPaymentStatusCode NOT IN ('RCOM')                   
GROUP BY CPD.ClaimID                  
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                 
            
            
SET @varLogMsg = 'Claim Record Mapping - 4E - get offsets'                
                 
--get offsets                  
SELECT CPD.ClaimID, SUM(ISNULL(CPD.ComponentAmount, 0)) as Total INTO #TmpData4                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentDetail CPD                   
  ON D.KeyField1 = CPD.SubscriberID                  
  AND D.KeyField2 = CPD.ClaimID                  
  AND D.mapJobID = CPD.mapJobID                  
 INNER JOIN #TmpClms t                  
  ON CPD.ClaimID = t.ClaimID                  
  AND CPD.ClaimPaymentID = t.ClaimPaymentID                  
 INNER JOIN basComponentRefTable CRef                  
  ON CPD.ComponentCode = CRef.ComponentCode              
  AND D.mapJobID = CRef.mapJobID                    
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
 AND (CRef.ComponentCategoryCode = 'OFF' OR CRef.ComponentCode = 'OVPR')                  
 AND t.ClaimPaymentStatusCode NOT IN ('RCOM')                  
GROUP BY CPD.ClaimID                  
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                 
            
SET @varLogMsg = 'Claim Record Mapping - 4F - compute Claim Value'                 
                  
--compute Claim Value                  
UPDATE D                  
SET D.Field8 = CONVERT(varchar, ISNULL(t3.Total, 0) + ISNULL(t4.Total, 0) - ISNULL(p.Total, 0))                  
FROM OUT_CRA_CP_Generic D                  
 LEFT JOIN #TmpData3 t3                  
  ON D.KeyField2 = t3.ClaimID                  
 LEFT JOIN #TmpData4 t4                  
  ON D.KeyField2 = t4.ClaimID                  
 LEFT JOIN #TmpClmPyms2 p                  
  ON D.KeyField2 = p.ClaimID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
                  
DROP TABLE #TmpData3                  
DROP TABLE #TmpData4                  
DROP TABLE #TmpClmPyms2                  
                  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg         
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                   
                  
/******************************************************************                  
  Claim Record Mapping - 5 - Last Payment Date                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Claim Record Mapping - 5 - Last Payment Date'                   
                   
UPDATE D                  
SET Field16 = CONVERT(VARCHAR(10), mCP.maxTime, 101)                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN (SELECT ClaimID, MAX(ClaimPaymentRecordCreateTimestamp) as maxTime                  
    FROM TRANSFORM_CRA_CP_ClaimPayment                  
    WHERE mapJobID = @intJobID                  
    GROUP BY ClaimID) as mCP                  
  ON mCP.ClaimID = D.KeyField2                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                               
                  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                   
                   
/******************************************************************                  
  Claim Record Mapping - 6 - Customer Care Specialist                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Claim Record Mapping - 6 - Customer Care Specialist'                   
                   
UPDATE D                  
SET Field12 = RTRIM(ME.NameLast) + ', ' + RTRIM(ME.NameFirst)                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_Claim C                  
  ON D.KeyField2 = C.ClaimID                  
  AND D.mapJobID = C.mapJobID                   
 INNER JOIN TRANSFORM_CRA_CP_Member ME                  
  ON C.UserID = ME.LoginUserName                  
  AND D.mapJobID = ME.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
 AND ME.LoginUserName IS NOT NULL                  
                  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                   
                  
/******************************************************************                  
  Claim Record Mapping - 7 - Division Name                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Claim Record Mapping - 7 - Division Name'            
                   
UPDATE D                  
SET Field20 = RTRIM(PD.FirstDivisionName) + ' ' + RTRIM(PD.SecondDivisionName)                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_PolicyDivision PD                  
  ON D.Field3 = PD.PolicyID                  
  AND D.Field4 = PD.DivisionID                  
  AND D.mapJobID = PD.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
                  
EXEC sp_dp_LogDataProcessorState  @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                 
                   
/******************************************************************                  
  Claim Record Mapping - 8 - Commence Date                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Claim Record Mapping - 8 - Commence Date'                   
                   
UPDATE D                  
SET Field22 = CASE                  
 WHEN STD.UserEliminationPeriodEndDate IS NULL                  
  THEN CONVERT(VARCHAR(10), DATEADD(d, 1, STD.PlanEliminationPeriodEndDate), 101)                  
 ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, STD.UserEliminationPeriodEndDate), 101)                  
END                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_STDClaimCoverage STD                  
  ON D.KeyField2 = STD.ClaimID                  
  AND D.mapJobID = STD.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
 AND D.Field22 IS NULL                  
                   
UPDATE D                  
SET Field22 = CASE                  
 WHEN LTD.UserEliminationPeriodEndDate IS NULL                  
  THEN CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.PlanEliminationPeriodEndDate), 101)                  
 ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.UserEliminationPeriodEndDate), 101)                  
END                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_LTDClaimCoverage LTD                  
  ON D.KeyField2 = LTD.ClaimID                  
  AND D.mapJobID = LTD.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
 AND D.Field22 IS NULL                  
                  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                   
                   
/******************************************************************                  
  Claim Record Mapping - 9 - Total Amount Paid                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Claim Record Mapping - 9 - Total Amount Paid'                   
                  
--Get an initial total                    
SELECT CP.ClaimID, SUM(ISNULL(CP.ClaimPaymentAmount, 0)) AS Total INTO #TmpData5                  
FROM TRANSFORM_CRA_CP_ClaimPayment CP                  
 INNER JOIN #TmpClms CPS                  
  ON CP.ClaimID = CPS.ClaimID                  
  AND CP.ClaimPaymentID = CPS.ClaimPaymentID                  
WHERE CP.mapJobID = @intJobID                  
 AND ISNUMERIC(CP.ClaimPaymentAmount) = 1                  
 AND CPS.ClaimPaymentStatusCode NOT IN ('RCOM','FCOM')                   
GROUP BY CP.ClaimID                  
                  
--Get total to subtract from initial total                  
SELECT CP.ClaimID, SUM(ABS(ISNULL(CP.ClaimPaymentAmount, 0))) AS Total INTO #TmpDataComs                  
FROM TRANSFORM_CRA_CP_ClaimPayment CP                  
 INNER JOIN #TmpClms CPS                  
  ON CP.ClaimID = CPS.ClaimID                  
  AND CP.ClaimPaymentID = CPS.ClaimPaymentID                  
WHERE CP.mapJobID = @intJobID                  
 AND ISNUMERIC(CP.ClaimPaymentAmount) = 1                  
 AND CPS.ClaimPaymentStatusCode IN ('SCOM','FCOM')       GROUP BY CP.ClaimID                  
                  
--Subtract payments             
UPDATE t5                  
SET Total = ISNULL(t5.Total, 0) - ISNULL(CP.Total, 0)                  
FROM #TmpData5 t5                  
 INNER JOIN #TmpDataComs CP                  
  ON t5.ClaimID = CP.ClaimID                  
                  
--Map Total Amount Paid to OUT_CRA_CP_Generic                  
UPDATE D                  
SET Field33 = Convert(varchar, ISNULL(t5.Total, 0))                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN #TmpData5 t5                  
  ON D.KeyField2 = t5.ClaimID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
                  
DROP TABLE #TmpData5                  
DROP TABLE #TmpDataComs                  
DROP TABLE #TmpClms                  
                  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                   
                  
/******************************************************************                  
  Claim Record Mapping - 10 - Current Status Date                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Claim Record Mapping - 10 - Current Status Date'                   
                  
UPDATE D                  
SET Field18 = CONVERT(VARCHAR(10), C.ClaimStatusEffectiveDate, 101)                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimStatus C                  
  ON D.KeyField2 = C.ClaimID                  
  AND D.mapJobID = C.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.Field18 IS NULL                  
 AND D.mapRecordType = 'CLM'                  
 AND D.Field17 IN ('Closed')                  
                  
UPDATE D                  
SET Field18 = CASE WHEN LTD.UserEliminationPeriodEndDate IS NULL THEN                  
    CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.PlanEliminationPeriodEndDate), 101)                  
     ELSE                   
    CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.UserEliminationPeriodEndDate), 101)                  
     END                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_LTDClaimCoverage LTD                  
  ON D.KeyField2 = LTD.ClaimID                  
  AND D.mapJobID = LTD.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.Field18 IS NULL                  
 AND D.mapRecordType = 'CLM'                  
 AND D.Field17 IN ('Open')                  
                   
UPDATE D                  
SET Field18 = CASE WHEN STD.UserEliminationPeriodEndDate IS NULL THEN                  
    CONVERT(VARCHAR(10), DATEADD(d, 1, STD.PlanEliminationPeriodEndDate), 101)                  
     ELSE                   
    CONVERT(VARCHAR(10), DATEADD(d, 1, STD.UserEliminationPeriodEndDate), 101)                  
     END                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_STDClaimCoverage STD                  
  ON D.KeyField2 = STD.ClaimID                  
  AND D.mapJobID = STD.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.Field18 IS NULL                  
 AND D.mapRecordType = 'CLM'                  
 AND D.Field17 IN ('Open')                  
                  
--3/31                  
UPDATE D                  
SET Field18 = CONVERT(VARCHAR(10), C.RowCreateDate, 101)                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimStatus C                  
  ON D.KeyField2 = C.ClaimID                  
  AND D.mapJobID = C.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.Field18 IS NULL                  
 AND D.mapRecordType = 'CLM'                  
                   
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                    
                  
/******************************************************************                  
  Claim Trailer Mapping                  
*******************************************************************/                  
                   
SET @varLogMsg = 'Claim Trailer Mapping'                   
                  
DECLARE @ClaimRecords int                  
DECLARE @TotalAmount Decimal(12,2)                  
                  
                  
SELECT @ClaimRecords = COUNT(*)                  
FROM OUT_CRA_CP_Generic                  
WHERE mapJobID = @intJobID                  
 AND mapRecordType = 'CLM'                  
                   
SELECT @TotalAmount = ISNULL(SUM(CONVERT(Decimal(10,2), Field33)), 0)                  
FROM OUT_CRA_CP_Generic                  
WHERE mapJobID = @intJobID                  
 AND mapRecordType = 'CLM'                  
 AND Field33 IS NOT NULL                  
                  
DECLARE @key varchar(30)                  
                  
SELECT @key = convert(varchar, getdate(), 121)                  
                  
SELECT @key = REPLACE(@key, '-','')                  
SELECT @key = REPLACE(@key, ' ','')                  
SELECT @key = REPLACE(@key, ':','')                  
SELECT @key = REPLACE(@key, '.','')                  
                  
INSERT INTO OUT_CRA_CP_Generic                  
  ([mapJobID]                  
  ,[mapJobQueueID]    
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
  ,@intJobQueueID         -- [mapJobQueueID]   
  ,'CLMTR'           -- [mapRecordType]                  
  ,NULL            -- [mapActionCode]                  
  ,NULL           -- [mapErrorCode]                  
               
  ,@key            -- [KeyField1]                  
  ,@key            -- [KeyField2]                  
  ,@key            -- [KeyField3]                  
  ,'TRAILER'           -- Record Type                  
  ,@ClaimRecords          -- Record Count                  
  ,CONVERT(varchar, @TotalAmount)      -- Total Amount Paid                  
                   
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                        
                  
/******************************************************************                  
  Claim Payments Filtering                  
                  
                   
SET @varLogMsg = 'Claim Payments Filtering'                    
                  
SELECT CP.mapJobID, CP.ClaimID, CP.ClaimPaymentID, CP.SubscriberID INTO #PayTmp                  
FROM TRANSFORM_CRA_CP_ClaimPayment CP                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentStatus CPS                  
  ON CP.ClaimID = CPS.ClaimID                  
  AND CP.ClaimPaymentID = CPS.ClaimPaymentID                  
  AND CP.mapJobID = CPS.mapJobID                  
WHERE CP.mapJobID = @intJobID                  
 AND CPS.BatchCycleDate BETWEEN @dtPayStart AND @dtPayEnd                  
                  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                        
*******************************************************************/                  
                  
/******************************************************************                  
  Payment Record Mapping                  
*******************************************************************/                  
                  
IF(@historicFile = 0)                  
BEGIN                  
                  
SET @varLogMsg = 'Payment Record Mapping - 1'                   
                  
INSERT INTO OUT_CRA_CP_Generic                  
  ([mapJobID]                  
  ,[mapJobQueueID]                  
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
  ,[Field15])                  
SELECT DISTINCT @intJobID         -- [mapJobID]                  
  ,@intJobQueueID         -- [mapJobQueueID]                  
   ,'PAY'            -- [mapRecordType]                  
  ,NULL            -- [mapActionCode]                  
  ,NULL            -- [mapErrorCode]                  
       
  ,CP.SubscriberID         -- [KeyField1]                  
  ,CP.ClaimID           -- [KeyField2]                  
  ,CP.ClaimPaymentID         -- [KeyField3]                  
  ,CASE            -- Type of Benefit                  
   WHEN C.AdminAreaCode = 'SIL' THEN 'SILTD'                  
   WHEN C.AdminAreaCode = 'SIS' THEN 'SISTD'                  
   ELSE C.AdminAreaCode                  
   END                  
  ,M.OCICurrentStatus         -- Current Status                  
  ,REPLACE(ME.SSN,'-','')        -- SSN                  
  ,CONVERT(VARCHAR(10), ME.BirthDate, 101)   -- Date of Birth                  
  ,ME.GenderCode          -- Gender                  
  ,CLI.PrimaryDiagnosisCode       -- ICD9 Code                  
  ,CASE            -- Claim Number                     
   WHEN LEN(C.SourceSystemClaimID) > 9 THEN SUBSTRING(C.SourceSystemClaimID, 2, LEN(C.SourceSystemClaimID) - 1)                  
   ELSE REPLACE(STR(C.SourceSystemClaimID, 9), ' ','0')                  
   END           
  ,CONVERT(VARCHAR(10), CPS.BatchCycleDate, 101)  -- Paid Date                  
  ,CONVERT(VARCHAR(10), CP.PaymentPeriodBeginDate, 101) -- Pay From Date                  
  ,CONVERT(VARCHAR(10), CP.PaymentPeriodEndDate, 101) -- Pay Through Date                  
  ,NULL            -- Gross Benefit Amount                  
  ,CP.ClaimPaymentAmount        -- Net Payment Amount                  
  ,NULL            -- Other Offsets                  
  ,NULL            -- SS Offsets                  
  ,'UNM'            -- Source                  
FROM TRANSFORM_CRA_CP_ClaimPayment CP                  
 INNER JOIN TRANSFORM_CRA_CP_Claim C                  
  ON CP.ClaimID = C.ClaimID                  
  AND CP.SubscriberID = C.SubscriberID                  
  AND CP.mapJobID = C.mapJobID                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentStatus CPS                  
  ON CP.ClaimID = CPS.ClaimID                  
  AND CP.ClaimPaymentID = CPS.ClaimPaymentID                   
  AND CP.SubscriberID = CPS.SubscriberID                  
  AND CP.mapJobID = CPS.mapJobID                  
 INNER JOIN TRANSFORM_CRA_CP_Member ME                  
  ON CP.SubscriberID = ME.SubscriberID                  
  AND CP.mapJobID = ME.mapJobID                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimantInfo CLI                  
  ON CP.SubscriberID = CLI.SubscriberID                  
  AND CP.ClaimID = CLI.ClaimID                  
  AND CP.mapJobID = CLI.mapJobID                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimStatus CS                  
  ON CP.SubscriberID = CS.SubscriberID                  
  AND CP.ClaimID = CS.ClaimID                  
  AND CP.mapJobID = CS.mapJobID                  
 INNER JOIN carOCIBASClaimStatusMapping M                  
  ON M.BASEventCode = CS.ClaimStatusEventCode                  
  AND M.BASTypeCode = CS.ClaimStatusTypeCode                  
  AND M.BASReasonCode = CS.ClaimStatusReasonCode                   
WHERE CP.mapJobID = @intJobID                  
 AND CPS.BatchCycleDate BETWEEN @dtPayStart AND @dtPayEnd                  
                  
--DROP TABLE #PayTmp                  
                    
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                         
END                  
ELSE                  
BEGIN                  
                  
SET @varLogMsg = 'Payment Record Mapping - 1'                   
                  
INSERT INTO OUT_CRA_CP_Generic                  
  ([mapJobID]                  
  ,[mapJobQueueID]       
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
  ,[Field15])                  
SELECT DISTINCT @intJobID         -- [mapJobID]                  
  ,@intJobQueueID         -- [mapJobQueueID]               
  ,'PAY'            -- [mapRecordType]                  
  ,NULL            -- [mapActionCode]                  
  ,NULL            -- [mapErrorCode]                  
                    
  ,CP.SubscriberID         -- [KeyField1]                  
  ,CP.ClaimID           -- [KeyField2]                  
  ,CP.ClaimPaymentID         -- [KeyField3]                  
  ,CASE            -- Type of Benefit                  
   WHEN C.AdminAreaCode = 'SIL' THEN 'SILTD'                  
   WHEN C.AdminAreaCode = 'SIS' THEN 'SISTD'                  
   ELSE C.AdminAreaCode                  
   END                  
  ,M.OCICurrentStatus         -- Current Status                  
  ,REPLACE(ME.SSN,'-','')        -- SSN                  
  ,CONVERT(VARCHAR(10), ME.BirthDate, 101)   -- Date of Birth                  
  ,ME.GenderCode          -- Gender                  
  ,CLI.PrimaryDiagnosisCode       -- ICD9 Code                  
  ,CASE            -- Claim Number                     
   WHEN LEN(C.SourceSystemClaimID) > 9 THEN SUBSTRING(C.SourceSystemClaimID, 2, LEN(C.SourceSystemClaimID) - 1)                  
   ELSE REPLACE(STR(C.SourceSystemClaimID, 9), ' ','0')                  
   END                  
  ,CONVERT(VARCHAR(10), CPS.BatchCycleDate, 101)  -- Paid Date                  
  ,CONVERT(VARCHAR(10), CP.PaymentPeriodBeginDate, 101) -- Pay From Date                  
  ,CONVERT(VARCHAR(10), CP.PaymentPeriodEndDate, 101) -- Pay Through Date                  
  ,NULL            -- Gross Benefit Amount                  
  ,CP.ClaimPaymentAmount        -- Net Payment Amount                  
  ,NULL            -- Other Offsets                  
  ,NULL            -- SS Offsets                  
  ,'UNM'            -- Source                  
FROM TRANSFORM_CRA_CP_ClaimPayment CP                  
 INNER JOIN TRANSFORM_CRA_CP_Claim C                  
  ON CP.ClaimID = C.ClaimID                  
  AND CP.SubscriberID = C.SubscriberID                  
  AND CP.mapJobID = C.mapJobID                  
 INNER JOIN TRANSFORM_CRA_CP_IndividualAgreement IA                  
  ON CP.ClaimID = IA.ClaimID                  
  AND CP.SubscriberID = IA.SubscriberID                  
  AND CP.mapJobID = IA.mapJobID                  
 INNER JOIN mapJobBASPolicy P                  
  ON IA.PolicyID = P.basPolicyID                  
  AND IA.mapJobID = P.mapJobID                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentStatus CPS                  
  ON CP.ClaimID = CPS.ClaimID                  
  AND CP.ClaimPaymentID = CPS.ClaimPaymentID                   
  AND CP.SubscriberID = CPS.SubscriberID                  
  AND CP.mapJobID = CPS.mapJobID                  
 INNER JOIN TRANSFORM_CRA_CP_Member ME                  
  ON CP.SubscriberID = ME.SubscriberID                  
  AND CP.mapJobID = ME.mapJobID          
 INNER JOIN TRANSFORM_CRA_CP_ClaimantInfo CLI                  
  ON CP.SubscriberID = CLI.SubscriberID                  
  AND CP.ClaimID = CLI.ClaimID                  
  AND CP.mapJobID = CLI.mapJobID                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimStatus CS                  
  ON CP.SubscriberID = CS.SubscriberID                  
  AND CP.ClaimID = CS.ClaimID                  
  AND CP.mapJobID = CS.mapJobID                  
 INNER JOIN carOCIBASClaimStatusMapping M                  
  ON M.BASEventCode = CS.ClaimStatusEventCode                  
  AND M.BASTypeCode = CS.ClaimStatusTypeCode                  
  AND M.BASReasonCode = CS.ClaimStatusReasonCode                   
WHERE CP.mapJobID = @intJobID                  
 AND CPS.BatchCycleDate BETWEEN ISNULL(p.cpHistoricalDate, '1900-01-01') AND @dtPayEnd                  
                  
--DROP TABLE #PayTmp                  
                    
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                         
END                  
/******************************************************************                  
  Payment Record Mapping - 2 - Gross Benefit Amount                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Payment Record Mapping - 2 - Gross Benefit Amount'                   
                  
SELECT CPD.ClaimID, CPD.ClaimPaymentID, SUM(CPD.ComponentAmount) as Total INTO #PayTmp2    FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentDetail CPD                   
  ON D.KeyField1 = CPD.SubscriberID                  
  AND D.KeyField2 = CPD.ClaimID                  
  AND D.KeyField3 = CPD.ClaimPaymentID                  
  AND D.mapJobID = CPD.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'PAY'                  
 AND CPD.ComponentCode IN ('BB','PBB','RBB','MIN','ALLSRC','MISCAD')                  
GROUP BY CPD.ClaimID, CPD.ClaimPaymentID                  
                  
UPDATE D                  
SET Field11 = CONVERT(varchar, ISNULL(P.Total, 0))                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN #PayTmp2 P                  
  ON D.KeyField2 = P.ClaimID                  
  AND D.KeyField3 = P.ClaimPaymentID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'PAY'                  
                  
DROP TABLE #PayTmp2           
                  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                    
                  
/******************************************************************                  
  Payment Record Mapping - 3 - Other Offsets                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Payment Record Mapping - 3 - Other Offsets'                   
                  
SELECT CPD.ClaimID, CPD.ClaimPaymentID, SUM(CPD.ComponentAmount) as Total INTO #PayTmp3                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentDetail CPD                   
  ON D.KeyField1 = CPD.SubscriberID                  
  AND D.KeyField2 = CPD.ClaimID                  
  AND D.KeyField3 = CPD.ClaimPaymentID                  
  AND D.mapJobID = CPD.mapJobID                  
 INNER JOIN basComponentRefTable CRef                  
  ON CPD.ComponentCode = CRef.ComponentCode                  
  AND D.mapJobID = CRef.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'PAY'                  
 AND CRef.ComponentCategoryCode = 'OFF'                  
 AND CPD.ComponentCode NOT IN ('ERPSS','ERFSS','PSS','FSS','SSR')                  
GROUP BY CPD.ClaimID, CPD.ClaimPaymentID                  
                  
UPDATE D                  
SET Field13 = CONVERT(varchar, ISNULL(P.Total, 0))                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN #PayTmp3 P                  
  ON D.KeyField2 = P.ClaimID                  
  AND D.KeyField3 = P.ClaimPaymentID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'PAY'                  
                  
DROP TABLE #PayTmp3                  
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                    
                   
/******************************************************************                  
  Payment Record Mapping - 4 - SS Offsets                  
*******************************************************************/                  
                  
SET @varLogMsg = 'Payment Record Mapping - 4 - SS Offsets'                   
                  
SELECT CPD.ClaimID, CPD.ClaimPaymentID, SUM(CPD.ComponentAmount) as Total INTO #PayTmp4                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN TRANSFORM_CRA_CP_ClaimPaymentDetail CPD                   
  ON D.KeyField1 = CPD.SubscriberID                  
  AND D.KeyField2 = CPD.ClaimID                  
  AND D.KeyField3 = CPD.ClaimPaymentID                  
  AND D.mapJobID = CPD.mapJobID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'PAY'                  
 AND CPD.ComponentCode IN ('ERPSS','ERFSS','PSS','FSS','SSR')                  
GROUP BY CPD.ClaimID, CPD.ClaimPaymentID                  
                  
UPDATE D                  
SET Field14 = CONVERT(varchar, ISNULL(P.Total, 0))                  
FROM OUT_CRA_CP_Generic D                  
 INNER JOIN #PayTmp4 P                  
  ON D.KeyField2 = P.ClaimID                  
  AND D.KeyField3 = P.ClaimPaymentID                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'PAY'                  
                  
DROP TABLE #PayTmp4                  
                  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                    
                  
/******************************************************************                  
  Payment Trailer Mapping                  
*******************************************************************/                  
                   
SET @varLogMsg = 'Payment Trailer Mapping'                   
                  
DECLARE @PaymentRecords int                  
DECLARE @PTotalAmount Decimal(12,2)                  
                  
                  
SELECT @PaymentRecords = COUNT(*)                  
FROM OUT_CRA_CP_Generic                  
WHERE mapJobID = @intJobID                  
 AND mapRecordType = 'PAY'                  
                   
SELECT @PTotalAmount = ISNULL(SUM(CONVERT(Decimal(10,2), Field12)), 0)                  
FROM OUT_CRA_CP_Generic                  
WHERE mapJobID = @intJobID                  
 AND mapRecordType = 'PAY'                  
 AND Field12 IS NOT NULL                  
                  
DECLARE @Pkey varchar(30)                  
                  
SELECT @Pkey = convert(varchar, getdate(), 121)                  
                  
SELECT @Pkey = REPLACE(@key, '-','')                  
SELECT @Pkey = REPLACE(@key, ' ','')                  
SELECT @Pkey = REPLACE(@key, ':','')                  
SELECT @Pkey = REPLACE(@key, '.','')                  
                  
INSERT INTO OUT_CRA_CP_Generic                  
  ([mapJobID]                  
  ,[mapJobQueueID]   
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
  ,@intJobQueueID         -- [mapJobQueueID]                  
 ,'PAYTR'           -- [mapRecordType]                  
  ,NULL            -- [mapActionCode]                  
  ,NULL            -- [mapErrorCode]                  
                    
  ,@Pkey            -- [KeyField1]                  
  ,@Pkey            -- [KeyField2]                  
  ,@Pkey            -- [KeyField3]                  
  ,'TRAILER'           -- Record Type                
  ,@PaymentRecords         -- Record Count                  
  ,CONVERT(varchar, @PTotalAmount)     -- Total Amount Paid                  
                   
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                        
                  
/******************************************************************                  
  Formatting - Zero Padding                  
*******************************************************************/                  
                   
SET @varLogMsg = 'Formatting - Zero Padding'                  
                  
--Claim Records                  
UPDATE D                  
SET Field8 = CASE WHEN Field8 IS NULL THEN '0' ELSE Field8 END,                  
 Field30 = CASE WHEN Field30 IS NULL THEN '0' ELSE Field30 END,                  
 Field31 = CASE WHEN Field31 IS NULL THEN '0' ELSE Field31 END,                  
 Field33 = CASE WHEN Field33 IS NULL THEN '0' ELSE Field33 END                  
FROM OUT_CRA_CP_Generic D                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
                  
UPDATE D                  
SET Field8 = CASE                   
  WHEN CONVERT(MONEY, Field8) < 0                   
   THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field8,2),'.',''),11),' ','0'),'-','0')                  
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field8,2),'.',''),12),' ','0')                  
 END,                    
 Field30 = CASE                  
  WHEN CONVERT(MONEY, Field30) < 0                   
   THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field30,2),'.',''),11),' ','0'),'-','0')                  
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field30,2),'.',''),12),' ','0')                  
 END,                  
 Field31 = CASE                  
  WHEN CONVERT(MONEY, Field31) < 0                   
   THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field31,2),'.',''),11),' ','0'),'-','0')                  
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field31,2),'.',''),12),' ','0')                  
 END,                  
 Field33 = CASE                  
  WHEN CONVERT(MONEY, Field33) < 0                   
   THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field33,2),'.',''),11),' ','0'),'-','0')                  
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field33,2),'.',''),12),' ','0')                  
 END           
FROM OUT_CRA_CP_Generic D                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'CLM'                  
                  
--Payment Records                  
UPDATE D                  
SET Field11 = CASE WHEN Field11 IS NULL THEN '0' ELSE Field11 END,                  
 Field12 = CASE WHEN Field12 IS NULL THEN '0' ELSE Field12 END,                  
 Field13 = CASE WHEN Field13 IS NULL THEN '0' ELSE Field13 END,                  
 Field14 = CASE WHEN Field14 IS NULL THEN '0' ELSE Field14 END                  
FROM OUT_CRA_CP_Generic D                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'PAY'                  
                   
UPDATE D                  
SET Field11 = CASE                  
  WHEN CONVERT(MONEY, Field11) < 0                   
   THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field11,2),'.',''),11),' ','0'),'-','0')                  
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field11,2),'.',''),12),' ','0')                  
 END,                  
 Field12 = CASE                  
  WHEN CONVERT(MONEY, Field12) < 0                   
   THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field12,2),'.',''),11),' ','0'),'-','0')                  
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field12,2),'.',''),12),' ','0')                  
 END,                  
 Field13 = CASE                  
  WHEN CONVERT(MONEY, Field13) < 0                   
   THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field13,2),'.',''),11),' ','0'),'-','0')                  
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field13,2),'.',''),12),' ','0')                  
 END,                  
 Field14 = CASE                  
  WHEN CONVERT(MONEY, Field14) < 0               
   THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field14,2),'.',''),11),' ','0'),'-','0')                  
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field14,2),'.',''),12),' ','0')                  
 END                  
FROM OUT_CRA_CP_Generic D                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType = 'PAY'                  
                  
--Trailer Records                   
UPDATE D                  
SET Field2 = REPLACE(STR(REPLACE(CONVERT(INT,Field2,2),'.',''),15),' ','0'),                  
 Field3 = CASE                  
  WHEN CONVERT(MONEY, Field3) < 0                   
   THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field3,2),'.',''),14),' ','0'),'-','0')                  
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field3,2),'.',''),15),' ','0')                  
 END                  
FROM OUT_CRA_CP_Generic D                  
WHERE D.mapJobID = @intJobID                  
 AND D.mapRecordType IN ('PAYTR','CLMTR')                  
                   
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobQueueID, 0, @varStoredProc, @varLogMsg                   
                  
IF @@ERROR != 0                     
 BEGIN                    
  SET @intError = 1                    
  GOTO ERRORHANDLER                    
 END                    
                  
RETURN                  
                  
ERRORHANDLER:                  
 --Get the SP Name from the SysObjects Table                  
 SELECT @varSPName = Name                  
 FROM SysObjects                  
 WHERE ID = @@PROCID                  
                  
 -- Store the Error Message in the var                  
 SELECT @varMessage =                   
  CASE @intError                  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                  
   ELSE 'General Error at ' + Cast(@intError as varchar)                  
  END                  
                  
 --This will Raise the Error with the SP Name :: Error Message Set Above                  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                  
                   
 /*************************************************************************                  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                  
 *************************************************************************/                  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobQueueID, 0, 'Error', @varMessage, 0, 0                  
                   
                   
 RAISERROR(@varMessage, 16, 1)                  
                  
 RETURN 
go
dba.stagetodbo
go
