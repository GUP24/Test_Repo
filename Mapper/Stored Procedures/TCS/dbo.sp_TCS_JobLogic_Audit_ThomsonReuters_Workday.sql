Create Procedure stage.sp_TCS_JobLogic_Audit_ThomsonReuters_Workday  
 (    
	@intClientID		as int,
	@intJobID			as int,
	@intSystemID		as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)
As
Begin
/******************************************************************
Purpose	:	This Proc will run job-specific logic forThomson Reuters Workday Audit  6560

Inputs	:	ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
			
Returns	:	None

Authors	:	Seamus Cunningham	01-May-2019
History	:	
Notes	:		
*******************************************************************/

Declare @EID as varchar(20) 
Declare @JID_Workday as int = @IntJobID
Declare @JID_Archive as int 
DECLARE @vcRegValue			varchar(255) 
DECLARE @varLogMsg			varchar(255)
DECLARE @varStoredProc		varchar(200)  
DECLARE @varSPName			varchar(200)
DECLARE @intError			int 
DECLARE @varMessage			varchar(255) 

Begin Try
/*************************************************************************
Get Stored Proc Name 
*************************************************************************/     
SET @varStoredProc = OBJECT_NAME(@@PROCID)       
SET @varSPName = @varStoredProc

/*************************************************************************
Get Job Run Date
*************************************************************************/           
Declare @dteRunDate as date = getdate()
Set @varLogMsg = 'Set Run Date: '                                                                                                       
                    
Exec sp_mapGetDBRegValue @intClientID,                                         
      @intJobID,                                                                                                       
	  'JobRunDate',                                                                               
      @vcRegValue OUTPUT                                                                                                      
                                                
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)    
	Begin                                                            
		Set @dteRunDate = GetDate()                                                                                                      
	End                                                                                                      
	Else                                                                                            
	Begin                                    
		Set @dteRunDate = Convert (DateTime, @vcRegValue)                                                                                                      
	End                                                                                   
                                                    
SET @vcRegValue = NULL
SET @dteRunDate = DateAdd(day,1,@dteRunDate)

Set @varLogMsg = @varLogMsg + convert(varchar, @dteRunDate, 112)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Get Archive JobID
*************************************************************************/           
Set @varLogMsg = 'Get Archive JobID: '                                                                                                       
                    
Exec sp_mapGetDBRegValue @intClientID,                                         
      @intJobID,                                                                                                       
	  'JobID_Archive',                                                                               
      @vcRegValue OUTPUT                                                                                                      
                                                
If (@vcRegValue Is Null or IsNumeric(@vcRegValue) = 0)    
	Begin                                          
		Set @JID_Archive = @IntJobID                                                                                                     
	End                                                                                                      
	Else                                                                                            
	Begin                                    
		Set @JID_Archive = Convert (int, @vcRegValue)                                                                                                      
	End                                                                                   
                                                    
SET @vcRegValue = NULL

