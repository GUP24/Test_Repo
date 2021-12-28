Create Procedure stage.sp_TCS_JobLogic_NexTier_Payroll                    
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
Purpose : This Proc will run job-specific logic for NexTier Payroll                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 9/30/2020                   
                        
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
declare @PriorMonthBasRunDate datetime = dateadd(dd,-1,@runDate)
			            
select @EndExtractDate = dateadd(dd,-2,@RunDate)
select @BeginExtractDate = dateadd(dd,-6, @EndExtractDate)
select @LastBASRunDate = dateadd(dd,-1,@BeginExtractDate)


Set @varLogMsg = 'Set Begin Extract Date'                         

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@BeginExtractDate,101)                        
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           

Set @varLogMsg = 'Set End Extract Date'                         

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@EndExtractDate,101)                        
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           

Set @varLogMsg = 'Set Last Run Date'                         

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@LastBASRunDate,101)                        
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           


/******************************************************************                        
  Set Paygroup                        
*******************************************************************/                         
Set @varLogMsg = 'Set Paygroup'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'PayGroup',                        
      @vcRegValue OUTPUT                        

select @PayGroup = @vcRegValue
                               
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@PayGroup,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End       

   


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
		WarehouseLoadTimestamp,
		LoadRecordCreateTimestamp
into #TmpEmpIDDetails
from tcsindividualinfo
where mapJobID = @intJobID

select EmployeeTaxpayerID,
	EmployeeID,
	WorkStateProvince
