Create Procedure stage.sp_TCS_JobLogic_GoodyearTire_Payroll_232                    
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
Purpose : This Proc will run job-specific logic for Goodyear Tire Payroll   small change #2                     
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 12/11/2019                   
                        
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
declare @SemiMonthly bit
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
  Set SemiMonthly                        
*******************************************************************/                         
Set @varLogMsg = 'Set SemiMonthly'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'SemiMonthly',                        
      @vcRegValue OUTPUT                        

select @SemiMonthly = convert(bit,@vcRegValue)
                               
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@SemiMonthly,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           

/******************************************************************                        
  Set DivisionNumber                        
*******************************************************************/                         
Set @varLogMsg = 'Set DivisionNumber'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'DivisionNumber',                        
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
declare @PriorMonthBasRunDate datetime = dateadd(dd,-1,@runDate)
			            
select @EndExtractDate = dateadd(dd,-1,@RunDate)
select @BeginExtractDate = dateadd(dd,-6, @EndExtractDate)
select @LastBASRunDate = dateadd(dd,-1,@BeginExtractDate)

if @SemiMonthly = 1
begin
	if day(@runDate) < 15
	begin
		select @BeginExtractDate = dateadd(month,datediff(month,0,@runDate),0)
		select @EndExtractDate = dateadd(dd, 14, @BeginExtractDate)
		select @LastBASRunDate = dateadd(dd,-2, @BeginExtractDate)
	end
	else
	begin
		select @BeginExtractDate = dateadd(dd,15,dateadd(month,datediff(month,0,@runDate),0))
		select @EndExtractDate = EOMONTH(@runDate)
		select @LastBASRunDate = dateadd(dd,-2, @BeginExtractDate)

	end
end

Set @varLogMsg = 'Set Begin Extract Date'                         

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@BeginExtractDate,101)                        
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           

Set @varLogMsg = 'Set End Extract Date'                         

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@EndExtractDate,101)                        
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           

Set @varLogMsg = 'Set Last Run Date'                         

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@LastBASRunDate,101)                        
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           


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
and WarehouseActionCode != 'D'

select EmployeeTaxpayerID,
	EmployeeID,
	WorkStateProvince
