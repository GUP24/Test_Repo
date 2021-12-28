Create Procedure stage.sp_TCS_JobLogic_Tyson_ClaimStatus_232                    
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
Purpose : This Proc will run job-specific logic for Tyson Claim Status                      
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 7/25/2019           
                        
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
declare @OriginalRunDate datetime            
declare @BasRunDate datetime
declare @ReportPeriodStartDate datetime
declare @ReportPeriodEndDate datetime
Declare @key     varchar(30)                          
Declare @intArchiveLoadLogID int    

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
 Set @runDate = Cast (@vcRegValue As DateTime)
End                        
                        
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@RunDate,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End                        

select @OriginalRunDate = @RunDate

if datepart(dw,@runDate) = 6
begin
	select @RunDate = dateadd(dd,3,@RunDate)
end



select @ReportPeriodEndDate = dateadd(dd,-2,@runDate)
select @ReportPeriodStartDate = dateadd(dd,-6,@reportPeriodEndDate)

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




/******************************************************************        
 Set BAS run date      
*******************************************************************/         
Set @varLogMsg = 'Get BAS run date.'         
        
Exec sp_mapGetDBRegValue @intClientID,         
      @intJobID,         
      'BASRunDate',        
      @vcRegValue OUTPUT        
               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)        
 Begin        
  Set @BasRunDate = Convert (DateTime, convert(varchar(20),dateadd(dd,-1,@OriginalRunDate),112))      
 End        
Else        
 Begin        
  Set @BasRunDate = Convert (DateTime, @vcRegValue)      
 end        
        
Set @vcRegValue = Null        

select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@BasRunDate)))

select @varLogMsg = 'BAS Run Date ' + convert(varchar(10),@BasRunDate,120)


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/****************************************    
Building Temp Tables    
****************************************/    

Set @varLogMsg = 'Build #TmpEmpIDDetails'         

select TaxPayerID as	EmployeeTaxpayerID, 
		EmployeeID,
		WorkLocationJurisdictionCode as WorkStateProvince,
		EarningTypeCode,
		WarehouseLoadTimestamp
into #TmpEmpIDDetails
from tcsindividualinfo_232
where mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

Set @varLogMsg = 'Build #TmpEmpID'         

select EmployeeTaxpayerID,
	EmployeeID,
	WorkStateProvince,
	EarningTypeCode
