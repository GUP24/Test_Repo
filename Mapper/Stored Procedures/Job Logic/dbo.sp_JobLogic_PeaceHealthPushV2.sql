Create Procedure stage.sp_JobLogic_PeaceHealthPushV2                                                                                                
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
Purpose : This Proc will run job-specific logic for Peace Health Push Report
 
Inputs : ClientID 
  JobID 
  TestMode 
  AuditMode 
  TrackChanges 
 
Returns : None 
 
Authors : Larry Huse 6/7/19 
 
History : 
 
Notes : New Feed TASK0348122 
 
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
 

/******************************************************************    
  Get PlanIDs    
*******************************************************************/    
    
    
EXEC sp_mapGetDBRegValue @intClientID,    
       @intJobID,    
       'PolicyIDs',    
       @vcRegValue OUTPUT    
           
SET  @varPolicyIDs = @vcRegValue    
SET  @vcRegValue = NULL    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
    
DECLARE @AttributeIDsXML AS XML    
    
SET @AttributeIDsXML = CAST('<root><x>' + REPLACE(@varPolicyIDs,',','</x><x>') + '</x></root>' AS XML) ;    
    
create table #PolicyIDs   
(    
 PolicyID  int
)    
    
insert into #PolicyIDs    
SELECT root.x.value('.', 'int') AS PolicyID    
FROM @AttributeIDsXML.nodes('(/root/x)') as root(x)    
    


select distinct
	fmla.Field1 as DirectManagerCGID,
	convert(varchar(255),ltrim(rtrim(fmla.Field2))) as ManagerEmail,
	convert(varchar(50),ltrim(rtrim(fmla.Field3))) as ManagerFirstName,
	convert(varchar(50),ltrim(rtrim(fmla.Field4))) as ManagerLastName,
	convert(varchar(255),jdc.Field3) as ReportingGroup,
	jdc.Field2 as Division,
	#PolicyIDs.PolicyID
into #Results
from DataIOGeneric_1 fmla
	inner join mapJobDataConfig jdc
		on jdc.mapJobDataConfigDetailID = 256 -- hard coded for job 6639
			and convert(int,fmla.Field5) = convert(int,jdc.Field3)
	inner join #PolicyIDs
		on 1=1

where fmla.mapjobid = @intJobID
and fmla.Field5 != '099999'
and fmla.Field5 is not null
and fmla.Field2 is not null


update #Results
set ManagerLastName = 'No manager name available'
where len(ManagerLastName) = 0
		  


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
 Field1,
 Field3,
 Field5,
 Field6,
 Field7,
 Field8,
 Field9
)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'ALL',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 null,               -- mapErrorCode                
 convert(varchar(255),'CGID' + convert(varchar(240),#Results.DirectManagerCGID)),     -- KeyField1                  
 convert(varchar(255),'RG' + convert(varchar(250),#Results.ReportingGroup)) , -- KeyField2       
 convert(varchar(255),'P' + convert(varchar(250),#Results.PolicyID)) , -- KeyField3           
 #Results.DirectManagerCGID, -- Field1
 --ltrim(rtrim(#Results.ManagerLastName)) + ',' + ltrim(rtrim(#Results.ManagerFirstName)), -- Field2
 #Results.ManagerEmail, -- Field3
 #Results.PolicyID, -- Field5
 #Results.Division, -- Field6
 convert(varchar(255),#Results.ReportingGroup), -- Field7
 #Results.ManagerLastName, -- Field8
 #Results.ManagerFirstName -- Field9

 from #Results

 select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


drop table #Results
drop table #PolicyIDs

END Try 
/********************************************************************************************** 
**********************************************************************************************/ 







 
Begin Catch 
 
  --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 Select @varMessage = 
  Case @intError 
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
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