into #TmpEmpID
from #TmpEmpIDDetails
where WarehouseLoadTimestamp = (select max(WarehouseLoadTimestamp)
								from #TmpEmpIDDetails details2
								where #TmpEmpIDDetails.EmployeeTaxpayerID = details2.EmployeeTaxpayerID)


    create table #TmpCLD
(
	IdentityID int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	ExtractDate varchar(10),
	BeginDate	varchar(10),
	EndDate		varchar(10),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	StateOffset			decimal(15,2),
	SocialSecurityOffset	decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount	decimal(15,2),
	PartialFlag varchar(10),
	SemiMonthly bit
)

insert INTO #TmpCLD    
 select Distinct     
  C.ClaimID,     
  CP.ClaimPaymentID,
  Convert(VarChar(10),    
  CAST(CP.ExtractDate as DATE),112) AS EXTRACTDATE,     
  Convert(VarChar(10),CPD.BeginDate,112) as BEGINDATE,     
  Convert(VarChar(10),CPD.EndDate,112) AS ENDDATE,
  CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.BeginDate       
  end as       NonPayablePeriodBeginDate ,
  CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.EndDate       
  end as       NonPayablePeriodEndDate ,
 CASE   --GrossWeeklyBenefit                                          
 WHEN COMPRef.ComponentCategoryCode='BEN'  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
 WHEN COMPRef.ComponentCode in ('PER','MISCAD','SLCNT','MISC')  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount
 END as GrossWeeklyBenefit,                                
 CASE --WeeklyOffSet                      
 WHEN COMPRef.ComponentCategoryCode='OFF' and COMPRef.ComponentCode not in ('PER','SIT') 
	AND not (COMPRef.ComponentCode in ('EO','SD','ESTSD','SLCNT','SSR','PSS','WC', 'WCP','WCT','ESTWC')) and CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.ComponentAmount                      
 END as WeeklyOffset,                               
 CASE   --State Offset amount                                          
 WHEN COMPRef.ComponentCode in ('EO','SD','ESTSD')   AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as StateOffset,                                
 CASE   --Social Security Offset amount                                          
 WHEN COMPRef.ComponentCode in ('SSR','PSS')   AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as SocialSecurityOffset,                                
 CASE   --WC Offset amount                                          
 WHEN COMPRef.ComponentCode in ('WC', 'WCP','WCT','ESTWC')   AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as WorkersCompOffset,                                
 0 as OverpaymentReduction,  
 CP.ClaimPaymentAmount * case
							when CPS.ClaimPaymentStatusCode in ('SCOM','RCOM')
								then -1.00
							else
								1.00
						end as PaymentAmount,                           
  CPD.ComponentAmount  * case
							when CPS.ClaimPaymentStatusCode in ('SCOM','RCOM')
								then -1.00
							else
								1.00
						end,
	case
		when COMPRef.ComponentCode in ('PBB','RBB')
			then 'Y'
	end as PartialFlag,
	case
		when IA.PayGroupID = '002'
			and IP.EligibilityGroupLabelCode in ('004','009','028','048')
				then 1
		else
			0
	end
     
     
 From DataIOClaimPayment_232 CP                    
  Inner Join DataIOClaim_232 C                    
   On CP.ClaimID = C.ClaimID                    
   And CP.SubscriberID = C.SubscriberID                    
   And CP.mapJobID = C.mapJobID                 
	Inner Join DataIOClaimStatus_232 CS  
		On		C.SubscriberID = CS.SubscriberID  
			and	C.ClaimID = CS.ClaimID  
			and	C.mapJobID = CS.mapJobID  
			and	C.mapDirectionFlag = CS.mapDirectionFlag  
  Inner Join DataIOMember_232 ME                    
   On CP.SubscriberID = ME.SubscriberID                    
   And CP.mapJobID = ME.mapJobID                    
  Inner Join DataIOIndividualAgreement_232 IA                      
   On C.SubscriberID = IA.SubscriberID                      
   And C.ClaimID = IA.ClaimID                      
   And C.mapJobID = IA.mapJobID    
  Inner Join DataIOClaimantInfo_232 CLI      
   On CLI.SubscriberID = C.SubscriberID      
   And CLI.ClaimID = C.ClaimID      
   And CLI.mapJobID = C.mapJobID      
  INNER JOIN DataIOClaimPaymentDetail_232 CPD                   
   ON CP.SubscriberID = CPD.SubscriberID                  
   AND CP.ClaimID = CPD.ClaimID                  
   AND CP.ClaimPaymentID = CPD.ClaimPaymentID                  
   AND CP.mapJobID = CPD.mapJobID     
   and CPD.ComponentCode != 'EP'      
  INNER JOIN basComponentRefTable_232 COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus_232 CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM','RIS')
	Inner Join carOCIClaimStatusMapping CSM
		On		Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
  Left Join DataIOIndividualPlan_232 IP      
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

 Order BY C.ClaimID, BeginDate asc    
    

insert INTO #TmpCLD    
 select Distinct     
  CP.ClaimID,     
  CP.ClaimPaymentID,
  Convert(VarChar(10),    
  CAST(CP.ExtractDate as DATE),112) AS EXTRACTDATE,     
  Convert(VarChar(10),CPD.BeginDate,112) as BEGINDATE,     
  Convert(VarChar(10),CPD.EndDate,112) AS ENDDATE,
  CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.BeginDate       
  end as       NonPayablePeriodBeginDate ,
  CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.EndDate       
  end as       NonPayablePeriodEndDate ,
  0 as GrossWeeklyBenefit,
  0 as WeeklyOffset,
  0 as StateWithold,
  0 as SocialSecurityOffset,
  0 as WorkersCompOffset,
  0 as OverpaymentReduction,
 CP.ClaimPaymentAmount * case
							when CPS.ClaimPaymentStatusCode in ('SCOM','RCOM')
								then -1.00
							else
								1.00
						end as PaymentAmount,                           
  CPD.ComponentAmount  * case
							when CPS.ClaimPaymentStatusCode in ('SCOM','RCOM')
								then -1.00
							else
								1.00
						end,
	case
		when COMPRef.ComponentCode in ('PBB','RBB')
			then 'Y'
	end as PartialFlag,
	case
		when IA.PayGroupID = '002'
			and IP.EligibilityGroupLabelCode in ('004','009','028','048')
				then 1
		else
			0
	end
 FROM DataIOClaimPaymentDetail_232 CPD                          
 INNER JOIN  DataIOClaimPayment_232 CP                      
  ON  CPD.ClaimID = CP.ClaimID  
	AND CPD.mapJobID = CP.mapJobID     
	and CPD.ClaimPaymentID = CP.ClaimPaymentID                    
  Inner Join DataIOClaim_232 C                    
   On CP.ClaimID = C.ClaimID                    
   And CP.SubscriberID = C.SubscriberID                    
   And CP.mapJobID = C.mapJobID                 
  Inner Join DataIOIndividualAgreement_232 IA                      
   On C.SubscriberID = IA.SubscriberID                      
   And C.ClaimID = IA.ClaimID                      
   And C.mapJobID = IA.mapJobID    
  INNER JOIN basComponentRefTable_232 COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus_232 CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM','RIS')
  Left Join DataIOIndividualPlan_232 IP      
   On IP.mapJobID = C.mapJobID      
   And IP.ClaimID = C.ClaimID                    
 WHERE                      
  CPD.mapJobID = @intJobID   
  and COMPRef.ComponentCode = 'NPP'
  and exists (select *
				from #TmpCLD
				where #TmpCLD.ClaimID = CPD.ClaimID)
     

insert INTO #TmpCLD    
 select Distinct     
  CP.ClaimID,     
  CP.ClaimPaymentID,
  Convert(VarChar(10),    
  CAST(CP.ExtractDate as DATE),112) AS EXTRACTDATE,     
  Convert(VarChar(10),CP.PaymentPeriodBeginDate,112) as BEGINDATE,     
  Convert(VarChar(10),case
						when od.ComponentBalanceAmount is not null
							and od.ComponentBalanceAmount = 0
								then od.BeginRowDate
						else
							CP.PaymentPeriodEndDate
					end,112) AS ENDDATE,
  CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.BeginDate       
  end as       NonPayablePeriodBeginDate ,
  CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.EndDate       
  end as       NonPayablePeriodEndDate ,
  0 as GrossWeeklyBenefit,
  0 as WeeklyOffset,
  0 as StateWithold,
  0 as SocialSecurityOffset,
  0 as WorkersCompOffset,
  isnull(CPD.ComponentAmount,0) as OverpaymentReduction,
 CP.ClaimPaymentAmount * case
							when CPS.ClaimPaymentStatusCode in ('SCOM','RCOM')
								then -1.00
							else
								1.00
						end as PaymentAmount,                           
  isnull(CPD.ComponentAmount,0)  * case
							when CPS.ClaimPaymentStatusCode in ('SCOM','RCOM')
								then -1.00
							else
								1.00
						end,
	case
		when COMPRef.ComponentCode in ('PBB','RBB')
			then 'Y'
	end as PartialFlag,
	case
		when IA.PayGroupID = '002'
			and IP.EligibilityGroupLabelCode in ('004','009','028','048')
				then 1
		else
			0
	end
 FROM DataIOClaimPaymentDetail_232 CPD                          
 INNER JOIN  DataIOClaimPayment_232 CP                      
  ON  CPD.ClaimID = CP.ClaimID  
	AND CPD.mapJobID = CP.mapJobID     
	and CPD.ClaimPaymentID = CP.ClaimPaymentID                    
  Inner Join DataIOClaim_232 C                    
   On CP.ClaimID = C.ClaimID                    
   And CP.SubscriberID = C.SubscriberID                    
   And CP.mapJobID = C.mapJobID                 
  Inner Join DataIOIndividualAgreement_232 IA                      
   On C.SubscriberID = IA.SubscriberID                      
   And C.ClaimID = IA.ClaimID                      
   And C.mapJobID = IA.mapJobID    
  INNER JOIN basComponentRefTable_232 COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus_232 CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM','RIS')
	left join DataIOOverpaymentDetail_232 od
		on CP.mapJobID = od.mapJobID
			and CP.ClaimID = od.claimid
			and od.ComponentCode = 'totben'
  Left Join DataIOIndividualPlan_232 IP      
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
	ClaimPaymentID int,
	ExtractDate varchar(10),
	BeginDate	varchar(10),
	EndDate		varchar(10),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	StateOffset			decimal(15,2),
	SocialSecurityOffset	decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount	decimal(15,2),
	PartialFlag varchar(10)
)

create table #tmpCLDPart2NegativeItemsOutsidePositiveItemsDates
(
	NegativeIdentityID int,
	PositiveIdentityID int,
	ClaimID		int,
	ClaimPaymentID int,
	ExtractDate varchar(10),
	BeginDate	varchar(10),
	EndDate		varchar(10),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	CheckAmount	decimal(15,2),
	TotalDays	int,
	DaysInIndexWeek int
)


create table #WeeklySummaryValues
(
	IdentityID			int identity(1,1),
	WeeklySummaryID		int,
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	OriginalPaymentBeginDate	datetime,
	OriginalPaymentEndDate		datetime,
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	StateOffset			decimal(15,2),
	SocialSecurityOffset	decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount			decimal(15,2),
	TotalDays					int,
	TotalCalendarDays			int,
	DaysInIndexWeek				int,
	CalendarDaysInIndexWeek				int,
	NonPayableDays				int,
	CalendarNonPayableDays				int,
	PartialFlag varchar(10)

);           


insert into #tmpCLDPart2
select ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	convert(decimal(15,2),sum(isnull(GrossWeeklyBenefit,0))) as GrossWeeklyBenefit,
	convert(decimal(15,2),sum(isnull(WeeklyOffset,0))) as WeeklyOffset,
	convert(decimal(15,2),sum(isnull(StateOffset,0))) as StateOffset,
	convert(decimal(15,2),sum(isnull(SocialSecurityOffset,0))) as SocialSecurityOffset,
	convert(decimal(15,2),sum(isnull(WorkersCompOffset,0))) as WorkersCompOffset,
	convert(decimal(15,2),sum(isnull(OverpaymentReduction,0))) as OverpaymentReduction,
	convert(decimal(15,2),max(isnull(PaymentAmount,0))) as PaymentAmount,
	convert(decimal(15,2),sum(isnull(CheckAmount,0))) as CheckAmount,
	max(PartialFlag) as PartialFlag

from #TmpCLD
where SemiMonthly = @SemiMonthly
group by ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate
order by ClaimID, BeginDate asc

create table #Dates
(
	DateID			int identity(1,1),
	BeginDate		datetime,
	EndDate			datetime,
	NumberOfDays	int
)

declare @Index int = 1
declare @MaxInt int = 520
declare @IndexBeginDate datetime
declare @IndexEndDate datetime
declare @IndexLastBASRunDate datetime

select @IndexBeginDate = @BeginExtractDate
select @IndexEndDate = @EndExtractDate
select @IndexLastBASRunDate = @LastBASRunDate


if @SemiMonthly = 0
begin
	while (@Index <= @MaxInt)
	begin
		insert into #Dates
		select @IndexBeginDate,
			@IndexEndDate,
			datediff(dd,@IndexBeginDate,@IndexEndDate) + 1

		select @IndexBeginDate = dateadd(dd,-7,@IndexBeginDate)
		select @IndexEndDate = dateadd(dd,-7,@IndexEndDate)
		select @IndexLastBASRunDate = dateadd(dd,-7,@IndexLastBASRunDate)

		select @Index = @Index + 1

	end
end
else
begin
	select @MaxInt = 250
	while (@Index <= @MaxInt)
	begin
		insert into #Dates
		select @IndexBeginDate,
			@IndexEndDate,
			datediff(dd,@IndexBeginDate,@IndexEndDate) + 1

		if day(@IndexBeginDate) = 1
		begin
			select @IndexBeginDate = dateadd(dd,15,dateadd(month,datediff(month,0,dateadd(dd,-1,@IndexBeginDate)),0))
			select @IndexEndDate = EOMONTH(dateadd(dd,-1,@IndexBeginDate))
			
		end
		else
		begin
			select @IndexBeginDate = dateadd(month,datediff(month,0,@IndexBeginDate),0)
			select @IndexEndDate = dateadd(dd, 14, @IndexBeginDate)
			
		end

		select @Index = @Index + 1

	end

end
insert into #WeeklySummaryValues
select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	NonPayablePeriodBeginDate,
	#Dates.EndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from DataIOClaimPayment_232 CP 
	inner join #tmpCLDPart2
		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
			and CP.ClaimID = #tmpCLDPart2.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
				and NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (NonPayablePeriodEndDate <= #Dates.EndDate
				and NonPayablePeriodEndDate >= #Dates.BeginDate)
where CP.mapJobId=@intJobID 
and NonPayablePeriodBeginDate >= #Dates.BeginDate
and NonPayablePeriodBeginDate <= #Dates.EndDate
and NonPayablePeriodEndDate > #Dates.EndDate

union

select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	#Dates.BeginDate,
	NonPayablePeriodEndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from DataIOClaimPayment_232 CP 
	inner join #tmpCLDPart2
		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
			and CP.ClaimID = #tmpCLDPart2.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
				and NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (NonPayablePeriodEndDate <= #Dates.EndDate
				and NonPayablePeriodEndDate >= #Dates.BeginDate)
where CP.mapJobId=@intJobID 
and NonPayablePeriodBeginDate < #Dates.BeginDate
and NonPayablePeriodEndDate <= #Dates.EndDate
and NonPayablePeriodEndDate >= #Dates.BeginDate

union


select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	#Dates.BeginDate,
	#Dates.EndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from DataIOClaimPayment_232 CP 
	inner join #tmpCLDPart2
		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
			and CP.ClaimID = #tmpCLDPart2.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
				and NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (NonPayablePeriodEndDate <= #Dates.EndDate
				and NonPayablePeriodEndDate >= #Dates.BeginDate)
			or (NonPayablePeriodEndDate < #Dates.BeginDate
				and NonPayablePeriodEndDate > #Dates.EndDate)
where CP.mapJobId=@intJobID 
and NonPayablePeriodBeginDate < #Dates.BeginDate
and NonPayablePeriodEndDate > #Dates.EndDate


union

select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from DataIOClaimPayment_232 CP 
	inner join #tmpCLDPart2
		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
			and CP.ClaimID = #tmpCLDPart2.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on (NonPayablePeriodBeginDate >= #Dates.BeginDate
				and NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (NonPayablePeriodEndDate <= #Dates.EndDate
				and NonPayablePeriodEndDate >= #Dates.BeginDate)
where CP.mapJobId=@intJobID 
and NonPayablePeriodBeginDate >= #Dates.BeginDate
and NonPayablePeriodEndDate <= #Dates.EndDate


union

select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	#tmpCLDPart2.BeginDate,
	#Dates.EndDate,
	#tmpCLDPart2.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from #tmpCLDPart2
	inner join #Dates
		on (#tmpCLDPart2.BeginDate >= #Dates.BeginDate
				and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
			or (#tmpCLDPart2.EndDate <= #Dates.EndDate
				and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
--where #tmpCLDPart2.BeginDate <= @BeginExtractDate
where #tmpCLDPart2.BeginDate >= #Dates.BeginDate
and #tmpCLDPart2.BeginDate <= #Dates.EndDate
and #tmpCLDPart2.EndDate >= #Dates.EndDate
			and #tmpCLDPart2.NonPayablePeriodBeginDate is null
			and #tmpCLDPart2.NonPayablePeriodEndDate is null

union

select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	#Dates.BeginDate,
	#tmpCLDPart2.EndDate,
	#Dates.BeginDate,
	#tmpCLDPart2.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from #tmpCLDPart2
	inner join #Dates
		on (#tmpCLDPart2.BeginDate >= #Dates.BeginDate
				and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
			or (#tmpCLDPart2.EndDate <= #Dates.EndDate
				and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
where #tmpCLDPart2.BeginDate < @BeginExtractDate
and #tmpCLDPart2.BeginDate < #Dates.BeginDate
and #tmpCLDPart2.EndDate <= #Dates.EndDate
and #tmpCLDPart2.EndDate >= #Dates.BeginDate
			and #tmpCLDPart2.NonPayablePeriodBeginDate is null
			and #tmpCLDPart2.NonPayablePeriodEndDate is null

union

select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	#Dates.BeginDate,
	#Dates.EndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from #tmpCLDPart2
	inner join #Dates
		on (#tmpCLDPart2.BeginDate >= #Dates.BeginDate
				and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
			or (#tmpCLDPart2.EndDate <= #Dates.EndDate
				and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
			or (#tmpCLDPart2.BeginDate < #Dates.BeginDate
				and #tmpCLDPart2.EndDate > #Dates.EndDate)
where #tmpCLDPart2.BeginDate < @BeginExtractDate
and #tmpCLDPart2.BeginDate < #Dates.BeginDate
and #tmpCLDPart2.EndDate > #Dates.EndDate
			and #tmpCLDPart2.NonPayablePeriodBeginDate is null
			and #tmpCLDPart2.NonPayablePeriodEndDate is null

union

select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	#tmpCLDPart2.BeginDate,
	#tmpCLDPart2.EndDate,
	#tmpCLDPart2.BeginDate,
	#tmpCLDPart2.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from #tmpCLDPart2
	inner join #Dates
		on (#tmpCLDPart2.BeginDate >= #Dates.BeginDate
				and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
			or (#tmpCLDPart2.EndDate <= #Dates.EndDate
				and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
where #tmpCLDPart2.BeginDate < @BeginExtractDate
and #tmpCLDPart2.BeginDate >= #Dates.BeginDate
and #tmpCLDPart2.EndDate <= #Dates.EndDate
			and #tmpCLDPart2.NonPayablePeriodBeginDate is null
			and #tmpCLDPart2.NonPayablePeriodEndDate is null


union

select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	#tmpCLDPart2.BeginDate,
	#tmpCLDPart2.EndDate,
	#tmpCLDPart2.BeginDate,
	#tmpCLDPart2.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from #tmpCLDPart2
	inner join #Dates
		on (#tmpCLDPart2.BeginDate >= #Dates.BeginDate
				and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
			or (#tmpCLDPart2.EndDate <= #Dates.EndDate
				and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
where #tmpCLDPart2.BeginDate >= @BeginExtractDate
and #tmpCLDPart2.BeginDate >= #Dates.BeginDate
and #tmpCLDPart2.BeginDate <= #Dates.EndDate
and #tmpCLDPart2.EndDate <= #Dates.EndDate
			and #tmpCLDPart2.NonPayablePeriodBeginDate is null
			and #tmpCLDPart2.NonPayablePeriodEndDate is null


union

select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	NonPayablePeriodBeginDate,
	#tmpCLDPart2.EndDate,
	#tmpCLDPart2.BeginDate,
	#tmpCLDPart2.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from #tmpCLDPart2
	inner join #Dates
		on (#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
				and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
				and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate)
where #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginExtractDate
and #tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate
and #tmpCLDPart2.NonPayablePeriodEndDate > #Dates.EndDate
			and #tmpCLDPart2.NonPayablePeriodBeginDate is not null
			and #tmpCLDPart2.NonPayablePeriodEndDate is not null

union


select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	#Dates.BeginDate,
	NonPayablePeriodEndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from #tmpCLDPart2
	inner join #Dates
		on (#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
				and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
				and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate)
where #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginExtractDate
and #tmpCLDPart2.NonPayablePeriodBeginDate < #Dates.BeginDate
and #tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate
			and #tmpCLDPart2.NonPayablePeriodBeginDate is not null
			and #tmpCLDPart2.NonPayablePeriodEndDate is not null

union

select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	#Dates.BeginDate,
	#Dates.EndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from #tmpCLDPart2
	inner join #Dates
		on (#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
				and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
				and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate)
			or (#tmpCLDPart2.NonPayablePeriodBeginDate < #Dates.BeginDate
				and #tmpCLDPart2.NonPayablePeriodEndDate > #Dates.EndDate)
where #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginExtractDate
and #tmpCLDPart2.NonPayablePeriodBeginDate < #Dates.BeginDate
and #tmpCLDPart2.NonPayablePeriodEndDate > #Dates.EndDate
			and #tmpCLDPart2.NonPayablePeriodBeginDate is not null
			and #tmpCLDPart2.NonPayablePeriodEndDate is not null

union


select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
	SocialSecurityOffset,
	WorkersCompOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag
from #tmpCLDPart2
	inner join #Dates
		on (#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
				and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
			or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
				and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate)
where #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginExtractDate
and #tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
and #tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
			and #tmpCLDPart2.NonPayablePeriodBeginDate is not null
			and #tmpCLDPart2.NonPayablePeriodEndDate is not null

update nonPayableEmpty
set NonPayablePeriodBeginDate = nonPayablePop.NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate = nonPayablePop.NonPayablePeriodEndDate
from #WeeklySummaryValues nonPayableEmpty
	inner join #WeeklySummaryValues nonPayablePop
		on nonPayableEmpty.ClaimID = nonPayablePop.ClaimID
			and nonPayableEmpty.ClaimPaymentID = nonPayablePop.ClaimPaymentID
			and nonPayableEmpty.PaymentBeginDate <= nonPayablePop.PaymentBeginDate
			and nonPayableEmpty.PaymentEndDate >= nonPayablePop.PaymentEndDate
			and nonPayablePop.NonPayablePeriodBeginDate >= nonPayablePop.PaymentBeginDate
			and nonPayablePop.NonPayablePeriodEndDate <= nonPayablePop.PaymentEndDate
where nonPayableEmpty.NonPayablePeriodBeginDate is null
and nonPayableEmpty.NonPayablePeriodEndDate is null



update nonPayableEmpty
set NonPayablePeriodBeginDate = nonPayablePop.NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate = nonPayableEmpty.PaymentEndDate
from #WeeklySummaryValues nonPayableEmpty
	inner join #WeeklySummaryValues nonPayablePop
		on nonPayableEmpty.ClaimID = nonPayablePop.ClaimID
			and nonPayableEmpty.ClaimPaymentID = nonPayablePop.ClaimPaymentID
			and nonPayablePop.NonPayablePeriodBeginDate >= nonPayableEmpty.PaymentBeginDate
			and nonPayablePop.NonPayablePeriodBeginDate <= nonPayableEmpty.PaymentEndDate
			and nonPayablePop.NonPayablePeriodEndDate > nonPayableEmpty.PaymentEndDate
where nonPayableEmpty.NonPayablePeriodBeginDate is null
and nonPayableEmpty.NonPayablePeriodEndDate is null

update nonPayableEmpty
set NonPayablePeriodBeginDate = nonPayableEmpty.PaymentBeginDate,
	NonPayablePeriodEndDate = nonPayablePop.NonPayablePeriodEndDate
from #WeeklySummaryValues nonPayableEmpty
	inner join #WeeklySummaryValues nonPayablePop
		on nonPayableEmpty.ClaimID = nonPayablePop.ClaimID
			and nonPayableEmpty.ClaimPaymentID = nonPayablePop.ClaimPaymentID
			and nonPayablePop.NonPayablePeriodBeginDate < nonPayableEmpty.PaymentBeginDate
			and nonPayablePop.NonPayablePeriodEndDate <= nonPayableEmpty.PaymentEndDate
			and nonPayablePop.NonPayablePeriodEndDate >= nonPayableEmpty.PaymentBeginDate
where nonPayableEmpty.NonPayablePeriodBeginDate is null
and nonPayableEmpty.NonPayablePeriodEndDate is null

update nonPayableEmpty
set NonPayablePeriodBeginDate = nonPayableEmpty.PaymentBeginDate,
	NonPayablePeriodEndDate = nonPayableEmpty.PaymentEndDate
from #WeeklySummaryValues nonPayableEmpty
	inner join #WeeklySummaryValues nonPayablePop
		on nonPayableEmpty.ClaimID = nonPayablePop.ClaimID
			and nonPayableEmpty.ClaimPaymentID = nonPayablePop.ClaimPaymentID
			and nonPayablePop.NonPayablePeriodBeginDate <= nonPayableEmpty.PaymentBeginDate
			and nonPayablePop.NonPayablePeriodEndDate >= nonPayableEmpty.PaymentEndDate
where nonPayableEmpty.NonPayablePeriodBeginDate is null
and nonPayableEmpty.NonPayablePeriodEndDate is null


delete
from #WeeklySummaryValues
where exists (select *
			from #WeeklySummaryValues v
			where #WeeklySummaryValues.ClaimID = v.ClaimID
				and #WeeklySummaryValues.ClaimPaymentID = v.ClaimPaymentID
				and #WeeklySummaryValues.PaymentBeginDate = v.PaymentBeginDate
				and #WeeklySummaryValues.PaymentEndDate = v.PaymentEndDate
				and v.PaymentBeginDate = v.NonPayablePeriodBeginDate
				and v.PaymentEndDate = v.NonPayablePeriodEndDate)
and #WeeklySummaryValues.NonPayablePeriodBeginDate is null
and #WeeklySummaryValues.NonPayablePeriodEndDate is null


update valuesNonPayableEmpty
set NonPayableDays = 0 - valuesNonPayablePopulated.TotalDays,
	DaysInIndexWeek = valuesNonPayableEmpty.DaysInIndexWeek - valuesNonPayablePopulated.DaysInIndexWeek,
	CalendarDaysInIndexWeek = valuesNonPayableEmpty.CalendarDaysInIndexWeek - valuesNonPayablePopulated.CalendarDaysInIndexWeek,
	NonPayablePeriodBeginDate = valuesNonPayablePopulated.NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate = valuesNonPayablePopulated.NonPayablePeriodEndDate

from #WeeklySummaryValues valuesNonPayableEmpty
	inner join #WeeklySummaryValues valuesNonPayablePopulated
		on valuesNonPayableEmpty.ClaimID = valuesNonPayablePopulated.ClaimID
			and valuesNonPayableEmpty.ClaimPaymentID = valuesNonPayablePopulated.ClaimPaymentID
			and valuesNonPayableEmpty.PaymentBeginDate <= valuesNonPayablePopulated.PaymentBeginDate
			and valuesNonPayableEmpty.PaymentEndDate >= valuesNonPayablePopulated.PaymentEndDate
			and valuesNonPayablePopulated.NonPayablePeriodBeginDate is not null
			and valuesNonPayablePopulated.NonPayablePeriodEndDate is not null
			and (DATEDIFF(dd, valuesNonPayablePopulated.NonPayablePeriodBeginDate, valuesNonPayablePopulated.NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, valuesNonPayablePopulated.NonPayablePeriodBeginDate, valuesNonPayablePopulated.NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, valuesNonPayablePopulated.NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, valuesNonPayablePopulated.NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) < 10
where valuesNonPayableEmpty.NonPayablePeriodBeginDate is null
	and valuesNonPayableEmpty.NonPayablePeriodEndDate is null


update #WeeklySummaryValues
set NonPayableDays =  -1 * (
	
	(DATEDIFF(dd, case
								when NonPayablePeriodBeginDate >= PaymentBeginDate
									then NonPayablePeriodBeginDate
								else
									PaymentBeginDate
								end, case
									when NonPayablePeriodEndDate <= PaymentEndDate
										then NonPayablePeriodEndDate
									else
										PaymentEndDate
								end) + 1) 
	-(DATEDIFF(wk, case
								when NonPayablePeriodBeginDate >= PaymentBeginDate
									then NonPayablePeriodBeginDate
								else
									PaymentBeginDate
								end, case
									when NonPayablePeriodEndDate <= PaymentEndDate
										then NonPayablePeriodEndDate
									else
										PaymentEndDate
								end) * 2) 
	-(CASE WHEN DATENAME(dw, case
								when NonPayablePeriodBeginDate >= PaymentBeginDate
									then NonPayablePeriodBeginDate
								else
									PaymentBeginDate
								end) = 'Sunday' THEN 1 ELSE 0 END) 
	-(CASE WHEN DATENAME(dw, case
									when NonPayablePeriodEndDate <= PaymentEndDate
										then NonPayablePeriodEndDate
									else
										PaymentEndDate
								end) = 'Saturday' THEN 1 ELSE 0 END))
	,CalendarNonPayableDays = -1 * (
	
	(DATEDIFF(dd, case
								when NonPayablePeriodBeginDate >= PaymentBeginDate
									then NonPayablePeriodBeginDate
								else
									PaymentBeginDate
								end, case
									when NonPayablePeriodEndDate <= PaymentEndDate
										then NonPayablePeriodEndDate
									else
										PaymentEndDate
								end) + 1) )
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null


update #WeeklySummaryValues
set DaysInIndexWeek = (DATEDIFF(dd, PaymentBeginDate, PaymentEndDate) + 1) -(DATEDIFF(wk, PaymentBeginDate, PaymentEndDate) * 2) -(CASE WHEN DATENAME(dw, PaymentBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, PaymentEndDate) = 'Saturday' THEN 1 ELSE 0 END),
	CalendarDaysInIndexWeek = (DATEDIFF(dd, PaymentBeginDate, PaymentEndDate) + 1) 


update #WeeklySummaryValues
set DaysInIndexWeek = DaysInIndexWeek + NonPayableDays
	,CalendarDaysInIndexWeek = CalendarDaysInIndexWeek + CalendarNonPayableDays

update #WeeklySummaryValues
set CalendarDaysInIndexWeek = 0
where CalendarDaysInIndexWeek < 0

update #WeeklySummaryValues
set DaysInIndexWeek = 0
where DaysInIndexWeek < 0

update #WeeklySummaryValues
set PaymentBeginDate = dateadd(dd,1,NonPayablePeriodEndDate)
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null
and PaymentBeginDate <= NonPayablePeriodBeginDate
and PaymentEndDate >= dateadd(dd,1,NonPayablePeriodEndDate)



  create table #ClaimIDsWithTotalDays
  (
	ClaimID		int,
	ClaimPaymentID int,
	WeeklySummaryID int,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	StateOffset		decimal(15,2),
	SocialSecurityOffset	decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount decimal(15,2),
	TotalDays	int,
	TotalCalendarDays int
  )

  insert into #ClaimIDsWithTotalDays
  select ClaimID
	,ClaimPaymentID
	,WeeklySummaryID
	,GrossWeeklyBenefit
	,WeeklyOffset
	,StateOffset
	,SocialSecurityOffset
	,WorkersCompOffset
	,OverpaymentReduction
	,PaymentAmount
	,CheckAmount
	,sum(DaysInIndexWeek)
	,sum(CalendarDaysInIndexWeek)
  from #WeeklySummaryValues
  group by ClaimID
	,ClaimPaymentID
	,WeeklySummaryID
	,CheckAmount
	,GrossWeeklyBenefit
	,WeeklyOffset
	,StateOffset
	,SocialSecurityOffset
	,WorkersCompOffset
	,OverpaymentReduction
	,PaymentAmount



  update #WeeklySummaryValues
  set TotalDays = #ClaimIDsWithTotalDays.TotalDays
	,TotalCalendarDays = #ClaimIDsWithTotalDays.TotalCalendarDays
  from #ClaimIDsWithTotalDays
  where #WeeklySummaryValues.ClaimID = #ClaimIDsWithTotalDays.ClaimID
  and #WeeklySummaryValues.ClaimPaymentID = #ClaimIDsWithTotalDays.ClaimPaymentID
  and #WeeklySummaryValues.WeeklySummaryID = #ClaimIDsWithTotalDays.WeeklySummaryID
  and #WeeklySummaryValues.CheckAmount = #ClaimIDsWithTotalDays.CheckAmount


create table #WeeklySummaryValuesWithPEG
(
	IdentityID			int identity(1,1),
	WeeklySummaryValueID	 int,
	WeeklySummaryID		int,
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	OriginalPaymentBeginDate	datetime,
	OriginalPaymentEndDate		datetime,
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	StateOffset		decimal(15,2),
	SocialSecurityOffset	decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount			decimal(15,2),
	TotalDays					int,
	TotalCalendarDays					int,
	DaysInIndexWeek				int,
	CalendarDaysInIndexWeek		int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	PEG							varchar(50),
	OffsetOrOverpayment		bit,
	StateDisabilityOffset	bit,
	SocialSecurityOffsetFlag	bit,
	WorkersCompOffsetFlag	bit

);       


	insert into #WeeklySummaryValuesWithPEG
	select IdentityID,
		WeeklySummaryID,
		#WeeklySummaryValues.ClaimID,
		#WeeklySummaryValues.ClaimPaymentID,
		PaymentBeginDate,
		PaymentEndDate,
		OriginalPaymentBeginDate,
		OriginalPaymentEndDate,
		NonPayablePeriodBeginDate,
		NonPayablePeriodEndDate,
		GrossWeeklyBenefit,
		WeeklyOffset,
		StateOffset,
		SocialSecurityOffset,
		WorkersCompOffset,
		OverpaymentReduction,
		PaymentAmount,
		CheckAmount,
		TotalDays,
		TotalCalendarDays,
		DaysInIndexWeek,
		CalendarDaysInIndexWeek,
		NonPayableDays,
		CalendarNonPayableDays,
		PartialFlag,
		IP.EligibilityGroupLabelCode,
		case
			when WeeklyOffset != 0 or OverpaymentReduction != 0
				then 1
			else
				0
		end,
				case
			when StateOffset != 0 
				then 1
			else
				0
		end,
		case
			when SocialSecurityOffset != 0
				then 1
			else
				0
		end,
		case
			when WorkersCompOffset != 0
				then 1
			else
				0
		end

	from #WeeklySummaryValues
	inner join #Dates
		on #WeeklySummaryValues.PaymentBeginDate >= #Dates.BeginDate
			and #WeeklySummaryValues.PaymentEndDate <= #Dates.EndDate
		inner join DataIOClaimPayment_232 CP     
			on CP.mapJobID = @intJobID
				and CP.ClaimID = #WeeklySummaryValues.ClaimID
				and CP.ClaimPaymentID = #WeeklySummaryValues.ClaimPaymentID
		Inner Join DataIOInsuredClaimInfo_232 ICI
		 On CP.ClaimID = ICI.ClaimID
		 And CP.mapJobID = ICI.mapJobID
		 Inner Join DataIOMember_232 ME                        
		  On CP.SubscriberID = ME.SubscriberID                        
		  And CP.mapJobID = ME.mapJobID      
		 Left Join DataIOIndividualPlan_232 IP          
		  On IP.mapJobID = CP.mapJobID          
		  And IP.ClaimID = CP.ClaimID                        
	    
  create table #ClaimsWithAmounts
  (
	IdentityID	 int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	WeeklySummaryID int,
	BeginDate  date,      
	EndDate   date,
	OriginalBeginDate  date,      
	OriginalEndDate   date,
	NonPayablePeriodBeginDate datetime,
	NonPayablePeriodEndDate datetime,
	OriginalGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	OriginalWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	OriginalStateOffset		decimal(15,2),
	AllocatedStateOffset		decimal(15,2),
	OriginalSocialSecurityOffset		decimal(15,2),
	AllocatedSocialSecurityOffset		decimal(15,2),
	OriginalWorkersCompOffset		decimal(15,2),
	AllocatedWorkersCompOffset		decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	PEG							varchar(50),
	OffsetOrOverpayment		bit,
	StateDisabilityOffset	bit,
	SocialSecurityOffsetFlag	bit,
	WorkersCompOffsetFlag	bit

  )

  create table #ClaimsWithAmountsSummarized
  (
	IdentityID	 int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	OriginalBeginDate  date,      
	OriginalEndDate   date,
	NonPayablePeriodBeginDate datetime,
	NonPayablePeriodEndDate datetime,
	OriginalGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	PositiveAllocatedGrossWeeklyBenefit	decimal(15,2),
	OriginalWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	OriginalStateOffset		decimal(15,2),
	AllocatedStateOffset		decimal(15,2),
	OriginalSocialSecurityOffset		decimal(15,2),
	AllocatedSocialSecurityOffset		decimal(15,2),
	OriginalWorkersCompOffset		decimal(15,2),
	AllocatedWorkersCompOffset		decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	PEG							varchar(50),
	OffsetOrOverpayment		bit,
	StateDisabilityOffset	bit,
	SocialSecurityOffsetFlag	bit,
	WorkersCompOffsetFlag	bit,
	WeekStart datetime,
	WeekEnd datetime


  )


  
  insert into #ClaimsWithAmounts
  select CLD.ClaimID,
	CLD.ClaimPaymentID,
	CLD.WeeklySummaryID,
	CLD.PaymentBeginDate,
	CLD.PaymentEndDate,
	CLD.OriginalPaymentBeginDate,
	CLD.OriginalPaymentEndDate,
	CLD.NonPayablePeriodBeginDate,
	CLD.NonPayablePeriodEndDate,
	CLD.GrossWeeklyBenefit,
	CLD.GrossWeeklyBenefit *  
				convert(decimal(8,6),
					convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays)),
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	CLD.CheckAmount,
	CLD.DaysInIndexWeek,
	CLD.CalendarDaysInIndexWeek,
	CLD.NonPayableDays,
	CLD.CalendarNonPayableDays,
	PartialFlag,
	PEG,
	0,
	0,
	0,
	0
  From #WeeklySummaryValuesWithPEG CLD    
	inner join #Dates
		on CLD.PaymentBeginDate >= #Dates.BeginDate
			and CLD.PaymentEndDate <= #Dates.EndDate
		left join DataIOSTDClaimCoverage_232 stdClaimCov
			on stdClaimCov.mapJobID = @intJobID
				and stdClaimCov.ClaimID = CLD.ClaimID
				and stdClaimCov.EarningsFrequencyModeCode = 'WK'
  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
	and CLD.GrossWeeklyBenefit != 0

insert into #ClaimsWithAmounts
  select CLD.ClaimID,
	CLD.ClaimPaymentID,
	CLD.WeeklySummaryID,
	CLD.PaymentBeginDate,
	CLD.PaymentEndDate,
	CLD.OriginalPaymentBeginDate,
	CLD.OriginalPaymentEndDate,
	CLD.NonPayablePeriodBeginDate,
	CLD.NonPayablePeriodEndDate,
	0,
	0,
	0,
	0,
	CLD.StateOffset, 
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),CLD.StateOffset) *  
				convert(decimal(8,6),
					convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays))
	end,
	0,
	0,
	0,
	0,
	0,
	0,
	CLD.CheckAmount,
	CLD.DaysInIndexWeek,
	CLD.CalendarDaysInIndexWeek,
	CLD.NonPayableDays,
	CLD.CalendarNonPayableDays,
	PartialFlag,
	PEG,
	0,
	1,
	0,
	0
  From #WeeklySummaryValuesWithPEG CLD    
	inner join #Dates
		on CLD.PaymentBeginDate >= #Dates.BeginDate
			and CLD.PaymentEndDate <= #Dates.EndDate
  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
	and CLD.StateOffset != 0


insert into #ClaimsWithAmounts
  select CLD.ClaimID,
	CLD.ClaimPaymentID,
	CLD.WeeklySummaryID,
	CLD.PaymentBeginDate,
	CLD.PaymentEndDate,
	CLD.OriginalPaymentBeginDate,
	CLD.OriginalPaymentEndDate,
	CLD.NonPayablePeriodBeginDate,
	CLD.NonPayablePeriodEndDate,
	0,
	0,
	0,
	0,
	0,
	0,
	CLD.SocialSecurityOffset, 
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),CLD.SocialSecurityOffset) *  
				convert(decimal(8,6),
					convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays))
	end,
	0,
	0,
	0,
	0,
	CLD.CheckAmount,
	CLD.DaysInIndexWeek,
	CLD.CalendarDaysInIndexWeek,
	CLD.NonPayableDays,
	CLD.CalendarNonPayableDays,
	PartialFlag,
	PEG,
	0,
	0,
	1,
	0
  From #WeeklySummaryValuesWithPEG CLD    
	inner join #Dates
		on CLD.PaymentBeginDate >= #Dates.BeginDate
			and CLD.PaymentEndDate <= #Dates.EndDate
  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
	and CLD.SocialSecurityOffset != 0



insert into #ClaimsWithAmounts
  select CLD.ClaimID,
	CLD.ClaimPaymentID,
	CLD.WeeklySummaryID,
	CLD.PaymentBeginDate,
	CLD.PaymentEndDate,
	CLD.OriginalPaymentBeginDate,
	CLD.OriginalPaymentEndDate,
	CLD.NonPayablePeriodBeginDate,
	CLD.NonPayablePeriodEndDate,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	CLD.WorkersCompOffset, 
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),CLD.WorkersCompOffset) *  
				convert(decimal(8,6),
					convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays))
	end,
	0,
	0,
	CLD.CheckAmount,
	CLD.DaysInIndexWeek,
	CLD.CalendarDaysInIndexWeek,
	CLD.NonPayableDays,
	CLD.CalendarNonPayableDays,
	PartialFlag,
	PEG,
	0,
	0,
	0,
	1
  From #WeeklySummaryValuesWithPEG CLD    
	inner join #Dates
		on CLD.PaymentBeginDate >= #Dates.BeginDate
			and CLD.PaymentEndDate <= #Dates.EndDate
  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
	and CLD.SocialSecurityOffset != 0


insert into #ClaimsWithAmounts
  select CLD.ClaimID,
	CLD.ClaimPaymentID,
	CLD.WeeklySummaryID,
	CLD.PaymentBeginDate,
	CLD.PaymentEndDate,
	CLD.OriginalPaymentBeginDate,
	CLD.OriginalPaymentEndDate,
	CLD.NonPayablePeriodBeginDate,
	CLD.NonPayablePeriodEndDate,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	0,
	CLD.WorkersCompOffset, 
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),CLD.WorkersCompOffset) *  
				convert(decimal(8,6),
					convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays))
	end,
	0,
	0,
	CLD.CheckAmount,
	CLD.DaysInIndexWeek,
	CLD.CalendarDaysInIndexWeek,
	CLD.NonPayableDays,
	CLD.CalendarNonPayableDays,
	PartialFlag,
	PEG,
	0,
	0,
	0,
	1
  From #WeeklySummaryValuesWithPEG CLD    
	inner join #Dates
		on CLD.PaymentBeginDate >= #Dates.BeginDate
			and CLD.PaymentEndDate <= #Dates.EndDate
  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
	and CLD.WorkersCompOffset != 0


insert into #ClaimsWithAmounts
  select CLD.ClaimID,
	CLD.ClaimPaymentID,
	CLD.WeeklySummaryID,
	CLD.PaymentBeginDate,
	CLD.PaymentEndDate,
	CLD.OriginalPaymentBeginDate,
	CLD.OriginalPaymentEndDate,
	CLD.NonPayablePeriodBeginDate,
	CLD.NonPayablePeriodEndDate,
	0,
	0,
	CLD.WeeklyOffset,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),
				CLD.WeeklyOffset ) *  
			
				convert(decimal(8,6),
					convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays))
	end,
	0,
	0,
	0,
	0,
	0,
	0,
	CLD.OverpaymentReduction,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),CLD.OverpaymentReduction *  
				convert(decimal(8,6),
					convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)))
	end,
	CLD.CheckAmount,
	CLD.DaysInIndexWeek,
	CLD.CalendarDaysInIndexWeek,
	CLD.NonPayableDays,
	CLD.CalendarNonPayableDays,
	PartialFlag,
	PEG,
	1,
	0,
	0,
	0
  From #WeeklySummaryValuesWithPEG CLD    
	inner join #Dates
		on CLD.PaymentBeginDate >= #Dates.BeginDate
			and CLD.PaymentEndDate <= #Dates.EndDate
  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
	and (CLD.WeeklyOffset != 0 or CLD.OverpaymentReduction != 0)
