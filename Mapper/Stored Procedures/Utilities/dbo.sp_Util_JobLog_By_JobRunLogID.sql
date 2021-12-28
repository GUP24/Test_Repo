CREATE PROCEDURE stage.sp_Util_JobLog_By_JobRunLogID      
        (
        @intJobID as int,
        @intJobRunLogID as int      
        )      
      
      
AS      
      
      
/******************************************************************      
Purpose : This Proc will return relavent job information based on 
          JobQueueID
      
Inputs  :   mapJobID, JobRunLogID      
         
        
Returns :   None      
      
Authors : Richard W Collins	05/08/2015
      
History: 
      
Notes:        
      
Sample:      
      
DECLARE  @intJobRunLogID int      
      
SET   @intJobRunLogID = 84381      
      
EXEC   sp_Util_JobLog_By_JobRunLogID  @intJobRunLogID      
      
      
      
*******************************************************************/      
      
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
DECLARE @intJobsID int 
/*      
      
DECLARE @intJobsQueueID int      
SET  @intJobsQueueID = 84381      
      
*/      

SELECT DataProcessorCommand,DataProcessorDetails,CommandCompletionDateTime
FROM mapDataProcessorMonitor
WHERE mapJobsID = @intJobID
and mapFileLoadLogID= @intJobRunLogID
order by CommandCompletionDateTime ASC

IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
      
  GOTO ERRORHANDLER      
 END      
      
      
RETURN      
      
      
ERRORHANDLER:      
 --Get the SP Name      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


      

      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 

go
dba.stagetodbo
go