into #TmpEmpID
from #TmpEmpIDDetails
where WarehouseLoadTimestamp = (select max(WarehouseLoadTimestamp)
								from #TmpEmpIDDetails details2
								where #TmpEmpIDDetails.EmployeeTaxpayerID = details2.EmployeeTaxpayerID)

CREATE NONCLUSTERED INDEX ix_tmpEmpID_Multiples on #tmpEmpID (EmployeeTaxpayerID)
INCLUDE (WorkStateProvince,EarningTypeCode)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


create table #NonPayableDates
(
	ClaimID	int,
	BeginDate datetime,
	EndDate datetime,
	Sequence int
)

Set @varLogMsg = 'Build #NonPayableDates'         


insert into #NonPayableDates
select STD.ClaimID,
	CPD.BeginDate,
	CPD.EndDate,
	row_number() over(partition by STD.ClaimID order by CPD.BeginDate)
FROM DataIOSTDClaimCoverage_232 STD
	inner join DataIOClaim_232 C
		on STD.ClaimID = C.ClaimID
			and STD.mapJobID = C.mapJobID
	inner join DataIOClaimPayment_232 CP
		on STD.ClaimID = CP.ClaimID
			and STD.mapJobID = CP.mapJobID
	INNER JOIN DataIOClaimStatus_232 CS
		ON STD.ClaimID = CS.ClaimID
		AND STD.mapJobID = CS.mapJobID
		and DATEADD(dd, DATEDIFF(dd, 0, CS.BeginRowDate), 0) <= @BasRunDate
		and CS.EndRowDate >= @BasRunDate
		and CS.ClaimStatusTypeCode != 'MUERR'
  INNER JOIN DataIOClaimPaymentDetail_232 CPD                   
   ON C.SubscriberID = CPD.SubscriberID                  
   AND C.ClaimID = CPD.ClaimID     
   and CP.ClaimPaymentID = CPD.ClaimPaymentID             
   AND C.mapJobID = CPD.mapJobID     
   and CPD.ComponentCode != 'EP'      
  INNER JOIN basComponentRefTable_232 COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode 
	AND CPD.mapJobID = COMPRef .mapJobID                       
	and COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  
WHERE STD.mapJobID = @intJobID 
	AND STD.mapErrorCode IS NULL
	and DATEADD(dd, DATEDIFF(dd, 0, STD.BeginRowDate), 0) <= @BasRunDate
	and std.EndRowDate >= @BasRunDate

create index ix_NonPayableDates on #NonPayableDates (ClaimID)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


create table #NonPayableDatesSummary
(
	ClaimID	int,
	BeginDate1 datetime,
	EndDate1 datetime,
	BeginDate2 datetime,
	EndDate2 datetime,
	Over2Records char(1)
)

insert into #NonPayableDatesSummary (ClaimID, BeginDate1, EndDate1)
select ClaimID,
	BeginDate,
	EndDate
from #NonPayableDates
where Sequence = 1

create index ix_NonPayableDatesSummary on #NonPayableDatesSummary (ClaimID)

update #NonPayableDatesSummary
set BeginDate2 = #NonPayableDates.BeginDate,
	EndDate2 = #NonPayableDates.EndDate
from #NonPayableDates
where #NonPayableDates.ClaimID = #NonPayableDatesSummary.ClaimID
and #NonPayableDates.Sequence = 2

update #NonPayableDatesSummary
set Over2Records = 'Y'
from #NonPayableDates
where #NonPayableDates.ClaimID = #NonPayableDatesSummary.ClaimID
and #NonPayableDates.Sequence > 2



create table #STDClaims
(
	SubscriberID varchar(50),
	EEID varchar(20),
	ClaimID	 int,
	DisabilityBeginDate datetime,
	PolicyID varchar(8),
	DivisionID varchar(4),
	DivisionName varchar(255),
	PANum varchar(4),
	LocationName varchar(255),
	NameLast varchar(255),
	NameFirst varchar(255),
	NonPayablePeriodBeginDate1	datetime,
	NonPayablePeriodEndDate1		datetime,
	NonPayablePeriodBeginDate2	datetime,
	NonPayablePeriodEndDate2		datetime,
	Over2NonPayablePeriods char(1),
	HourlySalaryIndicator char(1),
	WorkStateProvince varchar(2),
	BenefitBeginDate datetime,
	BirthDate datetime,
	CurrentAge int,
	HireDate datetime,
	JobTitle varchar(40),
	GenderCode varchar(255),
	LastWorkDate datetime,
	PTRTWDate datetime,
	FTRTWDate datetime,
	DisabilityCertifyEndDate datetime,
	BenefitEndDate datetime,
	DisabilityApproveThru datetime,
	MaximumDurationDate datetime,
	ClaimStatus varchar(255),
	StatusReason varchar(255),
	PrimaryDiagnosisCode varchar(255),
	PrimaryDiagnosisCodeDescription varchar(255),
	WorkRelated char(1),
	DeliveryDate datetime,
	ClosedDate datetime,
	ReOpenDate datetime,
	ReOpenReason varchar(255),
	DateOfDeath datetime,
	Recur varchar(255),
	DivisionPriorTo1001 bit,
	HourlySalaryIndicatorForReporting char(1)
)

Set @varLogMsg = 'Build #STDClaims'         


insert into #STDClaims
select STD.SubscriberID
	,ltrim(rtrim(isnull(EID.EmployeeID, ICI.EmployeeID)))
	,STD.ClaimID
	,CI.DisabilityBeginDate
	,ia.PolicyID
	,convert(varchar(4),RIGHT(IA.DivisionID,4)) as DivisionID
	,pd.FirstDivisionName + ' ' + pd.SecondDivisionName as DivisionName
	,left(ltrim(rtrim(pd.FirstDivisionName + ' ' + pd.SecondDivisionName)),4) as PaNum
	,right(ltrim(rtrim(pd.FirstDivisionName + ' ' + pd.SecondDivisionName)),len(ltrim(rtrim(pd.FirstDivisionName + ' ' + pd.SecondDivisionName))) -4) as LocationName
	,ltrim(rtrim(mem.NameLast))
	,ltrim(rtrim(mem.NameFirst))
	,#NonPayableDatesSummary.BeginDate1
	,#NonPayableDatesSummary.EndDate1
	,#NonPayableDatesSummary.BeginDate2
	,#NonPayableDatesSummary.EndDate2
	,#NonPayableDatesSummary.Over2Records
	,EID.EarningTypeCode
	,EID.WorkStateProvince
	 ,CASE 
	 WHEN STD.UserEliminationPeriodEndDate IS NULL 
	  THEN CONVERT(VARCHAR(10), DATEADD(d, 1, STD.PlanEliminationPeriodEndDate), 101) 
	 ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, STD.UserEliminationPeriodEndDate), 101) 
	END -- Benefit Start Date

	,mem.BirthDate
	,datediff(yy,mem.BirthDate,@runDate)
	,ICI.EmployeeHireDate
	,ci.JobTitleText
	,mem.GenderCode
	,ci.LastWorkDate
	,CI.PartTimeRTWDate
	,CI.FullTimeRTWDate
	,ci.DisabilityCertifyEndDate
	,convert(datetime,'99990101') as BenefitEndDate
	,CI.DisabilityCertifyEndDate as DisabilityApproveThru
	,convert(datetime,IsNull (STD.UserMaximumDurationDate, STD.PlanMaximumDurationDate) )
	,Case CSM.EventCode
		When 'NT' Then 'OP'
		Else CSM.EventCode
	End												-- CurrentClaimStatus
	,Case When	(CSM.EventCode = 'CL' And CSM.TypeCode = 'DENIAL' And CSM.ReasonCode = '181') Then
		'Not Eligible - Non-Compensable'
	Else
		case
			when Case CSM.EventCode
				When 'NT' Then 'OP'
			Else CSM.EventCode
			End = 'OP'
				then 'Payment In Process'
		else
			CSM.Description
		end
	End
	,CD.PrimaryDiagnosisCode
	,CDD.DiagnosisCodeDescription                   -- ICD definition    
	,CI.OccupationRelatedCode
	,CI.ActualMaternityDeliveryDate
	,convert(datetime,case
			when CSM.EventCode = 'CL'
				then CS.ClaimStatusEffectiveDate
		end) as ClosedDate
	,convert(datetime,null) as ReopenDate
	,convert(varchar(4),null) as ReOpenReason
	,MEM.DeathDate as DateOfDeath,
	convert(char(1),
		case
			when CS.claimstatusreasoncode = 'RECUR'
				then 'Y'
		end
	) as Recur,
	case
		when jdc.Field1 is not null
			then 1
	end as DivisionPriorto1001,
	EID.EarningTypeCode