--where TotalCalendarDays != 0

update #ClaimsWithAmounts
set OriginalBeginDate = dateadd(dd,1,NonPayablePeriodEndDate),
	NonPayablePeriodBeginDate = null,
	NonPayablePeriodEndDate = null
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null
and OriginalBeginDate <= NonPayablePeriodBeginDate
and OriginalEndDate >= dateadd(dd,1,NonPayablePeriodEndDate)


  create table #ClaimsTotalsWithAmounts
  (
	ClaimID		int,
	ClaimPaymentID int,
	WeeklySummaryID int,
	OriginalGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	OriginalWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	OriginalStateOffset		decimal(15,2),
	AllocatedStateOffset		decimal(15,2),
	OriginalSocialSecurityOffset		decimal(15,2),
	AllocatedSocialSecurityOffset		decimal(15,2),
	OriginalWorkersCompOffset		decimal(15,2),
	AllocatedWorkersCompOffset		decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	OffsetOrOverpayment		bit,
	StateDisabilityOffset	bit,
	SocialSecurityOffsetFlag	bit,
	WorkersCompOffsetFlag	bit
  )

  insert into #ClaimsTotalsWithAmounts
  select ClaimID,
	ClaimPaymentID,
	WeeklySummaryID,
	OriginalGrossWeeklyBenefit,
	convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) as AllocatedGrossWeeklyBenefit,
	OriginalWeeklyOffset,
	convert(decimal(15,2),sum(AllocatedWeeklyOffset)) as AllocatedWeeklyOffset,
	OriginalStateOffset,
	convert(decimal(15,2),sum(AllocatedStateOffset)) as AllocatedStateWithold,
	OriginalSocialSecurityOffset,
	convert(decimal(15,2),sum(AllocatedSocialSecurityOffset)) as AllocatedSocialSecurityOffset,
	OriginalWorkersCompOffset,
	convert(decimal(15,2),sum(AllocatedWorkersCompOffset)) as AllocatedWorkersCompOffset,
	OriginalOverpaymentReduction,
	convert(decimal(15,2),sum(AllocatedOverpaymentReduction)) as AllocatedOverpaymentReduction,
	OriginalCheckAmount,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag
  from #ClaimsWithAmounts
  group by ClaimID,
	ClaimPaymentID,
	WeeklySummaryID,
	OriginalGrossWeeklyBenefit,
	OriginalWeeklyOffset,
	OriginalStateOffset,
	OriginalSocialSecurityOffset,
	OriginalWorkersCompOffset,
	OriginalOverpaymentReduction,
	OriginalCheckAmount,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag

	
	update #ClaimsWithAmounts
	set AllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit + #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit - #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
	and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
					and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
					and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit != 0)

	update #ClaimsWithAmounts
	set AllocatedWeeklyOffset = #ClaimsWithAmounts.AllocatedWeeklyOffset + #ClaimsTotalsWithAmounts.OriginalWeeklyOffset - #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
	and #ClaimsTotalsWithAmounts.OriginalWeeklyOffset != #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
					and #ClaimsTotalsWithAmounts.OriginalWeeklyOffset != #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
					and #ClaimsWithAmounts.AllocatedWeeklyOffset != 0)

	update #ClaimsWithAmounts
	set AllocatedStateOffset = #ClaimsWithAmounts.AllocatedStateOffset + #ClaimsTotalsWithAmounts.OriginalStateOffset - #ClaimsTotalsWithAmounts.AllocatedStateOffset
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
	and #ClaimsTotalsWithAmounts.OriginalStateOffset != #ClaimsTotalsWithAmounts.AllocatedStateOffset
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
					and #ClaimsTotalsWithAmounts.OriginalStateOffset != #ClaimsTotalsWithAmounts.AllocatedStateOffset
					and #ClaimsWithAmounts.AllocatedStateOffset != 0)


	update #ClaimsWithAmounts
	set AllocatedSocialSecurityOffset = #ClaimsWithAmounts.AllocatedSocialSecurityOffset + #ClaimsTotalsWithAmounts.OriginalSocialSecurityOffset - #ClaimsTotalsWithAmounts.AllocatedSocialSecurityOffset
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
	and #ClaimsTotalsWithAmounts.OriginalSocialSecurityOffset != #ClaimsTotalsWithAmounts.AllocatedSocialSecurityOffset
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
					and #ClaimsTotalsWithAmounts.OriginalSocialSecurityOffset != #ClaimsTotalsWithAmounts.AllocatedSocialSecurityOffset
					and #ClaimsWithAmounts.AllocatedSocialSecurityOffset != 0)


	update #ClaimsWithAmounts
	set AllocatedWorkersCompOffset = #ClaimsWithAmounts.AllocatedWorkersCompOffset + #ClaimsTotalsWithAmounts.OriginalWorkersCompOffset - #ClaimsTotalsWithAmounts.AllocatedWorkersCompOffset
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
	and #ClaimsTotalsWithAmounts.OriginalWorkersCompOffset != #ClaimsTotalsWithAmounts.AllocatedWorkersCompOffset
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
					and #ClaimsTotalsWithAmounts.OriginalWorkersCompOffset != #ClaimsTotalsWithAmounts.AllocatedWorkersCompOffset
					and #ClaimsWithAmounts.AllocatedWorkersCompOffset != 0)


	update #ClaimsWithAmounts
	set AllocatedOverpaymentReduction = #ClaimsWithAmounts.AllocatedOverpaymentReduction + #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction - #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	and #ClaimsWithAmounts.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag 
	and #ClaimsWithAmounts.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag 
	and #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction != #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
					and c2.SocialSecurityOffsetFlag = #ClaimsTotalsWithAmounts.SocialSecurityOffsetFlag
					and c2.WorkersCompOffsetFlag = #ClaimsTotalsWithAmounts.WorkersCompOffsetFlag
					and #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction != #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
					and #ClaimsWithAmounts.AllocatedOverpaymentReduction != 0)

  create table #ClaimsWithAmountsPreSummarized
  (
	IdentityID	 int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	OriginalBeginDate  date,      
	OriginalEndDate   date,
	NonPayablePeriodBeginDate datetime,
	NonPayablePeriodEndDate datetime,
	OriginalGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	PositiveAllocatedGrossWeeklyBenefit	decimal(15,2),
	OriginalWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	OriginalStateOffset		decimal(15,2),
	AllocatedStateOffset		decimal(15,2),
	OriginalSocialSecurityOffset		decimal(15,2),
	AllocatedSocialSecurityOffset		decimal(15,2),
	OriginalWorkersCompOffset		decimal(15,2),
	AllocatedWorkersCompOffset		decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	PEG							varchar(50),
	DateID						int,
	OffsetOrOverpayment		bit,
	StateDisabilityOffset	bit,
	SocialSecurityOffsetFlag bit,
	WorkersCompOffsetFlag bit,
	WeekStart	datetime,
	WeekEnd		datetime

  )

  insert into #ClaimsWithAmountsPreSummarized
  select 	ClaimID,
	ClaimPaymentID ,
	min(#ClaimsWithAmounts.BeginDate)  ,      
	max(#ClaimsWithAmounts.EndDate)   ,
	min(#ClaimsWithAmounts.OriginalBeginDate)  ,      
	max(#ClaimsWithAmounts.OriginalEndDate)   ,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate ,
	max(OriginalGrossWeeklyBenefit)	,
	sum(AllocatedGrossWeeklyBenefit)	,
	0,
	max(OriginalWeeklyOffset)		,
	sum(AllocatedWeeklyOffset)		,
	max(OriginalStateOffset)		,
	sum(AllocatedStateOffset)		,
	max(OriginalSocialSecurityOffset)		,
	sum(AllocatedSocialSecurityOffset)		,
	max(OriginalWorkersCompOffset)		,
	sum(AllocatedWorkersCompOffset)		,
	max(OriginalOverpaymentReduction) ,
	sum(AllocatedOverpaymentReduction) ,
	max(OriginalCheckAmount) ,
	max(DaysInIndexWeek),
	max(CalendarDaysInIndexWeek),
	max(NonPayableDays),
	max(CalendarNonPayableDays),
	max(PartialFlag) as PartialFlag,
	max(PEG) as PEG,
	#Dates.DateID,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	#Dates.BeginDate,
	#Dates.EndDate
from #ClaimsWithAmounts
	inner join #Dates
		on #ClaimsWithAmounts.BeginDate >= #Dates.BeginDate
			and #ClaimsWithAmounts.EndDate <= #Dates.EndDate
group by ClaimID,
	ClaimPaymentID,
	#Dates.DateID,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	#Dates.BeginDate,
	#Dates.EndDate


  insert into #ClaimsWithAmountsSummarized
  select 	ClaimID,
	ClaimPaymentID ,
	#ClaimsWithAmounts.BeginDate  ,      
	#ClaimsWithAmounts.EndDate   ,
	OriginalBeginDate  ,      
	OriginalEndDate   ,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate ,
	max(OriginalGrossWeeklyBenefit)	,
	sum(AllocatedGrossWeeklyBenefit)	,
	0,
	max(OriginalWeeklyOffset)		,
	max(AllocatedWeeklyOffset)		,
	max(OriginalStateOffset)		,
	max(AllocatedStateOffset)		,
	max(OriginalSocialSecurityOffset)		,
	max(AllocatedSocialSecurityOffset)		,
	max(OriginalWorkersCompOffset)		,
	max(AllocatedWorkersCompOffset)		,
	max(OriginalOverpaymentReduction) ,
	max(AllocatedOverpaymentReduction) ,
	max(OriginalCheckAmount) ,
	max(DaysInIndexWeek),
	max(CalendarDaysInIndexWeek),
	max(NonPayableDays),
	max(CalendarNonPayableDays),
	max(PartialFlag) as PartialFlag,
	max(PEG) as PEG,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	#Dates.BeginDate,
	#Dates.EndDate
from #ClaimsWithAmounts
	inner join #Dates
		on #ClaimsWithAmounts.BeginDate >= #Dates.BeginDate
			and #ClaimsWithAmounts.EndDate <= #Dates.EndDate
group by ClaimID,
	ClaimPaymentID,
	#ClaimsWithAmounts.BeginDate  ,      
	#ClaimsWithAmounts.EndDate   ,
	OriginalBeginDate  ,      
	OriginalEndDate   ,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate ,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	#Dates.BeginDate,
	#Dates.EndDate


update #ClaimsWithAmountsSummarized
set PositiveAllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit
from #ClaimsWithAmountsSummarized
	inner join #ClaimsWithAmounts
		on #ClaimsWithAmountsSummarized.ClaimID = #ClaimsWithAmounts.ClaimID
			and #ClaimsWithAmountsSummarized.ClaimPaymentID = #ClaimsWithAmounts.ClaimPaymentID
			and #ClaimsWithAmountsSummarized.BeginDate = #ClaimsWithAmounts.BeginDate
			and #ClaimsWithAmountsSummarized.EndDate = #ClaimsWithAmounts.EndDate
			and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit > 0


  create table #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
  (
	IdentityID	 int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	OriginalBeginDate  date,      
	OriginalEndDate   date,
	NonPayablePeriodBeginDate datetime,
	NonPayablePeriodEndDate datetime,
	OriginalGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	PositiveAllocatedGrossWeeklyBenefit	decimal(15,2),
	OriginalWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	OriginalStateOffset		decimal(15,2),
	AllocatedStateOffset		decimal(15,2),
	OriginalSocialSecurityOffset		decimal(15,2),
	AllocatedSocialSecurityOffset		decimal(15,2),
	OriginalWorkersCompOffset		decimal(15,2),
	AllocatedWorkersCompOffset		decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays				int,
	PartialFlag varchar(10),
	PEG							varchar(50),
	OffsetOrOverpayment		bit,
	StateDisabilityOffset	bit,
	SocialSecurityOffsetFlag bit,
	WorkersCompOffsetFlag bit,
	FinalAmount decimal(15,2),
	WeekStart datetime,
	WeekEnd datetime,
	DisabilityDayCount int,
	TotalNonPayableDays int,
	EarningsRecord bit,
	DisabilityDayCountStartOfPeriod int,
	FirstHalfOfYear bit,
	NeedToSplit bit

  )

insert into #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
select C.ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	OriginalBeginDate,
	OriginalEndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	OriginalGrossWeeklyBenefit,
	AllocatedGrossWeeklyBenefit,
	PositiveAllocatedGrossWeeklyBenefit,
	OriginalWeeklyOffset,
	AllocatedWeeklyOffset,
	OriginalStateOffset,
	AllocatedStateOffset,
	OriginalSocialSecurityOffset,
	AllocatedSocialSecurityOffset,
	OriginalWorkersCompOffset,
	AllocatedWorkersCompOffset,
	OriginalOverpaymentReduction,
	AllocatedOverpaymentReduction,
	OriginalCheckAmount,
	DaysInIndexWeek,
	CalendarDaysInIndexWeek,
	NonPayableDays,
	CalendarNonPayableDays,
	PartialFlag,
	PEG,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	convert(decimal(15,2),
	case
		when OffsetOrOverpayment = 0 and StateDisabilityOffset = 0 and SocialSecurityOffsetFlag = 0 and WorkersCompOffsetFlag = 0
			then AllocatedGrossWeeklyBenefit
		when OffsetOrOverpayment = 1
			then AllocatedWeeklyOffset + AllocatedOverpaymentReduction
		when StateDisabilityOffset = 1
			then AllocatedStateOffset
		when SocialSecurityOffsetFlag = 1
			then AllocatedSocialSecurityOffset
		when WorkersCompOffsetFlag = 1
			then AllocatedWorkersCompOffset
	end),
	WeekStart,
	WeekEnd,
	datediff(dd,CLI.DisabilityBeginDate, EndDate) + (select sum(isnull(NonPayableDays,0))
			from #WeeklySummaryValuesWithPEG C2
			where C.ClaimID = C2.ClaimID
	),
	(select sum(isnull(NonPayableDays,0))
			from #ClaimsWithAmountsSummarized C2
			where C.ClaimID = C2.ClaimID
	) as TotalNonPayableDays,
	case
		when OffsetOrOverpayment = 0 and StateDisabilityOffset = 0 and SocialSecurityOffsetFlag = 0 and WorkersCompOffsetFlag = 0
			then 1
		else
			0
	end,
	datediff(dd,CLI.DisabilityBeginDate, BeginDate) + (select sum(isnull(NonPayableDays,0))
			from #WeeklySummaryValuesWithPEG C2
			where C.ClaimID = C2.ClaimID
	),
	0,
	0

from #ClaimsWithAmountsPreSummarized C      
 Inner Join DataIOClaimantInfo_232 CLI          
  On  CLI.ClaimID = C.ClaimID          
  And CLI.mapJobID = @intJobID
 Inner Join DataIOIndividualAgreement_232 IA                          
  On C.ClaimID = IA.ClaimID    
  And IA.mapJobID = @intJobID
where (OffsetOrOverpayment = 0
	and StateDisabilityOffset = 0
	and SocialSecurityOffsetFlag = 0
	and WorkersCompOffsetFlag = 0)
and (exists (select *
			from #Divisions D
			where D.DivisionNumber = IA.DivisionID)
	or @DivisionNumberFilter = 0)



insert into #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
select C.ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	OriginalBeginDate,
	OriginalEndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	OriginalGrossWeeklyBenefit,
	AllocatedGrossWeeklyBenefit,
	PositiveAllocatedGrossWeeklyBenefit,
	OriginalWeeklyOffset,
	AllocatedWeeklyOffset,
	OriginalStateOffset,
	AllocatedStateOffset,
	OriginalSocialSecurityOffset,
	AllocatedSocialSecurityOffset,
	OriginalWorkersCompOffset,
	AllocatedWorkersCompOffset,
	OriginalOverpaymentReduction,
	AllocatedOverpaymentReduction,
	OriginalCheckAmount,
	DaysInIndexWeek,
	CalendarDaysInIndexWeek,
	NonPayableDays,
	CalendarNonPayableDays,
	PartialFlag,
	PEG,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	convert(decimal(15,2),
	case
		when OffsetOrOverpayment = 0 and StateDisabilityOffset = 0 and SocialSecurityOffsetFlag = 0 and WorkersCompOffsetFlag = 0
			then AllocatedGrossWeeklyBenefit
		when OffsetOrOverpayment = 1
			then AllocatedWeeklyOffset + AllocatedOverpaymentReduction
		when StateDisabilityOffset = 1
			then AllocatedStateOffset
		when SocialSecurityOffsetFlag = 1
			then AllocatedSocialSecurityOffset
		when WorkersCompOffsetFlag = 1
			then AllocatedWorkersCompOffset
	end),
	WeekStart,
	WeekEnd,
	datediff(dd,CLI.DisabilityBeginDate, EndDate) + (select sum(isnull(NonPayableDays,0))
			from #WeeklySummaryValuesWithPEG C2
			where C.ClaimID = C2.ClaimID
	),
	(select sum(isnull(NonPayableDays,0))
			from #ClaimsWithAmountsSummarized C2
			where C.ClaimID = C2.ClaimID
	) as TotalNonPayableDays,
	case
		when OffsetOrOverpayment = 0 and StateDisabilityOffset = 0 and SocialSecurityOffsetFlag = 0 and WorkersCompOffsetFlag = 0
			then 1
		else
			0
	end,
	datediff(dd,CLI.DisabilityBeginDate, BeginDate) + (select sum(isnull(NonPayableDays,0))
			from #WeeklySummaryValuesWithPEG C2
			where C.ClaimID = C2.ClaimID
	),
	0,
	0

from #ClaimsWithAmountsPreSummarized C      
 Inner Join DataIOClaimantInfo_232 CLI          
  On  CLI.ClaimID = C.ClaimID          
  And CLI.mapJobID = @intJobID
 Inner Join DataIOIndividualAgreement_232 IA                          
  On C.ClaimID = IA.ClaimID    
  And IA.mapJobID = @intJobID
where (OffsetOrOverpayment = 1
	or StateDisabilityOffset = 1
	or SocialSecurityOffsetFlag = 1
	or WorkersCompOffsetFlag = 1)
and (exists (select *
			from #Divisions D
			where D.DivisionNumber = IA.DivisionID)
	or @DivisionNumberFilter = 0)

update #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
set FirstHalfOfYear = 1
where 182 + TotalNonPayableDays >= DisabilityDayCount

update #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
set NeedToSplit = 1
where DisabilityDayCount > 182 + TotalNonPayableDays
and DisabilityDayCountStartOfPeriod <= 182 + TotalNonPayableDays
and EarningsRecord = 1

declare @NumberOfDaysInTimePeriod int = 7

if @SemiMonthly = 1
begin
	select @NumberOfDaysInTimePeriod = NumberOfDays
	from #Dates
	where DateID = 1
end

  create table #PreFinal
  (
	IdentityID	 int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	OffsetOrOverpayment		bit,
	StateDisabilityOffset	bit,
	SocialSecurityOffsetFlag bit,
	WorkersCompOffsetFlag bit,
	FinalAmount decimal(15,2),
	WeekStart datetime,
	WeekEnd datetime,
	EarningsRecord bit,
	FirstHalfOfYear bit

  )
insert into #PreFinal
select ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	convert(decimal(15,2),(convert(decimal(5,2),DisabilityDayCount) - 182.00) / convert(decimal(5,2),@NumberOfDaysInTimePeriod) * FinalAmount),
	WeekStart,
	WeekEnd,
	EarningsRecord,
	0
from #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
where NeedToSplit = 1

insert into #PreFinal
select ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	convert(decimal(15,2),(convert(decimal(5,2),@NumberOfDaysInTimePeriod) - (convert(decimal(5,2),DisabilityDayCount) - 182.00)) / convert(decimal(5,2),@NumberOfDaysInTimePeriod) * FinalAmount),
	WeekStart,
	WeekEnd,
	EarningsRecord,
	1
from #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
where NeedToSplit = 1
           
insert into #PreFinal
select ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	FinalAmount,
	WeekStart,
	WeekEnd,
	EarningsRecord,
	FirstHalfOfYear
from #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
where NeedToSplit = 0

  create table #Final
  (
	IdentityID	 int identity(100,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	OffsetOrOverpayment		bit,
	StateDisabilityOffset	bit,
	SocialSecurityOffsetFlag bit,
	WorkersCompOffsetFlag bit,
	FinalAmount decimal(15,2),
	WeekStart datetime,
	WeekEnd datetime,
	EarningsRecord bit,
	FirstHalfOfYear bit,
	EarningsCode varchar(50),
	SemiMonthlyIndicator bit

  )			

  insert into #Final
  select C.ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	FinalAmount,
	WeekStart,
	WeekEnd,
	EarningsRecord,
	FirstHalfOfYear,
	jdc.Field8,
	case
		when IA.PayGroupID is not null
			and IP.EligibilityGroupLabelCode in ('004','009','028','048')
				then 1
		else
			0
	end
  from #PreFinal C
   left Join DataIOIndividualAgreement_232 IA                      
	On C.ClaimID = IA.ClaimID                      
		And IA.mapJobID = @intJobID
		and IA.PayGroupID = '002'		
   Left Join DataIOIndividualPlan_232 IP          
  On IP.mapJobID = @intJobID          
  And IP.ClaimID = C.ClaimID        
                  
		left join dbo.mapJobDataConfig jdc
			on jdc.mapjobid = @intJobID
				and jdc.mapjobdataconfigdetailid = 2414
				and jdc.ActiveConfiguration = 1
				and (
						(
							isnull(jdc.Field5,'') = '1' -- Weeks 1-26
								and FirstHalfOfYear = 1
						)
						or
						(
							isnull(jdc.Field6,'') = '1' -- Weeks 27-52
								and FirstHalfOfYear = 0
						)
					)
				and ((jdc.field1 = '1' -- Earning
						and StateDisabilityOffset = 0 
						and SocialSecurityOffsetFlag = 0 
						and WorkersCompOffsetFlag = 0
						and IP.EligibilityGroupLabelCode = jdc.Field7 -- PEG

						)
					or (
						jdc.Field1 is null -- Earning
							and IP.EligibilityGroupLabelCode = jdc.Field7 -- PEG
							--and jdc.Field7 is null -- PEG
							and 
								(
									(
										jdc.Field2 = 1 -- WC Offset
											and WorkersCompOffsetFlag = 1
									)
								or (
									jdc.Field2 is null -- WC Offset
										and (
												(
													jdc.Field3 = '1' -- State Disability
														and StateDisabilityOffset = 1
												)
												or 
												(
													jdc.Field3 is null -- State Disability
														and jdc.Field4  = '1' -- social Security
														and SocialSecurityOffsetFlag = 1

												)
											)
										)
								)
						)
					)
	where isnull(IP.EligibilityGroupLabelCode,'') != '012'


  create table #FinalGrouped
  (
	IdentityID	 int identity(100,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	OffsetOrOverpayment		bit,
	StateDisabilityOffset	bit,
	SocialSecurityOffsetFlag bit,
	WorkersCompOffsetFlag bit,
	FinalAmount decimal(15,2),
	WeekStart datetime,
	WeekEnd datetime,
	EarningsRecord bit,
	EarningsCode varchar(50),
	SemiMonthlyIndicator bit

  )			

  insert into #FinalGrouped
  select ClaimID,
	ClaimPaymentID,
	min(BeginDate) as BeginDate,
	max(EndDate) as EndDate,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	convert(decimal(15,2),sum(FinalAmount)),
	WeekStart,
	WeekEnd,
	EarningsRecord,
	EarningsCode,
	SemiMonthlyIndicator
  from #Final F
  group by ClaimID,
	ClaimPaymentID,
	--BeginDate,
	--EndDate,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	SocialSecurityOffsetFlag,
	WorkersCompOffsetFlag,
	WeekStart,
	WeekEnd,
	EarningsRecord,
	EarningsCode,
	SemiMonthlyIndicator

			     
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
,Field3
,Field6
,Field7
,Field8
,Field12
,Field13
,Field14
,Field15
,Field16
,Field60)
      

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'DT',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 CP.SubscriberID,     -- KeyField1                  
 CAST(CP.ClaimID as Varchar) + '-' + isnull(EarningsCode,'') + '-' + convert(varchar(5),EarningsRecord) , -- KeyField2                  
 convert(varchar(10),GCWA.BeginDate,112) + '-' + convert(varchar(10),GCWA.EndDate,112),      -- KeyField3                   
 ltrim(rtrim(isnull(EID.EmployeeID,ICI.EmployeeID))),
 EarningsCode,
 GCWA.FinalAmount,
 case
	when EarningsRecord = 1
		then 'W_RATE'
	when  StateDisabilityOffset = 0 
			and SocialSecurityOffsetFlag = 0 
			and WorkersCompOffsetFlag = 0
		then 'W_RATE'
end,
case
	when EarningsRecord = 1
		then 0
	when  StateDisabilityOffset = 0 
			and SocialSecurityOffsetFlag = 0 
			and WorkersCompOffsetFlag = 0
		then 0
end,
replace(convert(varchar(25),GCWA.WeekEnd,111),'/','-'),
replace(convert(varchar(25),GCWA.WeekEnd,111),'/','-'),
ltrim(rtrim(ME.NameFirst)) + ' ' + ltrim(rtrim(ME.NameLast)),
isnull(jdc.Field2,ia.DivisionID),
isnull(jdc.Field3,isnull(pd.DivisionName,jdc2.Field3)),
SemiMonthlyIndicator
From DataIOClaimPayment_232 CP                        
 Inner Join DataIOClaim_232 C                        
  On CP.ClaimID = C.ClaimID                        
  And CP.SubscriberID = C.SubscriberID                        
  And CP.mapJobID = C.mapJobID                     
	Inner Join DataIOClaimStatus_232 CS  
		On		C.SubscriberID = CS.SubscriberID  
			and	C.ClaimID = CS.ClaimID  
			and	C.mapJobID = CS.mapJobID  
			and	C.mapDirectionFlag = CS.mapDirectionFlag  
	Inner Join carOCIClaimStatusMapping CSM
		On		Typecode = CS.ClaimStatusTypeCode
			And ReasonCode = CS.ClaimStatusReasonCode
  Inner Join DataIOIndividualAgreement_232 IA                      
   On C.SubscriberID = IA.SubscriberID                      
   And C.ClaimID = IA.ClaimID                      
   And C.mapJobID = IA.mapJobID    
   left join mapJobDataConfig jdc
	on jdc.ActiveConfiguration = 1
		and jdc.mapJobID = ia.mapJobID
		and jdc.mapJobDataConfigDetailID = 2415
		and ia.divisionid = jdc.Field1
	left join DataIOPolicyDivision_232 pd
		on cp.mapJobID = pd.mapJobID
			and ia.PolicyID = pd.PolicyID
			and ia.DivisionID = pd.DivisionID
	left join mapJobDataConfig jdc2
		on jdc2.ActiveConfiguration = 1
			and jdc2.mapjobid = ia.mapJobID
			and jdc2.mapJobDataConfigDetailID = 2415
			and ia.DivisionID = jdc2.Field2
 Inner Join DataIOMember_232 ME                        
  On CP.SubscriberID = ME.SubscriberID                        
  And CP.mapJobID = ME.mapJobID     
 Inner Join DataIOClaimantInfo_232 CLI          
  On CLI.SubscriberID = C.SubscriberID          
  And CLI.ClaimID = C.ClaimID          
  And CLI.mapJobID = C.mapJobID          
 Left Join DataIOFMLEmployee_232 Emp                                            
  On Emp.mapJobID = CLI.mapJobID                                            
  And EMP.TaxPayerID = C.SubscriberID               
 INNER JOIN DataIOClaimPaymentDetail_232 CPD                       
  ON CP.SubscriberID = CPD.SubscriberID                      
  AND CP.ClaimID = CPD.ClaimID                      
  AND CP.mapJobID = CPD.mapJobID        
Inner Join DataIOInsuredClaimInfo_232 ICI
 On C.ClaimID = ICI.ClaimID
 And C.mapJobID = ICI.mapJobID
 Inner Join #FinalGrouped GCWA    
  on GCWA.ClaimID = CP.ClaimID     
	and GCWA.ClaimPaymentID = CP.ClaimPaymentID     
 Left Join #tmpEmpID EID    
  on EID.EmployeeTaxPayerID = REPLACE(ME.SSN,'-','')                 

 Where CP.mapJobID = @intJobID          
 --AND CP.ServiceTypeCode in ('PYL')          
  And CPD.ComponentAmount <> 0                      
        

                     
                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
             
   
/******************************************************************                        
 Detail Mapping - Control Totals - No semi-monthly                       
*******************************************************************/                        
Set @varLogMsg = 'Control Totals - No semi-monthly'                        
                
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
,Field2)
      

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CT',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '1',     -- KeyField1                  
 'Week Start:',     -- KeyField2                  
 'Week Start:',     -- KeyField3
 'Week Start:'  ,
 ' ' + Convert( char(10),@EndExtractDate,101)

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CT',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '2',     -- KeyField1                  
 'Week End:',     -- KeyField2                  
 'Week End:',     -- KeyField3
 'Week End:'  ,
 ' ' + Convert( char(10),@EndExtractDate,101)

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CT',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '3',     -- KeyField1                  
 'BlankRow',     -- KeyField2                  
 'BlankRow',     -- KeyField3
 null,
 null


union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CT',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '4',     -- KeyField1                  
 'Workday Code',     -- KeyField2                  
 'Workday Code',     -- KeyField3
 'Workday Code|Amount Gross|Hours',
 null
		            

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CT',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '5',     -- KeyField1                  
 isnull(EarningsCode,''),	-- KeyField2              
 isnull(EarningsCode,''),	-- KeyField3              
 convert(char(15),isnull(EarningsCode,'')),
 replicate(' ',12 - len(convert(varchar(50),sum(FinalAmount)))) + convert(varchar(50),sum(FinalAmount))
from #FinalGrouped		
group by EarningsCode

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CT',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '6',     -- KeyField1                  
 'BlankRow',     -- KeyField2                  
 'BlankRow',     -- KeyField3
 convert(char(15),'Grand Total'),
 replicate(' ',12 - len(convert(varchar(50),sum(FinalAmount)))) + convert(varchar(50),sum(FinalAmount))
from #FinalGrouped		
where SemiMonthlyIndicator = 0


/******************************************************************                        
 Detail Mapping - Control Totals - semi-monthly                       
*******************************************************************/                        
Set @varLogMsg = 'Control Totals - semi-monthly'                        
                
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
,Field2)
      

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CTM',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '1',     -- KeyField1                  
 'Week Start:',     -- KeyField2                  
 'Week Start:',     -- KeyField3
 'Week Start:'  ,
 ' ' + Convert( char(10),@EndExtractDate,101)

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CTM',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '2',     -- KeyField1                  
 'Week End:',     -- KeyField2                  
 'Week End:',     -- KeyField3
 'Week End:'  ,
 ' ' + Convert( char(10),@EndExtractDate,101)

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CTM',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '3',     -- KeyField1                  
 'BlankRow',     -- KeyField2                  
 'BlankRow',     -- KeyField3
 null,
 null


union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CTM',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '4',     -- KeyField1                  
 'Workday Code',     -- KeyField2                  
 'Workday Code',     -- KeyField3
 'Workday Code|Amount Gross|Hours',
 null
		            

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CTM',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '5',     -- KeyField1                  
 isnull(EarningsCode,''),	-- KeyField2              
 isnull(EarningsCode,''),	-- KeyField3              
 convert(char(15),isnull(EarningsCode,'')),
 replicate(' ',12 - len(convert(varchar(50),sum(FinalAmount)))) + convert(varchar(50),sum(FinalAmount))
from #FinalGrouped		
where SemiMonthlyIndicator = 1
group by EarningsCode

union

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'CTM',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 '6',     -- KeyField1                  
 'BlankRow',     -- KeyField2                  
 'BlankRow',     -- KeyField3
 convert(char(15),'Grand Total'),
 replicate(' ',12 - len(convert(varchar(50),sum(FinalAmount)))) + convert(varchar(50),sum(FinalAmount))
from #FinalGrouped		
where SemiMonthlyIndicator = 1



drop table #Dates
drop table #TmpCLD
drop table #ClaimIDsWithTotalDays
drop table #ClaimsWithAmounts
drop table #ClaimsTotalsWithAmounts
drop table #tmpCLDPart2
drop table #WeeklySummaryValuesWithPEG
drop table #tmpCLDPart2NegativeItemsOutsidePositiveItemsDates
drop table #WeeklySummaryValues
drop table #ClaimsWithAmountsSummarized
drop table #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
drop table #ClaimsWithAmountsPreSummarized
drop table #PreFinal
drop table #Final    
drop table #Divisions    
drop table #TmpEmpIDDetails
drop table #TmpEmpID
drop table #FinalGrouped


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
