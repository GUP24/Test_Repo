Create Procedure stage.sp_JobLogic_KellyServicesPush                                                                                                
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
Purpose : This Proc will run job-specific logic for Kelly Services Push Report
 
Inputs : ClientID 
  JobID 
  TestMode 
  AuditMode 
  TrackChanges 
 
Returns : None 
 
Authors : Larry Huse 1/8/2020
 
History : 
 
Notes :  
 
*******************************************************************/ 
 
Declare @intError    int 
Declare @varMessage    varchar(255) 
Declare @varSPName    varchar(50) 
 
Declare @varStoredProc   varchar(200) 
Declare @varLogMsg    varchar(500) 
Declare @vcRegValue    varchar(255) 
Declare @dteRunDate    DateTime 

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
 Detail Mapping - Contract Summary                        
*******************************************************************/                        
Set @varLogMsg = 'Contract Summary'                        
                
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
 Field2,
 Field3,
 Field4,
 Field5,
 field6,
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
 Field39,
 Field40,
 Field41
)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CS',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 null,               -- mapErrorCode    
 g1.mapRecordID, -- KeyField1  
 g1.mapRecordID, -- KeyField2  
 g1.mapRecordID, -- KeyField3  
 g1.Field1,
 g1.Field2,
 g1.Field3,
 g1.Field4,
 g1.Field5,
 g1.Field6,
 g1.Field7,
 g1.Field8,
 g1.Field9,
 g1.Field10,
 g1.Field11,
 g1.Field12,
 g1.Field13,
 g1.Field14,
 g1.Field15,
 g1.Field16,
 g1.Field17,
 g1.Field18,
 g1.Field19,
 g1.Field20,
  ROW_NUMBER() over (order by g1.mapRecordID),
 case
	when g1.Field3 = 'SSN'
		then 'Branch #'
	else
		r8.DepartmentCode
end,
 case
	when g1.Field3 = 'SSN'
		then 'Customer #'
	else
		r8.OrganizationGroupIdentifier
end
from dataiogeneric_1 g1
	left join dwmaprecord8 r8
		on g1.mapjobid = r8.mapjobid
			and g1.field4 = r8.employeeidentifier
where g1.mapjobid = @intJobID
	AND		g1.[mapErrorCode] IS NULL
	and g1.Field1 not like 'page %'

 select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************                        
 Detail Mapping - Contract Leave                       
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Contract Leave'                        
      

create table #Leaves
(
	Field1 varchar(255),
	Field2 varchar(255),
	Field3 varchar(255),
	Field4 varchar(255),
	Field5 varchar(255),
	Field6 varchar(255),
	Field7 varchar(255),
	Field8 varchar(255),
	Field9 varchar(255),
	Field10 varchar(255),
	Field11 varchar(255),
	Field12 varchar(255),
	Field40 varchar(255),
	Field41 varchar(255),
	Field50 varchar(255)
)
          
insert into #Leaves
select  distinct g3.Field1,
 g3.Field2,
 g3.Field3,
 g3.Field4,
 g3.Field5,
 g3.Field6,
 g3.Field7,
 g3.Field8,
 g3.Field9,
 g3.Field10,
 g3.Field11,
 g3.Field12,
 case
	when g3.Field2 = 'SSN'
		then 'Branch #'
	else
		r8.DepartmentCode
end,
 case
	when g3.Field2 = 'SSN'
		then 'Customer #'
	else
		r8.OrganizationGroupIdentifier
end,
g3.mapRecordID
from dataiogeneric_3 g3
	left join dataiogeneric_1 g1
		on g1.mapjobid = g3.mapjobid
			and g1.field2 = g3.field3
			and isnumeric(g1.Field2) = 1
	left join dwmaprecord8 r8
		on g3.mapjobid = r8.mapjobid
			and g1.field4 = r8.employeeidentifier
where g3.mapjobid = @intJobID
	AND		g3.[mapErrorCode] IS NULL
	and g3.Field1 not like 'page %'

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
 Field2,
 Field3,
 Field4,
 Field5,
 field6,
 Field7,
 Field8,
 Field9,
 Field10,
 Field11,
 Field12,
 Field39,
 Field40,
 Field41
)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'LV',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 null,               -- mapErrorCode    
 Field50, -- KeyField1  
 Field50, -- KeyField2  
 Field50, -- KeyField3  
 Field1,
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
  ROW_NUMBER() over (order by Field50),
 Field40,
 Field41
from #Leaves

 select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



create table #SISTD
(
	Field1 varchar(255),
	Field2 varchar(255),
	Field3 varchar(255),
	Field4 varchar(255),
	Field5 varchar(255),
	Field6 varchar(255),
	Field7 varchar(255),
	Field8 varchar(255),
	Field9 varchar(255),
	Field10 varchar(255),
	Field11 varchar(255),
	Field12 varchar(255),
	Field13 varchar(255),
	Field14 varchar(255),
	Field15 varchar(255),
	Field16 varchar(255),
	Field40 varchar(255),
	Field41 varchar(255),
	Field50 varchar(255)
)
          
insert into #SISTD
select  distinct  g5.Field1,
 g5.Field2,
 g5.Field3,
 g5.Field4,
 g5.Field5,
 g5.Field6,
 g5.Field7,
 g5.Field8,
 g5.Field9,
 g5.Field10,
 g5.Field11,
 g5.Field12,
 g5.Field13,
 g5.Field14,
 g5.Field15,
 g5.Field16,
 case
	when g5.Field3 = 'SSN'
		then 'Branch #'
	else
		r8.DepartmentCode
end,
 case
	when g5.Field3 = 'SSN'
		then 'Customer #'
	else
		r8.OrganizationGroupIdentifier
end,
g5.mapRecordID
from dataiogeneric_5 g5
	left join dataiogeneric_1 g1
		on g1.mapjobid = g5.mapjobid
			and g1.field2 = g5.field2
			and isnumeric(g1.Field2) = 1
	left join dwmaprecord8 r8
		on g5.mapjobid = r8.mapjobid
			and g1.field4 = r8.employeeidentifier
where g5.mapjobid = @intJobID
	AND		g5.[mapErrorCode] IS NULL
	and g5.Field1 not like 'page %'


/******************************************************************                        
 Detail Mapping - Contract SISTD                    
*******************************************************************/                        
Set @varLogMsg = 'Contract SISTD'                        
       
     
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
 Field2,
 Field3,
 Field4,
 Field5,
 field6,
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
 Field39,
 Field40,
 Field41
)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'SI',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 null,               -- mapErrorCode    
 Field50, -- KeyField1  
 Field50, -- KeyField2  
 Field50, -- KeyField3  
 Field1,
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
  ROW_NUMBER() over (order by Field50),
 Field40,
 Field41
from #SISTD

 select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	   
drop table #Leaves
drop table #SISTD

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
