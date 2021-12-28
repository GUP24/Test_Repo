CREATE PROCEDURE stage.sp_TCS_Census_Email_Info  
(                               
 @intJobID int,                              
 @varEmailBody varchar(MAX) output,                              
 @varEmailTo varchar(1000) output,                              
 @varEmailFrom varchar(1000) output,                              
 @varEmailSubject varchar(1000) output,                              
 @varEmailServer varchar(255) output,                        
 @varCustomerNumber varchar(9),        
 @varCustomerName varchar(45),        
 @varReportFolder varchar(100),        
 @varDemoRowCount int                       
)                              
                              
 AS                              
                              
  --     exec dba.stagetodbo                            
/******************************************************************                              
Purpose : This Proc will format the job completion email            
   for the Production Census Reports            
                              
Inputs  :                                    
                              
Returns :   None                              
                              
Authors : Jay Buckley 10/03/2013         
                              
History :                          
                              
Notes :                              
                              
DECLARE @intJobID   int                              
DECLARE @intAuditLogID  int                              
DECLARE @varEmailBody  varchar(8000)                              
DECLARE @varEmailTo   varchar(8000)                              
DECLARE @varEmailFrom  varchar(8000)                              
DECLARE @varEmailSubject varchar(8000)                              
                              
EXEC sp_get_TCS_Load_Email_Info @intJobID,                               
        @intAuditLogID,                              
        @varEmailBody output,                              
        @varEmailTo output,                              
        @varEmailFrom output,                              
        @varEmailSubject output                              
                              
*******************************************************************/                              
                              
 DECLARE @intError  int                              
 DECLARE @varMessage  varchar(2000)                              
 DECLARE @varSPName  varchar(100)                              
 DECLARE @varLogMsg  varchar(255)                              
                              
 DECLARE @intJobRunLogID int                              
 DECLARE @vcRegValue  varchar(255)                              
                              
                           
BEGIN TRY                 
              
 DECLARE @strDisplayName VARCHAR(255)                                                                                                              
                                                                                           
 SELECT  @strDisplayName = msa.[DisplayName]                                                                                          
  FROM mapJobs mj                                                                                            
  INNER JOIN mapServerAddresses msa                                                                                            
  ON msa.mapServerAddressesID = mj.SourceServerAddressID                                                                                            
 WHERE mj.[mapJobsID] = @intJobID                                                                                            
              
/******************************************************************                              
  Get Email Body, From, Subject, To                          
*******************************************************************/                              
 SET @varLogMsg = 'Get Email Body, From, Subject, To'                              
                              
 If @varDemoRowCount > 0        
 Begin     
  SELECT                               
   @varEmailBody = eBody.Content,                               
   @varEmailFrom = eFrom.EmailAddress,                    
   @varEmailSubject = eSub.Content,        
   @varEmailTo = eTo.EmailAddress                    
  FROM mapJobsEmailBodySubjectToMappings M                    
   INNER JOIN mapJobsEmailBody eBody                              
    ON m.emailBodyID = eBody.emailBodyID                              
   INNER JOIN mapJobsEmailFrom eFrom                              
    ON m.emailFromID = eFrom.emailFromID                              
   INNER JOIN mapJobsEmailSubject eSub                              
    ON m.emailSubjectID = eSub.emailSubjectID         
   INNER JOIN mapJobsEmailTo eTo        
    ON m.mapJobsId = eTo.mapJobsID        
  WHERE M.mapJobsId = @intJobID                         
   AND M.eeEmailTypesID = 1        
 End        
 Else        
 Begin        
  SELECT                               
   @varEmailBody = eBody.Content,                               
   @varEmailFrom = eFrom.EmailAddress,                              
   @varEmailSubject = eSub.Content,        
   @varEmailTo = eTo.EmailAddress                    
  FROM mapJobsEmailBodySubjectToMappings M                              
   INNER JOIN mapJobsEmailBody eBody                              
    ON eBody.emailBodyID = '36'                              
   INNER JOIN mapJobsEmailFrom eFrom                              
    ON m.emailFromID = eFrom.emailFromID                              
   INNER JOIN mapJobsEmailSubject eSub                              
    ON m.emailSubjectID = eSub.emailSubjectID         
   INNER JOIN mapJobsEmailTo eTo        
    ON m.mapJobsId = eTo.mapJobsID        
  WHERE M.mapJobsId = @intJobID                         
   AND M.eeEmailTypesID = 1        
 End        
                   
/******************************************************************                              
  Replace Placeholders in Email Subject                              
*******************************************************************/                              
 SET @varLogMsg = 'Replace Placeholders in Email Subject'                              
                            
 Set @varEmailSubject = REPLACE(@varEmailSubject, '$CustomerNumber$', @varCustomerNumber)    
 If (@strDisplayName not LIKE '%PROD%')    
 Set @varEmailSubject = REPLACE(@varEmailSubject, '$Environment$', 'Test')    
 else    
 Set @varEmailSubject = REPLACE(@varEmailSubject, '$Environment$', 'Production')    
 If @varDemoRowCount > 0    
 Set @varEmailSubject = REPLACE(@varEmailSubject, '$JobStatus$', 'Successfully')        
 else        
 Set @varEmailSubject = REPLACE(@varEmailSubject, '$JobStatus$', 'Unsuccessfully')        
                                 
/******************************************************************                              
  Replace Placeholders in Email Body                              
*******************************************************************/                              
                        
 SET @varLogMsg = 'Replace Placeholders in Email Body'                         
         
 Set @varEmailBody = REPLACE(@varEmailBody, '$CustomerNumber$', @varCustomerNumber)        
 If @varDemoRowCount > 0        
 Begin                     
  Set @varEmailBody = REPLACE(@varEmailBody, '$ServerFolder$', @varReportFolder)                    
  Set @varEmailBody = REPLACE(@varEmailBody, '$CustomerName$', @varCustomerName)                    
 End        
 Set @varEmailBody = @varEmailBody + '</body></html>'          
        
/******************************************************************                              
  Get Email Server                              
*******************************************************************/                              
 SET @varLogMsg = 'Get Email Server'                              
                              
 SELECT @varEmailServer = ConfigValue                              
 FROM mapJobsSchedulerConfig                              
 WHERE ConfigName = 'SMTPServer_Production'                              
                 
/******************************************************************                              
  If Parameters Are NULL set to blank                              
*******************************************************************/                              
 SET @varLogMsg = 'If Parameters Are NULL set to blank'                              
                  
 IF (@varEmailBody IS NULL)                              
  SET @varEmailBody = ''             
                      
 IF (@varEmailSubject IS NULL)                              
  SET @varEmailSubject = ''                              
                              
 IF (@varEmailServer IS NULL)                              
  SET @varEmailServer = ''                              
               
END TRY                  
                    
BEGIN CATCH                              
                              
   --Get the SP Name                              
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                              
                              
   -- Store the Error Message in the var                              
   SELECT @varMessage = 'Step:' + @varLogMsg + ';Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                              
                              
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
