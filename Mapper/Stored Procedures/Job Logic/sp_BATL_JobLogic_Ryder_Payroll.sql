CREATE PROCEDURE [dbo].[sp_BATL_JobLogic_Ryder_Payroll]                    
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
BEGIN                  
                    
/******************************************************************                    
Purpose : This Proc will run job-specific logic for the Ryder Payroll (Job# 1589)                   
                    
Inputs  :   @intClientID                    
   @intJobID                    
   @intSystemID                    
   @intJobRunLogID                    
   @intTestMode                    
   @intAuditMode                  
   @intTrackChanges                  
Returns :   None                    
                    
Authors : G FINN 12-May-2011                  
                    
History:                     
                    
Notes:                      
                    
*******************************************************************/                    
                    
DECLARE @varMessage VARCHAR(255)                    
DECLARE @varSPName VARCHAR(50)                    
                    
DECLARE @varStoredProc VARCHAR(200)                    
DECLARE @varLogMsg  VARCHAR(500)                    
DECLARE @nDetailRecordCount INT                    
DECLARE @vcRegValue VARCHAR(255)          
          
                  
DECLARE @dteCurrentDate VARCHAR(10)                  
DECLARE @dteBeginDate DATETIME                  
DECLARE @dteRunDate    DATETIME           
      
      
DECLARE @varBatchNumber VARCHAR(5)           
/*                    
 DECLARE @intClientID  int                    
 DECLARE @intJobID   int                    
 DECLARE @intJobRunLogID  int                    
 DECLARE @intTestMode  int                    
 DECLARE @intAuditMode  int                    
 DECLARE @intTrackChanges int                    
                    
 SET  @intClientID  = 20013                  
 SET  @intJobID    = 1589                  
 SET  @intJobRunLogID  = -1                    
 SET  @intTestMode   = 1                    
 SET  @intAuditMode  = 0                    
 SET  @intTrackChanges = 0                    
*/                    
                    
BEGIN TRY                  
                    
Set @varStoredProc = OBJECT_NAME(@@PROCID)                
                  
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
 SET @dteRunDate = GetDate()                
END                
ELSE                
BEGIN                
 SET @dteRunDate= CONVERT(datetime, @vcRegValue)                
END                
                
SET @vcRegValue = NULL                
                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
                
                
                  
                  
SET @dteCurrentDate = CONVERT(varchar(10), @dteRunDate, 10)                    
      
SET @varBatchNumber = (RIGHT('00' + CAST(MONTH(@dteCurrentDate) AS VARCHAR),2) + RIGHT('000' + (SELECT CAST(COUNT(DISTINCT RunID) AS VARCHAR) FROM mapjobslog WHERE mapjobsid=@intJobID),3) )           
                  
      
/******************************************************************                    
  Detail Record Mapping                    
*******************************************************************/                    
                     
SET @varLogMsg = 'Detail Record Mapping';                  
                    
                 
                
WITH ClaimsList (ClaimID,SSN,ClaimPaymentID,PaymentPeriodEndDate,DisabilityBeginDate,PolicyID,CompanyCode,PayGroup, PlanCode,ClaimType,EarningsID,ComponentAmount, ClaimPaymentAmount)                
AS                
(                
SELECT                
 CL.ClaimID,              
 ME.SSN,              
 CP.ClaimPaymentID,             
 CP.PaymentPeriodEndDate,              
 CI.DisabilityBeginDate,             
 COV.Policy,                
   '0' + RIGHT(STR(ELIG.Field34,3),2),       
 LTRIM(RTRIM(ELIG.Field33)),                
 ELIG.Field19,                
 CASE                 
  WHEN IA.PolicyID = '00586052' THEN NULL                 
  WHEN IA.PolicyID  = '00586055' AND ELIG.Field19 in ('0611','613')  THEN NULL                
  WHEN IA.PolicyID  = '00586055' AND (ELIG.Field19 = '0620' OR (ELIG.Field19 = '0613' AND CPD.ComponentAmount >200) OR (ELIG.Field19 = '0611' AND CPD.ComponentAmount >325)) THEN 'NON-Taxed'                
 END,                
 CASE                 
  WHEN IA.PolicyID  = '00586052' AND ELIG.Field33 ='01' THEN '130'                 
  WHEN IA.PolicyID  = '00586052' AND ELIG.Field33 ='03' THEN '128'                 
  WHEN IA.PolicyID  = '00586055' AND ELIG.Field19 in ('0611','613')  THEN '128'                
  WHEN IA.PolicyID  = '00586055' AND ELIG.Field19= '0620'  THEN '129'                
 END,            
CPD.ComponentAmount,            
CP.ClaimPaymentAmount            
                 
 FROM DataIOClaim CL                
 INNER JOIN DataIOIndividualAgreement IA                
  ON  CL.ClaimID = IA.ClaimID  AND CL.mapJobID = IA.mapJobID                     
 INNER JOIN DataIOClaimPayment CP                
  ON  CL.ClaimID = CP.ClaimID  AND CL.mapJobID = CP.mapJobID                   
 INNER JOIN DataIOClaimPaymentDetail CPD                  
  ON  CP.ClaimPaymentID = CPD.ClaimPaymentID AND CP.mapJobID = CPD.mapJobID                  
 INNER JOIN DataIOMember ME                  
   ON  CP.MemberID = ME.MemberID AND CP.mapJobID = ME.mapJobID            
 INNER JOIN DataIOTCSCoverage COV                
    ON  REPLACE(ME.SSN,'-','')= COV.EmployeeID AND ME.mapJobID = COV.mapJobID                            
INNER JOIN DataIOGeneric ELIG
    ON  COV.EmployeeID= ELIG.Field3 AND COV.mapClientID = ELIG.mapClientID AND ELIG.Field21 = RIGHT(COV.Policy ,6) and ELIG.mapDirectionFlag=1
 LEFT JOIN  DataIOClaimantInfo CI                    
  ON  CP.ClaimID = CI.ClaimID  AND CP.mapJobID = CI.mapJobID              
                 
 WHERE                
 CL.mapJobID = @intJobID                
  AND                
 (                
 (COV.Policy  = '00586052' AND ELIG.Field33 IN ('01','03'))                
 OR                
 (COV.Policy  = '00586055' AND ELIG.Field19 IN ('0611','0613','0620'))                
 )                
              
)                
                
