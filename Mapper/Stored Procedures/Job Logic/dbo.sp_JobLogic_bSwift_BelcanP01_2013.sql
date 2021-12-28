CREATE PROCEDURE stage.sp_JobLogic_bSwift_BelcanP01_2013                                                                                                                        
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
Purpose : Update HSA because no TierID on Coverage Table                                                                                                               
                                                                                                                        
Returns :   None                                                                                                                        
                                                                                                                        
Authors : P Killalea 12/6/2012                                                                                                                       
                                                                                                                        
History:  P Killalea 10/Jan/2014  Update HSA because no TierID on Coverage Table                        
                            
Notes:                                                                                   
                                                             
Example: EXECUTE [sp_JobLogic_bSwift_BelcanP01_2013]   7006 ,2699  ,3  ,-1  ,0  ,0  ,1                                                           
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
 SET  @intJobID    = 2699                                                                                                                
 SET  @intJobRunLogID  = -1                                                                                                                        
 SET  @intTestMode   = 1                                                                                                                        
 SET  @intAuditMode  = 0                                                                                   
 SET  @intTrackChanges = 0                                                                                                                        
*/                                                                                                                        
                                                                                                                
BEGIN TRY                                                                                                                        
                                                
 Set @varSPName = 'sp_JobLogic_bSwift_BelcanP01_2013'                            
                                                                                                 
                                                                                                                                                           
                                                                                                                                 
--/*----------------------------------------------------------------                   
--Update HSA because no TierID on Coverage Table               
------------------------------------------------------------------*/                  
SET @varLogMsg = 'Update HSA because no TierID on Coverage Table'                                                          
              
UPDATE DI            
SET DI.Field7 = HSA.PlanName,            
DI.Field11 = CASE            
 WHEN HSA.TierID = 1             
 THEN '01'                
 WHEN HSA.TierID IN (2,3,8)             
 THEN '05'            
END,            
DI.Field12 = HSA.EmployeeDeduction,            
DI.Field14 = HSA.EmployerBenefit,        
DI.Field40 = HSA.TierID,          
DI.Field41 = HSA.ClassCode             
            
FROM DataIOGeneric DI            
INNER JOIN DataIOGeneric MED            
 ON MED.KeyField2 = '84383'             
 AND DI.KeyField1 = MED.KeyField1            
INNER JOIN CARBelcanP01_Plans_2013 HSA            
 ON (ISNULL(HSA.TierID,0)  = ISNULL(MED.Field40,0) or MED.Field40 IS NULL)            
 AND HSA.ClassCode = MED.Field41            
 AND HSA.PlanID = '84384'            
            
WHERE DI.KeyField2 = '84384' AND DI.mapJobID = @intJobID      
                                
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                                                                
                          
                                                                                         
                                                                                                                      
END TRY                                                                                                             
                                                                                                       
BEGIN CATCH                                                                                                                        
 --Get the SP name                                                                                               
   SELECT @varSPName = object_name(@@procid)                                                                                                                      
                                                                                                                      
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
