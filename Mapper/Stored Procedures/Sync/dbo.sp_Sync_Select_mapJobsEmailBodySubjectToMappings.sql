CREATE PROCEDURE stage.sp_Sync_Select_mapJobsEmailBodySubjectToMappings
        (  
        @intEmployersID as int,   
        @intJobsID  as int  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc is used to sync EmailBodySubjectToMappings  
  
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : Patrick Killalea 13/Jan/2012
  
History:   
  
Notes:    
  
Sample:  
  
DECLARE @varValue varchar(255)  
  
exec  sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT  
  
SELECT @varValue  
  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
  
SELECT  
	[mapJobsEmailMappingsID],
	[mapJobsId],
	[eeEmailTypesID],
	[emailSubjectID],
	[emailBodyID],
	[emailFromID]
FROM  [mapJobsEmailBodySubjectToMappings]  
WHERE mapJobsID = @intJobsID  
  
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
