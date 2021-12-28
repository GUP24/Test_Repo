CREATE PROCEDURE [STAGE].[sp_CustomTrackChange_FBOHolman_C09]                          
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
Purpose : This Proc will run job-specific Track Change Logic for BSwift FBOHolman C09 (Job 1564)                  
                          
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
 SET  @intJobID    = 1564                        
 SET  @intJobRunLogID  = -1                            
 SET  @intTestMode   = 0                         
 SET  @intAuditMode  = 0                            
 SET  @intTrackChanges = 1                           
*/                            
                            
BEGIN TRY                             
SET @varStoredProc = 'sp_CustomTrackChange_FBOHolman_C09'                            
                             
IF (@intTrackChanges=1)                        
BEGIN                             
                      
                
    
                
                
                
--Update the Trailer Record Counts                   
SET @varLogMsg = 'Update the Trailer Record Counts/Total Amounts '                          
              
UPDATE                       
DataIOGEN                  
SET                  
 Field7=RIGHT('0000000' + CAST((SELECT COUNT(*) FROM DataIOGeneric_1 WHERE mapJobID = @intJobID and mapRecordType='D' AND mapErrorCode IS NULL AND mapActionCode IS NOT NULL ) AS VARCHAR),7)                
,Field8= RIGHT('0000000' + CAST((SELECT COUNT(*) FROM DataIOGeneric_1 WHERE mapJobID=@intJobID AND mapRecordType='D' AND mapActionCode IS NOT NULL)  AS VARCHAR),7)            
   
            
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
