-- EXEC DBA.StageToDBO                    
CREATE PROCEDURE [dbo].[sp_get_Mapper_Job_Queue_Details]                        
( @ReportDate DateTime = NULL )                      
AS BEGIN                     
/******************************************************************                        
Purpose : This Proc will be used with a web interface to monitor Jobs Queued in mapper                        
Authors : Seamus Cunningham  07/21/2015                          
History : 09/25/2015 Added ArchiveID, RunID & InterfaceType      
EXEC sp_get_Mapper_Job_Queue_Detail                        
*******************************************************************/  

------------------------------------------------                    
DECLARE @RunDate AS Date =  isNull(@ReportDate,GetDate()); -- GetDate(); '2015-06-09';                    
DECLARE @RunTime AS DateTime =  isNull(@ReportDate,GetDate()); -- GetDate(); '2015-06-09';                    
------------------------------------------------    
                
------------------------------------------------                    
-- Get Todays JobsLog mapJobsLog                    
------------------------------------------------  
Select 
   mapJobsLogID             
Into #TodaysJobLog                    
From mapJobsLog JL (NoLock)                    
Where                    
 JL.DataChangeDate >= @RunDate 

------------------------------------------------                    
-- Store DataChange Times from mapJobsLog                    
------------------------------------------------                    

Select                    
 JL.mapJobsID,                    
 JL.mapJobsQueueID,                    
 Min (JL.DataChangeDate) As FirstDataChangeDate,                     
 Max (JL.DataChangeDate) As LastDataChangeDate                    
Into #JobLogTimes                    
From mapJobsLog JL (NoLock) 
Join #TodaysJobLog TJL on JL.mapJobsLogID = TJL.mapJobsLogID                        
Where                    
 JL.DataChangeDate > @RunDate                
 And JL.DataChangeDate < DATEADD(day,1,@RunDate)                    
Group By                     
 JL.mapJobsID,                    
 JL.mapJobsQueueId                    
------------------------------------------------                    
--  Store Error Messages from mapJobsLog                   
------------------------------------------------                    

 Select Distinct                    
  JL.mapJobsID,                    
  JL.mapJobsQueueID,                    
  JL.ProcessOrder,                    
  JL.ProcessDescription,                    
  isnull(JL.ErrorCode,0) as ErrorCode,                    
        Rtrim (IsNull (JL.ErrorDescription,'')) As ErrorDescription,                    
        0 as IsFirstError                    
 Into #JobLogErrors                    
    From mapJobsLog JL (NoLock)   
	Join #TodaysJobLog TJL on JL.mapJobsLogID = TJL.mapJobsLogID            
 Where                    
  JL.DataChangeDate > @RunDate                  
  And JL.DataChangeDate < DATEADD(day,1,@RunDate)                  
  And JL.ErrorDescription is not null                    
-----------------------------------------------------------                    
-- Update IsFirstError This will be used to Filter Messages                    
-----------------------------------------------------------                    

 Update #JobLogErrors                                                    
 Set IsFirstError = 1                                                    
 From #JobLogErrors T                                                    
 Where T.ProcessOrder = (Select Min (T2.ProcessOrder) From #JobLogErrors T2                               
    Where T.mapJobsID = T2.mapJobsID                    
    And T.mapJobsQueueID = T2.mapJobsQueueID)                    

------------------------------------------------                    
-- Store QueueMonitor Details from mapQueueMonitor                    
------------------------------------------------                    

DECLARE @QueueMonitordata TABLE                    
( QueueStatusID INT null,                    
    QueueName NVARCHAR(350) null                    
)              

INSERT INTO @QueueMonitordata(QueueStatusID, QueueName)                    
 Select QM.JobTriggerStatus, QM.Name     
 From mapQueueMonitor QM (NoLock)                     
                   
INSERT INTO @QueueMonitordata(QueueStatusID, QueueName)     
 Select QM.JobFailureStatus, QM.Name                    
 From mapQueueMonitor QM (NoLock)                                       

