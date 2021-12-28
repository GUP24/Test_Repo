CREATE PROCEDURE [STAGE].[sp_ReorganizeTranformIndexes]              
       (              
		@intClientID INT,       
        @intJobID    INT,        
        @intJobsQueueID  INT                 
       )              
              
              
AS              
              
              
/******************************************************************              
Purpose :  This Proc will `reorganize the Transform Table Indexes       
              
Inputs  :   JobID              
                
Returns :   None              
              
Authors : Gaye Finn   02/05/2013              
              
      
Notes:              
              
*******************************************************************/              
              
DECLARE @intError   int              
DECLARE @varMessage   varchar(2000)              
DECLARE @varSPName   varchar(100)              
DECLARE @varLogMsg   varchar(255)              
      
DECLARE @strTransformTablePrefix    VARCHAR(200)      
               
DECLARE @varIndexSQL     varchar(8000)              
DECLARE @recordCount   int              
DECLARE @recordPosition   int            
DECLARE @varTableName   varchar(100)             
           
          
DECLARE @ErrorMessage VARCHAR(4000)           
DECLARE @ErrorSeverity INT           
DECLARE @ErrorState INT           
                       
      
      
BEGIN TRY          
           
SELECT @varSPName = OBJECT_NAME(@@PROCID)                   
              
                              
/*************************************************************************                        
 GET JOB PARAMETERS                        
*************************************************************************/                        
SET @varLogMsg = 'Get Job Parameters'                        
                   
SELECT                     
@strTransformTablePrefix =  IT.TransformTablePrefix        
FROM         
mapJobs J        
INNER JOIN        
mapInterfaceTypes  IT  ON J.mapInterfaceTypeID=IT.mapInterfaceTypeID        
WHERE    
J.mapJobsID=   @intJobID                 
                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName, @varLogMsg       
      
      
      
 /*************************************************************************                        
 GET THE TABLES TO PURGE                       
*************************************************************************/         
            
CREATE TABLE #tmpTables (recordPosition int identity(1,1), TableName varchar(100))            
            
INSERT INTO #tmpTables (TableName)      
SELECT DISTINCT Name FROM sys.tables    
WHERE    
TYPE = 'U'    
AND Name LIKE @strTransformTablePrefix + '%'        
AND SCHEMA_NAME(schema_id) = 'dbo'    
    
            
SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpTables             
            
-- Loop through all the tables               
WHILE (@recordPosition <= @recordCount)              
          
 BEGIN            
            
  SELECT  @varTableName = TableName             
  FROM #tmpTables              
  WHERE recordPosition = @recordPosition              
          
  SET @varLogMsg = 'Starting Reorganize Index for table:' + @varTableName      
  SET @varIndexSQL = 'ALTER INDEX ALL ON ' + @varTableName + ' REORGANIZE'
  EXEC (@varIndexSQL)
         
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName , @varLogMsg, 1, -1           
             
       
  
 
  SET @recordPosition = @recordPosition + 1   
            
END
            
          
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
