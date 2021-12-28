CREATE PROCEDURE stage.sp_get_AutoLoadConfig
(
	@intJobID int
)

AS  
  
/******************************************************************  
Purpose	:	This Proc will get the AutoLoad configuration for the 
			specified JobID			
Inputs  :	@intJobID - mapJobsID to get config for
    
Returns :	
  
Authors :	Jeremy Gannaway		04/09/2013
  
History	:    
 
Notes	:  

*******************************************************************/  

SELECT *
FROM mapAutoLoadConfig
WHERE mapJobsID = @intJobID

GO

EXEC	dba.StageToDBO

GO