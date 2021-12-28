                      
                        
                        
                        
                                  
-- EXEC DBA.STAGETODBO                                        
CREATE PROCEDURE [STAGE].[sp_Logic_Master]                                        
     (                                        
  @intClientID INT,                         
        @intJobID    INT,                          
        @intJobsQueueID  INT                                   
      )                                        
                                           
                                        
                                        
AS                                        
                                        
                                        
/******************************************************************                                        
Purpose : This Proc will run the Steps for a job                                      
                                        
Inputs  :ClientID                                        
   JobID                                        
   Job Queue ID                        
                                         
                                          
Returns :   None                                        
                                        
Authors : Gaye Finn  02/01/2013                        
                                        
History :                             
                               
Notes :                                          
                                        
                                        
*******************************************************************/                                        
                                        
DECLARE @intError   int                                        
DECLARE @varMessage   varchar(2000)                                        
DECLARE @varSPName   varchar(100)                                        
DECLARE @varLogMsg   varchar(255)                                        
                                        
                                     
DECLARE @intTestMode  int                 
DECLARE @intOutboundChanges int                        
DECLARE @intmapInterfaceTypeID  int                           
                        
DECLARE @strPopulateTransformationTablesSP  varchar(200)                            
DECLARE @strJobLogicSP  varchar(200)                                   
DECLARE @strTrackChangeSP VARCHAR(200)                        
DECLARE @vcRegValue   varchar(255)                                        
DECLARE @varParamList  varchar(200)                                        
                                        
/*                                        
 DECLARE @intClientID INT,                         
 DECLARE @intJobID    INT,                          
 DECLARE @intJobsQueueID  INT                                         
                                        
 SET  @intJobID    = 1450                                        
 SET  @intClientID  = 7001                                        
 SET  @intJobsQueueID   =0                                 
*/                                        
                                        
                                        
SET NOCOUNT ON                                        
                                        
BEGIN TRY                        
                        
SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID                                   
                                        
                                        
/*************************************************************************                                        
 GET JOB PARAMETERS                                        
*************************************************************************/                                        
SET @varLogMsg = 'Get Job Parameters'                                        
       
SELECT                                     
@intmapInterfaceTypeID = J.mapInterfaceTypeID ,                        
@intTestMode  = JP.TestMode,                
@intOutboundChanges  = JP.OutboundChangesOnly,                   
@strPopulateTransformationTablesSP =  ISNULL(JR.Value,IT.StandardPopulateTransformationTablesSP),                        
@strTrackChangeSP = ISNULL(JR3.Value,IT.StandardCustomTrackChangeSP),                        
@strJobLogicSP=ISNULL(JR2.Value,IT.StandardJobLogicSP)                     
FROM                         
mapJobs J                        
INNER JOIN                        
mapJobsPrefs  JP ON JP.mapJobsID=J.mapJobsID                        
INNER JOIN               
mapInterfaceTypes  IT  ON J.mapInterfaceTypeID=IT.mapInterfaceTypeID              
LEFT JOIN           
mapjobsRegistry JR ON JR.mapJobsID = J.mapjobsid AND JR.KeyValue='StandardPopulateTransformationTablesSPOverride'          
LEFT JOIN           
mapjobsRegistry JR2 ON JR2.mapJobsID = J.mapjobsid AND JR2.KeyValue='StandardJobLogicSPOverride'         
LEFT JOIN           
mapjobsRegistry JR3 ON JR3.mapJobsID = J.mapjobsid AND JR3.KeyValue='StandardCustomTrackChangeSPOverride'                   
WHERE                      
J.mapJobsID=    @intJobID                                
                                 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                                      
                                      
                        
