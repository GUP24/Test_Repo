CREATE PROCEDURE [dbo].[sp_sync_IncidentTickets]  
(  
 @intJobsID  as int  
)  
  
AS  
  
SET NOCOUNT ON  
/******************************************************************  
Purpose : This Proc will return the data in mapIncidentTickets 
Inputs : JobID    
Returns :   
Authors : Seamus Cunningham  09/Oct/2015  QC# 204578  
History :   
Notes :  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
   
-- get data from mapIncidentTickets  
SELECT IT.*
FROM mapIncidentTickets IT  
WHERE IT.mapJobsID = @intJobsID   
  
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
