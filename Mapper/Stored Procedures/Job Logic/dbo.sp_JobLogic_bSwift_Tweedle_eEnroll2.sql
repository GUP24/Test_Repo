CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_Tweedle_eEnroll2]                                    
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
Purpose :                                     
          Update Spouse information                          
                                  
Inputs  :                             
                                      
Returns :   None                                    
                                    
Author: Gaye Finn 11/06/2012       
    
History:    
 Gaye Finn 06/07/2013 Modified to change AddType Field                
                                    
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
                                        
SET @varStoredProc = 'sp_JobLogic_bSwift_Tweedle_eEnroll2'                                    
                                    
SET NOCOUNT ON                                      
                            
SET @varLogMsg = 'Update Spouse Data'                              
                              
                
                          
Update DataIO                                
SET                           
 DataIO.SpouseFirstName = ME.NameFirst                          
,DataIO.SpouseGDR = ME.GenderCode                          
,DataIO.SpouseDOB = CONVERT(varchar, ME.BirthDate, 101)                           
FROM DataIOeEnroll DataIO                          
INNER JOIN DataIOMember ME                          
ON DataIO.mapJobID = ME.mapJobID                           
AND DataIO.SubscriberID = ME.SubscriberID           
AND ME.RelationCode = 7                  
INNER JOIN DataIOMemberCoverage MC                 
ON MC.PlanID IN (80207,79347)                      
AND MC.mapJobID =@intJobID             
AND MC.mapErrorCode IS NULL             
AND MC.MemberID = DataIO.MemberID                             
WHERE                 
DataIO.mapJobID = @intJobID                          
                      
                     
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg                       
              
              
SET @varLogMsg = 'Update Signature Date'                  
                  
UPDATE DataIO                                
SET                           
 DataIO.SignatureDate = CONVERT(varchar, MC.AssignmentDate,101)              
FROM DataIOeEnroll DataIO                          
INNER JOIN               
(SELECT               
MemberID,               
AssignmentDate,     
ROW_NUMBER() OVER (PARTITION BY [MemberID] ORDER BY AssignmentDate DESC) AS Priority               
FROM               
DataIOMemberCoverage                 
WHERE               
PlanID IN (79346,79347,79349,79348,80207,80208)                      
AND mapErrorCode IS NULL          
AND mapJobID =@intJobID              
) MC              
ON MC.MemberID=DataIO.MemberID AND MC.Priority=1              
                       
WHERE                 
DataIO.mapJobID = @intJobID                        
                 
                 
                 
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg           
       
       
       
       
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
	Select @varSPName = OBJECT_NAME(@@PROCID)                                                     
                                                      
   -- Store the Error Message in the var                                         
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                      
                                                      
   --This will Raise the Error with the SP Name :: Error Message Set Above                                                      
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                      
                                                   
   /*************************************************************************                          
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                                      
   EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0                                                      
                                                      
                                                      
   RAISERROR(@varMessage, 16, 1)                                                      
                                                      
 END CATCH; 