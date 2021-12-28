CREATE PROCEDURE [dbo].[sp_JobLogic_AthensClarkeCounty_P01]                
      (                
       @intClientID     as int,                
       @intJobID       as int,                
       @intSystemID   as int,                
       @intJobRunLogID  as int,                
       @intTestMode     as int,                
       @intAuditMode    as int,                
       @intTrackChanges as int                 
      )                
AS                
                
/******************************************************************                
Purpose :             
                
                
Returns : None                
                
Authors : G Finn 17/May/2013                
                
History:               
                  
Notes:                  
                
Example:             
EXECUTE [[sp_JobLogic_AthensClarkeCounty_P01]]   7048 ,2983  ,3  ,-1  ,0  ,0  ,1                
*******************************************************************/                
                
DECLARE @intError  int                
DECLARE @varMessage  varchar(255)                
DECLARE @varSPName  varchar(50)                
DECLARE @varStoredProc varchar(200)                
DECLARE @varLogMsg  varchar(500)                
DECLARE @vcRegValue  VARCHAR(255)                
                
                
BEGIN TRY                
                
 SET @varSPName = 'sp_JobLogic_AthensClarke_P01'                
                
     
             
             
             
 /******************************************************************                
  Update the Emp Subject for 'NonTab' Plans               
 *******************************************************************/                
       
 DECLARE @bAE BIT  =0             
                   
EXEC sp_mapGetDBRegValue @intClientID,                         
     @intJobID,                         
     'AE',                       
     @vcRegValue OUTPUT                        
                                
 IF ISNULL(@vcRegValue,0)=1                        
  BEGIN           
  SET @bAE=1      
  END              
        
                        
 SET @varLogMsg = 'Update the Emp Subject for NonTab Plans based on Tobacco Use'                
                
                
 UPDATE DI              
 SET             
 DI.Field4 = CASE WHEN (MA.MemberID IS NULL) THEN 'Y' ELSE 'N' END,  
 DI.mapErrorCode = CASE WHEN (@bAE=1 AND MA.MemberID IS NOT NULL) THEN 200 ELSE NULL END       
 FROM DataIOGenericBSWIFT DI              
 LEFT JOIN DataIOMemberAdditionalInfo MA            
 ON MA.SubscriberID = DI.KeyField1            
 AND MA.mapJobID = @intJobID            
 AND MA.TobaccoUserFlag=1            
 WHERE DI.mapJobID = @intJobID              
 AND DI.Field3 = 'nontob'            
             
             
             
             
                 
              
 EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg                
             
             
             
        
        
SET @varLogMsg = 'Exclude plan 93375 where there is a pending coverage'                
                
                
 UPDATE DI              
 SET             
 DI.mapErrorCode=100    
 FROM DataIOGenericBSWIFT DI              
 INNER JOIN DataIOMemberCoverage MC            
 ON MC.MemberId = DI.KeyField1     
 AND MC.PlanId = '93375'       
 AND MC.mapErrorCode IS NULL    
 AND MC.PendingCoverageFlag <>0      
 AND MC.mapJobId = @intJobID    
 WHERE DI.mapJobID = @intJobID              
 AND DI.Field2 = 'vltd'
    
             
             
             
             
                 
              
 EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg           
        
             
             
         
               
                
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
