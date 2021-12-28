CREATE PROCEDURE stage.sp_get_TCS_Aging_Email_Info                      
(                       
 @intJobID int,                      
 @intAuditLogID int,                      
 @varEmailBody varchar(MAX) output,                      
 @varEmailTo varchar(1000) output,                      
 @varEmailFrom varchar(1000) output,                      
 @varEmailSubject varchar(1000) output,                      
 @varEmailServer varchar(255) output,                
 ---@varClmOffice varchar(3),                
 @varFieldOffice varchar(25),
 @varCustExtDT varchar(26),                
 @varCustomerName varchar(40),                
 @varCustomerNumber varchar(9),                
 @varExtEmails varchar(1000),                
 @varIntEmails varchar(1000),                
 @varUnumLoadDate varchar(26)                
)                      
                      
 AS                      
                      
  --     exec dba.stagetodbo                    
/******************************************************************                      
Purpose : This Proc will get email information for the TCS Aged Customers                      
                      
Inputs  :                            
                      
Returns :   None                      
                      
Authors : Jay Buckley 05/13/2013                    
                      
History : Jay 7/9/2021 TASK0448119 changed ClmOffice to FieldOffice and increased
            size from 3 to 25
                      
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
          
/******************************************************************                      
  Get Email Body, From, Subject                      
*******************************************************************/                      
 SET @varLogMsg = 'Get Email Body, From, Subject'                      
                      
 SELECT                       
  @varEmailBody = eBody.Content,                       
  @varEmailFrom = eFrom.EmailAddress,                      
  @varEmailSubject = eSub.Content            
 FROM mapJobsEmailBodySubjectToMappings M                      
  INNER JOIN mapJobsEmailBody eBody                      
   ON m.emailBodyID = eBody.emailBodyID                      
  INNER JOIN mapJobsEmailFrom eFrom                      
   ON m.emailFromID = eFrom.emailFromID                      
  INNER JOIN mapJobsEmailSubject eSub                      
   ON m.emailSubjectID = eSub.emailSubjectID                      
 WHERE M.mapJobsId = @intJobID                     
  AND M.eeEmailTypesID = 9              
           
/******************************************************************                      
  Set Email To                      
*******************************************************************/                      
 SET @varLogMsg = 'Set Email To'                      
                    
 SET @varEmailTo = @varIntEmails          
 If @varEmailTo is NULL          
  or @varEmailTo = ''          
  SET @varEmailTo = 'tcssystems@unum.com'           
           
  ---SET @varEmailTo = 'GFinn@unum.com,JBuckley@unum.com'  --- for parallel test remove for prod        
           
                     
/******************************************************************                      
  Replace Placeholders in Email Subject                      
*******************************************************************/                      
 SET @varLogMsg = 'Replace Placeholders in Email Subject'                      
                    
 IF (@varCustomerName IS NULL or @varCustomerName = ' ')                      
  SET @varCustomerName = 'Undetermined'                 
               
 If (@varUnumLoadDate is NULL or @varUnumLoadDate = ' ')              
  Set @varUnumLoadDate = '2012-12-01-00.00.00.000'              
                         
 Set @varEmailSubject = REPLACE(@varEmailSubject, '$CustomerName$', @varCustomerName)                
 Set @varEmailSubject = REPLACE(@varEmailSubject, '$LoadDate$', Left(@varUnumLoadDate ,10))                
                         
/******************************************************************                      
  Replace Placeholders in Email Body                      
*******************************************************************/                      
                
 SET @varLogMsg = 'Replace Placeholders in Email Body'                 
              
 IF (@varCustomerNumber IS NULL or @varCustomerNumber = ' ')                      
  SET @varCustomerNumber = 'Unknown'                 
               
 If (@varCustExtDT is NULL or @varCustExtDT = ' ')              
  Set @varCustExtDT = 'Unknown'              
                 
 Set @varEmailBody = REPLACE(@varEmailBody, '$CustomerNumber$', @varCustomerNumber)                
 Set @varEmailBody = REPLACE(@varEmailBody, '$CustomerName$', @varCustomerName)                
 Set @varEmailBody = REPLACE(@varEmailBody, '$LoadDate$', @varUnumLoadDate)                
 Set @varEmailBody = REPLACE(@varEmailBody, '$CustDate$', @varCustExtDT)                
            
 If @varExtEmails = ' ' or @varExtEmails is NULL            
  Set @varEmailBody = REPLACE(@varEmailBody, '$ExternalEmails$', ' ')            
 else            
  Set @varEmailBody = REPLACE(@varEmailBody, '$ExternalEmails$', 'External Email Addresses:')            
  Set @varExtEmails = REPLACE(@varExtEmails, ';', '<br>')          
  Set @varEmailBody = @varEmailBody + @varExtEmails          
            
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