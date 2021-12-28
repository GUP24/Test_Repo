Create Procedure stage.sp_Insert_Job_Into_Queue_With_Parameter (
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
	@AutomateFileName varchar(500) = NULL,
	@mapQueueParameterID Int = Null)

As Begin

	/******************************************************************
	Purpose : This Proc will add a job to a specified queue

	Inputs :

	Returns :

	Authors : Sean Macklin 18-Aug-2015

	History :

	Notes :

	*******************************************************************/

	If (@ScheduledDate IS NULL)
		Set @ScheduledDate = GETDATE()

	If (@ScheduledTime IS NULL)
		Set @ScheduledTime = GETDATE()

	If (@DataChangeDate IS NULL)
		Set @DataChangeDate = GETDATE()

	IF (@AuditLogonID IS NULL)
		SET @AuditLogonID = SUSER_SNAME()

	Insert Into mapJobsQueue (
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
		AutomateFileName,
		mapQueueParameterID)
	Select
		mapEmployersID,							-- mapEmployersID
		@mapJobsID,								-- mapJobID
		CONVERT(VARCHAR, @ScheduledDate, 101),	-- ScheduledDate
		CONVERT(VARCHAR, @ScheduledTime, 108),	-- ScheduledTime
		@mapJobFrequencyTypeID,					-- mapJobsFrequencyTypeID
		@Status,								-- Status
		@Reschedule,							-- ReSchedule
		@TablesID,								-- TablesID
		@WaitingOnEvent,						-- WaitingOnEvent
		@mapEventID,							-- mapEventID
		@DataChangeDate,						-- DataChangeDate
		@AuditLogonID,							-- AuditLogonID
		@AutomateFileName,						-- AutomateFileName
		@mapQueueParameterID					-- mapQueueParameterID
	From mapJobs
	Where
		mapJobsID = @mapJobsID

End
Go

Exec dba.StageToDbo
Go