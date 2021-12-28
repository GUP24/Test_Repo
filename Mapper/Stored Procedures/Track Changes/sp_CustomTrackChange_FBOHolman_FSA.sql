CREATE PROCEDURE [STAGE].[sp_CustomTrackChange_FBOHolman_FSA]                      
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
Purpose : This Proc will run job-specific Track Change Logic for BSwift FBOHolman FSA (Job 1546/1540)              
                      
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
 SET  @intJobID    = 1546                    
 SET  @intJobRunLogID  = -1                        
 SET  @intTestMode   = 0                     
 SET  @intAuditMode  = 0                        
 SET  @intTrackChanges = 0                        
*/                        
                        
BEGIN TRY                         
SET @varStoredProc = 'sp_CustomTrackChange_FBOHolman_FSA'                        
                         
IF (@intTrackChanges=1)                    
BEGIN                         
                  
                  
                  
                  
--Standard BATL Track Change Logic can only update 1 Field with the Coverage End Date - we need two fields updated - also include the latest Employee Personal Info.                  
SET @varLogMsg = 'Update Terminated Employee Data '                         
                        
UPDATE                   
 DataIOGEN              
SET              
  Field33=CONVERT(VARCHAR(10),ME.TerminationDate,112)              
  ,Field12  = REPLACE(ME.[SSN] ,'-','')               
  ,Field15  = ME.[NameLast]                
  ,Field17  = ME.[NameFirst]                
  ,Field19  = ME.[NameMiddle]               
  ,Field20  = ME.[Address1]                
  ,Field22  = ME.[Address2]                
  ,Field24  = ME.[City]                 
  ,Field26  = ME.[State]               
  ,Field27  = REPLACE(ME.[Zip],'-','')       
             
FROM DataIOGeneric_1 DataIOGEN              
INNER JOIN vw_DataIOMember_TerminationDates ME               
ON DataIOGEN.mapJobId = ME.mapJobId AND DataIOGEN.KeyField1 = ME.MemberId              
WHERE                   
 DataIOGEN.mapActionCode='T' AND DataIOGEN.mapJobID = @intJobID                  
                    
                  
SET @iRowCount = @@ROWCOUNT                  
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                  
                  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
           
            
            
            
            
            
--Update the Trailer Record Counts               
SET @varLogMsg = 'Update the Trailer Record Counts/Total Amounts '                      
          
UPDATE                   
DataIOGEN              
SET              
 Field12=RIGHT('000000' + CAST((SELECT COUNT(*) FROM DataIOGeneric_1 WHERE mapJobID = @intJobID and mapRecordType='D' AND mapErrorCode IS NULL AND Field13=DATAIOGEN.Field10 ) AS VARCHAR),6)            
,Field15= RIGHT('000000000000' + CAST((SELECT SUM(CAST(FIELD42 AS DECIMAL))  FROM DATAIOGENERIC_1 WHERE mapJobID=@intJobID AND MAPRECORDTYPE='D' AND Field13=DATAIOGEN.Field10)  AS VARCHAR),12)        
    
        
FROM             
 DataIOGeneric_1 DataIOGEN              
WHERE                   
 DataIOGEN.mapRecordType='T' AND DataIOGEN.mapJobID = @intJobID                  
                    
                  
SET @iRowCount = @@ROWCOUNT                  
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                  
                  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                  
              
            
            
            
    
--Update the Benefit Eligibility Code for Terms.                  
SET @varLogMsg = 'Update Benefit Eligibility Code for Terms '                         
                        
UPDATE                   
 DataIOGeneric_1              
SET              
 Field34  = 'T'    
     
WHERE                   
 mapActionCode='T' AND mapJobID = @intJobID                  
                    
                  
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
