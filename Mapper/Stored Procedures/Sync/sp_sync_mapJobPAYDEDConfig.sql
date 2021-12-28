CREATE PROCEDURE [dbo].[sp_sync_mapJobPAYDEDConfig]    
     (    
      @intJobsID  as int    
     )    
    
    
AS    
    
/******************************************************************    
Purpose : This Proc will return data for the mapJobPAYDEDConfig Table    
Inputs  :   JobID      
Returns :   None    
Authors : G Finn  03/06/2012   
History :     
Notes :      
*******************************************************************/    
    
DECLARE @intError  int    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
    
SELECT *    
FROM mapJobPAYDEDConfig    
WHERE mapJobID = @intJobsID    
    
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
