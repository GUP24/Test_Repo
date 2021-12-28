CREATE PROCEDURE [STAGE].[sp_JobsQueueDWC_VWB_Scheduler_Test]    
       (  
        @intJobID    int,
        @intPrintSql int = 0,
        @dtRunDate   datetime = null
       )    
    
    
AS    
    
/******************************************************************    
Purpose : This Proc will schedule jobs that are in the mapJobsQueueDWC  
   table.  The scheduling is based on the VB Datawarehouse   
   Cycle.    
    
Inputs  :   JobID    
      
Returns :   None    
    
Authors : Ben Knox  11/17/2011  
    
History:   
  
Notes:    
    
*******************************************************************/    
    
DECLARE @intError   int    
DECLARE @varMessage   varchar(2000)    
DECLARE @varSPName   varchar(100)    
DECLARE @varLogMsg   varchar(255)    
  
DECLARE @recordPosition  int  
DECLARE @recordCount  int  
  
DECLARE @JobIDToSchedule int  
DECLARE @DayOfWeek   int  
DECLARE @TimeOfDay   varchar(15)  
DECLARE @mapEmployersID  int  
DECLARE @curDate   datetime   
DECLARE @varRunFrequency varchar(255)  
DECLARE @vcRegValue   varchar(255)  
DECLARE @varLastSchedRun varchar(255)  
DECLARE @varTimeToRun  varchar(255)  
DECLARE @nextWKRunTime  datetime  
DECLARE @nextBIWKRunTime datetime  
DECLARE @nextMTHRunTime  datetime  
   
SET  @varSPName = 'sp_JobsQueueDWC_VWB_Scheduler'    
  
/******************************************************************  
 Populate temp table with records from mapJobsQueueDWC  
*******************************************************************/   
  
SET  @varLogMsg = 'Populate temp table with records from mapJobsQueueDWC'    

IF(@dtRunDate is NULL)
	SET @curDate = GETDATE() 
ELSE
	SET @curDate =  @dtRunDate
  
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
AND (DayOfWeek >= 1  
OR DayOfWeek <= 7)  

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
  
SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpQueue  
  
