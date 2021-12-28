Create Procedure stage.sp_TCS_JobLogic_Froedtert_STD_232                    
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
Purpose : This Proc will run job-specific logic for Froedtert STD                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 5/19/2021               
                        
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
declare @BeginExtractDate datetime
declare @EndExtractDate datetime    
declare @LastBASRunDate datetime      
declare @WeeklyRun bit       
declare @PayGroup varchar(255)   
declare @PEGS varchar(255)
                        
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



declare @BasRunDate datetime = dateadd(dd,-1,@runDate)

/*************************************************************************                          
 Get Last Load Loag Id                        
*************************************************************************/                          
                          
Exec sp_mapGetDBRegValue @intClientID,                           
 @intJobID,                           
 'RestoreArchiveFromLoadLogID',                          
 @vcRegValue OUTPUT                          
                                 
Set @intArchiveLoadLogID = IsNull(@vcRegValue,-1)                          
          

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'RestoreArchiveFromLoadLogID',
							@vcRegValue OUTPUT

SET @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)


select TaxPayerID as	EmployeeTaxpayerID, 
		EmployeeID,
		WorkLocationJurisdictionCode as WorkStateProvince,
		WarehouseLoadTimestamp
into #TmpEmpIDDetails
from tcsindividualinfo_232
where mapJobID = @intJobID

select EmployeeTaxpayerID,
	EmployeeID,
	WorkStateProvince
into #TmpEmpID
from #TmpEmpIDDetails
where WarehouseLoadTimestamp = (select max(WarehouseLoadTimestamp)
								from #TmpEmpIDDetails details2
								where #TmpEmpIDDetails.EmployeeTaxpayerID = details2.EmployeeTaxpayerID)


/******************************************************************                        
 Detail Mapping - Detail                        
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Detail'                        
                
Insert Into DataIOGeneric_232 (                        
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
,Field12)
      

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'DTL',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 C.ClaimID,     -- KeyField1   
 C.ClaimID,		-- keyfield2               
 C.ClaimID,     -- KeyField3
 ltrim(rtrim(me.NameLast)),
 ltrim(rtrim(me.NameFirst)),
 CD.NavilinkClaimID,
 ltrim(rtrim(isnull(EID.EmployeeID,ICI.EmployeeID))),
  format(CLI.DisabilityBeginDate,'M/dd/yyyy') as DisabilityDate,
  format(CLI.LastWorkDate,'M/dd/yyyy') as LastWorkDate,
  CASE 
	 WHEN STD.UserEliminationPeriodEndDate IS NULL 
	  THEN format(DATEADD(d, 1, STD.PlanEliminationPeriodEndDate), 'M/dd/yyyy') 
	 ELSE format(DATEADD(d, 1, STD.UserEliminationPeriodEndDate), 'M/dd/yyyy') 
	END as BenefitBeginDate,
  format(CLI.DisabilityCertifyEndDate,'M/dd/yyyy') as DisabilityApproveThru,
  CASE 
	 WHEN STD.UserEliminationPeriodEndDate IS NULL 
	  THEN format(STD.PlanEliminationPeriodEndDate, 'M/dd/yyyy') 
	 ELSE format(STD.UserEliminationPeriodEndDate, 'M/dd/yyyy') 
	END, -- EliminationPeriodEndDate
  format(CLI.PartTimeRTWDate,'M/dd/yyyy') as PartTimeRTWDate,
  caroci.ociCurrentStatus,
	caroci.ocistatusreason
From DataIOClaim_232 C                        
	 Inner Join DataIOClaimantInfo_232 CLI          
	  On CLI.SubscriberID = C.SubscriberID          
	  And CLI.ClaimID = C.ClaimID          
	  And CLI.mapJobID = C.mapJobID      
	  and CLI.DisabilityCertifyEndDate is not null    
	Inner Join DataIOClaimStatus_232 CS  
		On		C.SubscriberID = CS.SubscriberID  
			and	C.ClaimID = CS.ClaimID  
			and	C.mapJobID = CS.mapJobID  
			and	C.mapDirectionFlag = CS.mapDirectionFlag  
			and ((CS.ClaimStatusTypeCode = 'DECPEN'
					and CLI.DisabilityCertifyEndDate is not null)
				or (CS.ClaimStatusTypeCode != 'DECPEN'))
	Inner Join carOCIBASClaimStatusMapping carOCI
		ON	CS.ClaimStatusEventCode= carOCI.BASEventCode 
			AND CS.ClaimStatusReasonCode = carOCI.BASReasonCode 
			AND CS.ClaimStatusTypeCode= carOCI.BASTypeCode
			and carOCI.OCIStatusReason != 'Notice of Claim'
	inner join DataIOSTDClaimCoverage_232 STD
		on C.mapJobID = STD.mapJobID
			and C.ClaimID = STD.ClaimID
 Inner Join DataIOMember_232 ME                        
  On C.SubscriberID = ME.SubscriberID                        
  And C.mapJobID = ME.mapJobID     
 Left Join DataIOFMLEmployee_232 Emp                                            
  On Emp.mapJobID = CLI.mapJobID                                            
  And EMP.TaxPayerID = C.SubscriberID               
Inner Join DataIOInsuredClaimInfo_232 ICI
 On C.ClaimID = ICI.ClaimID
 And C.mapJobID = ICI.mapJobID
 Left Join #tmpEmpID EID    
  on EID.EmployeeTaxPayerID = REPLACE(ME.SSN,'-','')                 
	inner join DataIOClaimDiagnosis_232 CD
	   on C.ClaimID = CD.SourceClaimID
	   and C.mapJobID = CD.mapJobID

 Where C.mapJobID = @intJobID          
        

                     
                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    


drop table #TmpEmpIDDetails
drop table #TmpEmpID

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
