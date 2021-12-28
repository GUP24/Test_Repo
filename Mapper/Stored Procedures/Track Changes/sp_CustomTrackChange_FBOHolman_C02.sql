CREATE PROCEDURE [STAGE].[sp_CustomTrackChange_FBOHolman_C02]            
      (                
       @intClientID    as int,                 
       @intJobID      as int,              
       @intJobRunLogID  as int,              
       @intTestMode    as int,                
       @intAuditMode    as int,                
       @intTrackChanges as int                
      )                
              
              
AS              
              
/******************************************************************              
Purpose : This Proc will run job-specific Track Change Logic for BSwift FBOHolman C02 (Job 1514)    
            
Returns :   None              
              
Authors : Gaye Finn 04/15/2011            
              
History:               
              
Notes:                
              
*******************************************************************/              
              
              
DECLARE @varStoredProc   varchar(200)              
DECLARE @varLogMsg    varchar(500)              
DECLARE @vcRegValue    varchar(255)              
DECLARE @varSPName  varchar(200)            
DECLARE @varMessage  varchar(200)            
DECLARE @iRowCount INT          
/*              
 DECLARE @intClientID  int              
 DECLARE @intJobID   int              
 DECLARE @intJobRunLogID  int              
 DECLARE @intTestMode  int              
 DECLARE @intAuditMode  int              
 DECLARE @intTrackChanges int              
              
 SET  @intClientID  = 7004             
 SET  @intJobID    = 1514        
 SET  @intJobRunLogID  = -1              
 SET  @intTestMode   = 0           
 SET  @intAuditMode  = 0              
 SET  @intTrackChanges = 0              
*/              
              
BEGIN TRY               
SET @varStoredProc = 'sp_CustomTrackChange_FBOHolman_C02'              
               
IF (@intTrackChanges=1)          
BEGIN               
        
  
  
  
  
--Update the Coverage End Date for Terms.        
SET @varLogMsg = 'Update Term Date '               
              
UPDATE         
 DataIOGEN    
SET    
  Field34=CASE WHEN LEFT(Field34,2) < '20' THEN '0' ELSE '1' END + Field34  
FROM   
 DataIOGeneric_1 DataIOGEN    
WHERE         
 DataIOGEN.mapActionCode='T' AND DataIOGEN.mapJobID = @intJobID        
          
        
SET @iRowCount = @@ROWCOUNT        
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'        
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                 
        
    
        
        
--Update the latest Employee Personal Info. for terms       
SET @varLogMsg = 'Update Terminated Employee Data '               
              
UPDATE         
 DataIOGEN    
SET    
 Field5 = REPLACE(ME.EmployeeSSN,'-','')   
 ,Field7 = CASE ME.RelationCode   
   WHEN '1' THEN '1'    
   WHEN '18' THEN '3'    
   WHEN '7' THEN '2'    
   WHEN NULL THEN '0'  
   ELSE '4'   
   END  
  ,Field8  = ME.[NameLast]      
  ,Field9 = ME.[NameFirst]      
  ,Field10  = ME.[NameMiddle]    
  ,Field11  = ME.[GenderCode]   
  ,Field12  = CONVERT(varchar,ME.BirthDate, 112)    
  ,Field19  = ME.[Address1]      
  ,Field20  = ME.[Address2]      
  ,Field21  = ME.[City]       
  ,Field22  = ME.[State]     
  ,Field23  = LEFT(ME.Zip,5)  
  ,Field24  = RIGHT(ME.Zip,4)  
  ,Field27  = REPLACE(ME.EmployeeHomePhone,'-','')  
    
FROM DataIOGeneric_1 DataIOGEN    
INNER JOIN vw_DataIOMember_TerminationDates ME     
ON DataIOGEN.mapJobId = ME.mapJobId AND DataIOGEN.KeyField1 = ME.MemberId    
WHERE         
 DataIOGEN.mapActionCode='T' AND DataIOGEN.mapJobID = @intJobID        
          
        
SET @iRowCount = @@ROWCOUNT        
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'        
   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                 
        
      
  
  
--Update the Trailer Record Counts     
SET @varLogMsg = 'Update the Trailer Record Counts '               
              
UPDATE         
 DataIOGEN    
SET    
  Field3=RIGHT('000000000' + CAST((SELECT COUNT(*) FROM DataIOGeneric_1 WHERE mapJobID = @intJobID and mapRecordType='D' AND mapErrorCode IS NULL) AS VARCHAR),9)  
  ,Field5=RIGHT('000000000' + CAST((SELECT COUNT(*) FROM DataIOGeneric_1 WHERE mapJobID = @intJobID and mapRecordType='D' AND mapErrorCode IS NULL) AS VARCHAR),9)  
FROM   
 DataIOGeneric_1 DataIOGEN    
WHERE         
 DataIOGEN.mapRecordType='T' AND DataIOGEN.mapJobID = @intJobID        
          
        
SET @iRowCount = @@ROWCOUNT        
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'        
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                 
        
    
  
  
  
   
          
END          
              
            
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
            
 END CATCH; 

go
dba.stagetodbo
go