WHILE (@recordPosition <= @recordCount)  
BEGIN  
 SELECT @JobIDToSchedule = JobIDToSchedule,   
   @DayOfWeek = DayOfWeek,   
   @TimeOfDay = TimeOfDay  
 FROM #tmpQueue WHERE recordPosition = @recordPosition  
  
 SELECT @mapEmployersID = mapEmployersID  
 FROM mapJobs  
 WHERE mapJobsID = @JobIDToSchedule  
   
 /******************************************************************  
 Determine what the run freqency is and last scheduled run  
 *******************************************************************/  
  
 SET  @varSPName = 'sp_JobsQueueDWC_VWB_Scheduler'    
  
 EXEC sp_mapGetDBRegValue @mapEmployersID,   
       @JobIDToSchedule,   
       'VBViewFrequencyCode',  
       @vcRegValue OUTPUT  
  
 IF(@vcRegValue IS NULL)  
 BEGIN  
  SET @varRunFrequency = 'WK'  
 END  
 ELSE  
 BEGIN  
  SET @varRunFrequency = @vcRegValue  
 END         
 SET  @vcRegValue = NULL  
   
 EXEC sp_mapGetDBRegValue @mapEmployersID,   
      @JobIDToSchedule,   
      'LastRunDate',        
      @vcRegValue OUTPUT  
   
 SET @varLastSchedRun = @vcRegValue  
 SET @vcRegValue = NULL  
 /*******************************************************************************************************  
 Adjust the last scheduled run to reflect the appropriate date as reflected by the configured day of week.  
 Otherwise we will schedule on the wrong day!!!  
 ********************************************************************************************************/  
 IF(DATEPART(DW, @varLastSchedRun) <> @DayOfWeek)  
 BEGIN  
  DECLARE @weekDayOffset int  
  SET @weekDayOffset = (DATEPART(DW, @varLastSchedRun) - @DayOfWeek) * -1  
  SET @varLastSchedRun = DATEADD(day, @weekDayOffset, @varLastSchedRun)  
 END  
 /*******************************************************************************************************  
 Check our frequency and calculate the next run day.  7 days for week, 14 days for biweekly, and first monday  
 after the third Friday for monthly.  
 ********************************************************************************************************/   
 IF(@varRunFrequency = 'WK')  
 BEGIN  
  SET @nextWKRunTime = DATEADD(day, 7, @varLastSchedRun)  
  
  IF(DATEPART(DW, @curDate) = 7)  
  BEGIN  
   SET @varTimeToRun = CONVERT(varchar, @nextWKRunTime, 101)  
  END  
 END  
 ELSE IF(@varRunFrequency = 'BIWK')  
 BEGIN  	
  PRINT(@varLastSchedRun)
  IF(@varLastSchedRun IS NOT NULL)  
  BEGIN  
   SET @nextBIWKRunTime = DATEADD(day, 14, @varLastSchedRun)  
   PRINT (@nextBIWKRunTime)
   IF(DATEPART(DW, @curDate) = 7 AND DATEDIFF(DAY, @curDate, @nextBIWKRunTime) <= 7 AND DATEDIFF(DAY, @curDate, @nextBIWKRunTime) >= 0)  
   BEGIN  
    SET @varTimeToRun = CONVERT(varchar, @nextBIWKRunTime, 101)  
    PRINT 'test- ' + isnull(@varTimeToRun,'')
   END  
  END  
 END  
 ELSE IF (@varRunFrequency = 'MTH')  
 BEGIN  
  DECLARE @nextMonth int, @nextYear int, @nextDate datetime, @offset int, @thirdFriday datetime  
    
  SET @nextMonth = DATEPART(month, DATEADD(month, 1, @varLastSchedRun))  
  IF(@nextMonth = 1)  
  BEGIN  
   SET @nextYear = DATEPART(year, DATEADD(year, 1, @varLastSchedRun))  
  END  
  ELSE  
  BEGIN  
   SET @nextYear = DATEPART(year, @varLastSchedRun)  
  END  
    
  SET @nextDate = CAST(CAST(@nextYear AS VARCHAR(4)) + RIGHT('0' + CAST(@nextMonth AS VARCHAR(2)), 2) + '01' AS DATETIME)  
  
  SET @offset = 6 - DATEPART(DW, @nextDate)  
  SET @thirdFriday = DATEADD(day, @offset + (3 - CASE WHEN @offset >= 0 THEN 1 ELSE 0 END) * 7, @nextDate)  
  SET @nextMTHRunTime = DATEADD(DAY, 3, @thirdFriday)  
    
  IF(DATEPART(DW, @curDate) = 7 AND DATEDIFF(DAY, @curDate, @nextMTHRunTime) = 2)  
  BEGIN  
   SET @varTimeToRun = CONVERT(varchar, @nextMTHRunTime, 101)  
  END  
 END   
   
 /*******************************************************************************************************  
 Make sure the job is not already scheduled for the given date.  
 ********************************************************************************************************/   
 SELECT @varLastSchedRun = ScheduledDate FROM mapJobsQueue  
  WHERE ScheduledDate = @varLastSchedRun  
  AND mapJobsID = @JobIDToSchedule  
  
 /*******************************************************************************************************  
 Schedule the job to run if the time to run was set, meaning we are keying off of the Saturday DW run.  
 ********************************************************************************************************/  
 PRINT (@varTimeToRun)
 PRINT @varLastSchedRun
 IF(@varTimeToRun IS NOT NULL AND @varTimeToRun <> ISNULL(@varLastSchedRun,''))  
 BEGIN  
  IF(@intPrintSql = 1)
  BEGIN
  	PRINT (@mapEmployersID)
	PRINT (@JobIDToSchedule)
	PRINT (@varTimeToRun)
	PRINT (CONVERT(VARCHAR, CONVERT(datetime, @TimeOfDay), 108))	
  END
  ELSE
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
	@varTimeToRun,  
	CONVERT(VARCHAR, CONVERT(datetime, @TimeOfDay), 108),  
	10,  
	10,  
	0,  
	0,  
	GETDATE(),  
	'VWBSched'  
      
	UPDATE mapJobsRegistry SET Value = @varTimeToRun WHERE mapJobsID = @JobIDToSchedule AND KeyValue = 'LastRunDate'
  END
 END  
   
 IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
 GOTO ERRORHANDLER    
 END  
 SET @recordPosition = @recordPosition + 1  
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