FROM DataIOSTDClaimCoverage_232 STD
	inner join DataIOClaim_232 C
		on STD.ClaimID = C.ClaimID
			and STD.mapJobID = C.mapJobID
			and C.ClaimTypeCode = 'ATP'
	left join #NonPayableDatesSummary
		on STD.ClaimID = #NonPayableDatesSummary.ClaimID
	INNER JOIN DataIOClaimStatus_232 CS
		ON STD.ClaimID = CS.ClaimID
		AND STD.mapJobID = CS.mapJobID
		and DATEADD(dd, DATEDIFF(dd, 0, CS.BeginRowDate), 0) <= @BasRunDate
		and CS.EndRowDate >= @BasRunDate
		--and CS.ClaimStatusTypeCode != 'MUERR'
	Inner Join carOCIClaimStatusMapping CSM
		On		Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
			--and ((Case CSM.EventCode
			--		When 'NT' 
			--			Then 'OP'
			--		Else CSM.EventCode
			--		End = 'OP'

			--		and CS.ClaimStatusTypeCode != 'MUERR')
			--	or Case CSM.EventCode
			--		When 'NT' 
			--			Then 'OP'
			--		Else CSM.EventCode
			--		End = 'CL')

	Inner Join DataIOClaimantInfo_232 CI  
		On		STD.SubscriberID = CI.SubscriberID  
			and	STD.ClaimID = CI.ClaimID  
			and	STD.mapJobID = CI.mapJobID  
			and	STD.mapDirectionFlag = CI.mapDirectionFlag  
			and DATEADD(dd, DATEDIFF(dd, 0, CI.BeginRowDate), 0) <= @BasRunDate
			and CI.EndRowDate >= @BasRunDate
			and isnull(CI.DisabilityBeginDate,ci.LastWorkDate) <= @RunDate
	Inner Join DataIOInsuredClaimInfo_232 ICI
	 On STD.ClaimID = ICI.ClaimID 
	 And STD.mapJobID = ICI.mapJobID 
	INNER JOIN DataIOMember_232 MEM
		ON STD.MemberID = MEM.MemberID 
		AND STD.mapJobID = MEM.mapJobID
	inner join dataioindividualagreement_232 ia
		on std.mapjobid = ia.mapjobid
			and std.claimid = ia.claimid
			and mem.subscriberid = ia.subscriberid
	inner join DataIOPolicyDivisionMerlin_232 pd
		on std.mapJobID = pd.mapJobID
			and ia.PolicyID = pd.PolicyID
			and ia.DivisionID = pd.DivisionID
	inner join DataIOClaimDiagnosis_232 CD
	   on C.ClaimID = CD.SourceClaimID
	   and C.mapJobID = CD.mapJobID
  left join carICDDiagnosisCodeDescriptions CDD
	on CD.PrimaryDiagnosisCode = CDD.DiagnosisCode
		and CD.PrimaryDiagnosisTypeID = CDD.DiagnosisTypeID
 Left Join #tmpEmpID EID    
  on EID.EmployeeTaxPayerID = REPLACE(MEM.SSN,'-','')       
  left join mapJobDataConfig jdc
	on C.mapJobID = jdc.mapJobID
		and jdc.mapJobDataConfigDetailID = 2419
		and jdc.ActiveConfiguration = 1
		and convert(varchar(4),RIGHT(IA.DivisionID,4)) = jdc.Field1          
