CREATE PROCEDURE [STAGE].[Output_Tables_Delete]              
       (              
	 	@map_client_id INT,     
        @map_job_id  INT      
       ,@map_queue_id  INT =0      
       ,@debug  BIT  =0                                    
       )              
              
              
AS              
              
              
/******************************************************
Procedure         : Output_Tables_Delete
 
Purpose           : This SP will clear all standard Output Tables associated with the partular job/interface type

Input parameters  : @map_client_id,@map_job_id ,@map_queue_id, @debug  
 
Output parameters : None

Return code       : None

Dependencies      : None

Revision history  :

Date       Author   	Reference   Change Description
03/01/13	G FINN		 QC#		Initial version

*******************************************************/
            
              
DECLARE @sql_code     VARCHAR(8000)          
DECLARE @sp_name   VARCHAR(100)              
DECLARE @log_Message   VARCHAR(255)  
DECLARE @output_Table_Prefix    VARCHAR(200)      
DECLARE @table_name   VARCHAR(100)               
            
DECLARE @record_count   INT              
DECLARE @record_pos   INT            
         
DECLARE @error_message VARCHAR(4000)           
DECLARE @error_severity INT           
DECLARE @error_state INT           
DECLARE @retry BIT =1                            
DECLARE @tries TINYINT       
      
BEGIN TRY          
           
SELECT @sp_name = OBJECT_NAME(@@PROCID)                   
              
                              
/*************************************************************************                        
 GET JOB PARAMETERS                        
*************************************************************************/                        
SET @log_Message = 'Get Job Parameters'                        
                   
SELECT                     
@output_Table_Prefix =  IT.OutputTablePrefix        
FROM         
mapJobs J        
INNER JOIN        
mapInterfaceTypes  IT  ON J.mapInterfaceTypeID=IT.mapInterfaceTypeID        
WHERE    
J.mapJobsID= @map_job_id                 
                        
EXEC sp_dp_LogDataProcessorState @map_job_id, 0, @map_queue_id, @sp_name, @log_Message       
      
      
      
 /*************************************************************************                        
 GET THE TABLES TO PURGE                       
*************************************************************************/         
            
CREATE TABLE #tmpTables (recordPosition int identity(1,1), TableName varchar(100))            
            
INSERT INTO #tmpTables (TableName)      
SELECT DISTINCT Name FROM sys.tables    
WHERE    
TYPE = 'U'    
AND Name LIKE @output_Table_Prefix + '%'        
AND SCHEMA_NAME(schema_id) = 'dbo'    
    
            
SELECT @record_count = count(*), @record_pos = 1 FROM #tmpTables             
            
-- Loop through all the tables               
WHILE (@record_pos <= @record_count)              
          
 BEGIN            
            
  SELECT  @table_name = TableName             
  FROM #tmpTables              
  WHERE recordPosition = @record_pos              
   
   SET @log_Message = 'Starting Purging for table:' + @table_name 
	EXEC sp_dp_LogDataProcessorState @map_job_id, 0, @map_queue_id, @sp_name , @log_Message  , 1, -1            
    SET @sql_code = 'DELETE FROM ' + @table_name + ' WHERE map_job_id = ' + CAST(@map_job_id as varchar)            
            
           
            
 SET @tries = 1          
 WHILE (@retry =1)          
 BEGIN          
  BEGIN TRY          
	IF (@debug=1)  PRINT (@sql_code)  ELSE  EXEC (@sql_code)  

   BREAK            
  END TRY          
  BEGIN CATCH      
  SET @error_message = ERROR_MESSAGE()          
          
  --If this is a deadlock then try again - max retries 5 times          
  IF ( ERROR_NUMBER() = 1205 )           
   BEGIN          
              
    SET @tries = @tries + 1          
    IF (@tries > 5) -- Check whether Retry Counter reached 5          
    BEGIN          
     SET @retry=0          
     RAISERROR(@error_message, 18, 1)          
    END          
    ELSE          
    BEGIN           
     SET @retry=1          
     WAITFOR DELAY '00:00:05'       
     CONTINUE          
    END          
              
   END          
  ELSE          
   BEGIN          
     SET @retry=0          
     RAISERROR(@error_message, 18, 1)          
          
   END          
             
   END CATCH;          
 END          
            
             
            
  SET @record_pos = @record_pos + 1         
  
  END            
            
          
DROP TABLE #tmpTables             
              
END TRY          
          
BEGIN CATCH           
    SET @error_message = @sp_name + ' :: ' + ERROR_MESSAGE()        
	RAISERROR(@error_message, 16, 1)              
              
 END CATCH          

go
dba.stagetodbo
go
