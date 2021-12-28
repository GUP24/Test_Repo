
                      
                        
                        
                        
                                  
-- EXEC DBA.STAGETODBO                                        
CREATE PROCEDURE [stage].[Master_Logic]                                        
     (                                        
		@map_client_id INT,                         
        @map_job_id  INT      
       ,@map_queue_id  INT =0      
       ,@debug  BIT  =0                                     
      )                                        
                                           
                                        
                                        
AS                                        
                                        
                                        
              
/******************************************************
Procedure         : Master_Logic
 
Purpose           : This SP will execute all the steps associated with the partular job/interface type

Input parameters  : @client_id,@map_job_id ,@map_queue_id, @debug  
 
Output parameters : None

Return code       : None

Dependencies      : None

Revision history  :

Date       Author   	Reference   Change Description
03/01/13	G FINN		 QC#		Initial version

*******************************************************/                              
                                        
DECLARE @error_message VARCHAR(4000)                                       
       
DECLARE @sp_name   VARCHAR(100)   
DECLARE @logic_sp_name   VARCHAR(100) 
DECLARE @transform_sp_name   VARCHAR(100)    
DECLARE @track_change_sp_name   VARCHAR(100)              
DECLARE @log_Message   VARCHAR(255)  
DECLARE @param_list  varchar(200) 
DECLARE @reg_value  varchar(200)
                                       
DECLARE @test_mode  int                 
DECLARE @outbound_changes int                        
DECLARE @interface_Type_id  int                           
                        
                                        
/*    

 DECLARE @map_client_id INT                         
 DECLARE @map_job_id  INT      
 DECLARE @map_queue_id  INT 
 DECLARE @debug  BIT  
                                           
                                        
 SET  @map_job_id    = 1450                                        
 SET  @map_client_id  = 7001                                        
 SET  @map_queue_id   =0 
 SET  @debug=0                                
*/                                        
                                        
                                        
SET NOCOUNT ON                                        
                                        
BEGIN TRY                        
                        
SELECT @sp_name = Name FROM SysObjects WHERE ID = @@PROCID                                   
                                        
                                        
/*************************************************************************                                        
 GET JOB PARAMETERS                                        
*************************************************************************/                                        
SET @log_Message = 'Get Job Parameters'                                        
       
SELECT                                     
@interface_Type_id = J.mapInterfaceTypeID ,                        
@test_mode  = JP.TestMode,                
@outbound_changes  = JP.OutboundChangesOnly,                   
@transform_sp_name =  ISNULL(JR.Value,IT.StandardPopulateTransformationTablesSP),                        
@track_change_sp_name = ISNULL(JR3.Value,IT.StandardCustomTrackChangeSP),                        
@logic_sp_name=ISNULL(JR2.Value,IT.StandardJobLogicSP)                     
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
J.mapJobsID=    @map_job_id                                
                                 
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                                      
                                      
     
SET @param_list = ' ' + CAST(@map_client_id as varchar) + ', ' + CAST(@map_job_id as varchar) + ', ' + CAST(@map_queue_id as varchar) + ', ' + CAST(@debug as varchar)                             
/*************************************************************************                                        
 DELETE DATA ALREADY IN TRANSFORMATION TABLES                           
 POPULATE TRANSFORMATION TABLES USING SP                    
 --REORGANIZE THE TRANSFORMATION TABLE INDEXES                                  
*************************************************************************/                          
IF(@transform_sp_name IS NOT NULL)                                        
 BEGIN                           
  EXEC Transform_Tables_Delete @map_client_id,@map_job_id, @map_queue_id,@debug                                  
  SET @log_Message = 'Populate Transformation Tables SP:' +  @transform_sp_name    +  ';Parameter list:' + @param_list                                              
  EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                          
  EXECUTE (@transform_sp_name + @param_list)                   
 -- EXEC [sp_ReorganizeTranformIndexes] @intClientID, @intJobID, @intJobsQueueID                                  
                          
 END                            
                        
                        
                        
/*************************************************************************                                        
 DELETE DATA ALREADY IN OUTPUT TABLES                        
 POPULATE OUTPUT TABLES USING SP                                   
*************************************************************************/                          
                      
EXEC Output_Tables_Delete @map_client_id,@map_job_id, @map_queue_id,@debug                     
                      
IF(@logic_sp_name IS NOT NULL)                                        
 BEGIN                           
                                       
  SET @log_Message = 'Standard Logic SP:' +  @logic_sp_name +  ';Parameter list:' + @param_list                                                 
  EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                          
  EXECUTE (@logic_sp_name + @param_list)                        
 END                          
                        
                        
/*************************************************************************                                        
Custom Logic SP                                         
*************************************************************************/                                        
SET @log_Message = 'Custom Logic SP'                                        
                                        
EXEC sp_mapGetDBRegValue                        
    @map_client_id,                                         
       @map_job_id,                                         
       'CustomLogicSP',                                        
       @reg_value OUTPUT                                        
                                               
IF(@reg_value IS NOT NULL)                                        
 BEGIN                                        
	SET @log_Message = 'Custom Logic SP:' +  @reg_value +  ';Parameter list:' + @param_list                                             
    EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                          
	EXECUTE (@reg_value + @param_list)                        
                         
 END                                      
                                  
                        
                        
