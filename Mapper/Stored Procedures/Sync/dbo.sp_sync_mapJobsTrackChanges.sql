CREATE PROCEDURE stage.sp_sync_mapJobsTrackChanges 
        (  
        @intJobsID  as int  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will  get the list of BATL Track Change entries for a Job
  
Inputs  :   JobID  
  
    
Returns :   None  
  
Authors : G Finn	11/16/2010
  
History:   
  
Notes:    
  
 
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
  
BEGIN TRY  
  
SELECT  
	*  
FROM  
	mapJobsTrackChanges  
WHERE 
	mapJobsID = @intJobsID  
ORDER BY  
  mapJobsID,  
  mapTablesID
    
  


END TRY  
  
BEGIN CATCH  


SELECT @varSPName = OBJECT_NAME(@@PROCID)  
  
   -- Store the Error Message in the var  
  SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)  
     
   --This will Raise the Error with the SP Name :: Error Message Set Above  
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
     
    
     
   RAISERROR(@varMessage, 16, 1)  
  
  
END CATCH;  

go
dba.stagetodbo
go
