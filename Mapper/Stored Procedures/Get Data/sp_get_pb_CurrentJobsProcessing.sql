CREATE PROCEDURE [dbo].[sp_get_pb_CurrentJobsProcessing]  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will return any jobs with a status of 50. for Plane.Biz  
  
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : Richard W Collins  Created  10/23/2008  
  
History:   
  
Notes:    
  
Sample:  
  
exec  sp_get_pb_CurrentJobsProcessing   
*******************************************************************/  
  
DECLARE @intError  int  
  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
DECLARE @vcHistory  varchar(75)  
  
DECLARE @vcSQL   varchar(4000)  
  
SELECT mjq.* , mj.jobname, mj.Direction  
FROM   mapJobsQueue AS mjq    
  INNER JOIN mapJobs AS mj ON mj.mapJobsID = mjq.mapJobsID    
WHERE   mjq.[Status]  = 50  
AND    mj.[ActiveJob]  = 1    
  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
-- OFF, no warning is issued.  
SET ANSI_WARNINGS ON  
  
  
RETURN  
  
  
ERRORHANDLER:  
 -- OFF, no warning is issued.  
 SET ANSI_WARNINGS ON  
  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error! Cannot return jobs currently processing'  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN 

go
dba.stagetodbo
go
