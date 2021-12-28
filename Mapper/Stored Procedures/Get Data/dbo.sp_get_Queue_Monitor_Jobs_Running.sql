CREATE procedure [STAGE].[sp_get_Queue_Monitor_Jobs_Running] 
(
	@intStatus int,
	@intCount int output
)       
      
AS      
      
/******************************************************************      
Purpose :	This Proc will return the number of jobs running with the
			current status that is passed in             
Authors :	Jeremy Gannaway		08/22/2011      
History:       

declare @count int
exec sp_get_Queue_Monitor_Jobs_Running 500, @count output
select @count
*******************************************************************/      
      
SELECT @intCount = COUNT(*)
FROM mapJobsQueue AS mjq      
WHERE mjq.Status = @intStatus     
  
RETURN  
  
GO

EXEC DBA.StageToDBO

GO 