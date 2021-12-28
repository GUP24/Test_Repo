CREATE procedure [STAGE].[sp_update_Queue_Monitor_Status]        
(
	@JobTriggerStatus int,
	@Active bit
)
AS      
      
/******************************************************************      
Purpose :	This Proc will pause/unpause a specific queue monitor
			
Authors :	Jeremy Gannaway		04/24/2012

History	:   Jeremy Gannaway		02/06/2014		QC# 191540
			-Removed conditional statements for old job scheduler:
			@JobTriggerStatus = 1 and @JobTriggerStatus = 10

DECLARE @QueueID int = 1
DECLARE @Active bit = 0

exec sp_update_Queue_Monitor_Status @QueueID, @Active
*******************************************************************/      

UPDATE mapQueueMonitor
SET Paused = ~@Active
WHERE JobTriggerStatus = @JobTriggerStatus

RETURN  
  
GO

EXEC DBA.StageToDBO

GO 
