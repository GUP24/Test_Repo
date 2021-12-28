CREATE PROCEDURE stage.sp_JobLogic_bSwift_Belflex_P01 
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
Purpose : As the HSA data is coming into us with no TierID            
   We will be joining to the MED plan (84383) and using this TierID                                                                                                                      
                                                                                                                          
                                                                                                                             
Returns :   None                                                                                                                          
                                                                                                                          
Authors : P Killalea 09/Jan/2014                                                                                                                        
                                                                                                                          
History:  Richard W. Collins  09/Dec/2014  
          QC #198099  
          Fixed issue with JobID hard coded   
                              
Notes:                                                                                     
                                                 
Example: EXECUTE [sp_JobLogic_bSwift_Belflex_P01]   7006 ,3206  ,3  ,-1  ,0  ,0  ,1          
*******************************************************************/                                     
                                                                 
DECLARE @intError    int                                                  
DECLARE @varMessage    varchar(255)                                                                                                
DECLARE @varSPName    varchar(50)                                                                                 
                                                                                                                          
DECLARE @varStoredProc   varchar(200)                                                                                
DECLARE @varLogMsg    varchar(500)                                                                                                                    
                                                                                                                 
                                                                                                                        
DECLARE @vcRegValue VARCHAR(255)                                                                                                                             
                                                                                                              
                                                                                            
/*                                                                       
 DECLARE @intClientID  int                                                                     
 DECLARE @intJobID   int                                                                                                                          
 DECLARE @intJobRunLogID  int                                                                                                                        
 DECLARE @intTestMode  int                                                                                              
 DECLARE @intAuditMode  int                                                                                                                          
 DECLARE @intTrackChanges int                                                                                                                          
                                                                                   
 SET  @intClientID  = 7006                                                                                                                       
 SET  @intJobID    = 3206                                                                                                                  
 SET  @intJobRunLogID  = -1                                                                                                                          
 SET  @intTestMode   = 1                                                                                                                          
 SET  @intAuditMode  = 0                                                                                     
 SET  @intTrackChanges = 0                                                                                                                          
*/                                                                                                                          
                                                                                                                  
BEGIN TRY                                                                                                                          
                                                                                                                          
 Set @varSPName = 'sp_JobLogic_bSwift_Belflex_P01'                              
                      
                                        
                                                                                                                                   
/******************************************************************                                             
  Update Fields 2                               
*******************************************************************/                                  
                                   
SET @varLogMsg = 'Update Fields 2'                                                           
                                  
                                                                       
UPDATE DI    
SET Field2 = DC.PayCode    
FROM DataIOGenericBSwift DI                       
LEFT JOIN DataIOMemberCoverage MED              
 ON (ISNULL(MED.TierID,0)  = ISNULL(DI.Field10,0) or DI.Field10 IS NULL)       
 AND DI.KeyField1 = MED.MemberID            
 AND MED.PlanID = '84383'    
 AND DI.mapJobID = MED.mapJobID       
 AND MED.mapErrorCode IS NULL         
INNER JOIN CARBelflexDeductionCode DC    
ON DI.KeyField2 = DC.PlanID AND ISNULL(MED.TierID,'1') = ISNULL(DC.TierID,'1')     
WHERE DI.mapJobID = @intJobID  and DI.KeyField2 = '84384' AND DI.KeyField3 = 'DED'    
    
UPDATE DI    
SET Field2 = DC.PayCode    
FROM DataIOGenericBSwift DI                       
INNER JOIN CARBelflexDeductionCode DC    
ON DI.KeyField2 = DC.PlanID AND ISNULL(DI.Field10,'1') = ISNULL(DC.TierID,'1')     
WHERE DI.mapJobID = @intJobID  and DI.KeyField2 != '84384' AND DI.KeyField3 = 'DED'    
    
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                                                                  
                            
                                                                                           
                                                                                                                        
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
