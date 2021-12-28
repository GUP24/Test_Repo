CREATE PROCEDURE stage.sp_insert_Job_Into_Queue
(
	@mapJobsID int,
	@ScheduledDate date = NULL,
	@ScheduledTime time = NULL,
	@mapJobFrequencyTypeID int = 10,
	@Status int = 1,
	@Reschedule bit = 0,
	@TablesID int = NULL,
	@WaitingOnEvent bit = NULL,
	@mapEventID int = NULL,
	@DataChangeDate datetime = NULL,
	@AuditLogonID varchar(50) = NULL,
	@AutomateFileName varchar(500) = NULL	
)

AS  
  
/******************************************************************  
Purpose	:	This Proc will add a job to a specified queue

Inputs  :	
    
Returns :	
  
Authors :	Jeremy Gannaway		11/10/2012
  
History	:    
 
Notes	:  

*******************************************************************/  

IF (@ScheduledDate IS NULL)
	SET @ScheduledDate = GETDATE()

IF (@ScheduledTime IS NULL)
	SET @ScheduledTime = GETDATE()
	
IF (@DataChangeDate IS NULL)
	SET @DataChangeDate = GETDATE()
	
IF (@AuditLogonID IS NULL)
	SET @AuditLogonID = SUSER_SNAME()
	
INSERT INTO mapJobsQueue
(
	mapEmployersID,
	mapJobsID,
	ScheduledDate,
	ScheduledTime,
	mapJobsFrequencyTypeID,
	Status,
	ReSchedule,
	TablesID,
	WaitingOnEvent,
	mapEventID,
	DataChangeDate,
	AuditLogonID,
	AutomateFileName
)
SELECT
	mapEmployersID,							--mapEmployersID
	@mapJobsID,								--mapJobID
	CONVERT(VARCHAR, @ScheduledDate, 101),	--ScheduledDate
	CONVERT(VARCHAR, @ScheduledTime, 108),	--ScheduledTime
	@mapJobFrequencyTypeID,					--mapJobsFrequencyTypeID
	@Status,								--Status
	@Reschedule,							--ReSchedule
	@TablesID,								--TablesID
	@WaitingOnEvent,						--WaitingOnEvent
	@mapEventID,							--mapEventID
	@DataChangeDate,						--DataChangeDate
	@AuditLogonID,							--AuditLogonID
	@AutomateFileName						--AutomateFileName
FROM mapJobs
WHERE mapJobsID = @mapJobsID

GO

EXEC	dba.StageToDBO

GO