WHERE STD.mapJobID = @intJobID 
	AND STD.mapErrorCode IS NULL
	and DATEADD(dd, DATEDIFF(dd, 0, STD.BeginRowDate), 0) <= @BasRunDate
	and std.EndRowDate >= @BasRunDate
	--and exists (select *
	--			from DataIOClaimPayment CP
	--			where C.ClaimID = CP.ClaimID
	--				and C.mapJobID = CP.mapJobID
	--				and CP.ServiceTypeCode = 'ATP')

--update #STDClaims
--set HourlySalaryIndicatorForReporting = 'S'
--from #STDClaims
--	inner join mapJobDataConfig jdc
--		on #STDClaims.HourlySalaryIndicator = 'H'
--			and jdc.ActiveConfiguration	= 1
--			and jdc.mapJobDataConfigDetailID = 372
--			and #STDClaims.DivisionID = jdc.Field1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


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
,Field12
,Field13
,Field14
,Field15
,Field16
,Field17
,Field18
,Field19
,Field20
,Field21
,Field22
,Field23
,Field24
,Field25
,Field26
,Field27
,Field28
,Field29
,Field30
,Field31
,Field32
,Field50
,Field60
,Field70
,Field69)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'D',               -- mapRecordType                                   
 NULL,               -- mapActionCode  
 null,				-- mapErrorCode                    
 SubscriberID,     -- KeyField1                  
 CAST(ClaimID as Varchar) , -- KeyField2                  
 CAST(ClaimID as Varchar) , -- KeyField3                  
 NameLast, 
 NameFirst,
 EEID,
 HourlySalaryIndicator,
 PANum,
 LocationName,
 WorkStateProvince,
 convert(varchar(10),LastWorkDate,101),
 convert(varchar(10),DisabilityBeginDate,101),
 convert(varchar(10),BenefitBeginDate,101),
 convert(varchar(10),DisabilityApproveThru,101),
 convert(varchar(10),MaximumDurationDate,101),
 convert(varchar(10),NonPayablePeriodBeginDate1,101),
 convert(varchar(10),NonPayablePeriodEndDate1,101),
 convert(varchar(10),NonPayablePeriodBeginDate2,101),
 convert(varchar(10),NonPayablePeriodEndDate2,101),
 Over2NonPayablePeriods,
 convert(varchar(10),PTRTWDate,101),
 convert(varchar(10),FTRTWDate,101),
 ClaimStatus,
 convert(varchar(10),ClosedDate,101),
 StatusReason,
 JobTitle,
 CurrentAge,
 GenderCode,
 PrimaryDiagnosisCode,
 PrimaryDiagnosisCodeDescription,
 WorkRelated,
 convert(varchar(10),DeliveryDate,101),
 ClaimID,
 DivisionID,
 Recur,
 case
	when @intArchiveLoadLogID = -1 and ClaimStatus = 'CL'
		then convert(varchar(10),@OriginalRunDate,112)
 end,
 convert(varchar(50),'Reporting Period ') + convert(varchar(10),@ReportPeriodStartDate,101) + convert(varchar(10),' - ') + convert(varchar(10),@ReportPeriodEndDate,101)
	+ convert(varchar(50),' - Run Date ') + convert(varchar(10),@OriginalRunDate,101),
	DivisionPriorTo1001,
	HourlySalaryIndicatorForReporting


 from #STDClaims

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         

