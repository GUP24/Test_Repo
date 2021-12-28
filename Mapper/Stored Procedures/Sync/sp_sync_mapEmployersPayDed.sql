CREATE PROCEDURE [STAGE].[sp_sync_mapEmployersPayDed] 
        (  
        @intJobsID  as int  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will   
  
Inputs  :   JobID  
    
Returns :   None  
  
Authors :  G Finn 02/13/2012
  
History:   
  
Notes:    
  
S
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
  
SELECT e.*  
FROM mapEmployersPayDed e  
  INNER JOIN mapJobs j on e.mapEmployersID = j.mapEmployersID  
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