INSERT INTO  DataIOGeneric                   
(                  
 mapJobID,                  
 mapJobRunLogID,                  
 mapDirectionFlag,                  
 mapSystemID,                  
 mapClientID,                  
 mapRecordType,                  
 KeyField1,                  
 KeyField2,                 
 KeyField3,                  
 Field1,                
 Field2,                  
 Field3,                  
 Field4,                  
 Field5,        
 Field6,                
 Field7,                  
 Field8,      
 Field9,                  
 Field10,          
 Field11,          
 Field12  ,      
 Field13      
 )                    
SELECT DISTINCT              
 @intJobID,                  -- mapJobID                    
 @intJobRunLogID,                -- mapJobRunLogID                    
 0,                    -- mapDirectionFlag                    
 @intSystemID,                 -- mapSystemID                    
 @intClientID,                 -- mapClientID                    
 'D',                   -- mapRecordType                    
 CL.ClaimID,                 -- KeyField1                    
 CL.ClaimID,                 -- KeyField2                    
 CL.ClaimPaymentID,                -- KeyField3                  
 '804100',                  -- Field1                  
 REPLACE(CL.SSN,'-',''),              -- Field2                  
 REPLACE(CONVERT(varchar(10), CL.PaymentPeriodEndDate, 10),'-',''),    -- Field3         
 '100',                   -- Field4                  
CL.EarningsID,                 -- Field5        
SPACE(16),          
RIGHT('0000000000' + CAST(CASE             -- Field7            
  WHEN CL.PolicyID  = '00586052'  THEN CL.ClaimPaymentAmount            
  WHEN (CL.PolicyID  = '00586055' AND PlanCode='0613') THEN CASE WHEN CL.ComponentAmount > 200 THEN CL.ComponentAmount ELSE '200.00' END            
 WHEN (CL.PolicyID  = '00586055' AND PlanCode<>'0613') THEN CASE WHEN CL.ComponentAmount > 325 THEN CL.ComponentAmount ELSE '325.00' END            
  WHEN (CL.PolicyID  = '00586055' AND CL.ClaimType='Non-Taxed')  THEN CL.ComponentAmount - CASE WHEN CL.PlanCode='0613' THEN '200.00' ELSE '325.00' END              
END AS VARCHAR),10),              
CASE WHEN CL.EarningsID IN (129,131,133) THEN ' 8' WHEN CL.EarningsID IN (128,130,132) THEN ' 9' END ,             -- Field8                  
SPACE(7),      
RIGHT('00' + CAST(CAST(ROUND(DATEDIFF(DAY,DATEADD(DAY,1,CL.DisabilityBeginDate),CL.PaymentPeriodEndDate)/7.0,0) AS INT) AS VARCHAR),2) ,               -- Field10                   
SPACE(87),      
CL.CompanyCode,          
CL.PayGroup              
FROM ClaimsList CL                  
             
UNION            
                    