/*************************************************************************                                       
Custom Logic SQL                                         
*************************************************************************/                                        
SET @log_Message = 'Custom Logic SQL'                                        
                                        
EXEC sp_mapGetDBRegValue                     
		@map_client_id,                                         
       @map_job_id,                                         
       'CustomLogicSQL',                                        
       @reg_value OUTPUT                                        
                                               
IF(@reg_value IS NOT NULL)                                        
 BEGIN                                        
  SET @log_Message = 'Custom Logic SQL:' +  @reg_value                           
  EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                          
  EXEC sp_ExecSQL  @map_client_id, @map_job_id, @map_queue_id,@reg_value                                                      
 END                          
                        
                        
                        
/*************************************************************************                                        
Standard Track Change Logic                                    
*************************************************************************/                                        
    
SET @log_Message = 'Standard Track Change Logic '       
EXEC sp_TrackChange_Master   @map_client_id,@map_job_id, @map_queue_id,@debug                                                  
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                          
                                                     
                        
/*************************************************************************                                        
Standard Custom Track Change SP                                    
*************************************************************************/                          
IF(@track_change_sp_name IS NOT NULL)                                        
 BEGIN                           
                                       
  SET @log_Message = 'Standard Track Change SP:' +  @track_change_sp_name     +  ';Parameter list:' + @param_list                                     
                        
  EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                          
  EXECUTE (@reg_value + @param_list)                        
 END                          
                        
                        
                        
/*************************************************************************                                        
Custom Custom Track Change SP                                        
*************************************************************************/                                        
SET @log_Message = 'Custom Track Change SP'                                        
                                        
EXEC sp_mapGetDBRegValue                        
		@map_client_id,                                         
       @map_job_id,                                         
       'CustomTrackChangeSP',                                        
       @reg_value OUTPUT                                        
                                               
IF(@reg_value IS NOT NULL)                                        
 BEGIN                                        
  SET @log_Message = 'Custom Track Change SP:' +  @reg_value  +  ';Parameter list:' + @param_list   
  EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                          
  EXECUTE (@reg_value + @param_list)                        
 END                         
                        
                        
                        
/*************************************************************************                                        
Custom Track Change SQL                                         
*************************************************************************/                                        
SET @log_Message = 'Custom Track Change SQL'                                        
                                        
EXEC sp_mapGetDBRegValue                        
		@map_client_id,                                         
       @map_job_id,                                         
       'CustomTrackChangeSQL',                          
       @reg_value OUTPUT                                        
                                               
IF(@reg_value IS NOT NULL)                                        
 BEGIN                                        
  SET @log_Message = 'Custom Track Change SQL:' +  @reg_value                           
  EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                          
  EXEC sp_ExecSQL  @map_client_id, @map_job_id, @map_queue_id,@reg_value                                                           
 END                          
              
                 
                                       
/*************************************************************************                                        
 Archive Data                                   
*************************************************************************/              
IF (@test_mode=0)                        
BEGIN                        
                        
SET @log_Message = 'Archive Data'                                  
                        
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                          
EXEC sp_Archive_Master @map_client_id,@map_job_id, @map_queue_id,@debug                     
END                         
                        
                        
                 
/*************************************************************************                                        
 UPDATE JOB FILENAME                                        
*************************************************************************/                                        
SET @log_Message = 'Update the Job File Name'                                        
                               
EXEC UpdateFileName  @map_client_id,@map_job_id, @map_queue_id,@debug                              
                                        
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                                      
                                        
                           
                                      
                                      
/*************************************************************************                                        
 UPDATE RestoreArchiveFromJobsQueueID Registry Key If Test Mode is off                                      
*************************************************************************/                                       
                         
IF (@test_mode=0)                        
BEGIN                                      
 SET @log_Message = 'Update the RestoreArchiveFromJobsQueueID Registry Key'                         
 DELETE FROM mapJobsRegistry WHERE  mapJobsID   = @map_job_id  AND KeyValue   = 'RestoreArchiveFromJobsQueueID'                            
 INSERT INTO mapJobsRegistry                                           
    (mapEmployersID, mapJobsID, KeyValue, Value, DataChangeDate, AuditLogonID)                                            
 SELECT                                         
  @map_client_id, @map_job_id, 'RestoreArchiveFromJobsQueueID', @map_queue_id, GetDate(), 'MCC'                                          
 EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                                      
END                                      
                        
                        
/*************************************************************************                                        
 DELETE TRANSFORMATION TABLES                           
                                
*************************************************************************/                          
                         
EXEC Transform_Tables_Delete @map_client_id,@map_job_id, @map_queue_id,@debug                                    
                         
                        
                        
                        
                                      
                                      
END TRY                                        
                        
                        
                     
BEGIN CATCH                                       
                           
                                        
   -- Store the Error Message in the var                                        
   SELECT @error_message=@sp_name + ':Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                        
                                           
                  
                                           
   /*************************************************************************                                        
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                        
   *************************************************************************/                                
   EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, 'Error', @error_message, 0 ,0                                        
                                           
                                           
   RAISERROR(@error_message, 16, 1)                                        
                     
 END CATCH 

go
dba.stagetodbo
go