INSERT INTO @QueueMonitordata(QueueStatusID, QueueName)                    
 Select QM.JobRunningStatus, QM.Name                    
 From mapQueueMonitor QM (NoLock)                      

------------------------------------------------                    
-- Select Data From mapJobsQueue                    
------------------------------------------------                    

Select Distinct              
 JQ.mapJobsID,                    
 J.ActiveJob,                   
 IsNull (E.EmployerName,'') + ' [' +  Cast (E.mapEmployersID As VarChar) + ']'  as EmployerName,                    
 IsNull (J.JobName,'') + ' [' +  Cast (J.mapJobsID As VarChar) + ']'     as JobName,                                         
 Cast (JQ.ScheduledDate + ' ' + JQ.ScheduledTime As DateTime) as ScheduledDateTime,                  
 --@RunTime,                    
 Case                            
  When Left (Cast (JQ.Status As VarChar),1) = '0' Then 'Completed'                    
  When IsNull (JQ.WaitingOnEvent,0) = 1 Then 'Waiting on Event'                    
        When Left (Cast (JQ.Status As VarChar),1) = '1'                     
		And Cast (JQ.ScheduledDate + ' ' + JQ.ScheduledTime As DateTime) < @RunTime Then 'Outstanding'                    
        When Left (Cast (JQ.Status As VarChar),1) = '2'                     
		And Cast (JQ.ScheduledDate + ' ' + JQ.ScheduledTime As DateTime) < @RunTime Then 'Outstanding'  
		When Left (Cast (JQ.Status As VarChar),1) = '2' Then 'Scheduled' 
        When Left (Cast (JQ.Status As VarChar),1) = '1' Then 'Scheduled'                    
        When Left (Cast (JQ.Status As VarChar),1) = '5' Then 'Running'                    
        When Left (Cast (JQ.Status As VarChar),1) = '9' Then 'Aborted'                    
        Else Cast (JQ.Status As VarChar)                    
 End        as JobStatus,                    

 isNull(QMD.QueueName,JQ.Status) as QueueName,                    

 --IsNull (JL.LastDataChangeDate,Cast (JQ.ScheduledDate + ' ' + JQ.ScheduledTime As DateTime)),                     
 ------------------------------                    
 JQ.mapJobsQueueId,                    
 --IsNull (JQ.AuditLogonID,''),                    
 -------------------------------                    
 IsNull (JQ.WaitingOnEvent,0) as WaitingOnEvent,                    
 IsNull (Ev.Description,'')  as WaitingOnEventName,                    
 IsNull (JQ.Hold,0) as OnHold,                    
 IsNull (JQ.AutomateFileName,'') as AutomateFileName,                    
 IsNull (Cast (JQ.mapQueueParameterID As VarChar),'') as QueueParameterID,                    
 ------------------------------------------------------------------------------------------------                    
 -- ExecutionTime_Sec                    
 ------------------------------------------------------------------------------------------------                    
CONVERT(varchar, DATEADD(ms,                    
(Case                     
	Left (Cast (JQ.Status As VarChar),1)                    
	When '0' Then DateDiff (ms,JL.FirstDataChangeDate,JL.LastDataChangeDate)        -- 'Completed'                    
	----------------------------------------------------------------------------------------------------                    
	When '5' Then DateDiff (ms, JQ.DataChangeDate, getDate())      -- 'Running'                     
	----------------------------------------------------------------------------------------------------                     
	When '9' Then DateDiff (ms,JL.FirstDataChangeDate, JL.LastDataChangeDate) -- 'Aborted'                    
	Else ''                    
	End), 0), 114)  as ExecutionTime_Sec                    
    ------------------------------------------------------------------------------------------------                     
,JQ.AuditLogonID
,Case Left (JQ.AuditLogonID,3)                    
	When 'UP\' Then 0                    
	Else 1      
	End as IsMapperID                    
 ,JErr.ProcessOrder                    
 ,JErr.ProcessDescription                    
 ,JErr.ErrorCode                    
 ,JErr.ErrorDescription                    
 ,0 as HasRerunSuccess                
 ,FT.Description as Frequency                    