SELECT DISTINCT                  
 @intJobID,                                 -- mapJobID                    
 @intJobRunLogID,                           -- mapJobRunLogID                    
 0,           -- mapDirectionFlag                    
 @intSystemID,                              -- mapSystemID                    
 @intClientID,                              -- mapClientID                    
 'EXC',          -- mapRecordType                    
 CP.ClaimID,                                -- KeyField1                    
 CP.ClaimID,                                -- KeyField2                    
 CP.ClaimID,                                -- KeyField3                  
 CP.ClaimID,                                -- Field1                  
 ME.NameLast,                               -- Field2                  
 ME.NameFirst,                              -- Field3                               
 NULL,                                      
NULL,                                 
NULL,              
NULL,                            
NULL,                         
NULL,          
NULL,      
NULL,      
NULL,       
NULL           
FROM DataIOClaimPayment CP                
LEFT JOIN DataIOMember ME                  
   ON  CP.MemberID = ME.MemberID AND CP.mapJobID = ME.mapJobID                
WHERE                
CP.mapJobID = @intJobID                 
AND             
NOT EXISTS (SELECT DISTINCT ClaimID FROM ClaimsList WHERE ClaimID = CP.ClaimID)         
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                     
            
            
       
      
/******************************************************************                    
  Header Record Mapping                    
*******************************************************************/                   
      
SET @varLogMsg = 'Header Record Mapping'           
      
      
INSERT INTO DataIOGeneric                   
(      
 mapJobID,                  
 mapJobRunLogID,                  
 mapDirectionFlag,                  
 mapSystemID,                  
 mapClientID,                  
 mapRecordType,                  
 KeyField1,                  
 KeyField2,                  
 KeyField3,                  
 Field1,                  
 Field2,                  
 Field3,                  
 Field4,                  
 Field5,                  
 Field6,                  
 Field7,      
 Field8,          
 Field12,          
 Field13                 
)                  
SELECT DISTINCT                    
 @intJobID,              -- mapJobID                    
 @intJobRunLogID,            -- mapJobRunLogID                    
 0,                -- mapDirectionFlag                    
 @intSystemID,             -- mapSystemID                    
 @intClientID,             -- mapClientID                    
 '1H',               -- mapRecordType                    
 'H',               -- KeyField1                    
 Field12,              -- KeyField2      
 Field13,              -- KeyField3         
 '804HD2',              -- Filler                  
 @varBatchNumber,            -- Batch Number      
 REPLACE(@dteCurrentDate  ,'-',''),        -- Input Date                  
 '6234',              -- Location                  
 Field12,              -- Company      
 Field13,              -- Pay Group      
 'R',               -- Type      
SPACE(124),       
Field12,              -- Company      
 Field13              -- Pay Group      
FROM               
 DataIOGeneric GEN           
WHERE               
 GEN.mapJobID=@intJobID           
AND      
 GEN.mapRecordType='D'           
      
                  
          
                  
                  
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                     
                  
      
      
/******************************************************************                    
  Trailer Record Mapping                    
*******************************************************************/                
      
SET @varLogMsg = 'Trailer Record Mapping'           
      
      
INSERT INTO DataIOGeneric                   
(                  
 mapJobID,                  
 mapJobRunLogID,                  
 mapDirectionFlag,                  
 mapSystemID,                  
 mapClientID,                  
 mapRecordType,                  
 KeyField1,                  
 KeyField2,                  
 KeyField3,                  
 Field1,                  
 Field2,                  
 Field3,                  
 Field4,                  
 Field5,                  
 Field6,                  
 Field7,      
 Field8,          
 Field12,          
 Field13                 
)                  
SELECT DISTINCT                    
 @intJobID,               -- mapJobID                    
 @intJobRunLogID,             -- mapJobRunLogID                    
 0,              -- mapDirectionFlag                    
 @intSystemID,           -- mapSystemID                    
 @intClientID,           -- mapClientID                    
 'T',             -- mapRecordType                    
 'T',             -- KeyField1                    
 Field12,            -- KeyField2                    
 Field13,            -- KeyField3                  
 '804TL2',            -- Field1            
 Field12,            -- Field2                    
 Field13,            -- Field3       
 @varBatchNumber,      
 'R' ,             
 RIGHT('00000' + CAST(COUNT(*) AS VARCHAR),5),      
 RIGHT('00000' + CAST(COUNT(*) AS VARCHAR),5),      
 SPACE(124),      
 Field12,                  
 Field13                  
                      
FROM               
 DataIOGeneric GEN           
WHERE               
 GEN.mapJobID=@intJobID           
AND      
 GEN.mapRecordType='D'           
GROUP BY      
 Field12,Field13      
                  
      
      
      
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg           
      
      
      
      
       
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
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                  
                     
                     
   RAISERROR(@varMessage, 16, 1)                  
                  
END CATCH                  
END

go
dba.stagetodbo
go
