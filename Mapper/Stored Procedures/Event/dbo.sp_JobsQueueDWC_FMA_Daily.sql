CREATE PROCEDURE stage.sp_JobsQueueDWC_FMA_Daily        
       (       
        @intClientID int,     
        @intJobID    int        
       )        
        
        
AS        
        
        
/******************************************************************        
Purpose : This Proc will schedule jobs that are in the mapJobsQueueDWC      
   table.  The scheduling is based on the FMA (LAD) Daily     
   batch cycle. The cycle runs 6 days a week (Mon-Fri, Sun).    
       
   Ex. A job scheduled to run Tuesday is dependent on the previous    
   day's cycle completing.  When the Monday cycle (CurrentBatchCycle = 2)    
   completes, this stored procedure will schedule jobs with a DayOfWeek = 3    
       
   --------------------    
   DayOfWeek Definition    
   --------------------    
   1 - Sunday    
   2 - Monday    
   3 - Tuesday    
   4 - Wednesday    
   5 - Thursday    
   6 - Friday    
   7 - Saturday    
       
   ----------------------------    
   CurrentBatchCycle Definition    
   ----------------------------    
       
   2 - Monday    
   3 - Tuesday    
   4 - Wednesday    
   5 - Thursday    
   6 - Friday    
   7 - Saturday  
        
Inputs  :   JobID        
          
Returns : None        
        
Authors : Jeremy Gannaway  11/14/2011      
  
Gaye Finn 12/23/2011: Modified to schedule jobs dependent on the current  day's cycle completing.  
The cycle runs 6 days a week (Mon-Fri, Sat)  
        
History:     
      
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
DECLARE @vcRegValue varchar(255)    
DECLARE @intCurrentBatchCycle int    
    
SET  @varSPName = 'sp_JobsQueueDWC_LAD_Daily'        
    
/******************************************************************      
  Get the CurrentBatchCycle Value       
*******************************************************************/      
    
SET  @varLogMsg = 'Get the CurrentBatchCycle Value'        
    
EXEC sp_mapGetDBRegValue @intClientID,       
       @intJobID,       
       'CurrentBatchCycle',      
       @vcRegValue OUTPUT      
    
IF (@vcRegValue IS NULL OR CONVERT(int, @vcRegValue) NOT BETWEEN 1 AND 7)    
BEGIN    
 RAISERROR('CurrentBatchCycle is not defined or is invalid! Check mapJobsRegistry Value.', 16, 1)      
 RETURN     
END    
    
EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR        
        
IF @@ERROR != 0         
 BEGIN        
  SET @intError = 1        
  GOTO ERRORHANDLER        
 END    
     
/******************************************************************      
  Update the CurrentBatchCycle Value       
*******************************************************************/       
      
SET  @varLogMsg = 'Update the CurrentBatchCycle Value'        
    
    
SET @intCurrentBatchCycle = CONVERT(varchar, datepart(DW,getdate()))  
  
    
UPDATE mapJobsRegistry    
SET Value = @intCurrentBatchCycle,  
 DataChangeDate = GetDate(),    
 AuditLogonID = 'FMACycleScheduler'       
WHERE mapJobsID = @intJobID    
 AND KeyValue = 'CurrentBatchCycle'      
    
EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR        
        
IF @@ERROR != 0         
 BEGIN        
  SET @intError = 1        
  GOTO ERRORHANDLER        
 END         
    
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
 AND (DayOfWeek = @intCurrentBatchCycle   
  OR    
   (DayOfWeek = 1 AND @intCurrentBatchCycle = 7))    
      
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
     
 IF( @DayOfWeek = 1 AND @intCurrentBatchCycle = 7 )    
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
   CONVERT(VARCHAR(10), DATEADD(dd, @DayOfWeek + 6, DATEADD(dd, -1*DATEPART(dw, @curDate) + 1, @curDate)), 101),      
   CONVERT(VARCHAR, CONVERT(datetime, @TimeOfDay), 108),      
   10,      
   10,      
   0,      
   0,      
   GETDATE(),      
   'Job' + Convert(varchar, @intJobID)          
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
   CONVERT(VARCHAR(10), DATEADD(dd, @DayOfWeek - 1, DATEADD(dd, -1*DATEPART(dw, @curDate) + 1, @curDate)), 101),      
   CONVERT(VARCHAR, CONVERT(datetime, @TimeOfDay), 108),      
   10,      
   10,      
   0,      
   0,      
   GETDATE(),      
   'Job' + Convert(varchar, @intJobID)            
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
   WHEN 1 THEN 'Error - There was a problem scheduling.'        
  END        
        
 --This will Raise the Error with the SP Name :: Error Message Set Above        
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')        
 RAISERROR(@varMessage, 16, 1)        
        
 RETURN 

go
dba.stagetodbo
go
