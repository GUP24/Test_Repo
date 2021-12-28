CREATE PROCEDURE [stage].[sp_get_Queue_Monitors]  
(
	@intStatus int = NULL
)
AS  
  
SET NOCOUNT ON  

/******************************************************************  
Purpose :	This Proc will get the monitors defined in mapQueueMonitor
Authors :	Jeremy Gannaway		08/22/2011    
History :     
  
EXEC sp_get_Queue_Monitors  
*******************************************************************/   

IF(@intStatus IS NULL)
	SELECT *
	FROM [mapQueueMonitor]
ELSE
	SELECT *
	FROM [mapQueueMonitor]
	WHERE [JobTriggerStatus] = @intStatus	

RETURN  
  
GO

EXEC DBA.StageToDBO

GO 