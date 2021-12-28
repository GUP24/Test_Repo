CREATE PROCEDURE stage.sp_get_JobPrefs
(
	@intJobID int
)

AS  
  
/******************************************************************  
Purpose	:	This Proc will get the Job Preferences for the specified
			JobID			
Inputs  :	@intJobID - mapJobsID to get preferences for
    
Returns :	
  
Authors :	Jeremy Gannaway		05/20/2012
  
History	:    
 
Notes	:  

*******************************************************************/  

SELECT *
FROM mapJobsPrefs
WHERE mapJobsID = @intJobID

GO

EXEC	dba.StageToDBO

GO