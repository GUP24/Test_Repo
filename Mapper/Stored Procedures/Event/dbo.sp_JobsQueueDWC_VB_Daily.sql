CREATE PROCEDURE stage.sp_JobsQueueDWC_VB_Daily  
       (  
        @intJobID    int  
       )  
  
  
AS  
  
  
/******************************************************************  
Purpose :	This Proc will schedule jobs that are in the mapJobsQueueDWC
			table.  The scheduling is based on the VB Datawarehouse 
			Cycle.  
  
Inputs  :   JobID  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		04/13/2011
  
History:	Jeremy Gannaway		08/13/2011
				-Changed sp name to sp_JobsQueueDWC_VB_Daily

Notes:  
  
*******************************************************************/  
  
DECLARE @intError   int  
DECLARE @varMessage   varchar(2000)  
DECLARE @varSPName   varchar(100)  
DECLARE @varLogMsg   varchar(255)  

DECLARE @recordPosition int
DECLARE @recordCount int

DECLARE @JobIDToSchedule int
DECLARE @DayOfWeek int
DECLARE @TimeOfDay varchar(15)
DECLARE @mapEmployersID int
DECLARE @curDate datetime 
 
SET  @varSPName = 'sp_JobsQueueDWC_VB_Daily'  

/******************************************************************
 Populate temp table with records from mapJobsQueueDWC
*******************************************************************/ 

SET  @varLogMsg = 'Populate temp table with records from mapJobsQueueDWC'  
  
SET @curDate = CURRENT_TIMESTAMP

CREATE TABLE #tmpQueue
(
	recordPosition int identity(1,1), 
	JobIDToSchedule int,
	DayOfWeek int,
	TimeOfDay varchar(15)
)

INSERT INTO #tmpQueue
(
	JobIDToSchedule, 
	DayOfWeek, 
	TimeOfDay
)
SELECT DISTINCT 
	JobIDToSchedule, 
	DayOfWeek, 
	TimeOfDay
FROM mapJobsQueueDWC
WHERE mapJobID = @intJobID
	AND (DayOfWeek IN (DatePart(dw, @curDate))
			OR
		 (DatePart(dw, @curDate) IN (7) AND DayOfWeek IN (2)))

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  

/******************************************************************
 Loop through records and schedule jobs
*******************************************************************/ 

SET  @varLogMsg = 'Loop through records and schedule jobs' 

SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tmpQueue

WHILE (@recordPosition <= @recordCount)
BEGIN
	SELECT	@JobIDToSchedule = JobIDToSchedule, 
			@DayOfWeek = DayOfWeek, 
			@TimeOfDay = TimeOfDay
	FROM #tmpQueue WHERE recordPosition = @recordPosition

	SELECT	@mapEmployersID = mapEmployersID
	FROM	mapJobs
	WHERE	mapJobsID = @JobIDToSchedule

	IF (@DayOfWeek = DatePart(dw, getdate()))
	BEGIN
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
			DataChangeDate,
			AuditLogonID
		)
		SELECT
			@mapEmployersID,
			@JobIDToSchedule,
			CONVERT(VARCHAR(10), DATEADD(dd, -2 + @DayOfWeek, ((DATEADD(WEEK, DATEDIFF(WEEK, 0, @curDate),0)))), 101),
			CONVERT(VARCHAR, CONVERT(datetime, @TimeOfDay), 108),
			10,
			10,
			0,
			0,
			GETDATE(),
			'V01Sched'			
	END
	ELSE --Saturday cycle and schedule on Monday
	BEGIN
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
			DataChangeDate,
			AuditLogonID
		)
		SELECT
			@mapEmployersID,
			@JobIDToSchedule,
			CONVERT(VARCHAR(10), DATEADD(dd, -2 + @DayOfWeek + 7, ((DATEADD(WEEK, DATEDIFF(WEEK, 0, @curDate),0)))), 101),
			CONVERT(VARCHAR, CONVERT(datetime, @TimeOfDay), 108),
			10,
			10,
			0,
			0,
			GETDATE(),
			'V01Sched'	
	END
	
	SET	@recordPosition = @recordPosition + 1
END

DROP TABLE #tmpQueue
  
EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
RETURN  
  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error - There was a problem deleting from the DataIO tables. '  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