/*************************************************************************                                        
 DELETE TRANSFORMATION TABLES                           
 POPULATE TRANSFORMATION TABLES                     
 REORGANIZE THE TRANSFORMATION TABLE INDEXES                                  
*************************************************************************/                          
IF(@strPopulateTransformationTablesSP IS NOT NULL)                                        
 BEGIN                           
  EXEC [sp_ClearTransformTables] @intClientID, @intJobID, @intJobsQueueID                                  
  SET @varLogMsg = 'Populate Transformation Tables SP:' +  @strPopulateTransformationTablesSP                                       
  SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intJobsQueueID as varchar)                                     
       SET  @varLogMsg =@varLogMsg +  ';Parameter list:' + @varParamList                                        
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                          
  EXECUTE (@strPopulateTransformationTablesSP + @varParamList)                   
 -- EXEC [sp_ReorganizeTranformIndexes] @intClientID, @intJobID, @intJobsQueueID                                  
                        
                      
                         
                          
 END                            
                        
                        
                        
/*************************************************************************                                        
DELETE OUTPUT TABLES                       
Standard Logic SP                                    
*************************************************************************/                          
                      
EXEC [sp_ClearOutputTables] @intClientID, @intJobID, @intJobsQueueID                      
                      
IF(@strJobLogicSP IS NOT NULL)                                        
 BEGIN                           
                                       
  SET @varLogMsg = 'Standard Logic SP:' +  @strJobLogicSP                                       
  SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intJobsQueueID as varchar)                                     
       SET  @varLogMsg =@varLogMsg +  ';Parameter list:' + @varParamList                
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                          
  EXECUTE (@strJobLogicSP + @varParamList)                        
 END                          
                        
                        
/*************************************************************************                                        
Custom Logic SP                                         
*************************************************************************/                                        
SET @varLogMsg = 'Custom Logic SP'                                        
                                        
EXEC sp_mapGetDBRegValue                        
    @intClientID,                                         
       @intJobID,                                         
       'CustomLogicSP',                                        
       @vcRegValue OUTPUT                                        
                                               
IF(@vcRegValue IS NOT NULL)                                        
 BEGIN                                        
SET @varLogMsg = 'Custom Logic SP:' +  @vcRegValue                                       
  SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intJobsQueueID as varchar)                                
       SET  @varLogMsg =@varLogMsg +  ';Parameter list:' + @varParamList                                        
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                          
  EXECUTE (@vcRegValue + @varParamList)                        
                         
 END                                      
                                  
                        
                        
/*************************************************************************                                       
Custom Logic SQL                                         
*************************************************************************/                                        
SET @varLogMsg = 'Custom Logic SQL'                                        
                                        
EXEC sp_mapGetDBRegValue                        
    @intClientID,                                         
       @intJobID,                                         
       'CustomLogicSQL',                                        
       @vcRegValue OUTPUT                                        
                                               
IF(@vcRegValue IS NOT NULL)                                        
 BEGIN                                        
  SET @varLogMsg = 'Custom Logic SQL:' +  @vcRegValue                           
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                          
  EXEC sp_ExecSQL  @intClientID, @intJobID, @intJobsQueueID,@vcRegValue                                                      
 END                          
                        
                        
                        
/*************************************************************************                                        
Standard Track Change Logic                                    
*************************************************************************/                                        
IF (@intOutboundChanges=1)              
BEGIN              
              
SET @varLogMsg = 'Standard Track Change Logic '       
EXEC sp_TrackChange_Master   @intClientID, @intJobID, @intJobsQueueID                                                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                          
                                                     
                        
/*************************************************************************                                        
Standard Custom Track Change SP                                    
*************************************************************************/                          
IF(@strTrackChangeSP IS NOT NULL)                                        
 BEGIN                           
                                       
  SET @varLogMsg = 'Standard Track Change SP:' +  @strTrackChangeSP                                       
  SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intJobsQueueID as varchar)                                     
       SET  @varLogMsg =@varLogMsg +  ';Parameter list:' + @varParamList                                        
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                          
  EXECUTE (@vcRegValue + @varParamList)                        
 END                          
                        
                        
                        