declare @RecordCount int

select @RecordCount = count(*)
from #STDClaims


if @RecordCount = 0
begin
	 Set @intError = 2                          
	 Goto ERRORHANDLER    
end

/******************************************************************                        
 Detail Mapping - BCA Detail                        
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - BCA Detail'                        
                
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
,Field12
,Field13
,Field14
,Field15
,Field16
,Field17
,Field19
,Field20
,Field22
,Field28
,Field30
,Field31
,Field32
,Field50
,Field60
,Field69)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'B',               -- mapRecordType                                   
 NULL,               -- mapActionCode  
 null,				-- mapErrorCode                    
 SubscriberID,     -- KeyField1                  
 CAST(ClaimID as Varchar) , -- KeyField2                  
 CAST(ClaimID as Varchar) , -- KeyField3                  
 NameLast, 
 NameFirst,
 EEID,
 HourlySalaryIndicator,
 PANum,
 LocationName,
 WorkStateProvince,
 convert(varchar(10),LastWorkDate,101),
 convert(varchar(10),DisabilityBeginDate,101),
 convert(varchar(10),BenefitBeginDate,101),
 convert(varchar(10),DisabilityApproveThru,101),
 convert(varchar(10),MaximumDurationDate,101),
 convert(varchar(10),NonPayablePeriodBeginDate1,101),
 convert(varchar(10),NonPayablePeriodEndDate1,101),
 convert(varchar(10),NonPayablePeriodBeginDate2,101),
 convert(varchar(10),NonPayablePeriodEndDate2,101),
 Over2NonPayablePeriods,
 convert(varchar(10),FTRTWDate,101),
 ClaimStatus,
 StatusReason,
 WorkRelated,
 ClaimID,
 DivisionID,
 Recur,
 case
	when @intArchiveLoadLogID = -1 and ClaimStatus = 'CL'
		then convert(varchar(10),@OriginalRunDate,112)
 end,
 convert(varchar(50),'Reporting Period ') + convert(varchar(10),@ReportPeriodStartDate,101) + convert(varchar(10),' - ') + convert(varchar(10),@ReportPeriodEndDate,101)
	+ convert(varchar(50),' - Run Date ') + convert(varchar(10),@OriginalRunDate,101),
HourlySalaryIndicatorForReporting


 from #STDClaims

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    

	drop table #STDClaims
    drop table #NonPayableDates
	drop table #NonPayableDatesSummary
	drop table #TmpEmpID
	drop table #TmpEmpIDDetails

    
       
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
