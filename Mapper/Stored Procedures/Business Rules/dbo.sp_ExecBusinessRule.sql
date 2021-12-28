CREATE procedure stage.sp_ExecBusinessRule       
         (       
         @intEmployersId  int,       
         @intJobsId    int,      
         @intProcessOrder  int ,    
         @intJobsQueueID  int=0       
         )      
      
/******************************************************************      
Purpose :    This will process all the business Rules in order.      
  This will be called from Scheduler, and look at      
   the process order table.  It will process all      
   the bRules that are in order, and then return back      
   the last Process Order that happened, and       
   therefore it returns control back to the scheduler      
         
History: Chris Richards  6/17/2003 Modified      
  Changed the process so that it would just process      
  1 rule at a time -      
  this will help with the logging and job processor      
  can run just one thing at a time.      
      
  Nathan Johnson  10/21/2004 Modified      
  Removed code to lookup the EmployersID based on JobsID      
  so we can use the EmployerOverride key.        
      
  Gaye Finn 07/16/2012:     
 Added optional JobsQueueID parameter, and allow this to be used in Business Rules.    
        
Inputs  :    EmployersID      
  JobID      
  The Process order from the mapProcessOrder Table      
        
Returns :    The Last ProcessOrder that occured      
*******************************************************************/      
AS      
      
SET NOCOUNT ON      
      
/******************************************************************      
Purpose :   This will process all the business Rules in order.      
   This will be called from Scheduler, and look at      
   the process order table.  It will process all      
   the bRules that are in order, and then return back      
   the last Process Order that happened, and       
   therefore it returns control back to the scheduler      
         
        
Inputs  :  JobID      
   The Process order from the mapProcessOrder Table      
        
Returns :   The Last ProcessOrder that occured      
*******************************************************************/      
      
      
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
      
DECLARE @varSql   varchar(5000)      
DECLARE @intActive  int      
DECLARE @intBRuleID  int      
      
      
/****************************      
* Get the Business Rule ID      
*****************************/      
SELECT @intBRuleID = Value      
FROM mapProcessOrder      
WHERE mapJobsID = @intJobsID      
AND  ProcessOrder = @intProcessOrder      
      
IF   @intBRuleID IS NULL      
  BEGIN      
      
  SET  @intError = 2      
  GOTO ERRORHANDLER      
      
  END      
      
/****************************      
* Get the Sql Statement      
*****************************/      
SELECT @varSql  = SqlOrSp      
FROM mapBusinessRules      
WHERE mapBusinessRulesID = @intBRuleID      
AND  Active = 1      
      
IF  @varSql IS NULL      
  BEGIN      
        
  SET  @intError = 3      
  GOTO ERRORHANDLER      
       
  END      
        
      
-- removed by NJohnson 10/21/2004 to allow EmployerOverride.      
/****************************      
* Get the Employer  ID      
*****************************/      
/*      
SELECT @intEmployersID = mapEmployersID      
FROM mapJobs      
WHERE mapJobsID = @intJobsID      
*/      
      
--Replace the Sql Var's      
SET @varSql = REPLACE(@varSql, '@intEmployersID', @intEmployersID)      
SET @varSql = REPLACE(@varSql, '@intJobsID', @intJobsID)      
SET @varSql = REPLACE(@varSql, '@intJobsQueueID', @intJobsQueueID)        
--Run the BRule      
exec (@varSql)      
      
IF @@ERROR != 0      
 BEGIN      
 SET  @intError = 1      
 GOTO ERRORHANDLER      
 END      
      
     
--Commit Transaction BR      
SELECT  @intProcessOrder      
RETURN      
      
      
      
ERRORHANDLER:      
 --Get the SP Name      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 1 THEN 'Error running the Business Rule'      
   WHEN 2 THEN 'There was no Business Rule specified in the Value field in the mapProcessOrder Table'      
   WHEN 2 THEN 'No Active Business Rule with the specified ID - ' + CAST(ISNULL(@intBRuleID,'') as varchar)      
   END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN -1      

go
dba.stagetodbo
go
