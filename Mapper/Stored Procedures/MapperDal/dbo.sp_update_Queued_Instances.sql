CREATE procedure [STAGE].[sp_update_Queued_Instances]        
(
	@mapJobsQueueID int,
	@mapEmployersID int,
	@mapJobsID int,
	@ScheduledDate char(10),
	@ScheduledTime char(11),
	@mapJobsFrequencyTypeID int,
	@Status int,
	@ReSchedule bit,
	@TablesID int,
	@WaitingOnEvent bit,
	@mapEventID int,
	@DataChangeDate RecordChangeDate,
	@AuditLogonID varchar(50),
	@Hold bit,
	@intModifyCode int
)
AS      
      
/******************************************************************      
Purpose :	This Proc will modify the mapJobsQueue table based on
			the parameters passed in

Inputs	:	mapJobsQueue column values
			@intModifyCode - 1 = Add, 2 = Update, 3 = Delete
			
Authors :	Jeremy Gannaway		06/10/2012

History	:   

	Jeremy Gannaway		07/20/2013
	-Added Hold column			
	
	Jeremy Gannaway		10/29/2013
	-Modified to disable check constraint for update
	
	Jeremy Gannaway		01/14/2013
	-Removed Change from 10/29 and put logic in place to not update
	the ScheduledDate if it's in the past. If this is not done, a
	check constraint will be violated 

*******************************************************************/      

IF (@intModifyCode = 1) --Insert
BEGIN
	INSERT INTO mapJobsQueue 
	(
		 [mapEmployersID]
		,[mapJobsID]
		,[ScheduledDate]
		,[ScheduledTime]
		,[mapJobsFrequencyTypeID]
		,[Status]
		,[ReSchedule]
		,[TablesID]
		,[WaitingOnEvent]
		,[mapEventID]
		,[DataChangeDate]
		,[AuditLogonID]
		,[Hold]
	) 
	VALUES
	(
		 @mapEmployersID
		,@mapJobsID
		,@ScheduledDate
		,@ScheduledTime
		,@mapJobsFrequencyTypeID
		,@Status
		,@ReSchedule
		,@TablesID
		,@WaitingOnEvent
		,@mapEventID
		,@DataChangeDate
		,@AuditLogonID
		,@Hold
	)
END
ELSE IF (@intModifyCode = 2) --Update
BEGIN
	-- Don't update ScheduledDate if it's in the past
	IF (CONVERT(DATETIME, @ScheduledDate) < CONVERT(DATE, GETDATE()))
	BEGIN
		UPDATE mapJobsQueue
		SET  [mapEmployersID] = @mapEmployersID
			,[mapJobsID] = @mapJobsID
			--,[ScheduledDate] = @ScheduledDate
			,[ScheduledTime] = @ScheduledTime
			,[mapJobsFrequencyTypeID] = @mapJobsFrequencyTypeID
			,[Status] = @Status
			,[ReSchedule] = @ReSchedule
			,[TablesID] = @TablesID
			,[WaitingOnEvent] = @WaitingOnEvent
			,[mapEventID] = @mapEventID
			,[DataChangeDate] = @DataChangeDate
			,[AuditLogonID] = @AuditLogonID
			,[Hold] = @Hold
		WHERE [mapJobsQueueID] = @mapJobsQueueID
	END
	ELSE
	BEGIN
		UPDATE mapJobsQueue
		SET  [mapEmployersID] = @mapEmployersID
			,[mapJobsID] = @mapJobsID
			,[ScheduledDate] = @ScheduledDate
			,[ScheduledTime] = @ScheduledTime
			,[mapJobsFrequencyTypeID] = @mapJobsFrequencyTypeID
			,[Status] = @Status
			,[ReSchedule] = @ReSchedule
			,[TablesID] = @TablesID
			,[WaitingOnEvent] = @WaitingOnEvent
			,[mapEventID] = @mapEventID
			,[DataChangeDate] = @DataChangeDate
			,[AuditLogonID] = @AuditLogonID
			,[Hold] = @Hold
		WHERE [mapJobsQueueID] = @mapJobsQueueID
	END	
END
ELSE IF (@intModifyCode = 3) --Delete
BEGIN
	DELETE FROM mapJobsQueue
	WHERE [mapJobsQueueID] = @mapJobsQueueID
END

RETURN  
  
GO

EXEC DBA.StageToDBO

GO 
