CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_KBS_eEnroll2_E02]                        
 (                          
  @intClientID    as int,                           
  @intJobID      as int,                        
  @intSystemID  as int,                         
  @intLogLoadID    as int,                          
  @intTestMode    as int,                          
  @intAuditMode    as int,                          
  @intTrackChanges as int                        
 )                          
                        
AS                        
                        
/******************************************************************                        
Purpose : Update AddType Field  
                     
Inputs  :   ClientID                        
   JobID                        
   LoadLogID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns :   None                        
                        
Authors : Patrick Killalea   07/02/2013                       
                        
History :              
                        
Notes :                        
                        
*******************************************************************/                        
                        
DECLARE @intError    int                        
DECLARE @varMessage    varchar(255)                        
DECLARE @varSPName    varchar(50)                        
                        
DECLARE @varStoredProc   varchar(200)                        
DECLARE @varLogMsg    varchar(200)     
  
DECLARE @vcRegValue     varchar(255)                      
DECLARE @intArchiveLoadLogID  int     
  
DECLARE @dteLastRunDate  DATETIME                        
          
BEGIN TRY                                          
SET @varStoredProc = 'sp_JobLogic_bSwift_KBS_eEnroll2_E02'                        
                        
SET NOCOUNT ON    

-- Update ADDType Field  
  
SET @varLogMsg = 'Update ADDType Field'                  
                  
EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'RestoreArchiveFromLoadLogID',                    
       @vcRegValue OUTPUT                    
                           
SET  @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)                                  
                  
SET @dteLastRunDate = ISNULL((SELECT loadDateTime FROM mapFileLoadLog WHERE mapfileloadlogid=@intArchiveLoadLogID),GETDATE())    
    
                  
UPDATE DataIO                                
SET                           
 DataIO.ADDType = CASE WHEN (ME.HireDate > @dteLastRunDate) THEN 'O' ELSE NULL END              
FROM DataIOeEnroll DataIO                          
INNER JOIN DataIOMember ME                          
ON DataIO.mapJobID = ME.mapJobID                           
AND DataIO.SubscriberID = ME.SubscriberID           
                       
WHERE                 
DataIO.mapJobID = @intJobID                               
                 
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg          
                                  
              
END TRY                                          
                                          
 BEGIN CATCH                                          
                                          
                                          
                                          
      --Get the SP Name                                          
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                                          
                                          
   -- Store the Error Message in the var                             
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                          
                                          
   --This will Raise the Error with the SP Name :: Error Message Set Above                                          
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                          
                                       
   /*************************************************************************                                          
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                          
   EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0                                          
                                          
                                          
   RAISERROR(@varMessage, 16, 1)                                          
                                          
 END CATCH;