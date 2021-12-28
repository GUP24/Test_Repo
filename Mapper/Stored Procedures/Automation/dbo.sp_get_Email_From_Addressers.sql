CREATE PROCEDURE stage.sp_get_Email_From_Addressers  
        (  
        @intJobsID   as int,  
        @intmapJobsEmailRequestsID as int,  
        @intSentFlag as int = 0,  
        @intActive  as int = 1  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will   
  
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : Hung Bui  02/28/2003  
  
History:    Ben Knox    10/3/2011   Added ability to specify diffent FROM for different bodies.  
  
Notes:    
  
Sample:  
  
DECLARE @varValue varchar(255)  
  
exec  sp_get_Email_From_Addressers 49, 12  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
DECLARE @intEmailTypeID smallint  
DECLARE @intFromID  int  
  
/**************************************************************  
SELECT  DISTINCT ef.EmailAddress  
FROM    mapjobsemailrequests AS er  
  INNER JOIN mapjobsemailfrom AS ef   
   ON ef.eeemailtypesid = er.eeemailtypesid   
WHERE   er.mapjobsid = @intJobsID  
AND    er.sentflag = @intSentFlag  
AND  er.mapJobsEmailRequestsID = @intmapJobsEmailRequestsID  
AND    ef.active = @intActive  
  
  
select distinct jef.EmailAddress from mapJobsEmailRequests as jmr inner join mapJobsEmailTo as jet   
on jmr.mapJobsID = jet.mapJobsID   
and jmr.eeEmailTypesID = jet.eeEmailTypesID  
inner join mapJobsEmailFrom as jef on  
jet.emailBodyID = jef.emailBodyID  
where jmr.mapJobsEmailRequestsID = @intmapJobsEmailRequestsID  
***************************************************************/  
  
select @intEmailTypeID = eeEmailTypesID from mapJobsEmailRequests   
where mapJobsEmailRequestsID = @intmapJobsEmailRequestsID  
  
select @intFromID = emailFromID from mapJobsEmailBodySubjectToMappings  
where mapJobsID = @intJobsID and eeEmailTypesID = @intEmailTypeID  
  
if(@intFromID is null)  
 select @intFromID = emailFromID from mapJobsEmailBodySubjectToMappings  
 where mapJobsID = -1 and eeEmailTypesID = @intEmailTypeID  
  
select EmailAddress from mapJobsEmailFrom   
where emailFromID = @intFromID  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  
  GOTO ERRORHANDLER  
 END  
  
RETURN  
  
ERRORHANDLER:  
 --Get the SP Name  
 SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'  
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'  
   END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN

go
dba.stagetodbo
go
