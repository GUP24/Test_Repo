CREATE PROCEDURE stage.sp_mcc_JobsEmailTo  
(      
 @mapJobsID int,    
 @emailAddress varchar(100)  
)   
AS  
  
/******************************************************************  
Purpose : This Proc will insert a new email into the mapJobsEmailTo Table  
Inputs  :   mapJobsID - ID pertaining to job, emailAddress - email address of recepient    
Returns :   None  
Authors : Felipe De Jesus  06/22/2012  
History :   
Notes :    
*******************************************************************/  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
INSERT INTO mapJobsEmailTo(mapJobsID,eeEmailTypesID,EmailAddress,Active)  
Values(@mapJobsID,'6',@emailAddress,'0')  
  
IF @@ERROR != 0   
 BEGIN  
  GOTO ERRORHANDLER  
 END  
  
RETURN  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage = 'Error There was a problem retrieving the data'     
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
