Create Procedure stage.sp_JobLogic_PeaceHealthNewDivReportGroup                                                                                                
      (                                                                                                
       @intClientID  as int,                                                                                                
       @intJobID  as int,                                                                                                
       @intSystemID  as int,                                                                                                
       @intJobRunLogID  as int,                                                                                                
       @intTestMode  as int,                                                                                                
       @intAuditMode  as int,                                                                                                
       @intTrackChanges as int                                                                                               
      )                                                                                                
                                                                                                
                                                                                                
As                                                                                                
Begin 
 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for Peace Health New Division-Report Group Report
 
Inputs : ClientID 
  JobID 
  TestMode 
  AuditMode 
  TrackChanges 
 
Returns : None 
 
Authors : Larry Huse 6/26/19 
 
History : 
 
Notes : New Feed TASK0348118 
 
*******************************************************************/ 
 
Declare @intError    int 
Declare @varMessage    varchar(255) 
Declare @varSPName    varchar(50) 
 
Declare @varStoredProc   varchar(200) 
Declare @varLogMsg    varchar(500) 
Declare @vcRegValue    varchar(255) 
Declare @dteRunDate    DateTime 
Declare @key     varchar(30) 
declare @varPolicyIDs varchar(255)
 
 
DECLARE @intCountOfDetailRecords   int 
 
/* 
 Declare @intClientID  int 
 Declare @intJobID   int 
 Declare @intJobRunLogID  int 
 Declare @intTestMode  int 
 Declare @intAuditMode  int 
 Declare @intTrackChanges int 
 
 Set  @intClientID  = 20036 
 SET @intJobID  = 3407 
 SET @intJobRunLogID  = -1 
 SET @intTestMode   = 1 
 SET @intAuditMode  = 0 
 SET @intTrackChanges = 0 
*/ 
Begin Try 
 
Set @varStoredProc = object_name(@@procid)
 
/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
Set @varLogMsg = 'Set Run Date' 
 
Exec sp_mapGetDBRegValue @intClientID, 
      @intJobID, 
	  'JobRunDate', 
      @vcRegValue OUTPUT 
 
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0) 
Begin 
 Set @dteRunDate = convert(datetime,convert(varchar(8),getdate(),112))
End 
Else 
Begin 
 Set @dteRunDate = Convert (DateTime, @vcRegValue) 
End 
 
SET @vcRegValue = NULL 
 
 
SET @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
declare @ErrorRowCount int

select @ErrorRowCount = count(*)
from DataIOGeneric
where mapJobID = @intJobID
and Field1 not like '%direct%'
and (isnumeric(Field5) = 0
	or (isnumeric(Field1) = 0 and Field1 != '#N/A')
	or isnumeric(Field2) = 0)

if @ErrorRowCount > 0
begin;
	--raiserror('There is non-numeric values in Field1, Field2 or Field5',16,1);
	select @intError = 10
	select @varLogMsg = 'There is non-numeric values in Field1, Field2 or Field5';
	throw 51000, 'There is non-numeric values in Field1, Field2 or Field5', 1;
end

/******************************************************************                        
 Detail Mapping - Detail                        
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Detail'                        
                
Insert Into DataIOGeneric (                        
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
 Field1
)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'D',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 null,               -- mapErrorCode                
 convert(varchar(255),'POSID' + convert(varchar(240),g.Field39)),     -- KeyField1                  
 convert(varchar(255),'POSID' + convert(varchar(250),g.Field39)) , -- KeyField2       
 convert(varchar(255),'POSID' + convert(varchar(250),g.Field39)) , -- KeyField3           
 g.Field39

 from DataIoGeneric_1 g
	left join mapJobDataConfig jdc
		on jdc.mapJobDataConfigDetailID = 256 
			and jdc.mapjobid = 6639 -- hardcoded to TCS job (6639)
			and g.Field39 = jdc.Field1
			
			--and jdc.Field1 != '1003'
			
 where g.mapjobid = @intJobID
 and g.mapDirectionFlag = 1
 and jdc.Field1 is null
 and isnull(g.Field33,'')  <> 'ZOOM Care'
 and Field39  <> 'FMLA Reporting Group'

-- and isnull(g.Field5,'') <> 'CAREGIVER ID'


 select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



END Try 
/********************************************************************************************** 
**********************************************************************************************/ 







 
Begin Catch 
 
  --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 Select @varMessage = 
  Case @intError 
   When 10 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
   Else 'General Error at ' + Cast(@intError as varchar) 
  End 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
 /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0 
 
 
 RaisError(@varMessage, 16, 1) 
 
End Catch 
End 

go
dba.stagetodbo
go
