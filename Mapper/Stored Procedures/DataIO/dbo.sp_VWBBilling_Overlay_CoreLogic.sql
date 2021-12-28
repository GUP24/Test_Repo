CREATE PROCEDURE stage.sp_VWBBilling_Overlay_CoreLogic            
        (              
   @intClientID  int,            
   @intJobID   int,                    
   @intSystemID  int,          
   @intDirectionFlag   int = 0          
            
        )              
            
            
AS            
            
            
/******************************************************************            
Purpose : This Proc will run core logic for a VWB Billing job            
            
Inputs  : mapClientID            
   mapJobID            
   mapSystemID            
             
              
Returns :   None            
            
Authors : Ben Knox 10/27/2011            
            
History :    
Notes :              
            
            
*******************************************************************/      
     
DECLARE @intError   int            
DECLARE @varMessage   varchar(2000)            
DECLARE @varSPName   varchar(100)            
DECLARE @varLogMsg   varchar(255)            
            
DECLARE @intJobRunLogID  int            
DECLARE @intTestMode  int            
DECLARE @intAuditMode  int            
DECLARE @intTrackChanges int            
DECLARE @intJobTypeID  int            
DECLARE @vcRegValue   varchar(255)            
DECLARE @varParamList  varchar(200)      
     
/*************************************************************************            
 GET JOB PARAMETERS            
*************************************************************************/            
SET @varLogMsg = 'Get Job Parameters'            
            
EXEC sp_mapGetDBRegValue @intClientID,             
       @intJobID,             
       'CurrentJobRunLogID',            
       @vcRegValue OUTPUT            
                   
SET  @intJobRunLogID = @vcRegValue         
            
SELECT @intJobTypeID = mapJobsTypeID             
FROM mapJobs             
WHERE mapJobsID  = @intJobID            
            
SELECT @intTestMode  = TestMode,            
  @intAuditMode  = AuditMode,            
  @intTrackChanges = OutBoundChangesOnly            
FROM mapJobsPrefs             
WHERE mapJobsID   = @intJobID            
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
     
  
 /*************************************************************************            
 STANDARD JOB LOGIC            
*************************************************************************/            
SET @varLogMsg = 'Standard Job Logic'            
  
EXEC sp_br_DataIO_DynamicMapping @intClientID,    
         @intJobID,    
         @intSystemID,    
         @intJobRunLogID,    
         1    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 1    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
/*************************************************************************            
 CUSTOM JOB LOGIC            
*************************************************************************/            
SET @varLogMsg = 'Custom Job Logic'            
            
EXEC sp_mapGetDBRegValue @intClientID,             
       @intJobID,             
       'sp_VWBBilling_Overlay_CustomJobLogic',            
       @vcRegValue OUTPUT            
                   
IF(@vcRegValue IS NOT NULL)            
 BEGIN         
  SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intSystemID as varchar) + ', ' + CAST(@intJobRunLogID as varchar)            
       + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)            
           
  SET  @varLogMsg = 'Parameter list for sp_VWBBilling_CustomJobLogic :' + @varParamList            
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
            
  SET @varLogMsg = 'Custom Job Logic'             
  EXEC sp_br_ExecuteJobLogic  @intClientID, @intJobID, 'sp_VWBBilling_Overlay_CustomJobLogic', @varParamList, @intError OUTPUT            
              
              
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
 END       
  
RETURN   
  
ERRORHANDLER:    
  --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'  
   ELSE 'General Error at ' + Cast(@intError as varchar)  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN 

go
dba.stagetodbo
go
