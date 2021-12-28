CREATE PROCEDURE stage.sp_update_DisableEmail
(
	@intJobID int
)

AS  
  
/******************************************************************  
Purpose	:	This Proc will set all email recipients to inactive

Inputs  :				
    
Returns :	
  
Authors :	Jeremy Gannaway		05/20/2012
  
History	:    
 
Notes	:  

*******************************************************************/  

UPDATE mapJobsEmailTo
SET Active = 0,
	DataChangeDate = GETDATE(), 
	AuditLogonID = SUSER_SNAME()
WHERE mapJobsID = @intJobID
	AND Active = 1

GO

EXEC	dba.StageToDBO

GO