into #TmpEmpID
from #TmpEmpIDDetails
where LoadRecordCreateTimestamp = (select max(LoadRecordCreateTimeStamp)
								from #tmpEmpIDDetails details3
								where #TmpEmpIDDetails.EmployeeTaxpayerID = details3.EmployeeTaxpayerID)

    create table #TmpCLD
(
	IdentityID int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	ExtractDate varchar(10),
	GrossBenefitAmount decimal(15,2),
	PaymentAmount decimal(15,2),
	PEG varchar(50)
)

insert INTO #TmpCLD    
 select Distinct     
  C.ClaimID,     
  CP.ClaimPaymentID,
  Convert(VarChar(10),    
  CAST(CP.ExtractDate as DATE),112) AS EXTRACTDATE,     
 CASE   --GrossWeeklyBenefit                                          
 WHEN COMPRef.ComponentCategoryCode='BEN'  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
 WHEN COMPRef.ComponentCode in ('PER','MISCAD','SLCNT')  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount
 END as GrossWeeklyBenefit,                                

 CP.ClaimPaymentAmount * case
							when CPS.ClaimPaymentStatusCode in ('SCOM','RCOM')
								then -1.00
							else
								1.00
						end as PaymentAmount,
	IP.EligibilityGroupLabelCode
     
 From DataIOClaimPayment CP                    
  Inner Join DataIOClaim C                    
   On CP.ClaimID = C.ClaimID                    
   And CP.SubscriberID = C.SubscriberID                    
   And CP.mapJobID = C.mapJobID                 
	Inner Join DataIOClaimStatus CS  
		On		C.SubscriberID = CS.SubscriberID  
			and	C.ClaimID = CS.ClaimID  
			and	C.mapJobID = CS.mapJobID  
			and	C.mapDirectionFlag = CS.mapDirectionFlag  
  Inner Join DataIOMember ME                    
   On CP.SubscriberID = ME.SubscriberID                    
   And CP.mapJobID = ME.mapJobID                    
  Inner Join DataIOIndividualAgreement IA                      
   On C.SubscriberID = IA.SubscriberID                      
   And C.ClaimID = IA.ClaimID                      
   And C.mapJobID = IA.mapJobID    
   and IA.PayGroupID = @PayGroup
  Inner Join DataIOClaimantInfo CLI      
   On CLI.SubscriberID = C.SubscriberID      
   And CLI.ClaimID = C.ClaimID      
   And CLI.mapJobID = C.mapJobID      
  INNER JOIN DataIOClaimPaymentDetail CPD                   
   ON CP.SubscriberID = CPD.SubscriberID                  
   AND CP.ClaimID = CPD.ClaimID                  
   AND CP.ClaimPaymentID = CPD.ClaimPaymentID                  
   AND CP.mapJobID = CPD.mapJobID     
   and CPD.ComponentCode != 'EP'      
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM','RIS')
	Inner Join carOCIClaimStatusMapping CSM
		On		Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
  Left Join DataIOIndividualPlan IP      
   On IP.mapJobID = C.mapJobID      
   And IP.ClaimID = C.ClaimID                    
     
 Where CP.mapJobID = @intJobID      
 --AND CP.ServiceTypeCode in ('PYL')      
 and cp.reissuecode != 'Y'
 And CPD.ComponentAmount <> 0                  
 And CP.ExtractDate > @LastBASRunDate
 AND CP.ExtractDate <= @BasRunDate
 and COMPRef.ComponentCode not in ( 'OVPR')
		--And (   CSM.EventCode In ('OP','NT')
		--	 or (     CSM.EventCode   = 'CL'
		--		 And  Convert (Char(10),CS.BeginRowDate,112) > @LastBASRunDate))


    

insert INTO #TmpCLD    
 select Distinct     
  CP.ClaimID,     
  CP.ClaimPaymentID,
  Convert(VarChar(10),    
  CAST(CP.ExtractDate as DATE),112) AS EXTRACTDATE,     
  0 as GrossBenefitAmount,
 CP.ClaimPaymentAmount * case
							when CPS.ClaimPaymentStatusCode in ('SCOM','RCOM')
								then -1.00
							else
								1.00
						end as PaymentAmount,
	IP.EligibilityGroupLabelCode
 FROM DataIOClaimPaymentDetail CPD                          
 INNER JOIN  DataIOClaimPayment CP                      
  ON  CPD.ClaimID = CP.ClaimID  
	AND CPD.mapJobID = CP.mapJobID     
	and CPD.ClaimPaymentID = CP.ClaimPaymentID                    
  Inner Join DataIOClaim C                    
   On CP.ClaimID = C.ClaimID                    
   And CP.SubscriberID = C.SubscriberID                    
   And CP.mapJobID = C.mapJobID                 
  Inner Join DataIOIndividualAgreement IA                      
   On C.SubscriberID = IA.SubscriberID                      
   And C.ClaimID = IA.ClaimID                      
   And C.mapJobID = IA.mapJobID    
   and IA.PayGroupID = @PayGroup
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM','RIS')
  Left Join DataIOIndividualPlan IP      
   On IP.mapJobID = C.mapJobID      
   And IP.ClaimID = C.ClaimID                    
 WHERE                      
  CPD.mapJobID = @intJobID   
  and COMPRef.ComponentCode = 'NPP'
  and exists (select *
				from #TmpCLD
				where #TmpCLD.ClaimPaymentID = CPD.ClaimPaymentID)
     

insert INTO #TmpCLD    
 select Distinct     
  CP.ClaimID,     
  CP.ClaimPaymentID,
  Convert(VarChar(10),    
  CAST(CP.ExtractDate as DATE),112) AS EXTRACTDATE,     
  0 as GrossBenefitAmount,
 CP.ClaimPaymentAmount * case
							when CPS.ClaimPaymentStatusCode in ('SCOM','RCOM')
								then -1.00
							else
								1.00
						end as PaymentAmount,
	IP.EligibilityGroupLabelCode
 FROM DataIOClaimPaymentDetail CPD                          
 INNER JOIN  DataIOClaimPayment CP                      
  ON  CPD.ClaimID = CP.ClaimID  
	AND CPD.mapJobID = CP.mapJobID     
	and CPD.ClaimPaymentID = CP.ClaimPaymentID                    
  Inner Join DataIOClaim C                    
   On CP.ClaimID = C.ClaimID                    
   And CP.SubscriberID = C.SubscriberID                    
   And CP.mapJobID = C.mapJobID                 
  Inner Join DataIOIndividualAgreement IA                      
   On C.SubscriberID = IA.SubscriberID                      
   And C.ClaimID = IA.ClaimID                      
   And C.mapJobID = IA.mapJobID    
   and IA.PayGroupID = @PayGroup
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM','RIS')
	left join DataIOOverpaymentDetail od
		on CP.mapJobID = od.mapJobID
			and CP.ClaimID = od.claimid
			and od.ComponentCode = 'totben'
  Left Join DataIOIndividualPlan IP      
   On IP.mapJobID = C.mapJobID      
   And IP.ClaimID = C.ClaimID                    
 WHERE                      
  CPD.mapJobID = @intJobID   
  and COMPRef.ComponentCode in ( 'OVPR')
  and exists (select *
				from #TmpCLD
				where #TmpCLD.ClaimPaymentID = CPD.ClaimPaymentID)
     

    
create table #tmpCLDPart2
(
	IdentityID int identity(1,1),
	ClaimID		int,
	--ClaimPaymentID int,
	ExtractDate varchar(10),
	GrossBenefitAmount decimal(15,2),
	PaymentAmount decimal(15,2),
	EarningsCode varchar(50)
)

insert into #tmpCLDPart2
select ClaimID,
	--ClaimPaymentID,
	ExtractDate,
	convert(decimal(15,2),sum(isnull(GrossBenefitAmount,0))) as GrossBenefitAmount,
	convert(decimal(15,2),max(isnull(PaymentAmount,0))) as PaymentAmount,
	case
		when peg = '901'
			then 'PLOA'
		else
			'STD'
	end

from #TmpCLD
group by ClaimID,
	--ClaimPaymentID,
	ExtractDate,
	PEG
order by ClaimID

--create table #Dates
--(
--	DateID			int identity(1,1),
--	BeginDate		datetime,
--	EndDate			datetime,
--	NumberOfDays	int
--)

--declare @Index int = 1
--declare @MaxInt int = 520
--declare @IndexBeginDate datetime
--declare @IndexEndDate datetime
--declare @IndexLastBASRunDate datetime

--select @IndexBeginDate = @BeginExtractDate
--select @IndexEndDate = @EndExtractDate
--select @IndexLastBASRunDate = @LastBASRunDate


--while (@Index <= @MaxInt)
--begin
--	insert into #Dates
--	select @IndexBeginDate,
--		@IndexEndDate,
--		datediff(dd,@IndexBeginDate,@IndexEndDate) + 1

--	select @IndexBeginDate = dateadd(dd,-7,@IndexBeginDate)
--	select @IndexEndDate = dateadd(dd,-7,@IndexEndDate)
--	select @IndexLastBASRunDate = dateadd(dd,-7,@IndexLastBASRunDate)

--	select @Index = @Index + 1

--end

--insert into #WeeklySummaryValues
--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	NonPayablePeriodBeginDate,
--	#Dates.EndDate,
--	#Dates.BeginDate,
--	#Dates.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from DataIOClaimPayment CP 
--	inner join #tmpCLDPart2
--		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
--			and CP.ClaimID = #tmpCLDPart2.ClaimID
--			and NonPayablePeriodBeginDate is not null
--			and NonPayablePeriodEndDate is not null
--	inner join #Dates
--		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
--				and NonPayablePeriodBeginDate <= #Dates.EndDate)
--			or (NonPayablePeriodEndDate <= #Dates.EndDate
--				and NonPayablePeriodEndDate >= #Dates.BeginDate)
--where CP.mapJobId=@intJobID 
--and NonPayablePeriodBeginDate >= #Dates.BeginDate
--and NonPayablePeriodBeginDate <= #Dates.EndDate
--and NonPayablePeriodEndDate > #Dates.EndDate

--union

--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	#Dates.BeginDate,
--	NonPayablePeriodEndDate,
--	#Dates.BeginDate,
--	#Dates.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from DataIOClaimPayment CP 
--	inner join #tmpCLDPart2
--		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
--			and CP.ClaimID = #tmpCLDPart2.ClaimID
--			and NonPayablePeriodBeginDate is not null
--			and NonPayablePeriodEndDate is not null
--	inner join #Dates
--		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
--				and NonPayablePeriodBeginDate <= #Dates.EndDate)
--			or (NonPayablePeriodEndDate <= #Dates.EndDate
--				and NonPayablePeriodEndDate >= #Dates.BeginDate)
--where CP.mapJobId=@intJobID 
--and NonPayablePeriodBeginDate < #Dates.BeginDate
--and NonPayablePeriodEndDate <= #Dates.EndDate
--and NonPayablePeriodEndDate >= #Dates.BeginDate

--union


--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	#Dates.BeginDate,
--	#Dates.EndDate,
--	#Dates.BeginDate,
--	#Dates.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from DataIOClaimPayment CP 
--	inner join #tmpCLDPart2
--		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
--			and CP.ClaimID = #tmpCLDPart2.ClaimID
--			and NonPayablePeriodBeginDate is not null
--			and NonPayablePeriodEndDate is not null
--	inner join #Dates
--		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
--				and NonPayablePeriodBeginDate <= #Dates.EndDate)
--			or (NonPayablePeriodEndDate <= #Dates.EndDate
--				and NonPayablePeriodEndDate >= #Dates.BeginDate)
--			or (NonPayablePeriodEndDate < #Dates.BeginDate
--				and NonPayablePeriodEndDate > #Dates.EndDate)
--where CP.mapJobId=@intJobID 
--and NonPayablePeriodBeginDate < #Dates.BeginDate
--and NonPayablePeriodEndDate > #Dates.EndDate


--union

--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate,
--	#Dates.BeginDate,
--	#Dates.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from DataIOClaimPayment CP 
--	inner join #tmpCLDPart2
--		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
--			and CP.ClaimID = #tmpCLDPart2.ClaimID
--			and NonPayablePeriodBeginDate is not null
--			and NonPayablePeriodEndDate is not null
--	inner join #Dates
--		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
--				and NonPayablePeriodBeginDate <= #Dates.EndDate)
--			or (NonPayablePeriodEndDate <= #Dates.EndDate
--				and NonPayablePeriodEndDate >= #Dates.BeginDate)
--where CP.mapJobId=@intJobID 
--and NonPayablePeriodBeginDate >= #Dates.BeginDate
--and NonPayablePeriodEndDate <= #Dates.EndDate


--union

--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	#tmpCLDPart2.BeginDate,
--	#Dates.EndDate,
--	#tmpCLDPart2.BeginDate,
--	#Dates.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from #tmpCLDPart2
--	inner join #Dates
--		on (#tmpCLDPart2.BeginDate >= #Dates.BeginDate
--				and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
--			or (#tmpCLDPart2.EndDate <= #Dates.EndDate
--				and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
----where #tmpCLDPart2.BeginDate <= @BeginExtractDate
--where #tmpCLDPart2.BeginDate >= #Dates.BeginDate
--and #tmpCLDPart2.BeginDate <= #Dates.EndDate
--and #tmpCLDPart2.EndDate >= #Dates.EndDate
--			and #tmpCLDPart2.NonPayablePeriodBeginDate is null
--			and #tmpCLDPart2.NonPayablePeriodEndDate is null

--union

--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	#Dates.BeginDate,
--	#tmpCLDPart2.EndDate,
--	#Dates.BeginDate,
--	#tmpCLDPart2.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, #Dates.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, #Dates.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from #tmpCLDPart2
--	inner join #Dates
--		on (#tmpCLDPart2.BeginDate >= #Dates.BeginDate
--				and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
--			or (#tmpCLDPart2.EndDate <= #Dates.EndDate
--				and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
--where #tmpCLDPart2.BeginDate < @BeginExtractDate
--and #tmpCLDPart2.BeginDate < #Dates.BeginDate
--and #tmpCLDPart2.EndDate <= #Dates.EndDate
--and #tmpCLDPart2.EndDate >= #Dates.BeginDate
--			and #tmpCLDPart2.NonPayablePeriodBeginDate is null
--			and #tmpCLDPart2.NonPayablePeriodEndDate is null

--union

--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	#Dates.BeginDate,
--	#Dates.EndDate,
--	#Dates.BeginDate,
--	#Dates.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from #tmpCLDPart2
--	inner join #Dates
--		on (#tmpCLDPart2.BeginDate >= #Dates.BeginDate
--				and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
--			or (#tmpCLDPart2.EndDate <= #Dates.EndDate
--				and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
--			or (#tmpCLDPart2.BeginDate < #Dates.BeginDate
--				and #tmpCLDPart2.EndDate > #Dates.EndDate)
--where #tmpCLDPart2.BeginDate < @BeginExtractDate
--and #tmpCLDPart2.BeginDate < #Dates.BeginDate
--and #tmpCLDPart2.EndDate > #Dates.EndDate
--			and #tmpCLDPart2.NonPayablePeriodBeginDate is null
--			and #tmpCLDPart2.NonPayablePeriodEndDate is null

--union

--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	#tmpCLDPart2.BeginDate,
--	#tmpCLDPart2.EndDate,
--	#tmpCLDPart2.BeginDate,
--	#tmpCLDPart2.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from #tmpCLDPart2
--	inner join #Dates
--		on (#tmpCLDPart2.BeginDate >= #Dates.BeginDate
--				and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
--			or (#tmpCLDPart2.EndDate <= #Dates.EndDate
--				and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
--where #tmpCLDPart2.BeginDate < @BeginExtractDate
--and #tmpCLDPart2.BeginDate >= #Dates.BeginDate
--and #tmpCLDPart2.EndDate <= #Dates.EndDate
--			and #tmpCLDPart2.NonPayablePeriodBeginDate is null
--			and #tmpCLDPart2.NonPayablePeriodEndDate is null


--union

--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	#tmpCLDPart2.BeginDate,
--	#tmpCLDPart2.EndDate,
--	#tmpCLDPart2.BeginDate,
--	#tmpCLDPart2.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from #tmpCLDPart2
--	inner join #Dates
--		on (#tmpCLDPart2.BeginDate >= #Dates.BeginDate
--				and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
--			or (#tmpCLDPart2.EndDate <= #Dates.EndDate
--				and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
--where #tmpCLDPart2.BeginDate >= @BeginExtractDate
--and #tmpCLDPart2.BeginDate >= #Dates.BeginDate
--and #tmpCLDPart2.BeginDate <= #Dates.EndDate
--and #tmpCLDPart2.EndDate <= #Dates.EndDate
--			and #tmpCLDPart2.NonPayablePeriodBeginDate is null
--			and #tmpCLDPart2.NonPayablePeriodEndDate is null


--union

--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	NonPayablePeriodBeginDate,
--	#tmpCLDPart2.EndDate,
--	#tmpCLDPart2.BeginDate,
--	#tmpCLDPart2.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from #tmpCLDPart2
--	inner join #Dates
--		on (#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
--				and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
--			or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
--				and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate)
--where #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginExtractDate
--and #tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
--and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate
--and #tmpCLDPart2.NonPayablePeriodEndDate > #Dates.EndDate
--			and #tmpCLDPart2.NonPayablePeriodBeginDate is not null
--			and #tmpCLDPart2.NonPayablePeriodEndDate is not null

--union


--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	#Dates.BeginDate,
--	NonPayablePeriodEndDate,
--	#Dates.BeginDate,
--	#Dates.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from #tmpCLDPart2
--	inner join #Dates
--		on (#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
--				and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
--			or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
--				and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate)
--where #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginExtractDate
--and #tmpCLDPart2.NonPayablePeriodBeginDate < #Dates.BeginDate
--and #tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
--and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate
--			and #tmpCLDPart2.NonPayablePeriodBeginDate is not null
--			and #tmpCLDPart2.NonPayablePeriodEndDate is not null

--union

--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	#Dates.BeginDate,
--	#Dates.EndDate,
--	#Dates.BeginDate,
--	#Dates.EndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
--	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from #tmpCLDPart2
--	inner join #Dates
--		on (#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
--				and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
--			or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
--				and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate)
--			or (#tmpCLDPart2.NonPayablePeriodBeginDate < #Dates.BeginDate
--				and #tmpCLDPart2.NonPayablePeriodEndDate > #Dates.EndDate)
--where #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginExtractDate
--and #tmpCLDPart2.NonPayablePeriodBeginDate < #Dates.BeginDate
--and #tmpCLDPart2.NonPayablePeriodEndDate > #Dates.EndDate
--			and #tmpCLDPart2.NonPayablePeriodBeginDate is not null
--			and #tmpCLDPart2.NonPayablePeriodEndDate is not null

--union


--select #tmpCLDPart2.IdentityID,
--	#tmpCLDPart2.ClaimID,
--	#tmpCLDPart2.ClaimPaymentID,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate, 
--	GrossWeeklyBenefit,
--	WeeklyOffset,
--	StateOffset,
--	SocialSecurityOffset,
--	WorkersCompOffset,
--	OverpaymentReduction,
--	PaymentAmount,
--	CheckAmount as CheckAmount,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) as TotalCalendarDays,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
--	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
--	0 as NonPayableDays,
--	0 as CalendarNonPayableDays,
--	PartialFlag
--from #tmpCLDPart2
--	inner join #Dates
--		on (#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
--				and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
--			or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
--				and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate)
--where #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginExtractDate
--and #tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
--and #tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
--			and #tmpCLDPart2.NonPayablePeriodBeginDate is not null
--			and #tmpCLDPart2.NonPayablePeriodEndDate is not null

--update nonPayableEmpty
--set NonPayablePeriodBeginDate = nonPayablePop.NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate = nonPayablePop.NonPayablePeriodEndDate
--from #WeeklySummaryValues nonPayableEmpty
--	inner join #WeeklySummaryValues nonPayablePop
--		on nonPayableEmpty.ClaimID = nonPayablePop.ClaimID
--			and nonPayableEmpty.ClaimPaymentID = nonPayablePop.ClaimPaymentID
--			and nonPayableEmpty.PaymentBeginDate <= nonPayablePop.PaymentBeginDate
--			and nonPayableEmpty.PaymentEndDate >= nonPayablePop.PaymentEndDate
--			and nonPayablePop.NonPayablePeriodBeginDate >= nonPayablePop.PaymentBeginDate
--			and nonPayablePop.NonPayablePeriodEndDate <= nonPayablePop.PaymentEndDate
--where nonPayableEmpty.NonPayablePeriodBeginDate is null
--and nonPayableEmpty.NonPayablePeriodEndDate is null



--update nonPayableEmpty
--set NonPayablePeriodBeginDate = nonPayablePop.NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate = nonPayableEmpty.PaymentEndDate
--from #WeeklySummaryValues nonPayableEmpty
--	inner join #WeeklySummaryValues nonPayablePop
--		on nonPayableEmpty.ClaimID = nonPayablePop.ClaimID
--			and nonPayableEmpty.ClaimPaymentID = nonPayablePop.ClaimPaymentID
--			and nonPayablePop.NonPayablePeriodBeginDate >= nonPayableEmpty.PaymentBeginDate
--			and nonPayablePop.NonPayablePeriodBeginDate <= nonPayableEmpty.PaymentEndDate
--			and nonPayablePop.NonPayablePeriodEndDate > nonPayableEmpty.PaymentEndDate
--where nonPayableEmpty.NonPayablePeriodBeginDate is null
--and nonPayableEmpty.NonPayablePeriodEndDate is null

--update nonPayableEmpty
--set NonPayablePeriodBeginDate = nonPayableEmpty.PaymentBeginDate,
--	NonPayablePeriodEndDate = nonPayablePop.NonPayablePeriodEndDate
--from #WeeklySummaryValues nonPayableEmpty
--	inner join #WeeklySummaryValues nonPayablePop
--		on nonPayableEmpty.ClaimID = nonPayablePop.ClaimID
--			and nonPayableEmpty.ClaimPaymentID = nonPayablePop.ClaimPaymentID
--			and nonPayablePop.NonPayablePeriodBeginDate < nonPayableEmpty.PaymentBeginDate
--			and nonPayablePop.NonPayablePeriodEndDate <= nonPayableEmpty.PaymentEndDate
--			and nonPayablePop.NonPayablePeriodEndDate >= nonPayableEmpty.PaymentBeginDate
--where nonPayableEmpty.NonPayablePeriodBeginDate is null
--and nonPayableEmpty.NonPayablePeriodEndDate is null

--update nonPayableEmpty
--set NonPayablePeriodBeginDate = nonPayableEmpty.PaymentBeginDate,
--	NonPayablePeriodEndDate = nonPayableEmpty.PaymentEndDate
--from #WeeklySummaryValues nonPayableEmpty
--	inner join #WeeklySummaryValues nonPayablePop
--		on nonPayableEmpty.ClaimID = nonPayablePop.ClaimID
--			and nonPayableEmpty.ClaimPaymentID = nonPayablePop.ClaimPaymentID
--			and nonPayablePop.NonPayablePeriodBeginDate <= nonPayableEmpty.PaymentBeginDate
--			and nonPayablePop.NonPayablePeriodEndDate >= nonPayableEmpty.PaymentEndDate
--where nonPayableEmpty.NonPayablePeriodBeginDate is null
--and nonPayableEmpty.NonPayablePeriodEndDate is null


--delete
--from #WeeklySummaryValues
--where exists (select *
--			from #WeeklySummaryValues v
--			where #WeeklySummaryValues.ClaimID = v.ClaimID
--				and #WeeklySummaryValues.ClaimPaymentID = v.ClaimPaymentID
--				and #WeeklySummaryValues.PaymentBeginDate = v.PaymentBeginDate
--				and #WeeklySummaryValues.PaymentEndDate = v.PaymentEndDate
--				and v.PaymentBeginDate = v.NonPayablePeriodBeginDate
--				and v.PaymentEndDate = v.NonPayablePeriodEndDate)
--and #WeeklySummaryValues.NonPayablePeriodBeginDate is null
--and #WeeklySummaryValues.NonPayablePeriodEndDate is null


--update valuesNonPayableEmpty
--set NonPayableDays = 0 - valuesNonPayablePopulated.TotalDays,
--	DaysInIndexWeek = valuesNonPayableEmpty.DaysInIndexWeek - valuesNonPayablePopulated.DaysInIndexWeek,
--	CalendarDaysInIndexWeek = valuesNonPayableEmpty.CalendarDaysInIndexWeek - valuesNonPayablePopulated.CalendarDaysInIndexWeek,
--	NonPayablePeriodBeginDate = valuesNonPayablePopulated.NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate = valuesNonPayablePopulated.NonPayablePeriodEndDate

--from #WeeklySummaryValues valuesNonPayableEmpty
--	inner join #WeeklySummaryValues valuesNonPayablePopulated
--		on valuesNonPayableEmpty.ClaimID = valuesNonPayablePopulated.ClaimID
--			and valuesNonPayableEmpty.ClaimPaymentID = valuesNonPayablePopulated.ClaimPaymentID
--			and valuesNonPayableEmpty.PaymentBeginDate <= valuesNonPayablePopulated.PaymentBeginDate
--			and valuesNonPayableEmpty.PaymentEndDate >= valuesNonPayablePopulated.PaymentEndDate
--			and valuesNonPayablePopulated.NonPayablePeriodBeginDate is not null
--			and valuesNonPayablePopulated.NonPayablePeriodEndDate is not null
--			and (DATEDIFF(dd, valuesNonPayablePopulated.NonPayablePeriodBeginDate, valuesNonPayablePopulated.NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, valuesNonPayablePopulated.NonPayablePeriodBeginDate, valuesNonPayablePopulated.NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, valuesNonPayablePopulated.NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, valuesNonPayablePopulated.NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) < 10
--where valuesNonPayableEmpty.NonPayablePeriodBeginDate is null
--	and valuesNonPayableEmpty.NonPayablePeriodEndDate is null


--update #WeeklySummaryValues
--set NonPayableDays =  -1 * (
	
--	(DATEDIFF(dd, case
--								when NonPayablePeriodBeginDate >= PaymentBeginDate
--									then NonPayablePeriodBeginDate
--								else
--									PaymentBeginDate
--								end, case
--									when NonPayablePeriodEndDate <= PaymentEndDate
--										then NonPayablePeriodEndDate
--									else
--										PaymentEndDate
--								end) + 1) 
--	-(DATEDIFF(wk, case
--								when NonPayablePeriodBeginDate >= PaymentBeginDate
--									then NonPayablePeriodBeginDate
--								else
--									PaymentBeginDate
--								end, case
--									when NonPayablePeriodEndDate <= PaymentEndDate
--										then NonPayablePeriodEndDate
--									else
--										PaymentEndDate
--								end) * 2) 
--	-(CASE WHEN DATENAME(dw, case
--								when NonPayablePeriodBeginDate >= PaymentBeginDate
--									then NonPayablePeriodBeginDate
--								else
--									PaymentBeginDate
--								end) = 'Sunday' THEN 1 ELSE 0 END) 
--	-(CASE WHEN DATENAME(dw, case
--									when NonPayablePeriodEndDate <= PaymentEndDate
--										then NonPayablePeriodEndDate
--									else
--										PaymentEndDate
--								end) = 'Saturday' THEN 1 ELSE 0 END))
--	,CalendarNonPayableDays = -1 * (
	
--	(DATEDIFF(dd, case
--								when NonPayablePeriodBeginDate >= PaymentBeginDate
--									then NonPayablePeriodBeginDate
--								else
--									PaymentBeginDate
--								end, case
--									when NonPayablePeriodEndDate <= PaymentEndDate
--										then NonPayablePeriodEndDate
--									else
--										PaymentEndDate
--								end) + 1) )
--where NonPayablePeriodBeginDate is not null
--and NonPayablePeriodEndDate is not null


--update #WeeklySummaryValues
--set DaysInIndexWeek = (DATEDIFF(dd, PaymentBeginDate, PaymentEndDate) + 1) -(DATEDIFF(wk, PaymentBeginDate, PaymentEndDate) * 2) -(CASE WHEN DATENAME(dw, PaymentBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, PaymentEndDate) = 'Saturday' THEN 1 ELSE 0 END),
--	CalendarDaysInIndexWeek = (DATEDIFF(dd, PaymentBeginDate, PaymentEndDate) + 1) 


--update #WeeklySummaryValues
--set DaysInIndexWeek = DaysInIndexWeek + NonPayableDays
--	,CalendarDaysInIndexWeek = CalendarDaysInIndexWeek + CalendarNonPayableDays

--update #WeeklySummaryValues
--set CalendarDaysInIndexWeek = 0
--where CalendarDaysInIndexWeek < 0

--update #WeeklySummaryValues
--set DaysInIndexWeek = 0
--where DaysInIndexWeek < 0

--update #WeeklySummaryValues
--set PaymentBeginDate = dateadd(dd,1,NonPayablePeriodEndDate)
--where NonPayablePeriodBeginDate is not null
--and NonPayablePeriodEndDate is not null
--and PaymentBeginDate <= NonPayablePeriodBeginDate
--and PaymentEndDate >= dateadd(dd,1,NonPayablePeriodEndDate)



--  create table #ClaimIDsWithTotalDays
--  (
--	ClaimID		int,
--	ClaimPaymentID int,
--	WeeklySummaryID int,
--	GrossWeeklyBenefit	decimal(15,2),
--	WeeklyOffset		decimal(15,2),
--	StateOffset		decimal(15,2),
--	SocialSecurityOffset	decimal(15,2),
--	WorkersCompOffset	decimal(15,2),
--	OverpaymentReduction decimal(15,2),
--	PaymentAmount decimal(15,2),
--	CheckAmount decimal(15,2),
--	TotalDays	int,
--	TotalCalendarDays int
--  )

--  insert into #ClaimIDsWithTotalDays
--  select ClaimID
--	,ClaimPaymentID
--	,WeeklySummaryID
--	,GrossWeeklyBenefit
--	,WeeklyOffset
--	,StateOffset
--	,SocialSecurityOffset
--	,WorkersCompOffset
--	,OverpaymentReduction
--	,PaymentAmount
--	,CheckAmount
--	,sum(DaysInIndexWeek)
--	,sum(CalendarDaysInIndexWeek)
--  from #WeeklySummaryValues
--  group by ClaimID
--	,ClaimPaymentID
--	,WeeklySummaryID
--	,CheckAmount
--	,GrossWeeklyBenefit
--	,WeeklyOffset
--	,StateOffset
--	,SocialSecurityOffset
--	,WorkersCompOffset
--	,OverpaymentReduction
--	,PaymentAmount



--  update #WeeklySummaryValues
--  set TotalDays = #ClaimIDsWithTotalDays.TotalDays
--	,TotalCalendarDays = #ClaimIDsWithTotalDays.TotalCalendarDays
--  from #ClaimIDsWithTotalDays
--  where #WeeklySummaryValues.ClaimID = #ClaimIDsWithTotalDays.ClaimID
--  and #WeeklySummaryValues.ClaimPaymentID = #ClaimIDsWithTotalDays.ClaimPaymentID
--  and #WeeklySummaryValues.WeeklySummaryID = #ClaimIDsWithTotalDays.WeeklySummaryID
--  and #WeeklySummaryValues.CheckAmount = #ClaimIDsWithTotalDays.CheckAmount


--create table #WeeklySummaryValuesWithPEG
--(
--	IdentityID			int identity(1,1),
--	WeeklySummaryValueID	 int,
--	WeeklySummaryID		int,
--	ClaimID				int,
--	ClaimPaymentID		int,
--	PaymentBeginDate	datetime,
--	PaymentEndDate		datetime,
--	OriginalPaymentBeginDate	datetime,
--	OriginalPaymentEndDate		datetime,
--	NonPayablePeriodBeginDate	datetime,
--	NonPayablePeriodEndDate		datetime,
--	GrossWeeklyBenefit	decimal(15,2),
--	WeeklyOffset		decimal(15,2),
--	StateOffset		decimal(15,2),
--	SocialSecurityOffset	decimal(15,2),
--	WorkersCompOffset	decimal(15,2),
--	OverpaymentReduction decimal(15,2),
--	PaymentAmount decimal(15,2),
--	CheckAmount			decimal(15,2),
--	TotalDays					int,
--	TotalCalendarDays					int,
--	DaysInIndexWeek				int,
--	CalendarDaysInIndexWeek		int,
--	NonPayableDays				int,
--	CalendarNonPayableDays		int,
--	PartialFlag varchar(10),
--	PEG							varchar(50),
--	OffsetOrOverpayment		bit,
--	StateDisabilityOffset	bit,
--	SocialSecurityOffsetFlag	bit,
--	WorkersCompOffsetFlag	bit

--);       


--	insert into #WeeklySummaryValuesWithPEG
--	select IdentityID,
--		WeeklySummaryID,
--		#WeeklySummaryValues.ClaimID,
--		#WeeklySummaryValues.ClaimPaymentID,
--		PaymentBeginDate,
--		PaymentEndDate,
--		OriginalPaymentBeginDate,
--		OriginalPaymentEndDate,
--		NonPayablePeriodBeginDate,
--		NonPayablePeriodEndDate,
--		GrossWeeklyBenefit,
--		WeeklyOffset,
--		StateOffset,
--		SocialSecurityOffset,
--		WorkersCompOffset,
--		OverpaymentReduction,
--		PaymentAmount,
--		CheckAmount,
--		TotalDays,
--		TotalCalendarDays,
--		DaysInIndexWeek,
--		CalendarDaysInIndexWeek,
--		NonPayableDays,
--		CalendarNonPayableDays,
--		PartialFlag,
--		IP.EligibilityGroupLabelCode,
--		case
--			when WeeklyOffset != 0 or OverpaymentReduction != 0
--				then 1
--			else
--				0
--		end,
--				case
--			when StateOffset != 0 
--				then 1
--			else
--				0
--		end,
--		case
--			when SocialSecurityOffset != 0
--				then 1
--			else
--				0
--		end,
--		case
--			when WorkersCompOffset != 0
--				then 1
--			else
--				0
--		end

--	from #WeeklySummaryValues
--	inner join #Dates
--		on #WeeklySummaryValues.PaymentBeginDate >= #Dates.BeginDate
--			and #WeeklySummaryValues.PaymentEndDate <= #Dates.EndDate
--		inner join DataIOClaimPayment CP     
--			on CP.mapJobID = @intJobID
--				and CP.ClaimID = #WeeklySummaryValues.ClaimID
--				and CP.ClaimPaymentID = #WeeklySummaryValues.ClaimPaymentID
--		Inner Join DataIOInsuredClaimInfo ICI
--		 On CP.ClaimID = ICI.ClaimID
--		 And CP.mapJobID = ICI.mapJobID
--		 Inner Join DataIOMember ME                        
--		  On CP.SubscriberID = ME.SubscriberID                        
--		  And CP.mapJobID = ME.mapJobID      
--		 Left Join DataIOIndividualPlan IP          
--		  On IP.mapJobID = CP.mapJobID          
--		  And IP.ClaimID = CP.ClaimID                        
	    
--  create table #ClaimsWithAmounts
--  (
--	IdentityID	 int identity(1,1),
--	ClaimID		int,
--	ClaimPaymentID int,
--	WeeklySummaryID int,
--	BeginDate  date,      
--	EndDate   date,
--	OriginalBeginDate  date,      
--	OriginalEndDate   date,
--	NonPayablePeriodBeginDate datetime,
--	NonPayablePeriodEndDate datetime,
--	OriginalGrossWeeklyBenefit	decimal(15,2),
--	AllocatedGrossWeeklyBenefit	decimal(15,2),
--	OriginalWeeklyOffset		decimal(15,2),
--	AllocatedWeeklyOffset		decimal(15,2),
--	OriginalStateOffset		decimal(15,2),
--	AllocatedStateOffset		decimal(15,2),
--	OriginalSocialSecurityOffset		decimal(15,2),
--	AllocatedSocialSecurityOffset		decimal(15,2),
--	OriginalWorkersCompOffset		decimal(15,2),
--	AllocatedWorkersCompOffset		decimal(15,2),
--	OriginalOverpaymentReduction decimal(15,2),
--	AllocatedOverpaymentReduction decimal(15,2),
--	OriginalCheckAmount decimal(15,2),
--	DaysInIndexWeek int,
--	CalendarDaysInIndexWeek int,
--	NonPayableDays				int,
--	CalendarNonPayableDays		int,
--	PartialFlag varchar(10),
--	PEG							varchar(50),
--	OffsetOrOverpayment		bit,
--	StateDisabilityOffset	bit,
--	SocialSecurityOffsetFlag	bit,
--	WorkersCompOffsetFlag	bit

--  )

--  create table #ClaimsWithAmountsSummarized
--  (
--	IdentityID	 int identity(1,1),
--	ClaimID		int,
--	ClaimPaymentID int,
--	BeginDate  date,      
--	EndDate   date,
--	OriginalBeginDate  date,      
--	OriginalEndDate   date,
--	NonPayablePeriodBeginDate datetime,
--	NonPayablePeriodEndDate datetime,
--	OriginalGrossWeeklyBenefit	decimal(15,2),
--	AllocatedGrossWeeklyBenefit	decimal(15,2),
--	PositiveAllocatedGrossWeeklyBenefit	decimal(15,2),
--	OriginalWeeklyOffset		decimal(15,2),
--	AllocatedWeeklyOffset		decimal(15,2),
--	OriginalStateOffset		decimal(15,2),
--	AllocatedStateOffset		decimal(15,2),
--	OriginalSocialSecurityOffset		decimal(15,2),
--	AllocatedSocialSecurityOffset		decimal(15,2),
--	OriginalWorkersCompOffset		decimal(15,2),
--	AllocatedWorkersCompOffset		decimal(15,2),
--	OriginalOverpaymentReduction decimal(15,2),
--	AllocatedOverpaymentReduction decimal(15,2),
--	OriginalCheckAmount decimal(15,2),
--	DaysInIndexWeek int,
--	CalendarDaysInIndexWeek int,
--	NonPayableDays				int,
--	CalendarNonPayableDays		int,
--	PartialFlag varchar(10),
--	PEG							varchar(50),
--	OffsetOrOverpayment		bit,
--	StateDisabilityOffset	bit,
--	SocialSecurityOffsetFlag	bit,
--	WorkersCompOffsetFlag	bit,
--	WeekStart datetime,
--	WeekEnd datetime


--  )


  
--  insert into #ClaimsWithAmounts
--  select CLD.ClaimID,
--	CLD.ClaimPaymentID,
--	CLD.WeeklySummaryID,
--	CLD.PaymentBeginDate,
--	CLD.PaymentEndDate,
--	CLD.OriginalPaymentBeginDate,
--	CLD.OriginalPaymentEndDate,
--	CLD.NonPayablePeriodBeginDate,
--	CLD.NonPayablePeriodEndDate,
--	CLD.GrossWeeklyBenefit,
--	CLD.GrossWeeklyBenefit *  
--				convert(decimal(8,6),
--					convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays)),
--	0,
--	0,
--	0,
--	0,
--	0,
--	0,
--	0,
--	0,
--	0,
--	0,
--	CLD.CheckAmount,
--	CLD.DaysInIndexWeek,
--	CLD.CalendarDaysInIndexWeek,
--	CLD.NonPayableDays,
--	CLD.CalendarNonPayableDays,
--	PartialFlag,
--	PEG,
--	0,
--	0,
--	0,
--	0
--  From #WeeklySummaryValuesWithPEG CLD    
--	inner join #Dates
--		on CLD.PaymentBeginDate >= #Dates.BeginDate
--			and CLD.PaymentEndDate <= #Dates.EndDate
--		left join DataIOSTDClaimCoverage stdClaimCov
--			on stdClaimCov.mapJobID = @intJobID
--				and stdClaimCov.ClaimID = CLD.ClaimID
--				and stdClaimCov.EarningsFrequencyModeCode = 'WK'
--  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
--	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
--	and CLD.GrossWeeklyBenefit != 0

--insert into #ClaimsWithAmounts
--  select CLD.ClaimID,
--	CLD.ClaimPaymentID,
--	CLD.WeeklySummaryID,
--	CLD.PaymentBeginDate,
--	CLD.PaymentEndDate,
--	CLD.OriginalPaymentBeginDate,
--	CLD.OriginalPaymentEndDate,
--	CLD.NonPayablePeriodBeginDate,
--	CLD.NonPayablePeriodEndDate,
--	0,
--	0,
--	0,
--	0,
--	CLD.StateOffset, 
--	case
--		when TotalDays = 0
--			then 0
--		else
--			convert(decimal(15,2),CLD.StateOffset) *  
--				convert(decimal(8,6),
--					convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays))
--	end,
--	0,
--	0,
--	0,
--	0,
--	0,
--	0,
--	CLD.CheckAmount,
--	CLD.DaysInIndexWeek,
--	CLD.CalendarDaysInIndexWeek,
--	CLD.NonPayableDays,
--	CLD.CalendarNonPayableDays,
--	PartialFlag,
--	PEG,
--	0,
--	1,
--	0,
--	0
--  From #WeeklySummaryValuesWithPEG CLD    
--	inner join #Dates
--		on CLD.PaymentBeginDate >= #Dates.BeginDate
--			and CLD.PaymentEndDate <= #Dates.EndDate
--  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
--	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
--	and CLD.StateOffset != 0


--insert into #ClaimsWithAmounts
--  select CLD.ClaimID,
--	CLD.ClaimPaymentID,
--	CLD.WeeklySummaryID,
--	CLD.PaymentBeginDate,
--	CLD.PaymentEndDate,
--	CLD.OriginalPaymentBeginDate,
--	CLD.OriginalPaymentEndDate,
--	CLD.NonPayablePeriodBeginDate,
--	CLD.NonPayablePeriodEndDate,
--	0,
--	0,
--	0,
--	0,
--	0,
--	0,
--	CLD.SocialSecurityOffset, 
--	case
--		when TotalDays = 0
--			then 0
--		else
--			convert(decimal(15,2),CLD.SocialSecurityOffset) *  
--				convert(decimal(8,6),
--					convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays))
--	end,
--	0,
--	0,
--	0,
--	0,
--	CLD.CheckAmount,
--	CLD.DaysInIndexWeek,
--	CLD.CalendarDaysInIndexWeek,
--	CLD.NonPayableDays,
--	CLD.CalendarNonPayableDays,
--	PartialFlag,
--	PEG,
--	0,
--	0,
--	1,
--	0
--  From #WeeklySummaryValuesWithPEG CLD    
--	inner join #Dates
--		on CLD.PaymentBeginDate >= #Dates.BeginDate
--			and CLD.PaymentEndDate <= #Dates.EndDate
--  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
--	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
--	and CLD.SocialSecurityOffset != 0



--insert into #ClaimsWithAmounts
--  select CLD.ClaimID,
--	CLD.ClaimPaymentID,
--	CLD.WeeklySummaryID,
--	CLD.PaymentBeginDate,
--	CLD.PaymentEndDate,
--	CLD.OriginalPaymentBeginDate,
--	CLD.OriginalPaymentEndDate,
--	CLD.NonPayablePeriodBeginDate,
--	CLD.NonPayablePeriodEndDate,
--	0,
--	0,
--	0,
--	0,
--	0,
--	0,
--	0,
--	0,
--	CLD.WorkersCompOffset, 
--	case
--		when TotalDays = 0
--			then 0
--		else
--			convert(decimal(15,2),CLD.WorkersCompOffset) *  
--				convert(decimal(8,6),
--					convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays))
--	end,
--	0,
--	0,
--	CLD.CheckAmount,
--	CLD.DaysInIndexWeek,
--	CLD.CalendarDaysInIndexWeek,
--	CLD.NonPayableDays,
--	CLD.CalendarNonPayableDays,
--	PartialFlag,
--	PEG,
--	0,
--	0,
--	0,
--	1
--  From #WeeklySummaryValuesWithPEG CLD    
--	inner join #Dates
--		on CLD.PaymentBeginDate >= #Dates.BeginDate
--			and CLD.PaymentEndDate <= #Dates.EndDate
--  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
--	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
--	and CLD.SocialSecurityOffset != 0


--insert into #ClaimsWithAmounts
--  select CLD.ClaimID,
--	CLD.ClaimPaymentID,
--	CLD.WeeklySummaryID,
--	CLD.PaymentBeginDate,
--	CLD.PaymentEndDate,
--	CLD.OriginalPaymentBeginDate,
--	CLD.OriginalPaymentEndDate,
--	CLD.NonPayablePeriodBeginDate,
--	CLD.NonPayablePeriodEndDate,
--	0,
--	0,
--	CLD.WeeklyOffset,
--	case
--		when TotalDays = 0
--			then 0
--		else
--			convert(decimal(15,2),
--				CLD.WeeklyOffset ) *  
			
--				convert(decimal(8,6),
--					convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays))
--	end,
--	0,
--	0,
--	0,
--	0,
--	0,
--	0,
--	CLD.OverpaymentReduction,
--	case
--		when TotalDays = 0
--			then 0
--		else
--			convert(decimal(15,2),CLD.OverpaymentReduction *  
--				convert(decimal(8,6),
--					convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)))
--	end,
--	CLD.CheckAmount,
--	CLD.DaysInIndexWeek,
--	CLD.CalendarDaysInIndexWeek,
--	CLD.NonPayableDays,
--	CLD.CalendarNonPayableDays,
--	PartialFlag,
--	PEG,
--	1,
--	0,
--	0,
--	0
--  From #WeeklySummaryValuesWithPEG CLD    
--	inner join #Dates
--		on CLD.PaymentBeginDate >= #Dates.BeginDate
--			and CLD.PaymentEndDate <= #Dates.EndDate
--  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
--	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
--	and (CLD.WeeklyOffset != 0 or CLD.OverpaymentReduction != 0)
----where TotalCalendarDays != 0

--update #ClaimsWithAmounts
--set OriginalBeginDate = dateadd(dd,1,NonPayablePeriodEndDate),
--	NonPayablePeriodBeginDate = null,
--	NonPayablePeriodEndDate = null
--where NonPayablePeriodBeginDate is not null
--and NonPayablePeriodEndDate is not null
--and OriginalBeginDate <= NonPayablePeriodBeginDate
--and OriginalEndDate >= dateadd(dd,1,NonPayablePeriodEndDate)


--  create table #ClaimsTotalsWithAmounts
--  (
--	ClaimID		int,
--	ClaimPaymentID int,
--	WeeklySummaryID int,
--	OriginalGrossWeeklyBenefit	decimal(15,2),
--	AllocatedGrossWeeklyBenefit	decimal(15,2),
--	OriginalWeeklyOffset		decimal(15,2),
--	AllocatedWeeklyOffset		decimal(15,2),
--	OriginalStateOffset		decimal(15,2),
--	AllocatedStateOffset		decimal(15,2),
--	OriginalSocialSecurityOffset		decimal(15,2),
--	AllocatedSocialSecurityOffset		decimal(15,2),
--	OriginalWorkersCompOffset		decimal(15,2),
--	AllocatedWorkersCompOffset		decimal(15,2),
--	OriginalOverpaymentReduction decimal(15,2),
--	AllocatedOverpaymentReduction decimal(15,2),
--	OriginalCheckAmount decimal(15,2),
--	OffsetOrOverpayment		bit,
--	StateDisabilityOffset	bit,
--	SocialSecurityOffsetFlag	bit,
--	WorkersCompOffsetFlag	bit
--  )

--  insert into #ClaimsTotalsWithAmounts
--  select ClaimID,
--	ClaimPaymentID,
--	WeeklySummaryID,
--	OriginalGrossWeeklyBenefit,
--	convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) as AllocatedGrossWeeklyBenefit,
--	OriginalWeeklyOffset,
--	convert(decimal(15,2),sum(AllocatedWeeklyOffset)) as AllocatedWeeklyOffset,
--	OriginalStateOffset,
--	convert(decimal(15,2),sum(AllocatedStateOffset)) as AllocatedStateWithold,
--	OriginalSocialSecurityOffset,
--	convert(decimal(15,2),sum(AllocatedSocialSecurityOffset)) as AllocatedSocialSecurityOffset,
--	OriginalWorkersCompOffset,
--	convert(decimal(15,2),sum(AllocatedWorkersCompOffset)) as AllocatedWorkersCompOffset,
--	OriginalOverpaymentReduction,
--	convert(decimal(15,2),sum(AllocatedOverpaymentReduction)) as AllocatedOverpaymentReduction,
--	OriginalCheckAmount,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag
--  from #ClaimsWithAmounts
--  group by ClaimID,
--	ClaimPaymentID,
--	WeeklySummaryID,
--	OriginalGrossWeeklyBenefit,
--	OriginalWeeklyOffset,
--	OriginalStateOffset,
--	OriginalSocialSecurityOffset,
--	OriginalWorkersCompOffset,
--	OriginalOverpaymentReduction,
--	OriginalCheckAmount,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag

	
--	update #ClaimsWithAmounts
--	set AllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit + #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit - #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
--	from #ClaimsTotalsWithAmounts
--	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
--	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
--	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
--	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
--	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
--	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
--	and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
--	and IdentityID = (select min(IdentityID)
--				from #ClaimsWithAmounts c2
--				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
--					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
--					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
--					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
--					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
--					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
--					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
--					and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
--					and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit != 0)

--	update #ClaimsWithAmounts
--	set AllocatedWeeklyOffset = #ClaimsWithAmounts.AllocatedWeeklyOffset + #ClaimsTotalsWithAmounts.OriginalWeeklyOffset - #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
--	from #ClaimsTotalsWithAmounts
--	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
--	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
--	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
--	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
--	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
--	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
--	and #ClaimsTotalsWithAmounts.OriginalWeeklyOffset != #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
--	and IdentityID = (select min(IdentityID)
--				from #ClaimsWithAmounts c2
--				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
--					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
--					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
--					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
--					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
--					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
--					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
--					and #ClaimsTotalsWithAmounts.OriginalWeeklyOffset != #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
--					and #ClaimsWithAmounts.AllocatedWeeklyOffset != 0)

--	update #ClaimsWithAmounts
--	set AllocatedStateOffset = #ClaimsWithAmounts.AllocatedStateOffset + #ClaimsTotalsWithAmounts.OriginalStateOffset - #ClaimsTotalsWithAmounts.AllocatedStateOffset
--	from #ClaimsTotalsWithAmounts
--	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
--	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
--	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
--	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
--	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
--	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
--	and #ClaimsTotalsWithAmounts.OriginalStateOffset != #ClaimsTotalsWithAmounts.AllocatedStateOffset
--	and IdentityID = (select min(IdentityID)
--				from #ClaimsWithAmounts c2
--				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
--					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
--					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
--					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
--					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
--					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
--					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
--					and #ClaimsTotalsWithAmounts.OriginalStateOffset != #ClaimsTotalsWithAmounts.AllocatedStateOffset
--					and #ClaimsWithAmounts.AllocatedStateOffset != 0)


--	update #ClaimsWithAmounts
--	set AllocatedSocialSecurityOffset = #ClaimsWithAmounts.AllocatedSocialSecurityOffset + #ClaimsTotalsWithAmounts.OriginalSocialSecurityOffset - #ClaimsTotalsWithAmounts.AllocatedSocialSecurityOffset
--	from #ClaimsTotalsWithAmounts
--	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
--	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
--	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
--	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
--	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
--	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
--	and #ClaimsTotalsWithAmounts.OriginalSocialSecurityOffset != #ClaimsTotalsWithAmounts.AllocatedSocialSecurityOffset
--	and IdentityID = (select min(IdentityID)
--				from #ClaimsWithAmounts c2
--				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
--					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
--					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
--					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
--					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
--					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
--					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
--					and #ClaimsTotalsWithAmounts.OriginalSocialSecurityOffset != #ClaimsTotalsWithAmounts.AllocatedSocialSecurityOffset
--					and #ClaimsWithAmounts.AllocatedSocialSecurityOffset != 0)


--	update #ClaimsWithAmounts
--	set AllocatedWorkersCompOffset = #ClaimsWithAmounts.AllocatedWorkersCompOffset + #ClaimsTotalsWithAmounts.OriginalWorkersCompOffset - #ClaimsTotalsWithAmounts.AllocatedWorkersCompOffset
--	from #ClaimsTotalsWithAmounts
--	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
--	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
--	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
--	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
--	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
--	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
--	and #ClaimsTotalsWithAmounts.OriginalWorkersCompOffset != #ClaimsTotalsWithAmounts.AllocatedWorkersCompOffset
--	and IdentityID = (select min(IdentityID)
--				from #ClaimsWithAmounts c2
--				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
--					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
--					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
--					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
--					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
--					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
--					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
--					and #ClaimsTotalsWithAmounts.OriginalWorkersCompOffset != #ClaimsTotalsWithAmounts.AllocatedWorkersCompOffset
--					and #ClaimsWithAmounts.AllocatedWorkersCompOffset != 0)


--	update #ClaimsWithAmounts
--	set AllocatedOverpaymentReduction = #ClaimsWithAmounts.AllocatedOverpaymentReduction + #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction - #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
--	from #ClaimsTotalsWithAmounts
--	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
--	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
--	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
--	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
--	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
--	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
--	and #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction != #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
--	and IdentityID = (select min(IdentityID)
--				from #ClaimsWithAmounts c2
--				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
--					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
--					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
--					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
--					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
--					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
--					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
--					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
--					and #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction != #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
--					and #ClaimsWithAmounts.AllocatedOverpaymentReduction != 0)


--  create table #ClaimsWithAmountsPreSummarized
--  (
--	IdentityID	 int identity(1,1),
--	ClaimID		int,
--	ClaimPaymentID int,
--	BeginDate  date,      
--	EndDate   date,
--	OriginalBeginDate  date,      
--	OriginalEndDate   date,
--	NonPayablePeriodBeginDate datetime,
--	NonPayablePeriodEndDate datetime,
--	OriginalGrossWeeklyBenefit	decimal(15,2),
--	AllocatedGrossWeeklyBenefit	decimal(15,2),
--	PositiveAllocatedGrossWeeklyBenefit	decimal(15,2),
--	OriginalWeeklyOffset		decimal(15,2),
--	AllocatedWeeklyOffset		decimal(15,2),
--	OriginalStateOffset		decimal(15,2),
--	AllocatedStateOffset		decimal(15,2),
--	OriginalSocialSecurityOffset		decimal(15,2),
--	AllocatedSocialSecurityOffset		decimal(15,2),
--	OriginalWorkersCompOffset		decimal(15,2),
--	AllocatedWorkersCompOffset		decimal(15,2),
--	OriginalOverpaymentReduction decimal(15,2),
--	AllocatedOverpaymentReduction decimal(15,2),
--	OriginalCheckAmount decimal(15,2),
--	DaysInIndexWeek int,
--	CalendarDaysInIndexWeek int,
--	NonPayableDays				int,
--	CalendarNonPayableDays		int,
--	PartialFlag varchar(10),
--	PEG							varchar(50),
--	DateID						int,
--	OffsetOrOverpayment		bit,
--	StateDisabilityOffset	bit,
--	SocialSecurityOffsetFlag bit,
--	WorkersCompOffsetFlag bit,
--	WeekStart	datetime,
--	WeekEnd		datetime

--  )

--  insert into #ClaimsWithAmountsPreSummarized
--  select 	ClaimID,
--	ClaimPaymentID ,
--	min(#ClaimsWithAmounts.BeginDate)  ,      
--	max(#ClaimsWithAmounts.EndDate)   ,
--	min(#ClaimsWithAmounts.OriginalBeginDate)  ,      
--	max(#ClaimsWithAmounts.OriginalEndDate)   ,
--	NonPayablePeriodBeginDate ,
--	NonPayablePeriodEndDate ,
--	max(OriginalGrossWeeklyBenefit)	,
--	sum(AllocatedGrossWeeklyBenefit)	,
--	0,
--	max(OriginalWeeklyOffset)		,
--	sum(AllocatedWeeklyOffset)		,
--	max(OriginalStateOffset)		,
--	sum(AllocatedStateOffset)		,
--	max(OriginalSocialSecurityOffset)		,
--	sum(AllocatedSocialSecurityOffset)		,
--	max(OriginalWorkersCompOffset)		,
--	sum(AllocatedWorkersCompOffset)		,
--	max(OriginalOverpaymentReduction) ,
--	sum(AllocatedOverpaymentReduction) ,
--	max(OriginalCheckAmount) ,
--	max(DaysInIndexWeek),
--	max(CalendarDaysInIndexWeek),
--	max(NonPayableDays),
--	max(CalendarNonPayableDays),
--	max(PartialFlag) as PartialFlag,
--	max(PEG) as PEG,
--	#Dates.DateID,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag,
--	#Dates.BeginDate,
--	#Dates.EndDate
--from #ClaimsWithAmounts
--	inner join #Dates
--		on #ClaimsWithAmounts.BeginDate >= #Dates.BeginDate
--			and #ClaimsWithAmounts.EndDate <= #Dates.EndDate
--group by ClaimID,
--	ClaimPaymentID,
--	#Dates.DateID,
--	NonPayablePeriodBeginDate ,
--	NonPayablePeriodEndDate,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag,
--	#Dates.BeginDate,
--	#Dates.EndDate


--  insert into #ClaimsWithAmountsSummarized
--  select 	ClaimID,
--	ClaimPaymentID ,
--	#ClaimsWithAmounts.BeginDate  ,      
--	#ClaimsWithAmounts.EndDate   ,
--	OriginalBeginDate  ,      
--	OriginalEndDate   ,
--	NonPayablePeriodBeginDate ,
--	NonPayablePeriodEndDate ,
--	max(OriginalGrossWeeklyBenefit)	,
--	sum(AllocatedGrossWeeklyBenefit)	,
--	0,
--	max(OriginalWeeklyOffset)		,
--	max(AllocatedWeeklyOffset)		,
--	max(OriginalStateOffset)		,
--	max(AllocatedStateOffset)		,
--	max(OriginalSocialSecurityOffset)		,
--	max(AllocatedSocialSecurityOffset)		,
--	max(OriginalWorkersCompOffset)		,
--	max(AllocatedWorkersCompOffset)		,
--	max(OriginalOverpaymentReduction) ,
--	max(AllocatedOverpaymentReduction) ,
--	max(OriginalCheckAmount) ,
--	max(DaysInIndexWeek),
--	max(CalendarDaysInIndexWeek),
--	max(NonPayableDays),
--	max(CalendarNonPayableDays),
--	max(PartialFlag) as PartialFlag,
--	max(PEG) as PEG,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag,
--	#Dates.BeginDate,
--	#Dates.EndDate
--from #ClaimsWithAmounts
--	inner join #Dates
--		on #ClaimsWithAmounts.BeginDate >= #Dates.BeginDate
--			and #ClaimsWithAmounts.EndDate <= #Dates.EndDate
--group by ClaimID,
--	ClaimPaymentID,
--	#ClaimsWithAmounts.BeginDate  ,      
--	#ClaimsWithAmounts.EndDate   ,
--	OriginalBeginDate  ,      
--	OriginalEndDate   ,
--	NonPayablePeriodBeginDate ,
--	NonPayablePeriodEndDate ,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag,
--	#Dates.BeginDate,
--	#Dates.EndDate


--update #ClaimsWithAmountsSummarized
--set PositiveAllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit
--from #ClaimsWithAmountsSummarized
--	inner join #ClaimsWithAmounts
--		on #ClaimsWithAmountsSummarized.ClaimID = #ClaimsWithAmounts.ClaimID
--			and #ClaimsWithAmountsSummarized.ClaimPaymentID = #ClaimsWithAmounts.ClaimPaymentID
--			and #ClaimsWithAmountsSummarized.BeginDate = #ClaimsWithAmounts.BeginDate
--			and #ClaimsWithAmountsSummarized.EndDate = #ClaimsWithAmounts.EndDate
--			and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit > 0


--  create table #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
--  (
--	IdentityID	 int identity(1,1),
--	ClaimID		int,
--	ClaimPaymentID int,
--	BeginDate  date,      
--	EndDate   date,
--	OriginalBeginDate  date,      
--	OriginalEndDate   date,
--	NonPayablePeriodBeginDate datetime,
--	NonPayablePeriodEndDate datetime,
--	OriginalGrossWeeklyBenefit	decimal(15,2),
--	AllocatedGrossWeeklyBenefit	decimal(15,2),
--	PositiveAllocatedGrossWeeklyBenefit	decimal(15,2),
--	OriginalWeeklyOffset		decimal(15,2),
--	AllocatedWeeklyOffset		decimal(15,2),
--	OriginalStateOffset		decimal(15,2),
--	AllocatedStateOffset		decimal(15,2),
--	OriginalSocialSecurityOffset		decimal(15,2),
--	AllocatedSocialSecurityOffset		decimal(15,2),
--	OriginalWorkersCompOffset		decimal(15,2),
--	AllocatedWorkersCompOffset		decimal(15,2),
--	OriginalOverpaymentReduction decimal(15,2),
--	AllocatedOverpaymentReduction decimal(15,2),
--	OriginalCheckAmount decimal(15,2),
--	DaysInIndexWeek int,
--	CalendarDaysInIndexWeek int,
--	NonPayableDays				int,
--	CalendarNonPayableDays				int,
--	PartialFlag varchar(10),
--	PEG							varchar(50),
--	OffsetOrOverpayment		bit,
--	StateDisabilityOffset	bit,
--	SocialSecurityOffsetFlag bit,
--	WorkersCompOffsetFlag bit,
--	FinalAmount decimal(15,2),
--	WeekStart datetime,
--	WeekEnd datetime,
--	DisabilityDayCount int,
--	TotalNonPayableDays int,
--	EarningsRecord bit,
--	DisabilityDayCountStartOfPeriod int,
--	FirstHalfOfYear bit,
--	NeedToSplit bit

--  )

--insert into #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
--select C.ClaimID,
--	ClaimPaymentID,
--	BeginDate,
--	EndDate,
--	OriginalBeginDate,
--	OriginalEndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate,
--	OriginalGrossWeeklyBenefit,
--	AllocatedGrossWeeklyBenefit,
--	PositiveAllocatedGrossWeeklyBenefit,
--	OriginalWeeklyOffset,
--	AllocatedWeeklyOffset,
--	OriginalStateOffset,
--	AllocatedStateOffset,
--	OriginalSocialSecurityOffset,
--	AllocatedSocialSecurityOffset,
--	OriginalWorkersCompOffset,
--	AllocatedWorkersCompOffset,
--	OriginalOverpaymentReduction,
--	AllocatedOverpaymentReduction,
--	OriginalCheckAmount,
--	DaysInIndexWeek,
--	CalendarDaysInIndexWeek,
--	NonPayableDays,
--	CalendarNonPayableDays,
--	PartialFlag,
--	PEG,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag,
--	convert(decimal(15,2),
--	case
--		when OffsetOrOverpayment = 0 and StateDisabilityOffset = 0 and SocialSecurityOffsetFlag = 0 and WorkersCompOffsetFlag = 0
--			then AllocatedGrossWeeklyBenefit
--		when OffsetOrOverpayment = 1
--			then AllocatedWeeklyOffset + AllocatedOverpaymentReduction
--		when StateDisabilityOffset = 1
--			then AllocatedStateOffset
--		when SocialSecurityOffsetFlag = 1
--			then AllocatedSocialSecurityOffset
--		when WorkersCompOffsetFlag = 1
--			then AllocatedWorkersCompOffset
--	end),
--	WeekStart,
--	WeekEnd,
--	datediff(dd,CLI.DisabilityBeginDate, EndDate),
--	(select sum(isnull(NonPayableDays,0))
--			from #ClaimsWithAmountsSummarized C2
--			where C.ClaimID = C2.ClaimID
--	) as TotalNonPayableDays,
--	case
--		when OffsetOrOverpayment = 0 and StateDisabilityOffset = 0 and SocialSecurityOffsetFlag = 0 and WorkersCompOffsetFlag = 0
--			then 1
--		else
--			0
--	end,
--	datediff(dd,CLI.DisabilityBeginDate, BeginDate),
--	0,
--	0

--from #ClaimsWithAmountsPreSummarized C      
-- Inner Join DataIOClaimantInfo CLI          
--  On  CLI.ClaimID = C.ClaimID          
--  And CLI.mapJobID = @intJobID
-- Inner Join DataIOIndividualAgreement IA                          
--  On C.ClaimID = IA.ClaimID    
--  And IA.mapJobID = @intJobID
--   and IA.PayGroupID = @PayGroup  
--where (OffsetOrOverpayment = 0
--	and StateDisabilityOffset = 0
--	and SocialSecurityOffsetFlag = 0
--	and WorkersCompOffsetFlag = 0)



--insert into #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
--select C.ClaimID,
--	ClaimPaymentID,
--	BeginDate,
--	EndDate,
--	OriginalBeginDate,
--	OriginalEndDate,
--	NonPayablePeriodBeginDate,
--	NonPayablePeriodEndDate,
--	OriginalGrossWeeklyBenefit,
--	AllocatedGrossWeeklyBenefit,
--	PositiveAllocatedGrossWeeklyBenefit,
--	OriginalWeeklyOffset,
--	AllocatedWeeklyOffset,
--	OriginalStateOffset,
--	AllocatedStateOffset,
--	OriginalSocialSecurityOffset,
--	AllocatedSocialSecurityOffset,
--	OriginalWorkersCompOffset,
--	AllocatedWorkersCompOffset,
--	OriginalOverpaymentReduction,
--	AllocatedOverpaymentReduction,
--	OriginalCheckAmount,
--	DaysInIndexWeek,
--	CalendarDaysInIndexWeek,
--	NonPayableDays,
--	CalendarNonPayableDays,
--	PartialFlag,
--	PEG,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag,
--	convert(decimal(15,2),
--	case
--		when OffsetOrOverpayment = 0 and StateDisabilityOffset = 0 and SocialSecurityOffsetFlag = 0 and WorkersCompOffsetFlag = 0
--			then AllocatedGrossWeeklyBenefit
--		when OffsetOrOverpayment = 1
--			then AllocatedWeeklyOffset + AllocatedOverpaymentReduction
--		when StateDisabilityOffset = 1
--			then AllocatedStateOffset
--		when SocialSecurityOffsetFlag = 1
--			then AllocatedSocialSecurityOffset
--		when WorkersCompOffsetFlag = 1
--			then AllocatedWorkersCompOffset
--	end),
--	WeekStart,
--	WeekEnd,
--	datediff(dd,CLI.DisabilityBeginDate, EndDate),
--	(select sum(isnull(NonPayableDays,0))
--			from #ClaimsWithAmountsSummarized C2
--			where C.ClaimID = C2.ClaimID
--	) as TotalNonPayableDays,
--	case
--		when OffsetOrOverpayment = 0 and StateDisabilityOffset = 0 and SocialSecurityOffsetFlag = 0 and WorkersCompOffsetFlag = 0
--			then 1
--		else
--			0
--	end,
--	datediff(dd,CLI.DisabilityBeginDate, BeginDate),
--	0,
--	0

--from #ClaimsWithAmountsPreSummarized C      
-- Inner Join DataIOClaimantInfo CLI          
--  On  CLI.ClaimID = C.ClaimID          
--  And CLI.mapJobID = @intJobID
-- Inner Join DataIOIndividualAgreement IA                          
--  On C.ClaimID = IA.ClaimID    
--  And IA.mapJobID = @intJobID
--   and IA.PayGroupID = @PayGroup  
--where (OffsetOrOverpayment = 1
--	or StateDisabilityOffset = 1
--	or SocialSecurityOffsetFlag = 1
--	or WorkersCompOffsetFlag = 1)

--update #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
--set FirstHalfOfYear = 1
--where 182 + TotalNonPayableDays >= DisabilityDayCount

--update #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
--set NeedToSplit = 1
--where DisabilityDayCount > 182 + TotalNonPayableDays
--and DisabilityDayCountStartOfPeriod <= 182 + TotalNonPayableDays
--and EarningsRecord = 1

--  create table #PreFinal
--  (
--	IdentityID	 int identity(1,1),
--	ClaimID		int,
--	ClaimPaymentID int,
--	BeginDate  date,      
--	EndDate   date,
--	OffsetOrOverpayment		bit,
--	StateDisabilityOffset	bit,
--	SocialSecurityOffsetFlag bit,
--	WorkersCompOffsetFlag bit,
--	FinalAmount decimal(15,2),
--	WeekStart datetime,
--	WeekEnd datetime,
--	EarningsRecord bit,
--	FirstHalfOfYear bit

--  )
--insert into #PreFinal
--select ClaimID,
--	ClaimPaymentID,
--	BeginDate,
--	EndDate,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag,
--	convert(decimal(15,2),(convert(decimal(5,2),DisabilityDayCount) - 182.00) / 7.00 * FinalAmount),
--	WeekStart,
--	WeekEnd,
--	EarningsRecord,
--	0
--from #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
--where NeedToSplit = 1

--insert into #PreFinal
--select ClaimID,
--	ClaimPaymentID,
--	BeginDate,
--	EndDate,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag,
--	convert(decimal(15,2),(7.00 - (convert(decimal(5,2),DisabilityDayCount) - 182.00)) / 7.00 * FinalAmount),
--	WeekStart,
--	WeekEnd,
--	EarningsRecord,
--	1
--from #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
--where NeedToSplit = 1
           
--insert into #PreFinal
--select ClaimID,
--	ClaimPaymentID,
--	BeginDate,
--	EndDate,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag,
--	FinalAmount,
--	WeekStart,
--	WeekEnd,
--	EarningsRecord,
--	FirstHalfOfYear
--from #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
--where NeedToSplit = 0
            

--  create table #Final
--  (
--	IdentityID	 int identity(100,1),
--	ClaimID		int,
--	ClaimPaymentID int,
--	BeginDate  date,      
--	EndDate   date,
--	OffsetOrOverpayment		bit,
--	StateDisabilityOffset	bit,
--	SocialSecurityOffsetFlag bit,
--	WorkersCompOffsetFlag bit,
--	FinalAmount decimal(15,2),
--	WeekStart datetime,
--	WeekEnd datetime,
--	EarningsRecord bit,
--	FirstHalfOfYear bit,
--	EarningsCode varchar(50),
--	SemiMonthlyIndicator bit

--  )			

--  insert into #Final
--  select C.ClaimID,
--	ClaimPaymentID,
--	BeginDate,
--	EndDate,
--	OffsetOrOverpayment,
--	StateDisabilityOffset,
--	SocialSecurityOffsetFlag,
--	WorkersCompOffsetFlag,
--	FinalAmount,
--	WeekStart,
--	WeekEnd,
--	EarningsRecord,
--	FirstHalfOfYear,
--	jdc.Field8,
--	case
--		when IA.PayGroupID is not null
--			and IP.EligibilityGroupLabelCode in ('004','009','028')
--				then 1
--		else
--			0
--	end
--  from #PreFinal C
--   left Join DataIOIndividualAgreement IA                      
--	On C.ClaimID = IA.ClaimID                      
--		And IA.mapJobID = @intJobID
--		and IA.PayGroupID = '002'		
--   Left Join DataIOIndividualPlan IP          
--  On IP.mapJobID = @intJobID          
--  And IP.ClaimID = C.ClaimID        
                  
--		left join dbo.mapJobDataConfig jdc
--			on jdc.mapjobid = @intJobID
--				and jdc.mapjobdataconfigdetailid = 305
--				and jdc.ActiveConfiguration = 1
--				and (
--						(
--							isnull(jdc.Field5,'') = '1' -- Weeks 1-26
--								and FirstHalfOfYear = 1
--						)
--						or
--						(
--							isnull(jdc.Field6,'') = '1' -- Weeks 27-52
--								and FirstHalfOfYear = 0
--						)
--					)
--				and ((jdc.field1 = '1' -- Earning
--						and StateDisabilityOffset = 0 
--						and SocialSecurityOffsetFlag = 0 
--						and WorkersCompOffsetFlag = 0
--						and IP.EligibilityGroupLabelCode = jdc.Field7 -- PEG

--						)
--					or (
--						jdc.Field1 is null -- Earning
--							and jdc.Field7 is null -- PEG
--							and 
--								(
--									(
--										jdc.Field2 = 1 -- WC Offset
--											and WorkersCompOffsetFlag = 1
--									)
--								or (
--									jdc.Field2 is null -- WC Offset
--										and (
--												(
--													jdc.Field3 = '1' -- State Disability
--														and StateDisabilityOffset = 1
--												)
--												or 
--												(
--													jdc.Field3 is null -- State Disability
--														and jdc.Field4  = '1' -- social Security
--														and SocialSecurityOffsetFlag = 1

--												)
--											)
--										)
--								)
--						)
--					)
--	where isnull(IP.EligibilityGroupLabelCode,'') != '012'
		                     
             
   
/******************************************************************                        
 Detail Mapping - Header               
*******************************************************************/                        
Set @varLogMsg = 'Header'                        
                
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
,Field10)
      

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'HDR',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '1',     -- KeyField1                  
 'PayEntryImport',     -- KeyField2                  
 'PayEntryImport',     -- KeyField3
 'PayEntryImport',
 null,
 null,
 null,
 null,
 null,
 null,
 null,
 null,
 null

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'HDR',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '2',     -- KeyField1                  
 '2',     -- KeyField2                  
 '2',     -- KeyField3
 'H'  ,
 'PayEntryImportSetting',
 'AutoDetectPayDataPayGroup',
 'AutoDetectPayDataPayGroup',
 null,
 null,
 null,
 null,
 null,
 null

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'HDR',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '3',     -- KeyField1                  
 '3',     -- KeyField2                  
 '3',     -- KeyField3
 'H'  ,
 'PayData',
 'PayData',
 'RegularPayPeriodStart',
 null,
 null,
 null,
 null,
 null,
 null


union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'HDR',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '4',     -- KeyField1                  
 '4',     -- KeyField2                  
 '4',     -- KeyField3
 'H'  ,
 'Batch',
 'PayData',
 'BatchName',
 null,
 null,
 null,
 null,
 null,
 null


		            

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'HDR',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '5',     -- KeyField1                  
 '5',     -- KeyField2                  
 '5',     -- KeyField3
 'H'  ,
 'Earnings',
 'Batch',
 'ActionType',
 'EmployeeXrefCode',
 'PREarningXrefCode',
 'Amount',
 'Rate',
 'Hours',
 'Comment'

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'HDR',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '6',     -- KeyField1                  
 '6',     -- KeyField2                  
 '6',     -- KeyField3
 'D'  ,
 'PayEntryImportSetting',
 'PayEntryImportSetting',
 '1',
 null,
 null,
 null,
 null,
 null,
 null

 union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'HDR',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '7',     -- KeyField1                  
 '7',     -- KeyField2                  
 '7',     -- KeyField3
 'D'  ,
 'PayData',
 'PayData',
 convert(varchar(10),@BeginExtractDate,121),
 null,
 null,
 null,
 null,
 null,
 null

  union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'HDR',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '8',     -- KeyField1                  
 '8',     -- KeyField2                  
 '8',     -- KeyField3
 'D'  ,
 'Batch',
 'PayData',
 'Unum NexTier Weekly',
 null,
 null,
 null,
 null,
 null,
 null


      
                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
 	     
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
,Field10)
      

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'DTL',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '9',     -- KeyField1   
 CP.ClaimID,		-- keyfield2               
 ltrim(rtrim(isnull(EID.EmployeeID,ICI.EmployeeID))),
 'D',
 'Earnings',
 'Batch',
 'append',
 ltrim(rtrim(isnull(EID.EmployeeID,ICI.EmployeeID))),
 EarningsCode,
 round(GrossBenefitAmount,0),
 null,
 null,
 CP.ClaimID
From DataIOClaimPayment CP                        
 Inner Join DataIOClaim C                        
  On CP.ClaimID = C.ClaimID                        
  And CP.SubscriberID = C.SubscriberID                        
  And CP.mapJobID = C.mapJobID                     
	Inner Join DataIOClaimStatus CS  
		On		C.SubscriberID = CS.SubscriberID  
			and	C.ClaimID = CS.ClaimID  
			and	C.mapJobID = CS.mapJobID  
			and	C.mapDirectionFlag = CS.mapDirectionFlag  
	Inner Join carOCIClaimStatusMapping CSM
		On		Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
 Inner Join DataIOMember ME                        
  On CP.SubscriberID = ME.SubscriberID                        
  And CP.mapJobID = ME.mapJobID     
 Inner Join DataIOClaimantInfo CLI          
  On CLI.SubscriberID = C.SubscriberID          
  And CLI.ClaimID = C.ClaimID          
  And CLI.mapJobID = C.mapJobID          
 Left Join DataIOFMLEmployee Emp                                            
  On Emp.mapJobID = CLI.mapJobID                                            
  And EMP.TaxPayerID = C.SubscriberID               
 INNER JOIN DataIOClaimPaymentDetail CPD                       
  ON CP.SubscriberID = CPD.SubscriberID                      
  AND CP.ClaimID = CPD.ClaimID                      
  AND CP.mapJobID = CPD.mapJobID        
Inner Join DataIOInsuredClaimInfo ICI
 On C.ClaimID = ICI.ClaimID
 And C.mapJobID = ICI.mapJobID
 Inner Join #tmpCLDPart2 GCWA    
  on GCWA.ClaimID = CP.ClaimID     
	--and GCWA.ClaimPaymentID = CP.ClaimPaymentID     
 Left Join #tmpEmpID EID    
  on EID.EmployeeTaxPayerID = REPLACE(ME.SSN,'-','')                 

 Where CP.mapJobID = @intJobID          
 --AND CP.ServiceTypeCode in ('PYL')          
  And CPD.ComponentAmount <> 0                      
        

                     
                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    


drop table #TmpCLD
drop table #tmpCLDPart2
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
