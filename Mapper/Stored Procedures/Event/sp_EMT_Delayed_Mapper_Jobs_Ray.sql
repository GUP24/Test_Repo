-- EXEC DBA.StageToDBO                            
                            
CREATE PROCEDURE [dbo].[sp_EMT_Delayed_Mapper_Jobs_Ray]                                
( @intMinutesAlert Int = 30 )                              
AS BEGIN                             
                            
/******************************************************************                                
Purpose : This Script will be used in the EMT tool,       
    to test if Mapper Job(s) are Delayed for longer than 30(Default) minutes                                  
Authors : Seamus Cunningham  Jan/14/2016                                  
History :           
Notes   :         
                                
EXEC sp_EMT_Delayed_Mapper_Jobs                               
*******************************************************************/                                 
      
DECLARE @CheckJobID as int       
DECLARE @CheckJobStatus as int       
     
DECLARE @iTableCount INT                  
DECLARE @iRecordPosition INT            
DECLARE @DelayedJobList TABLE(ID INT Identity(1,1),mapJobsID int,JobName varchar(255),Status int, ScheduledTime DateTime, CurrentRuntime DateTime, AvgRuntime DateTime, EstCompletionTime DateTime)                  
        
DECLARE @Map_Job_ID_Column varchar(100)          
DECLARE @Job_Name_Column varchar(255)        
DECLARE @Estimated_Completion_Time_Column varchar(100)         
  
Declare @RunDateTime as DateTime = getdate()  
  
Declare @CheckTime1 as Datetime    
Declare @CheckTime2 as Datetime    
  
Set @CheckTime1 = @RunDateTime;  
Set @CheckTime2 = dateadd(hour, (-24) , @RunDateTime);        
------------------------------------------------------------------------------------------------        
-- Get list of delayed Jobs         
------------------------------------------------------------------------------------------------         
INSERT INTO @DelayedJobList                    
        
--convert(varchar(10), JQ.ScheduledTime, 108),        
        
Select Distinct          
 JQ.mapJobsID,        
 J.JobName,         
 Left (Cast (JQ.Status As VarChar),1) as QueueStatus,        
 Cast (JQ.ScheduledDate + ' ' + JQ.ScheduledTime As DateTime),    
 null as CurrentRuntime,         
 '1900-01-01 00:00:30.000' as AvgRuntime,           
 null as EstRuntime         
From dbo.mapJobsQueue JQ (NoLock)        
        
 Inner Join mapJobs J (NoLock)                            
  On J.mapJobsId = JQ.mapJobsId            
  and  J.ActiveJob = 1        
        
where (JQ.Status like '1%' or JQ.Status like '2%' or JQ.Status like '5%')  -- Running or Waiting to run        
------------------------------------------------------------------------------------------------        
and DATEADD(MINUTE, @intMinutesAlert, Cast (JQ.ScheduledDate + ' ' + JQ.ScheduledTime As DateTime)) <= @CheckTime1   
and DATEADD(MINUTE, @intMinutesAlert, Cast (JQ.ScheduledDate + ' ' + JQ.ScheduledTime As DateTime)) >= @CheckTime2         
------------------------------------------------------------------------------------------------        
and isNull(JQ.WaitingOnEvent,0) = 0        
and isNull(JQ.Hold,0) = 0        
        
Order by QueueStatus Desc, Cast (JQ.ScheduledDate + ' ' + JQ.ScheduledTime As DateTime), JQ.mapJobsID Desc        
-----------------------------------------------------------------------------------------------        
        
------------------------------------------------------------------------------------------------        
-- Setup variables         
------------------------------------------------------------------------------------------------        
SET @iTableCount = @@rowcount                  
SET @iRecordPosition =1        
DECLARE @EstRuntime DateTime = getDate();                  
------------------------------------------------------------------------------------------------        
    