--------------------------------------------------------      
-- 09/25/2015 Get ArchiveID & RunID      
--------------------------------------------------------      
 ,IsNull (RunID.Value,0) as RunID      
 ,IsNull (ArchiveID.Value,-1) as ArchiveID      
 ,IsNull (mIT.mapInterfaceTypeDescription, mIT.mapInterfaceTypeName) as InterfaceType               
--------------------------------------------------------      

Into #TempQueueResults                    
From mapJobsQueue JQ (NoLock)                     

 Inner Join mapJobs J (NoLock)                    
  On J.mapJobsId = JQ.mapJobsId                    

 Left Outer Join mapEmployers E (NoLock)                    
  On E.mapEmployersId = J.mapEmployersId                    

 Left Outer Join mapEvent Ev (NoLock)                    
  On Ev.mapEventID = JQ.mapEventID                    
--------------------------------------------------------      
-- 09/25/2015 Get ArchiveID & RunID      
--------------------------------------------------------      
 Left Join mapJobsRegistry RunID (NoLock)       
  On RunID.mapJobsId = JQ.mapJobsId        
  and  RunID.keyvalue = 'CurrentJobRunLogID'      

 Left Join mapJobsRegistry ArchiveID (NoLock)       
  On ArchiveID.mapJobsId = JQ.mapJobsId        
  and  ArchiveID.keyvalue = 'RestoreArchiveFromLoadLogID'      
 --------------------------------------------------------      

Left Outer Join #JobLogTimes JL                    
  On JL.mapJobsID = JQ.mapJobsId                    
  and JL.mapJobsQueueID = JQ.mapJobsQueueId                    

Left Outer Join @QueueMonitordata QMD                     
  On JQ.Status = QMD.QueueStatusID                    

Left Outer Join #JobLogErrors JErr                    
  On JErr.mapJobsID = JQ.mapJobsId                    
  and JErr.mapJobsQueueID = JQ.mapJobsQueueId                    
  and JErr.IsFirstError = 1                    

Left Outer Join mapJobsFrequencyType FT (NoLock)                    
 On FT.mapJobsFrequencyTypeID = JQ.mapJobsFrequencyTypeID       

Left join mapInterfaceTypes mIT (NoLock)    
 On mIT.mapInterfaceTypeID = J.mapInterfaceTypeID    

Where                    
 (Convert (Char,Cast (JQ.ScheduledDate As DateTime),112) = Convert (Char,@RunDate,112) -- Current Date                    
 or (DateDiff (dd,Cast (JQ.ScheduledDate As DateTime),GetDate()) Between 0 And 5                     
  And Left (Cast (JQ.Status As VarChar),1) = '1') -- Outstanding Past Date                    
 or (Left (Cast (JQ.Status As VarChar),1) = '5')) -- Still running                    
                                                      
Order By JobStatus Desc, ScheduledDateTime, JQ.mapJobsID                    

------------------------------------------------------------------------------------------------                
-- Update Has Rerun Success                
------------------------------------------------------------------------------------------------                    
UPDATE T                                     
Set T.HasRerunSuccess  = 1                 
FROM #TempQueueResults as T                
 Inner Join #TempQueueResults as T2                  
 On T.mapJobsID = T2.mapJobsID                
 and isnull(T.AutomateFileName,'') = isnull(T2.AutomateFileName,'')                 
 and isnull(T.QueueParameterID,'') =  isnull(T2.QueueParameterID,'')                 
 and T2.ScheduledDateTime > T.ScheduledDateTime                
 and T2.JobStatus = 'Completed'                
Where T.JobStatus = 'Aborted'                
  And T.ScheduledDateTime < T2.ScheduledDateTime                 

Select * from #TempQueueResults

END

go
dba.stagetodbo
go
