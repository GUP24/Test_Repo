CREATE procedure [STAGE].[sp_ExecSQL]     
         (     
         @intEmployersId  int,     
         @intJobsId    int,   
         @intJobsQueueID  int=0  ,  
         @strSQL  VARCHAR(MAX)  
            
         )    
    
/******************************************************************    
Purpose :    This will Execute a SQL Script   
  
History   
Gaye Finn 02/05/2013 Created  
  
    
*******************************************************************/    
AS    
    
SET NOCOUNT ON    
  
 BEGIN TRY   
    
DECLARE @intError  int    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
   
--Replace the Sql Var's    
SET @strSQL = REPLACE(@strSQL, '@intEmployersID', @intEmployersID)    
SET @strSQL = REPLACE(@strSQL, '@intJobsID', @intJobsID)    
SET @strSQL = REPLACE(@strSQL, '@intJobsQueueID', @intJobsQueueID)      
--Run the SQL  
EXECUTE (@strSQL)    
    
  
  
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
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intJobsQueueID, 0, 'Error', @varMessage, 0 ,0                  
                     
                     
   RAISERROR(@varMessage, 16, 1)                  
                  
 END CATCH 

go
dba.stagetodbo
go
