CREATE PROCEDURE [STAGE].sp_TCS_JobLogic_VRS_ExceptionReport   
       (                                            
  @intClientID    as int,                                             
  @intJobID      as int,                                          
  @intSystemID  as int,                                          
  @intJobRunLogID  as int,                                          
  @intTestMode    as int,                                            
  @intAuditMode    as int,                                            
  @intTrackChanges as int                                            
       )                                            
                                            
                                            
AS                                            
                                            
   --EXEC DBA.STAGETODBO                                         
/******************************************************************                                            
Purpose :   
Perform custom job logic for the VRS Exception Report.   
It will set the Email Subject and Body accordingly                                            
                                            
Inputs  :                                             
                                          
Returns :   None                                            
                                            
Authors : G Finn  04/11/2012                                            
                                            
History:                                              
                                           
Notes:                                            
                                           
*******************************************************************/                                            
                                          
/*                                          
 DECLARE @intClientID  int                                          
 DECLARE @intJobID   int                                          
 DECLARE @intSystemID  int                                          
 DECLARE @intJobRunLogID  int                                          
 DECLARE @intTestMode  int                                          
 DECLARE @intAuditMode  int                                          
 DECLARE @intTrackChanges int                                          
                                          
 SET  @intClientID  = 20019                                          
 SET  @intJobID    = 1994                                        
 SET  @intSystemID  = 3                                          
 SET  @intJobRunLogID  = -1                                          
 SET  @intTestMode   = 1                                          
 SET  @intAuditMode  = 0                                          
 SET  @intTrackChanges = 0                                          
                                           
 EXEC sp_TCS_JobLogic_VRS_ExceptionReport      
   @intClientID,                                          
         @intJobID,                                          
         @intSystemID,                                          
         @intJobRunLogID,                                          
         @intTestMode,                                          
         @intAuditMode,                                          
         @intTrackChanges                                          
*/                                          
                                          
                                            
DECLARE @intError   int                                            
DECLARE @varMessage   varchar(2000)                                            
DECLARE @varSPName   varchar(100)       
DECLARE @varLogMsg   varchar(255)                                          
                                          
DECLARE @vcRegValue   varchar(255)                                          
DECLARE @intPayFrequency int                                          
DECLARE @dtPayStart   datetime                                            
DECLARE @dtPayEnd   datetime                                            
DECLARE @runDate   datetime       
DECLARE @strPayRollDate  VARCHAR(4)                                 
   
                                         
                                 
                                        
/******************************************************************                                            
  Set Run Date  using details from the 1993 job                                         
*******************************************************************/                                             
SET @varLogMsg = 'Set Run Date'                                             
                                            
EXEC sp_mapGetDBRegValue @intClientID,                                             
       1993,                                             
       'JobRunDate',                                            
       @vcRegValue OUTPUT                                 
                                                   
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                            
BEGIN                                            
 SET @runDate = CAST(GETDATE() AS DATE)                                         
END                                            
ELSE                                            
BEGIN                                            
 SET @runDate = CONVERT(date, @vcRegValue)                                            
END                                            
                                            
SET @vcRegValue = NULL                                            
                                            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                             
                                            
                                          
/******************************************************************                                          
  Get Reporting Period Dates                                          
*******************************************************************/                                          
                                           
SET @varLogMsg = 'Get Reporting Period Dates'                                           
                                          
SET @vcRegValue = NULL                                          
                                          
SET @dtPayStart = DATEADD(dd,-(DAY(DATEADD(mm,1,@runDate))-1),DATEADD(mm,-1,@runDate))                                         
SET @dtPayEnd = DATEADD(dd, -DAY(DATEADD(m,1,@runDate)), DATEADD(m,0,@runDate))                                           
                   
SET @strPayRollDate = CAST(RIGHT(YEAR(@dtPayEnd),2) AS CHAR(2))+RIGHT('0'+CAST(MONTH(@dtPayEnd)AS VARCHAR(10)),2)  
   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg    
   
   
 /******************************************************************                                          
  Determine the type of email to be sent - either a success or an email attachment                                    
*******************************************************************/   
DECLARE @bExceptionsExists BIT  
DECLARE @strExceptionsMessage varchar(1000)  
DECLARE @strExceptionsSubject varchar(1000)  
DECLARE @dPercentage DECIMAL (6,2)  
SET @bExceptionsExists=0  
SET @strExceptionsMessage=''  
  
