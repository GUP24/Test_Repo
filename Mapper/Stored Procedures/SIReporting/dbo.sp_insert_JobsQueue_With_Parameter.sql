CREATE PROCEDURE stage.sp_insert_JobsQueue_With_Parameter
(
	@intJobID int,
	@ScheduledDate char(10),
	@ScheduledTime char(11),
	@mapJobsFrequencyTypeID int,
	@ReSchedule bit,
	@TablesID int,
	@WaitingOnEvent bit,
	@mapEventID int,
	@AutomateFileName varchar(500),
	@mapQueueParameterID int
)

AS

/*************************************************************************
Purpose :	Inserts a job into the jobs queue
Inputs	:	
Returns	:	
Created	:	02/16/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY
/*************************************************************************
 Insert into mapJobsQueue
*************************************************************************/
INSERT INTO mapJobsQueue (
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
   ,[AutomateFileName]
   ,[mapQueueParameterID])
 SELECT
    mapEmployersID
   ,@intJobID
   ,@ScheduledDate
   ,@ScheduledTime
   ,@mapJobsFrequencyTypeID
   ,1
   ,@ReSchedule
   ,@TablesID
   ,@WaitingOnEvent
   ,@mapEventID
   ,GETDATE()
   ,SUSER_SNAME()
   ,@AutomateFileName
   ,@mapQueueParameterID
FROM mapJobs
WHERE mapJobsID = @intJobID

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
