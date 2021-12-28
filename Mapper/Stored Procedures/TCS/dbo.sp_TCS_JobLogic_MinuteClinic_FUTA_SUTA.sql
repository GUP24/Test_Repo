Create Procedure stage.sp_TCS_JobLogic_MinuteClinic_FUTA_SUTA   
      (                                                                                        
       @intClientID    as int,                                                                                         
       @intJobID      as int,                                                                                      
       @intSystemID  as int,                                                                                      
       @intJobRunLogID  as int,                                                                                      
       @intTestMode    as int,                                                                                        
       @intAuditMode    as int,                                                                                        
       @intTrackChanges as int                                                                                        
      )                                                                                        
                                                                                      
As Begin                                                                                    
                                                                                      
/******************************************************************                                                                                      
Purpose : This Proc will run job-specific logic for MinuteClinic_FUTA_SUTA                                                                                 
                                                                                      
Inputs  : ClientID, JobID, TestMode, AuditMode, TrackChanges                                                                                      
                                                                                        
Returns : None                                                                                      
                                                                                      
Authors : Patrick Killalea 18/June/2012                                                                                    
                                                                                      
History:                                                                                       
                                                                                      
Notes:                                                                                      
                                                                                      
*******************************************************************/                                                                                      
                                                                                      
 Declare @intError int                                                                                    
 Declare @varMessage varchar(255)                                                                                      
 Declare @varSPName varchar(50)                                                                                      
                                                                                       
 Declare @varStoredProc varchar(200)                                                                                      
 Declare @varLogMsg  varchar(500)                                             
 Declare @varDWGroupID varchar(20)                     
 Declare @key   varchar(30)                                                        
 Declare @DetailRecords int             
                                                                   
Declare @vcRegValue   varchar(255)                                                   
                                                
DECLARE @runDate DATETIME                                                                       
DECLARE @dtePayrollBeginDate DATETIME                                                                        
DECLARE @dtePayrollEndDate DATETIME                                                                                
                                                                                    
 /*                                                                                    
  Declare @intClientID  int                                                                                      
  Declare @intJobID   int                                                                                      
  Declare @intJobRunLogID  int                          
  Declare @intTestMode  int                               
  Declare @intAuditMode  int                                 
  Declare @intTrackChanges int                                 
                                                                                       
  Set  @intClientID  = 20033                                                                                      
  Set  @intJobID    = 2274            
                                                                           
  Set  @intJobRunLogID  = -1                                                         
  Set  @intTestMode   = 1                                                                                
  Set  @intAuditMode  = 0                                                                                      
  Set  @intTrackChanges = 0                                                                                      
 */                                                                                      
                                                                                 
                                                                                       
 Set @varStoredProc = 'sp_TCS_JobLogic_MinuteClinic_FUTA_SUTA';             
       
/******************************************************************                                                                   
   Get JobRunLogID                                       
 *******************************************************************/                         
 Set  @varLogMsg = 'Get JobRunLogID'                                                                  
                                                             
 Exec sp_mapGetDBRegValue @intClientID,                                                                     
     @intJobID,                                                                     
     'CurrentJobRunLogID',                                                                    
     @vcRegValue OUTPUT                                                                    
                                                                            
 Set  @intJobRunLogID = @vcRegValue                                                                    
                                                                     
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
          
         
/******************************************************************                                                    
  Set Run Date                                                    
*******************************************************************/                                     
SET @varLogMsg = 'Set Run Date'                                                     
                                              
EXEC sp_mapGetDBRegValue      @intClientID,                                                     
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
      
SET @dtePayrollBeginDate = DATEADD(mm,DATEDIFF(mm,0,DATEADD(mm,-1,@runDate)), 0)                  
SET @dtePayrollEndDate = DATEADD(ms,-3,DATEADD(mm,DATEDIFF(mm,0,@runDate),0))                                           
                                                                                                                             
                                             
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
      
         
/******************************************************************                                                                                                      
  Create Temp table for Claim List                                                                                           
*******************************************************************/                                                     
       
SET @varLogMsg = 'Create Temp table for Claim List'    
                                                                           
DECLARE @ClaimList as TABLE                                                                  
(                                                                                                        
ClaimID INT,                                                      
ClaimPaymentID INT,                                                               
TaxContribution DECIMAL(18, 2)                                                   
)                                                                  
                                                                   
 INSERT INTO @ClaimList                                                                  
 SELECT DISTINCT                                                                                        
 LTD.ClaimID,                                                  
 CP.ClaimPaymentID,                                                                       
 LTD.EmployeeAlterTaxContributionPercent                                                 
FROM DataIOLTDClaimCoverage LTD      
INNER JOIN DataIOClaimPayment CP ON CP.ClaimID = LTD.ClaimID AND CP.mapJobID = LTD.mapJobID                                                    
                                                  
