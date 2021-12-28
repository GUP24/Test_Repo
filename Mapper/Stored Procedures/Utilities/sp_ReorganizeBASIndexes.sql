CREATE PROCEDURE [STAGE].[sp_ReorganizeBASIndexes]                    
       (                    
  @intClientID INT,             
        @intJobID    INT,              
        @intJobsQueueID  INT                       
       )                    
                    
                    
AS                    
                    
                    
/******************************************************************                    
Purpose :  This Proc will `reorganize the BAS Table Indexes             
                    
Inputs  :   JobID                    
                      
Returns :   None                    
                    
Authors : Gaye Finn   02/05/2013                    
                    
            
Notes:                    
                    
*******************************************************************/                    
                    
DECLARE @intError   int                    
DECLARE @varMessage   varchar(2000)                    
DECLARE @varSPName   varchar(100)                    
DECLARE @varLogMsg   varchar(255)                    
      
                     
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
 GET THE TABLES TO REORGANIZE                             
*************************************************************************/               
                  
CREATE TABLE #tmpTables (recordPosition int identity(1,1), TableName varchar(100))                  
                  
INSERT INTO #tmpTables (TableName)            
SELECT DISTINCT Name FROM sys.tables          
WHERE          
TYPE = 'U'          
AND Name LIKE 'bas%'            
AND SCHEMA_NAME(schema_id) = 'dbo'          
          
                  
SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpTables                   
                  
-- Loop through all the tables                     
WHILE (@recordPosition <= @recordCount)                    
                
 BEGIN                  
                  
  SELECT  @varTableName = TableName                   
  FROM #tmpTables                    
  WHERE recordPosition = @recordPosition                    
                
  SET @varLogMsg = 'Starting Reorganize Index for table:' + @varTableName            
  SET @varIndexSQL = 'ALTER INDEX ALL ON ' + @varTableName + ' REORGANIZE '      
  EXEC (@varIndexSQL)      
       
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobsQueueID, 0, @varSPName , @varLogMsg, 1, -1                 
                   
             
        
       
  SET @recordPosition = @recordPosition + 1         
                  
END      
                  
                
DROP TABLE #tmpTables                   
                    
END TRY                
                
BEGIN CATCH                 
                    
SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                            
SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                    
RAISERROR(@varMessage, 16, 1)                    
                    
 END CATCH 

go
dba.stagetodbo
go
