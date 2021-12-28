CREATE PROCEDURE [STAGE].[sp_ClearOutputTables]              
       (              
  @intClientID INT,       
        @intJobID    INT,        
        @intJobsQueueID  INT                 
       )              
              
              
AS              
              
              
/******************************************************************              
Purpose :  This Proc will clear the Output tables per Job.              
              
Inputs  :   JobID              
                
Returns :   None              
              
Authors : Gaye Finn   02/05/2013              
              
      
Notes:              
              
*******************************************************************/              
              
DECLARE @intError   int              
DECLARE @varMessage   varchar(2000)              
DECLARE @varSPName   varchar(100)              
DECLARE @varLogMsg   varchar(255)              
      
DECLARE @strOutputTablePrefix    VARCHAR(200)      
               
DECLARE @varSQL     varchar(8000)              
DECLARE @recordCount   int              
DECLARE @recordPosition   int            
DECLARE @varTableName   varchar(100)             
DECLARE @Tries tinyint              
          
DECLARE @ErrorMessage VARCHAR(4000)           
DECLARE @ErrorSeverity INT           
DECLARE @ErrorState INT           
DECLARE @bRetry BIT =1                            
      
      
BEGIN TRY          
           
SELECT @varSPName = OBJECT_NAME(@@PROCID)                   
              
                              
/*************************************************************************                        
 GET JOB PARAMETERS                        
*************************************************************************/                        
SET @varLogMsg = 'Get Job Parameters'                        
                   
SELECT                     
@strOutputTablePrefix =  IT.OutputTablePrefix        
FROM         
mapJobs J        
INNER JOIN        
mapInterfaceTypes  IT  ON J.mapInterfaceTypeID=IT.mapInterfaceTypeID        
WHERE  
J.mapJobsID=@intJobID                    
                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg       
      
      
      
 /*************************************************************************                        
 GET THE TABLES TO PURGE                       
*************************************************************************/         
            
CREATE TABLE #tmpTables (recordPosition int identity(1,1), TableName varchar(100))            
            
INSERT INTO #tmpTables (TableName)              
  
SELECT DISTINCT Name FROM sys.tables  
WHERE  
TYPE = 'U'  
AND Name LIKE @strOutputTablePrefix + '%'      
AND SCHEMA_NAME(schema_id) = 'dbo'  
  
       
            
SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpTables             
            
-- Loop through all the tables               
WHILE (@recordPosition <= @recordCount)              
          
 BEGIN            
            
  SELECT  @varTableName = TableName             
  FROM #tmpTables              
  WHERE recordPosition = @recordPosition              
          
  SET @varLogMsg = 'Starting Purging for table:' + @varTableName                  
  SET @varSQL = 'DELETE FROM ' + @varTableName + ' WHERE mapJobId = ' + CAST(@intJobID as varchar)            
            
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName , @varLogMsg, 1, -1           
            
 SET @Tries = 1          
 WHILE (@bRetry =1)          
 BEGIN          
  BEGIN TRY          
   EXEC (@varSQL)           
   BREAK            
  END TRY          
  BEGIN CATCH          
  SET @ErrorMessage = ERROR_MESSAGE()          
          
 --If this is a deadlock then try again - max retries 5 times          
  IF ( ERROR_NUMBER() = 1205 )           
   BEGIN          
              
    SET @Tries = @Tries + 1          
    IF (@Tries > 5) -- Check whether Retry Counter reached 5          
    BEGIN          
     SET @bRetry=0          
     RAISERROR(@ErrorMessage, 18, 1)          
    END          
    ELSE          
    BEGIN           
     SET @bRetry=1          
     WAITFOR DELAY '00:00:05'          
     CONTINUE          
    END          
              
   END      
  ELSE          
   BEGIN          
     SET @bRetry=0          
     RAISERROR(@ErrorMessage, 18, 1)          
          
   END          
             
   END CATCH;          
 END          
            
             
            
  SET @recordPosition = @recordPosition + 1         END            
            
          
DROP TABLE #tmpTables             
              
END TRY          
          
BEGIN CATCH           
              
             
 --Get the SP Name              
SELECT @varSPName = OBJECT_NAME(@@PROCID)


          
           
 --This will Raise the Error with the SP Name :: Error Message Set Above              
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@ErrorMessage,'')              
 RAISERROR(@varMessage, 16, 1)              
              
 END CATCH 

go
dba.stagetodbo
go