WHERE LTD.mapJobID = @intJobID AND CP.ClaimPaymentRecordCreateTimestamp BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate                                                  
                        
UNION                                                  
SELECT DISTINCT                                                                                        
 STD.ClaimID,                                                  
 CP.ClaimPaymentID,                                                                       
 STD.EmployeeAlterTaxContributionPercent                                                                   
FROM DataIOSTDClaimCoverage STD      
INNER JOIN DataIOClaimPayment CP ON CP.ClaimID = STD.ClaimID AND CP.mapJobID = STD.mapJobID                                                    
                                        
WHERE STD.mapJobID = @intJobID AND CP.ClaimPaymentRecordCreateTimestamp BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate             
              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
       
/******************************************************************                                                                                                      
  Create Temp table for PayType                                                                                             
*******************************************************************/                                                     
   
SET @varLogMsg = 'Create Temp table for PayType'   
                                                                           
DECLARE @PayType as TABLE                                                                  
(                                                                                                        
ClaimID Varchar(10),                                                     
SickPay DECIMAL(18, 2),       
SSMD DECIMAL(18, 2)                                                
)                                                                  
                                                                   
 INSERT INTO @PayType                                                                 
 SELECT DISTINCT                                                                                        
 CP.ClaimID, --ClaimID                                                 
 CASE   --Sick Pay      
 WHEN COMPRef.ComponentCode != 'Ovpr'             
     AND (            
   COMPRef.BasicBenefitIndicatorCode = 'Y'             
   OR COMPRef.ComponentCode IN ('Bb','Pbb','Rbb','Rhbbb','Mpbb','Stdsib')            
   OR COMPRef.ComponentCategoryCode IN ('Off','Red','Add','Ben','Min')            
   )            
 THEN CP.ComponentAmount        
  END,      
 CASE   --SSMD      
 WHEN COMPRef.ComponentCode IN ('Sstx','Mdtx')            
 THEN CP.ComponentAmount            
 ELSE '0'              
  END                                                  
FROM DataIOClaimPaymentDetail CP                                                        
 INNER JOIN basComponentRefTable COMPRef ON CP.ComponentCode = COMPRef.ComponentCode AND CP.mapJobID = COMPRef .mapJobID        
 INNER JOIN @ClaimList LST ON CP.ClaimPaymentID = LST.ClaimPaymentID        
                                                    
WHERE CP.mapJobID = @intJobID                                                    
                                                                             
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg               
        
/******************************************************************                                                                                                      
  Create Temp table for BenAmount                                                                                                 
*******************************************************************/                                                     
  
SET @varLogMsg = 'Create Temp table for BenAmount'   
                                                                           
DECLARE @BenAmount as TABLE                                                                  
(                                                                                                        
 ClaimID INT,                                                     
 BenAmount DECIMAL(18, 2),
 ClaimPaymentID INT                                                 
)                                                                  
           
INSERT INTO @BenAmount                                                                  
        
SELECT DISTINCT            
CP.ClaimID,        
CASE                                                
  WHEN LST.TaxContribution = 0            
  THEN PAY.SickPay         
  ELSE (PAY.SSMD * -1)/0.0565            
END,
LST.ClaimPaymentID        
                                             
FROM DataIOClaimPaymentDetail CP                                                        
 LEFT JOIN @PayType PAY ON CP.ClaimID = PAY.ClaimID           
 INNER JOIN @ClaimList LST ON CP.ClaimID = LST.ClaimID                                                      
WHERE CP.mapJobID = @intJobID            
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
                                                                                                               
/******************************************************************           
 Detail Insert                                                                                                                             
*******************************************************************/              
  
SET @varLogMsg = 'Detail Insert'   
                                                                                           
INSERT INTO DataIOGeneric_1 (                                                                                 
  mapJobID,                                       
  mapJobRunLogID,                                                                                    
  mapDirectionFlag,                                                                                    
  mapSystemID,                                                                                    
  mapClientID,                                                                                    
  mapRecordType,                                                                                    
  mapActionCode,                                                                                    
  mapErrorCode,                                                                                    
  KeyField1,                                                                       
  KeyField2,                                                             
  KeyField3,                                                                                    
  Field1,                                                                                    
  Field2,                                                       
  Field3,                                                                                    
  Field4,                                                                                    
  Field5)                                                                                      
                                 
