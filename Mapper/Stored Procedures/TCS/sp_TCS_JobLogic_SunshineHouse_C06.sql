CREATE PROCEDURE [dbo].[sp_TCS_JobLogic_SunshineHouse_C06]   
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
Purpose : This Proc will run job-specific logic for Sunshine House C06                                                                                               
                                                                                                  
                                                                                                     
Returns :   None                                                                                                  
                                                                                                  
Authors : P Killalea 11/July/2012                                                                                                 
                                                                                                  
History:                                                                                             
                                                                                                  
Notes:                                                                                                    
                                                                                                
Example: EXECUTE [sp_TCS_JobLogic_SunshineHouse_C06]   22032 ,2032  ,3  ,-1  ,0  ,0  ,1                                                                                                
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
                                                           
 SET  @intClientID  = 7002                                                                                               
 SET  @intJobID    = 2031                                                                                          
 SET  @intJobRunLogID  = -1                                                                                                  
 SET  @intTestMode   = 1                                                                                                  
 SET  @intAuditMode  = 0                                                             
 SET  @intTrackChanges = 0                                                                                                  
*/                                                                                                  
                                                                                          
BEGIN TRY                                                                                                  
                                                                                                  
 Set @varSPName = 'sp_TCS_JobLogic_SunshineHouse_C06'                                                                                                
                                                                                                
                                                                                                                                               
                                                                                                                
/******************************************************************                                                                                                              
  Create Temp table for STD/LTD Claims                                                                                                          
*******************************************************************/                                                             
           
SET @varLogMsg = ' Add the Header Record '           
          
                                               
Update DI            
                                              
SET             
DI.mapErrorCode = 34                                              
               
FROM DataIOGenericBSWIFT DI                                                      
INNER JOIN DataIOMemberCoverage MC             
ON DI.KeyField1 = MC.MemberID            
AND DI.KeyField2 = MC.SubscriberID              
AND DI.mapJobID = MC.mapJobID              
AND MC.mapErrorCode IS NULL                                                      
                               
WHERE MC.PlanID IN (68794,68809,68804,68806,68805,68807)           
 AND MC.TerminationDate < DATEADD(d,15,Getdate())                                          
AND DI.MapJobID = @intJobID                 
          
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