SELECT @bExceptionsExists=1   
WHERE EXISTS (  
 SELECT TOP 1 * FROM DataIOGenericBAS  
 WHERE mapRecordType='D' AND mapJobId = 1993   
 AND (Field31 IS NOT NULL OR (Field32 IS NOT NULL AND Field24='Closed'))  
 )  
   
   
   
   
 IF (@bExceptionsExists=1  )  
 BEGIN  
     
   SET @strExceptionsMessage='The MER file contains employees that have a RTW or Closure Date.<CRLF><CRLF>Please see the attached list of exceptions (along with SSN) that have met the RTW or closure criteria.<CRLF><CRLF><CRLF><CRLF>'  
   UPDATE mapJobsEmailTo SET Active=0 WHERE mapJobsId=@intJobID AND eeEmailTypesID=1  
   UPDATE mapJobsEmailTo SET Active=1 WHERE mapJobsId=@intJobID AND eeEmailTypesID=6  
 END  
 ELSE  
 BEGIN  
   UPDATE mapJobsEmailTo SET Active=1 WHERE mapJobsId=@intJobID AND eeEmailTypesID=1  
   UPDATE mapJobsEmailTo SET Active=0 WHERE mapJobsId=@intJobID AND eeEmailTypesID=6  
 END  
     
                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                    
                                          
  
                      
/******************************************************************                               
Determine the other body text which needs to be added to the email.                                       
*******************************************************************/                                                   
--SET @varLogMsg = 'Determine the other body text'                                                   
                          
--  SELECT @dPercentage = CAST(Field20 AS DECIMAL(6,2)) FROM DataIOGenericBAS  
-- WHERE mapRecordType='1' AND mapJobId = 1993                         
   
--IF (@dPercentage BETWEEN 3 AND 10)        
-- BEGIN                                      
--  SET @strExceptionsMessage=@strExceptionsMessage + 'The total amount of the Life Based Pay or Credible Compensation between the current file and the previous file is between 3% and 10%.'              
--  SET @strExceptionsMessage=@strExceptionsMessage + '<CRLF><CRLF>Percent difference = '  + CAST(@dPercentage AS VARCHAR(10))                                              
-- END  
      
--IF (@dPercentage>10)        
-- BEGIN                                        
--  SET @strExceptionsMessage=@strExceptionsMessage + 'The total amount of the Life Based Pay or Credible Compensation between the current file and the previous file is greater than 10%.'              
--  SET @strExceptionsMessage=@strExceptionsMessage + '<CRLF><CRLF>Percent difference = '  + CAST(@dPercentage AS VARCHAR(10))                                              
-- END                                    
                                               
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                              
                      
                      
   
/******************************************************************                               
Determine the subject of the message                       
*******************************************************************/                                                   
SET @varLogMsg = 'Determine the subject of the message'                           
                      
IF (@bExceptionsExists=0) AND LEN(@strExceptionsMessage)=0   
 BEGIN  
  SET @strExceptionsSubject= 'The VRS Monthly Employee Report (' +  @strPayRollDate + ') has Passed and has been sent via FTP.'                     
 END  
ELSE  
 BEGIN  
  SET @strExceptionsSubject= 'The VRS Monthly Employee Report (' +  @strPayRollDate + ') has Passed with the following exceptions'                     
 END           
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
  
/******************************************************************                               
Set the subject and body of the message                       
*******************************************************************/                      
SET @varLogMsg = 'Set the subject and body of the message'     
                      
UPDATE mapJobsEmailSubject  
SET Content = @strExceptionsSubject  
WHERE emailSubjectID IN (SELECT emailSubjectID FROM mapJobsEmailBodySubjectToMappings WHERE mapJobsId=@intJobID)  
  
  
UPDATE mapJobsEmailBody  
SET Content = @strExceptionsMessage  
WHERE emailBodyID IN (SELECT emailBodyID FROM mapJobsEmailBodySubjectToMappings WHERE mapJobsId=@intJobID)  
  
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                        
                                          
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