Set @varLogMsg = @varLogMsg + cast(@JID_Archive as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Find the Date that the Archive was last rest on. 
*************************************************************************/       
Set @varLogMsg = 'Find the Date that the Archive was last rest on.'    
       
Declare @Archive_ResetDate as Date = 
(Select Max(cast(DataChangeDate as Date))
from mapJobsRegistryhistory Where mapJobsId = @JID_Archive
and KeyValue = 'RestoreArchiveFromLoadLogID' and Value = -1)

set @Archive_ResetDate = dateadd(day,-1,@Archive_ResetDate)

/*************************************************************************
Build a list of open records from the Archive Data
*************************************************************************/ 
Set @varLogMsg = 'Build a list of open records from the Archive Data'
 
Select mapJobID, KeyField1,	KeyField2,	KeyField3, Cast(Max(mapDataChangeDate)as date) as mapDataChangeDate, Max(Field2) as EEID 
Into #TmpOpen
From [ArchiveDataIOGenericFMLAHistory] 
Where mapJobID = @JID_Archive 
and mapActionCode is not NULL
and mapErrorCode is null
and Field31 + Field32 + Field33 + Field34 > 0
and Field13 = 'Open'
and KeyField3 Like '%Open%' 
and Cast(mapDataChangeDate as Date) < @dteRunDate
Group by  mapJobID, KeyField1,	KeyField2,	KeyField3 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Build a list of closed records from the Archive Data
*************************************************************************/  
Set @varLogMsg = 'Build a list of closed records from the Archive Data'

Select mapJobID, KeyField1,	KeyField2,	KeyField3,Cast(Max(mapDataChangeDate)as date) as mapDataChangeDate, Max(Field2) as EEID 
Into #TmpClosed
From [ArchiveDataIOGenericFMLAHistory] 
Where mapJobID = @JID_Archive 
and mapActionCode is not NULL
and mapErrorCode is null
and Field31 + Field32 + Field33 + Field34 > 0
and (Field13 = 'Closed' or Field12 is not null)
and KeyField3 Like '%Closed%'
and Cast(mapDataChangeDate as Date) < @dteRunDate 
--and mapArchiveIsCurrent = 1
Group by  mapJobID, KeyField1,	KeyField2,	KeyField3 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Build a list of open records that have not been closed from the Archive Data
*************************************************************************/ 
Set @varLogMsg = 'Build a list of open records that have not been closed from the Archive Data'

Select Distinct TOpen.EEID into #TempAllOpen from #TmpOpen TOpen
Left Join #TmpClosed TClosed
On  TOpen.EEID =  TClosed.EEID
-- and TOpen.KeyField2 =  TClosed.KeyField2
and cast(TOpen.mapDataChangeDate as Date) <= cast(TClosed.mapDataChangeDate as date) 
where 
TClosed.KeyField1 is null 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Add any EEID's that only appears in the Audit Data 
*************************************************************************/  
Set @varLogMsg = 'Add any EEID that only appears in the Audit Data'

insert into #TempAllOpen
Select Field1 From DataInGeneric where mapJobsID = @JID_Workday and Field1 not in (Select EEID from #TempAllOpen) and Field1 <> 'Employee_ID'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Add an index to the Open Records table 
*************************************************************************/  
Set @varLogMsg = 'Add an index to the Open Records table'

Select EEID,  ROW_NUMBER() OVER(ORDER BY EEID ASC) AS RecordID 
into #TmpAllOpen 
from #TempAllOpen Order by EEID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Clean up the Audit data and store in Temp Table.
*************************************************************************/ 
Set @varLogMsg = 'Clean up the Audit data and store in Temp Table.'

Select 
mapEmployersID as mapClientID, 
mapJobsID as mapJobID, 
--Field8,
Cast(Field8 as Date) as mapDataChangeDate, 
RecordID as mapRecordID,

Field1 as Employee_ID, 
Field2 as Worker,
Replace(Replace(Field3,'Unpaid Leave > ', ''),'Paid Leave > ','') as Leave_Type, 
Field4 as First_Day_of_Leave,	
Field5 as Estimated_Last_Day_of_Leave,	
	
Field7 as Actual_Last_Day_of_Leave
into #WorkdayData 
from DataInGeneric where mapJobsID = @JID_Workday  and Field1 in (Select Distinct EEID From #TmpAllOpen)  
and Field1 <> 'Employee_ID'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Clean up the Archive data and store in Temp Table.
*************************************************************************/ 
Set @varLogMsg = 'Clean up the Archive data and store in Temp Table.'

Declare @MaxRec as int = (Select Max(RecordID) From #TmpAllOpen)
Declare @CurRec as int = 1

Create table #TempArchive  
(
mapClientID			int, 
mapJobID			int, 
mapDataChangeDate	Date,
EventID			int,
Employee_ID			varchar(20),
Worker				varchar(200),
Leave_Type			varchar(200),
BeginDate			Date,
EndDate				Date,
Last_Day_of_Leave	Date,
RTW					Date,
Status				varchar(50)
)


--Select * from #TmpAllOpen


WHILE @MaxRec >= @CurRec 
BEGIN   

Set @EID = (Select EEID From #TmpAllOpen Where RecordID = @CurRec)
Set @CurRec = @CurRec + 1

insert into #TempArchive
( mapClientID, mapJobID, mapDataChangeDate, EventID, Employee_ID, Worker, Leave_Type, BeginDate, EndDate, Last_Day_of_Leave, RTW, Status )
Select Top 1 
	mapClientID, 
	mapJobID, 
	Cast(mapDataChangeDate as Date) as mapDataChangeDate, 
	Keyfield1, 
	Field2 as Employee_ID, 
	Rtrim(Isnull(Field4, '')) + ' ' + Ltrim(Isnull(Field3, '')) as Worker, 
	Field8 as Leave_Type,
	CONVERT(char(10), Cast(Field9 as Date) ,126) as BeginDate,	
	CONVERT(char(10), Cast(Field10 as Date) ,126) as EndDate,	
	
	Field11,	
	Field12,	
	Field13	
	
 from [ArchiveDataIOGenericFMLAHistory] where  mapJobID = @JID_Archive  and  Field2 = @EID
	And mapRecordType = 'D'
	and mapActionCode is not NULL
	and mapErrorCode is null
	and Field31 + Field32 + Field33 + Field34 > 0
	and Cast(mapDataChangeDate as Date) < @dteRunDate
	and Cast(mapDataChangeDate as Date) > @Archive_ResetDate
	
Order by mapJobRunLogID DESC, Field2, Cast(Field9 as Date) Desc , Left(KeyField3,1) Desc, Right(KeyField3,1) ASC, Cast(Field10 as Date) Desc 


End 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Get Output Data, Store Results Data in DataIOGenericFMLA  
*************************************************************************/ 
Set @varLogMsg = 'Get Output Data, Store Results Data in DataIOGenericFMLA '

INSERT INTO DataIOGenericFMLA (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,

	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field10,
	Field11,
	Field12,
	Field13,
	Field14,
	Field15,
	Field16,
	Field17,
	Field18,
	Field19,
	Field20,
	Field21,
	Field22,
	Field23
)

Select 

@IntJobID		as mapJobID,
@intJobRunLogID as mapJobRunLogID,
0				as mapDirectionFlag,
@intSystemID	as mapSystemID,
@intClientID	as mapClientID,
'D'				as mapRecordType,
NULL			as mapActionCode,
NULL			as mapErrorCode,


isnull(A.Employee_ID,W.Employee_ID) as Keyfield1,
isnull(A.EventID,W.mapRecordID) as Keyfield2,
Case when A.EventID is null then 'AuditFileData' + '-' +  CONVERT(VARCHAR(10), CAst(GetDAte() as Date), 112)
Else 'ArchiveData' End as Keyfield3,
             
A.*, W.* from #TempArchive A
Left Join #WorkdayData W
On A.Employee_ID = W.Employee_ID

Where  
Cast( A.BeginDate as Date) <> Cast( W.First_Day_of_Leave as Date)
or Cast( A.EndDate as Date) <> Cast( W.Estimated_Last_Day_of_Leave as Date)
or  A.Leave_Type <> W.Leave_Type
or  W.Employee_ID is null

Union 

Select 

@IntJobID		as mapJobID,
@intJobRunLogID as mapJobRunLogID,
0				as mapDirectionFlag,
@intSystemID	as mapSystemID,
@intClientID	as mapClientID,
'D'				as mapRecordType,
NULL			as mapActionCode,
NULL			as mapErrorCode,


isnull(A.Employee_ID,W.Employee_ID) as Keyfield1,
isnull(A.EventID,W.mapRecordID) as Keyfield2,
Case when A.EventID is null then 'AuditFileData' + '-' +  CONVERT(VARCHAR(10), CAst(GetDAte() as Date), 112)
Else 'ArchiveData' End as Keyfield3,

A.*, W.*  from #WorkdayData W
Left Join #TempArchive A
On A.Employee_ID = W.Employee_ID

Where  
A.Employee_ID is null

Order by A.Employee_ID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Clean up
*************************************************************************/ 

Drop Table #TempArchive
Drop Table #WorkdayData
Drop Table #TmpAllOpen

Drop Table #TempAllOpen

Drop Table #TmpOpen
Drop Table #TmpClosed

End Try

Begin Catch
	Select @varSPName = OBJECT_NAME(@@PROCID)
		 
	-- Store the Error Message in the var 
	Select @varMessage =  'Error Number is:' + Cast(ERROR_NUMBER() as varchar) 
						+ ';Error Message is: ' + ERROR_MESSAGE() 
						+ ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
	--This will Raise the Error with the SP Name :: Error Message Set Above 
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
		 
	/************************************************************************* 
	Log Error and Conclude Job Logging to mapDataProcessorMonitor 
	*************************************************************************/ 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
	RaisError(@varMessage, 16, 1) 
End Catch
End


go
dba.stagetodbo
go
