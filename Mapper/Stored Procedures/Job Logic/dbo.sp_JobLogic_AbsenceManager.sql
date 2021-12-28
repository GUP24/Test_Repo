Create Procedure stage.sp_JobLogic_AbsenceManager                                                                                                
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
Purpose : This Proc will run job-specific logic for Absence Manager
 
Inputs : ClientID 
  JobID 
  TestMode 
  AuditMode 
  TrackChanges 
 
Returns : None 
 
Authors : Larry Huse 9/3/19
 
History : 
 
Notes : New Feed TASK0371882 
 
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

DECLARE @Passphrase varchar(4) = 'myPassPhrase';
 
 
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
 Detail Mapping - Eligibility Group                        
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Eligibility Group'                        
                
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
 Field4
)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'EG',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 null,               -- mapErrorCode    
 CustomerNumber, -- KeyField1  
 CustomerNumber, -- KeyField2  
 CustomerNumber, -- KeyField3  
 jdc.mapJobDataConfigID, -- Field1
	CustomerNumber, -- Field2
	'Eligibility Feed Default', -- Field3
	1 -- Field4
from DataIOTCSHeader head
	inner join mapJobDataConfig jdc
		on jdc.mapJobID = @intJobID
			and jdc.mapJobDataConfigDetailID = 275
			and head.CustomerNumber = jdc.Field1
where head.mapjobid = @intJobID
	AND		[mapErrorCode] IS NULL
	AND		[mapDirectionFlag] = 0

 select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************                        
 Detail Mapping - Eligibility Manager                        
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Eligibility Manager'                        
      
create table #EligibilityManager
(
	EligibilityManagerID int identity(1,1),
	EmployeeID		varchar(50),
	CustomerNumber	varchar(50),
	ManagerEmail	varchar(150)
)

insert into #EligibilityManager
select distinct fmla1.EmployeeID, 
	fmla2.CustomerNumber, 
	ManagerEmail 
FROM DataIOTCSFMLA2 fmla2
	inner join DataIOTCSFMLA1 fmla1
		on fmla2.mapJobID = fmla1.mapJobID
			and fmla2.CustomerNumber = fmla1.CustomerNumber
			and fmla2.ManagerEmail = fmla1.EmployeeWorkEmail
			and fmla1.mapErrorCode is null
			and fmla1.mapDirectionFlag = 0
	inner join mapJobDataConfig jdc
		on jdc.mapJobID = @intJobID
			and jdc.mapJobDataConfigDetailID = 275
			and fmla2.CustomerNumber = jdc.Field1
WHERE fmla2.[mapJobID] = @intJobID 
	AND		fmla2.[mapErrorCode] IS NULL
	AND		fmla2.[mapDirectionFlag] = 0 
	and		fmla2.ManagerEmail is not null	  

		        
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
 Field3
)                        
      
Select Distinct                      
	@intJobID,              -- mapJobID                      
	@intJobRunLogID,            -- mapJobRunLogID          
	0,                -- mapDirectionFlag                      
	@intSystemID,             -- mapSystemID                      
	@intClientID,             -- mapClientID                                 
	'EM',               -- mapRecordType                                   
	NULL,               -- mapActionCode                      
	null,               -- mapErrorCode      
	EmployeeID, -- KeyField1
	CustomerNumber, -- KeyField2
	ManagerEmail, -- KeyField3
	EmployeeID, -- Field1
	CustomerNumber, -- Field2
	ManagerEmail -- Field3
FROM #EligibilityManager





 select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************                        
 Detail Mapping - Eligibility Manager Employee                    
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Eligibility Manager Employee'                        
       
	   

create table #EligibilityManagerEmployee
(
	ManagerID		varchar(50),
	EmployeeID		varchar(50),
	GroupID			int
)

insert into #EligibilityManagerEmployee
select fmla1.EmployeeID, 
	fmla2.EmployeeID, 
	jdc.mapJobDataConfigID
FROM DataIOTCSFMLA2 fmla2
	inner join DataIOTCSFMLA1 fmla1
		on fmla2.mapJobID = fmla1.mapJobID
			and fmla2.CustomerNumber = fmla1.CustomerNumber
			and fmla2.ManagerEmail = fmla1.EmployeeWorkEmail
			and fmla1.mapErrorCode is null
			and fmla1.mapDirectionFlag = 0
	inner join mapJobDataConfig jdc
		on jdc.mapJobID = @intJobID
			and jdc.mapJobDataConfigDetailID = 275
			and fmla2.CustomerNumber = jdc.Field1
WHERE fmla2.[mapJobID] = @intJobID 
	AND		fmla2.[mapErrorCode] IS NULL
	AND		fmla2.[mapDirectionFlag] = 0 
	and		fmla2.ManagerEmail is not null

	            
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
 Field3
)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'EME',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 null,               -- mapErrorCode      
 ManagerID, -- KeyField1
 EmployeeID, -- KeyField2
 GroupID, -- KeyField3
 ManagerID, -- Field1
 EmployeeID, -- Field2
 GroupID -- Field3
FROM #EligibilityManagerEmployee

 select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



/******************************************************************                        
 Detail Mapping - Eligibility Employee                    
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Eligibility Employee'                        
            
			

create table #EligibilityEmployee
(
	EmployeeID		varchar(50),
	CustomerNumber	varchar(50),
	TaxID			varchar(25),
	FirstName		varchar(50),
	LastName		varchar(50)
)

insert into #EligibilityEmployee
select distinct fmla2.EmployeeID, 
	fmla2.CustomerNumber, 
	demo.EmployeeTaxpayerID,
	demo.EmployeeFirstName,
	demo.EmployeeLastName
FROM DataIOTCSFMLA2 fmla2
	inner join DataIOTCSFMLA1 fmla1
		on fmla2.mapJobID = fmla1.mapJobID
			and fmla2.CustomerNumber = fmla1.CustomerNumber
			and fmla2.ManagerEmail = fmla1.EmployeeWorkEmail
			and fmla1.mapErrorCode is null
			and fmla1.mapDirectionFlag = 0
	inner join DataIOTCSDemo demo
		on fmla2.mapJobID = demo.mapJobID
			and fmla2.CustomerNumber = demo.CustomerNumber
			and fmla2.EmployeeID = demo.EmployeeID
	inner join mapJobDataConfig jdc
		on jdc.mapJobID = @intJobID
			and jdc.mapJobDataConfigDetailID = 275
			and fmla2.CustomerNumber = jdc.Field1
WHERE fmla2.[mapJobID] = @intJobID 
	AND		fmla2.[mapErrorCode] IS NULL
	AND		fmla2.[mapDirectionFlag] = 0 
	and		fmla2.ManagerEmail is not null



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
 Field5
)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'EE',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 null,               -- mapErrorCode      
 EmployeeID, -- KeyField1
 CustomerNumber, -- KeyField2
 TaxID + '~' + FirstName + '~' + LastName, -- KeyField3
 EmployeeID, -- Field1
 CustomerNumber, -- Field2
 TaxID, -- Field3
 FirstName, -- Field4
 LastName -- Field5
from #EligibilityEmployee

 select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


drop table #EligibilityEmployee
drop table #EligibilityManager
drop table #EligibilityManagerEmployee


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
