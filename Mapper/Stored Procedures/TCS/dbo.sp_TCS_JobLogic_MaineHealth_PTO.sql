Create Procedure stage.sp_TCS_JobLogic_MaineHealth_PTO                    
      (                        
       @intClientID  as int,                        
       @intJobID   as int,                        
       @intSystemID  as int,                        
       @intJobRunLogID  as int,                        
       @intTestMode  as int,                        
       @intAuditMode  as int,                        
       @intTrackChanges as int                        
      )                        
                        
                        
As                        
Begin                        
                        
/******************************************************************                        
Purpose : This Proc will run job-specific logic for Maine Health PTO                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 5/11/2021                   
                        
History :                        
                          
Notes :                       
                        
*******************************************************************/                        
     
Declare @intError    int                        
Declare @varMessage    varchar(255)                        
Declare @varSPName    varchar(50)                        
                        
Declare @varStoredProc   varchar(200)                        
Declare @varLogMsg    varchar(500)                        
Declare @vcRegValue    varchar(255)                          
Declare @RunDate    datetime                        
Declare @key     varchar(30)                          
Declare @intArchiveLoadLogID int    
declare @DivisionNumber varchar(255)   
declare @DivisionNumberFilter bit = 0
declare @DivisionNumberCount int = 0
                        
/*                        
 Declare @intClientID  int                        
 Declare @intJobID   int                        
 Declare @intJobRunLogID  int                        
 Declare @intTestMode  int                        
 Declare @intAuditMode  int                        
 Declare @intTrackChanges int                        
                        
 Set  @intClientID  = 20015                        
 SET  @intJobID    = 1766                        
 SET  @intJobRunLogID  = -1                        
 SET  @intTestMode   = 1                        
 SET  @intAuditMode  = 0                        
 SET  @intTrackChanges = 0                        
*/                        
                        
                        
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
 Set @runDate = convert(datetime,Convert (VarChar(8),GetDate(),112))                        
End                        
Else                        
Begin                        
 Set @runDate = convert(datetime,Convert (VarChar(8),Cast (@vcRegValue As DateTime),112))                        
End                        
                        
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@RunDate,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End    


/******************************************************************                        
  Set DivisionNumber                        
*******************************************************************/                         
Set @varLogMsg = 'Set DivisionNumber'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'DivisionNumbersExcluded',                        
      @vcRegValue OUTPUT                        

select @DivisionNumber = @vcRegValue
                               
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@DivisionNumber,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End       


create table #Divisions
(
	DivisionNumber	int
)

insert into #Divisions
select convert(int,items) as DivisionNumber
from split(@DivisionNumber,',')

select @DivisionNumberCount = count(*)
from #Divisions

select @DivisionNumberFilter = 1
where @DivisionNumberCount > 0

declare @BasRunDate datetime = dateadd(dd,-1,@runDate)
--declare @PriorMonthBasRunDate datetime = dateadd(dd,-1,@runDate)
			      
 select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@BasRunDate)))

				        
 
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
 KeyField3
,Field1
,Field2
,Field3
,Field4
,Field5
,Field6
,Field7
,Field8
,Field9
,Field10
,Field11
,Field12

)
      

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'DT',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 c.SourceSystemClaimID,     -- KeyField1                  
 c.SourceSystemClaimID , -- KeyField2                  
 c.SourceSystemClaimID,      -- KeyField3                   
		ltrim(rtrim(ici.EmployeeID)), 
		a.paygroupid, 
		rtrim(m.namelast), 
		rtrim(m.namefirst), 
		convert(varchar(10),ci.DisabilityBeginDate,101), 
		cs.claimstatuseventcode, 
		cs.claimstatustypecode, 
		caroci.ocistatusreason, 
		convert(varchar(10),c.claimreceivedate,101),
		convert(varchar(10),c.LastPaymentEndDate,101), 
		a.DivisionID, 
		c.SourceSystemClaimID
from DataIOIndividualAgreement a
	inner join DataIOClaimStatus cs
		on a.mapJobID = cs.mapJobID
			and a.ClaimID = cs.ClaimID
			and cs.claimstatustypecode not in ('term','denial','muerr')
			and cs.ClaimStatusReasonCode != ''
	inner join DataIOMember m
		on a.mapJobID = m.mapJobID
			and a.ClaimantCustomerID = m.SubscriberID
	inner join DataIOClaimantInfo ci
		on a.mapJobID = ci.mapJobID
			and a.ClaimID = ci.ClaimID
	inner join dataioclaim c
		on a.mapJobID = c.mapJobID
			and a.ClaimID = c.ClaimID
	inner join DataIOSTDClaimCoverage std
		on a.mapJobID = std.mapJobID
			and a.ClaimID = std.ClaimID
	inner join DataIOInsuredClaimInfo ici
		on a.mapJobID = ici.mapJobID
			and a.ClaimID = ici.ClaimID
	inner join carOCIBASClaimStatusMapping carOCI
		ON	CS.ClaimStatusEventCode= carOCI.BASEventCode 
			AND CS.ClaimStatusReasonCode = carOCI.BASReasonCode 
			AND CS.ClaimStatusTypeCode= carOCI.BASTypeCode
where a.mapjobid = 7888
and a.AdministrationAreaCode != 'i'
and not exists (select *
				from #Divisions
				where a.DivisionID = #Divisions.DivisionNumber)
order by ltrim(rtrim(ici.EmployeeID)), rtrim(m.namelast)                  
                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
             
 
       
If @@ERROR != 0                        
 Begin                        
  Set @intError = 1                            
  Goto ERRORHANDLER                            
 End                        
                        
Return                        
                        
ErrorHandler:                        
 --Get the SP Name
 Select @varSPName = object_name(@@PROCID)
                        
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
                        
 Return                        
                        
End   
 
 go

 dba.stagetodbo
