CREATE PROCEDURE stage.sp_update_JobPrefs
(
	@intJobID int,
	@intTestMode int,
	@intNextYearMode int,
	@intOutBoundChangesOnly int,
	@intAuditMode int
)

AS  
  
/******************************************************************  
Purpose	:	This Proc will update the mapJobsPrefs table

Inputs  :				
    
Returns :	
  
Authors :	Jeremy Gannaway		05/20/2012
  
History	:    
 
Notes	:  

*******************************************************************/  

UPDATE mapJobsPrefs
SET TestMode = @intTestMode,
	NextYearMode = @intNextYearMode,
	OutBoundChangesOnly = @intOutBoundChangesOnly,
	AuditMode = @intAuditMode,
	DataChangeDate = GETDATE(), 
	AuditLogonID = SUSER_SNAME()	
WHERE mapJobsID = @intJobID

GO

EXEC	dba.StageToDBO

GO