------------------------------------------------------------------------------------------------        
-- Get the Average run time, for the last 10 runs, for each job          ------------------------------------------------------------------------------------------------          
  WHILE (@iRecordPosition <= @iTableCount)                  
  BEGIN                  
     
   --Select * FROM  @DelayedJobList      
                    
   SELECT  @CheckJobID = mapJobsID,     
     @CheckJobStatus = Status                     
   FROM  @DelayedJobList                  
   WHERE  ID = @iRecordPosition                  
   -----------------------------------------------------------------      
   -- If running Get Current Running Time           
 if @CheckJobStatus = 5     
 Begin     
     -----------------------------------------------------------------        
  UPDATE @DelayedJobList        
  SET CurrentRuntime=        
          
  (Select         
                
   IsNull (Convert (VarChar, DateAdd(ms,Avg(DateDiff (ms,JQ.DataChangeDate, GETDATE())), 0), 121),'1900-01-01 00:00:30.000')         
   As Current_ExecutionTime_Sec        
               
  From         
  mapJobsQueue JQ (NoLock)         
  Inner Join mapJobs J (NoLock)         
  On J.mapJobsId = JQ.mapJobsId         
      
           
  where JQ.mapJobsId = @CheckJobID     
  And JQ.Status Like '5%'    
            
  Group By        RTrim (J.JobName) + '(' + Convert (Varchar,JQ.mapJobsId) + ')')        
         
  WHERE mapJobsId = @CheckJobID        
  and ID = @iRecordPosition;                  
 End      
         
    -----------------------------------------------------------------        
 UPDATE @DelayedJobList        
 SET AvgRuntime=        
         
 (Select         
               
  IsNull (Convert (VarChar, DateAdd(ms,Avg(DateDiff (ms,JL.FirstDataChangeDate, JL.LastDataChangeDate)), 0), 121),'1900-01-01 00:00:30.000')         
  As Avg_ExecutionTime_Sec        
              
 From         
 mapJobsQueue JQ (NoLock)         
 Inner Join mapJobs J (NoLock)         
 On J.mapJobsId = JQ.mapJobsId         
 Left Join (Select top 10         
            mapJobsID,         
            mapJobsQueueId,         
            Min (DataChangeDate) As FirstDataChangeDate,         
            Max (DataChangeDate) As LastDataChangeDate         
            From mapJobsLog (NoLock)        
            where mapJobsId = @CheckJobID         
            Group By mapJobsID, mapJobsQueueId        
            Order by FirstDataChangeDate Desc) As JL         
                                                
    On JL.mapJobsId = JQ.mapJobsId        
  And JL.mapJobsQueueId = JQ.mapJobsQueueId         
  And JQ.Status Like '0'         
          
 where JQ.mapJobsId = @CheckJobID         
 Group By        RTrim (J.JobName) + '(' + Convert (Varchar,JQ.mapJobsId) + ')')        
        
 WHERE mapJobsId = @CheckJobID        
 and ID = @iRecordPosition;        
       
 --------------------------------------------------------------------------------        
 -- Calculate Estimated Completion time for each job, using the Average run time           
 --------------------------------------------------------------------------------        
 UPDATE @DelayedJobList        
 SET EstCompletionTime =          
         
 (Select DATEADD(MINUTE,- Isnull(DATEPART(MINUTE, CurrentRuntime),0),DATEADD(MINUTE, DATEPART(MINUTE, AvgRuntime),DATEADD(Second, DATEPART(Second, AvgRuntime),@EstRuntime)))      
      
 from @DelayedJobList        
 WHERE mapJobsId = @CheckJobID        
 and ID = @iRecordPosition        
 )        
 WHERE mapJobsId = @CheckJobID        
 and ID = @iRecordPosition        
 -----------------------------------------------------------------          
        
 SET @EstRuntime = (Select EstCompletionTime from @DelayedJobList WHERE mapJobsId = @CheckJobID and ID = @iRecordPosition)        
         
 SET @iRecordPosition = @iRecordPosition+1                  
  END                                       
        
------------------------------------------------------------------------------------------------        
-- Return Results         
------------------------------------------------------------------------------------------------        
Select         
 mapJobsID,        
 JobName,
 convert(varchar(10), GETDATE(), 108) as CurrentTime,       
 CONVERT(VARCHAR(10),dateadd(mi, datediff(mi,0,EstCompletionTime), 0),108) as EstimatedCompletionTime        
From @DelayedJobList        
where Status <> '5'        
Order by ScheduledTime, mapJobsID Desc                              
                                         
END


go
dba.stagetodbo
go
