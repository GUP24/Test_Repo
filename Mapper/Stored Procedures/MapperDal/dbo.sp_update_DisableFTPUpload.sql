CREATE PROCEDURE stage.sp_update_DisableFTPUpload
(
	@intJobID int
)

AS  
  
/******************************************************************  
Purpose	:	This Proc will set disable the process order step for
			uploading files via FTP
Inputs  :				
    
Returns :	
  
Authors :	Jeremy Gannaway		05/20/2012
  
History	:    
 
Notes	:  

*******************************************************************/  

UPDATE mapProcessOrder
SET ActiveProcess = 0,
	DataChangeDate = GETDATE(), 
	AuditLogonID = SUSER_SNAME()
WHERE mapJobsID = @intJobID
	AND mapFunctionsID = 39
	AND ActiveProcess = 1

GO

EXEC	dba.StageToDBO

GO