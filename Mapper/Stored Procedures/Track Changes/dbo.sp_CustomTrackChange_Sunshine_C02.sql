create procedure stage.sp_CustomTrackChange_Sunshine_C02    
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
Purpose : This Proc will run job-specific Track Change Logic for Sunshine C02    
    
Returns :   None      
      
Authors : Gaye Finn 07/26/2011    
      
History:       
      
Notes:        
      
*******************************************************************/      
      
      
DECLARE @varStoredProc   varchar(200)      
DECLARE @varLogMsg    varchar(500)      
DECLARE @vcRegValue    varchar(255)      
DECLARE @varSPName  varchar(200)    
DECLARE @varMessage  varchar(200)    
  
/*      
 DECLARE @intClientID  int      
 DECLARE @intJobID   int      
 DECLARE @intJobRunLogID  int      
 DECLARE @intTestMode  int      
 DECLARE @intAuditMode  int      
 DECLARE @intTrackChanges int      
      
 SET  @intClientID  = 7002      
 SET  @intJobID    = 1483  
 SET  @intJobRunLogID  = -1      
 SET  @intTestMode   = 0   
 SET  @intAuditMode  = 0      
 SET  @intTrackChanges = 0      
*/      
      
 BEGIN TRY       
SET @varStoredProc = 'sp_CustomTrackChange_Sunshine_C02'      
       
IF (@intTrackChanges=1)  
BEGIN       
SET @varLogMsg = 'Update Error Code for old Terms'       


UPDATE DataIOGeneric 
SET mapErrorCode=100 
WHERE 
mapJobID = @intJobID and 
Field31 < DATEADD(d,-90,getdate()) 
  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
      
      
        
SET @varLogMsg = 'Update mapActionCode For Terms'       
      
--Check for New Dependants    
UPDATE DataIOGeneric 
SET
 mapActionCode='AI',
 Field33= 'AI'
 WHERE 
 mapJobID = @intJobID AND
 Field31 BETWEEN DATEADD(d,-90,getdate()) AND DATEADD(d,30,getdate())
 AND mapErrorCode IS NULL
  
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