/*************************************************************************                                        
Custom Custom Track Change SP                                        
*************************************************************************/                                        
SET @varLogMsg = 'Custom Track Change SP'                                        
                                        
EXEC sp_mapGetDBRegValue                        
 @intClientID,                                         
       @intJobID,                                         
       'CustomTrackChangeSP',                                        
       @vcRegValue OUTPUT                                        
                                               
IF(@vcRegValue IS NOT NULL)                                        
 BEGIN                                        
SET @varLogMsg = 'Custom Track Change SP:' +  @vcRegValue                                
  SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intJobsQueueID as varchar)                                     
       SET  @varLogMsg =@varLogMsg +  ';Parameter list:' + @varParamList                                        
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                          
  EXECUTE (@vcRegValue + @varParamList)                        
 END                         
                        
                        
                        
/*************************************************************************                                        
Custom Track Change SQL                                         
*************************************************************************/                                        
SET @varLogMsg = 'Custom Track Change SQL'                                        
                                        
EXEC sp_mapGetDBRegValue                        
    @intClientID,                                         
       @intJobID,                                         
       'CustomTrackChangeSQL',                          
       @vcRegValue OUTPUT                                        
                                               
IF(@vcRegValue IS NOT NULL)                                        
 BEGIN                                        
  SET @varLogMsg = 'Custom Track Change SQL:' +  @vcRegValue                           
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                          
  EXEC sp_ExecSQL  @intClientID, @intJobID, @intJobsQueueID,@vcRegValue                                                           
 END                          
              
END                        
                                       
/*************************************************************************                                        
 Archive Data                                   
*************************************************************************/              
IF (@intTestMode=0)                        
BEGIN                        
                        
SET @varLogMsg = 'Archive Data'                                  
                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                          
EXEC sp_Archive_Master @intClientID, @intJobID, @intJobsQueueID                           
END                         
                        
                        
                 
/*************************************************************************                                        
 UPDATE JOB FILENAME                                        
*************************************************************************/                                        
SET @varLogMsg = 'Update the Job File Name'                                        
                               
EXEC sp_br_UpdateJobFileName  @intClientID, @intJobID                                      
                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                                      
                                        
                           
                                      
                                      
/*************************************************************************                                        
 UPDATE RestoreArchiveFromJobsQueueID Registry Key If Test Mode is off                                      
*************************************************************************/                                       
                         
IF (@intTestMode=0)                        
BEGIN                                      
 SET @varLogMsg = 'Update the RestoreArchiveFromJobsQueueID Registry Key'                         
 DELETE FROM mapJobsRegistry Where  mapJobsID   = @intJobID  AND KeyValue   = 'RestoreArchiveFromJobsQueueID'                            
 INSERT INTO mapJobsRegistry                                           
    (mapEmployersID, mapJobsID, KeyValue, Value, DataChangeDate, AuditLogonID)                                            
 SELECT                                         
  @intClientID, @intJobID, 'RestoreArchiveFromJobsQueueID', @intJobsQueueID, GetDate(), 'MCC'                                          
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg                                      
END                                      
                        
                        
/*************************************************************************                                        
 DELETE TRANSFORMATION TABLES                           
                                
*************************************************************************/                          
                         
EXEC [sp_ClearTransformTables] @intClientID, @intJobID, @intJobsQueueID                                
                         
                        
                        
                        
                                      
                                      
END TRY                                        
                        
                        
                     
BEGIN CATCH                                       
                                       
      --Get the SP Name from the SysObjects Table                                        
   SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID                                        
                                        
   -- Store the Error Message in the var                                        
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                        
                                           
   --This will Raise the Error with the SP Name :: Error Message Set Above                                        
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                        
                                           
   /*************************************************************************                                        
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                        
   *************************************************************************/                                
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, 'Error', @varMessage, 0 ,0                                        
                                           
                                           
   RAISERROR(@varMessage, 16, 1)                                        
                     
 END CATCH 
go
dba.stagetodbo
go