(SELECT DISTINCT                                                                                   
@intJobID,    -- mapJobID                                                                                      
@intJobRunLogID,   -- mapJobRunLogID                                                                       
'0',      -- mapDirectionFlag                                                                          
@intSystemID,    -- mapSystemID                                                                           
@intClientID,    -- mapClientID                                                                             
'D',     -- mapRecordType                                                                                      
NULL,     -- mapActionCode                                                                        
NULL,     -- mapErrorCode                                                                                      
ME.MemberID,   -- KeyField1                                                                              
CL.ClaimID,    -- KeyField2                                                                                      
AMT.ClaimPaymentID,   -- KeyField3                                                                                    
LEFT(ME.NameFirst,1)+','+ME.NameLast, -- Field1                                                                                    
REPLACE(ME.SSN,'-',''),   -- Field2                                                                                  
NULL,    -- Field3       
CASE WHEN PS.ClaimPaymentStatusCode IN ('Rcom','Radv','Rpnd','Spnd','Scom') -- Field4             
  THEN RIGHT('0000000000' + CAST((AMT.BenAmount * -1)AS VARCHAR(10)),10)        
  ELSE '0000000000'      
END,  
--PS.BatchCycleDate  
--NULL, --test    
CONVERT(VARCHAR(20),GetDate(),112)    -- Field5                                                                                                                      
                                                                                                                            
FROM DataIOClaim CL                                                                                    
 INNER JOIN DataIOClaimPaymentDetail CP ON CL.ClaimID = CP.ClaimID AND CL.mapJobID = CP.mapJobID                                                                                                                     
 INNER JOIN DataIOMember ME On  ME.SubscriberID = CL.SubscriberID and ME.mapJobID = CL.mapJobID                                                                            
 INNER JOIN DataIOClaimPaymentStatus PS On  CP.ClaimID = PS.ClaimID and CP.ClaimPaymentID = PS.ClaimPaymentID and CP.mapJobID = PS.mapJobID                                                                                  
 INNER JOIN @BenAmount AMT ON CL.ClaimID = AMT.ClaimID AND CP.ClaimPaymentID = AMT.ClaimPaymentID                                                                              
             
WHERE CL.mapJobID = @intJobID                                                                          
                                                                                
)                                                                       
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
            
/******************************************************************               
 Trailer Insert                                                                                                                             
*******************************************************************/              
  
SET @varLogMsg = 'Trailer Insert'   
                                                                                           
INSERT INTO DataIOGeneric_1 (                                                                                    
  mapJobID,                                       
  mapJobRunLogID,                                                                                    
  mapDirectionFlag,                                                                                    
  mapSystemID,                                                                                    
  mapClientID,                                                                                    
  mapRecordType,                                                                                    
  mapActionCode,                                                                                    
  mapErrorCode,                                                                                    
  KeyField1,                                                                       
  KeyField2,                                           
  KeyField3,                                                                                    
  Field1,                                                                                    
  Field2,                                                       
  Field3,                                                                                    
  Field4)                                                                  
                                 
(SELECT DISTINCT                                                                                   
@intJobID,    -- mapJobID                                                                    
@intJobRunLogID,   -- mapJobRunLogID                                                                       
'0',      -- mapDirectionFlag                                                                          
@intSystemID,    -- mapSystemID                                                                           
@intClientID,    -- mapClientID                                                                                      
'T',     -- mapRecordType                                                                                      
NULL,      -- mapActionCode                                                                        
NULL,      -- mapErrorCode                                                                                      
'T',   -- KeyField1                                                                              
'T',    -- KeyField2                                                                                      
'T',   -- KeyField3                                                                        
'Trailer', -- Field1                                                                                                                                          
RIGHT('000000000' + CAST((SELECT COUNT(*) FROM DataIOGeneric_1 WHERE mapJobID = @intJobID AND mapRecordType = 'D') AS VARCHAR(9)),9),   -- Field2          
NULL,    -- Field3              
RIGHT('0000000000' + CAST('0' AS VARCHAR(10)),10)   -- Field4                                                                                    
                                                                                
)                   
   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
                       
--                                                                                    
-- If @@ERROR != 0                                                                                    
--  Begin                                                                                    
--   Set @intError = 1                                                                                        
--   Goto ERRORHANDLER                                                                                        
--  End                                                             
--                                                                                    
-- Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                       
--                                                                                        
 Return                                                                                    
                                                                                      
ErrorHandler:                                                                                      
 --Get the SP Name                                                                                      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


                                                                                      
 -- Store the Error Message in the var                                                                   
 Select @varMessage = Case @intError                                                                                      
       When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'                                                                                    
       Else 'General Error at ' + Cast(@intError as varchar)                          
      End                                       
                                                                                      
 --This will Raise the Error with the SP Name :: Error Message Set Above                                                                                      
 Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')                                                                                      
                                                                                       
 /*************************************************************************                                                  
 Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                                                      
 *************************************************************************/                                                                                      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                                                                                      
                                          
                                                                                       
 RaisError (@varMessage, 16, 1)                                                                                      
                                                                                      
 Return                                                                                    
End 

go
dba.stagetodbo
go
