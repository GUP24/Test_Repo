Create Procedure stage.sp_TCS_JobLogic_KellyServices_Regular_Payroll                    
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
Purpose : This Proc will run job-specific logic for Kelly Services Regular Payroll                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 12/18/19                    
                        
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
declare @DivisionNumber varchar(255)   
                        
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

declare @BasRunDate datetime = dateadd(dd,-1,@runDate)
declare @PriorMonthBasRunDate datetime = dateadd(dd,-1,@runDate)
			            
select @BeginExtractDate = dateadd(dd,-12,convert(datetime,@runDate))
select @EndExtractDate = dateadd(dd,1,convert(datetime,@runDate))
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
	WorkersCompOffset	decimal(15,2),
	NoFaultOffset		decimal(15,2),
	PartialEarningsAdj	decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount	decimal(15,2),
	PartialFlag varchar(10),
	PayGroup varchar(50)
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
 WHEN COMPRef.ComponentCode in ('MISCAD')  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount
 END as GrossWeeklyBenefit,                                
 CASE --WeeklyOffSet                      
 WHEN COMPRef.ComponentCategoryCode='OFF' and COMPRef.ComponentCode not in ('PER','SIT') 
	AND not (COMPRef.ComponentCode in ('EO','SD','ESTSD','WCP','WCT','ESTWC','WC','AUTOLB','NOF')) and CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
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
 CASE   --Workers Comp Offset amount                                          
 WHEN COMPRef.ComponentCode in ('WCP','WCT','ESTWC','WC')   AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as WorkersCompOffset,                                
 CASE   --No Fault Offset amount                                          
 WHEN COMPRef.ComponentCode in ('AUTOLB','NOF')   AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as NoFaultOffset,                                
 CASE   --Partial Earnings Adjustment amount                                          
 WHEN COMPRef.ComponentCode in ('PER')   AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as PartialEarningsAdj,                                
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
	IA.PayGroupID
     
     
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
 AND CP.ServiceTypeCode in ('PYL')      
 and cp.reissuecode != 'Y'
 And CPD.ComponentAmount <> 0                  
 And CP.ExtractDate >= @LastBASRunDate
 AND CP.ExtractDate <= @BasRunDate
 and COMPRef.ComponentCode not in ( 'OVPR')
		And (   CSM.EventCode In ('OP','NT')
			 or (     CSM.EventCode   = 'CL'
				 And  Convert (Char(10),CS.BeginRowDate,112) > @LastBASRunDate))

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
  0 as WorkersCompOffset,
  0 as NoFaultOffset,
  0 as PartialEarningsAdj,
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
	IA.PayGroupID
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
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM','RIS')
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
  0 as WorkersCompOffset,
  0 as NoFaultOffset,
  0 as PartialEarningsAdj,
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
		when COMPRef.ComponentCode in ('PBB','RBB','PER')
			then 'Y'
	end as PartialFlag,
	IA.PayGroupID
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
	WorkersCompOffset	decimal(15,2),
	NoFaultOffset		decimal(15,2),
	PartialEarningsAdj	decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount	decimal(15,2),
	PartialFlag varchar(10),
	PayGroup varchar(50)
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
	WorkersCompOffset	decimal(15,2),
	NoFaultOffset		decimal(15,2),
	PartialEarningsAdj	decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount			decimal(15,2),
	TotalDays					int,
	TotalCalendarDays			int,
	DaysInIndexWeek				int,
	CalendarDaysInIndexWeek				int,
	NonPayableDays				int,
	CalendarNonPayableDays				int,
	PartialFlag varchar(10),
	PayGroup varchar(50)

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
	convert(decimal(15,2),sum(isnull(WorkersCompOffset,0))) as WorkersCompOffset,
	convert(decimal(15,2),sum(isnull(NoFaultOffset,0))) as NoFaultOffset,
	convert(decimal(15,2),sum(isnull(PartialEarningsAdj,0))) as PartialEarningsAdj,
	convert(decimal(15,2),sum(isnull(OverpaymentReduction,0))) as OverpaymentReduction,
	convert(decimal(15,2),max(isnull(PaymentAmount,0))) as PaymentAmount,
	convert(decimal(15,2),sum(isnull(CheckAmount,0))) as CheckAmount,
	max(PartialFlag) as PartialFlag,
	PayGroup

from #TmpCLD
group by ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	PayGroup
order by ClaimID, BeginDate asc

create table #Dates
(
	DateID			int identity(1,1),
	PayGroup		varchar(50),
	BeginDate		datetime,
	EndDate			datetime
)

declare @Index int = 1
declare @MaxInt int = 520
declare @BeginDate001 datetime
declare @EndDate001 datetime
declare @IndexBeginDate001 datetime
declare @IndexEndDate001 datetime

declare @BeginDate002 datetime
declare @EndDate002 datetime
declare @IndexBeginDate002 datetime
declare @IndexEndDate002 datetime

select @EndDate001 = dateadd(dd,9,convert(datetime,@runDate))
select @BeginDate001 = dateadd(dd,-13,convert(datetime,@EndDate001))

select @IndexBeginDate001 = @BeginDate001
select @IndexEndDate001 = @EndDate001

while (@Index <= @MaxInt)
begin
	insert into #Dates
	select '001',
		@IndexBeginDate001,
		@IndexEndDate001

	select @IndexBeginDate001 = dateadd(dd,-14,@IndexBeginDate001)
	select @IndexEndDate001 = dateadd(dd,-14,@IndexEndDate001)


	select @Index = @Index + 1
end

select @Index = 1

select @EndDate002 = dateadd(dd,2,convert(datetime,@runDate))
select @BeginDate002 = dateadd(dd,-13,convert(datetime,@EndDate002))

select @IndexBeginDate002 = @BeginDate002
select @IndexEndDate002 = @EndDate002


while (@Index <= @MaxInt)
begin
	insert into #Dates
	select '002',
		@IndexBeginDate002,
		@IndexEndDate002

	select @IndexBeginDate002 = dateadd(dd,-14,@IndexBeginDate002)
	select @IndexEndDate002 = dateadd(dd,-14,@IndexEndDate002)


	select @Index = @Index + 1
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from DataIOClaimPayment CP 
	inner join #tmpCLDPart2
		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
			and CP.ClaimID = #tmpCLDPart2.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on ((NonPayablePeriodBeginDate >= #Dates.BeginDate
					and NonPayablePeriodBeginDate <= #Dates.EndDate)
				or (NonPayablePeriodEndDate <= #Dates.EndDate
					and NonPayablePeriodEndDate >= #Dates.BeginDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from DataIOClaimPayment CP 
	inner join #tmpCLDPart2
		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
			and CP.ClaimID = #tmpCLDPart2.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on ((NonPayablePeriodBeginDate >= #Dates.BeginDate
					and NonPayablePeriodBeginDate <= #Dates.EndDate)
				or (NonPayablePeriodEndDate <= #Dates.EndDate
					and NonPayablePeriodEndDate >= #Dates.BeginDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from DataIOClaimPayment CP 
	inner join #tmpCLDPart2
		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
			and CP.ClaimID = #tmpCLDPart2.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on ((NonPayablePeriodBeginDate >= #Dates.BeginDate
					and NonPayablePeriodBeginDate <= #Dates.EndDate)
				or (NonPayablePeriodEndDate <= #Dates.EndDate
					and NonPayablePeriodEndDate >= #Dates.BeginDate)
				or (NonPayablePeriodEndDate < #Dates.BeginDate
					and NonPayablePeriodEndDate > #Dates.EndDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from DataIOClaimPayment CP 
	inner join #tmpCLDPart2
		on CP.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
			and CP.ClaimID = #tmpCLDPart2.ClaimID
			and NonPayablePeriodBeginDate is not null
			and NonPayablePeriodEndDate is not null
	inner join #Dates
		on ((NonPayablePeriodBeginDate >= #Dates.BeginDate
					and NonPayablePeriodBeginDate <= #Dates.EndDate)
				or (NonPayablePeriodEndDate <= #Dates.EndDate
					and NonPayablePeriodEndDate >= #Dates.BeginDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from #tmpCLDPart2
	inner join #Dates
		on ((#tmpCLDPart2.BeginDate >= #Dates.BeginDate
					and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
				or (#tmpCLDPart2.EndDate <= #Dates.EndDate
					and #tmpCLDPart2.EndDate >= #Dates.BeginDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
where ((#Dates.PayGroup = '001' and #tmpCLDPart2.BeginDate <= @BeginDate001)
			or (#Dates.PayGroup = '002' and #tmpCLDPart2.BeginDate <= @BeginDate002))
and #tmpCLDPart2.BeginDate >= #Dates.BeginDate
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from #tmpCLDPart2
	inner join #Dates
		on ((#tmpCLDPart2.BeginDate >= #Dates.BeginDate
					and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
				or (#tmpCLDPart2.EndDate <= #Dates.EndDate
					and #tmpCLDPart2.EndDate >= #Dates.BeginDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
where ((#Dates.PayGroup = '001' and #tmpCLDPart2.BeginDate <= @BeginDate001)
			or (#Dates.PayGroup = '002' and #tmpCLDPart2.BeginDate <= @BeginDate002))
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from #tmpCLDPart2
	inner join #Dates
		on ((#tmpCLDPart2.BeginDate >= #Dates.BeginDate
					and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
				or (#tmpCLDPart2.EndDate <= #Dates.EndDate
					and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
				or (#tmpCLDPart2.BeginDate < #Dates.BeginDate
					and #tmpCLDPart2.EndDate > #Dates.EndDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
where ((#Dates.PayGroup = '001' and #tmpCLDPart2.BeginDate <= @BeginDate001)
			or (#Dates.PayGroup = '002' and #tmpCLDPart2.BeginDate <= @BeginDate002))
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from #tmpCLDPart2
	inner join #Dates
		on ((#tmpCLDPart2.BeginDate >= #Dates.BeginDate
					and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
				or (#tmpCLDPart2.EndDate <= #Dates.EndDate
					and #tmpCLDPart2.EndDate >= #Dates.BeginDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
where ((#Dates.PayGroup = '001' and #tmpCLDPart2.BeginDate <= @BeginDate001)
			or (#Dates.PayGroup = '002' and #tmpCLDPart2.BeginDate <= @BeginDate002))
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from #tmpCLDPart2
	inner join #Dates
		on ((#tmpCLDPart2.BeginDate >= #Dates.BeginDate
					and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
				or (#tmpCLDPart2.EndDate <= #Dates.EndDate
					and #tmpCLDPart2.EndDate >= #Dates.BeginDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
where ((#Dates.PayGroup = '001' and #tmpCLDPart2.BeginDate >= @BeginDate001)
			or (#Dates.PayGroup = '002' and #tmpCLDPart2.BeginDate >= @BeginDate002))
and #tmpCLDPart2.BeginDate >= #Dates.BeginDate
and #tmpCLDPart2.BeginDate <= #Dates.EndDate
and #tmpCLDPart2.EndDate <= #Dates.EndDate
			and #tmpCLDPart2.NonPayablePeriodBeginDate is null
			and #tmpCLDPart2.NonPayablePeriodEndDate is null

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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #Dates.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from #tmpCLDPart2
	inner join #Dates
		on ((#tmpCLDPart2.BeginDate >= #Dates.BeginDate
					and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
				or (#tmpCLDPart2.EndDate <= #Dates.EndDate
					and #tmpCLDPart2.EndDate >= #Dates.BeginDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
where ((#Dates.PayGroup = '001' and #tmpCLDPart2.BeginDate >= @BeginDate001)
			or (#Dates.PayGroup = '002' and #tmpCLDPart2.BeginDate >= @BeginDate002))
and #tmpCLDPart2.BeginDate >= #Dates.BeginDate
and #tmpCLDPart2.BeginDate <= #Dates.EndDate
and #tmpCLDPart2.EndDate >= #Dates.EndDate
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from #tmpCLDPart2
	inner join #Dates
		on ((#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
					and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
				or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
					and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
where ((#Dates.PayGroup = '001' and #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginDate001)
			or (#Dates.PayGroup = '002' and #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginDate002))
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from #tmpCLDPart2
	inner join #Dates
		on ((#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
					and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
				or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
					and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
where ((#Dates.PayGroup = '001' and #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginDate001)
			or (#Dates.PayGroup = '002' and #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginDate002))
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from #tmpCLDPart2
	inner join #Dates
		on ((#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
					and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
				or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
					and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate)
				or (#tmpCLDPart2.NonPayablePeriodBeginDate < #Dates.BeginDate
					and #tmpCLDPart2.NonPayablePeriodEndDate > #Dates.EndDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
where ((#Dates.PayGroup = '001' and #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginDate001)
			or (#Dates.PayGroup = '002' and #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginDate002))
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
	WorkersCompOffset,
	NoFaultOffset,
	PartialEarningsAdj,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	#Dates.PayGroup
from #tmpCLDPart2
	inner join #Dates
		on ((#tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate
					and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate)
				or (#tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate
					and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate))
			and #tmpCLDPart2.PayGroup = #Dates.PayGroup
where ((#Dates.PayGroup = '001' and #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginDate001)
			or (#Dates.PayGroup = '002' and #tmpCLDPart2.NonPayablePeriodBeginDate < @BeginDate002))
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
			and nonPayableEmpty.ClaimPaymentID = nonPayablePop.ClaimPaymentID
			and nonPayableEmpty.PayGroup = nonPayablePop.PayGroup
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
			and nonPayableEmpty.PayGroup = nonPayablePop.PayGroup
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
			and nonPayableEmpty.PayGroup = nonPayablePop.PayGroup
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
			and nonPayableEmpty.PayGroup = nonPayablePop.PayGroup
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
				and #WeeklySummaryValues.PayGroup = v.PayGroup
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


alter table #WeeklySummaryValues
add FullTimePeriod bit 

update #WeeklySummaryValues
set FullTimePeriod = 0

update #WeeklySummaryValues
set FullTimePeriod = 1
from #Dates
where #WeeklySummaryValues.PaymentBeginDate = #Dates.BeginDate
and #WeeklySummaryValues.PaymentEndDate = #Dates.EndDate




  create table #ClaimIDsWithTotalDays
  (
	ClaimID		int,
	ClaimPaymentID int,
	WeeklySummaryID int,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	StateOffset		decimal(15,2),
	WorkersCompOffset	decimal(15,2),
	NoFaultOffset		decimal(15,2),
	PartialEarningsAdj	decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount decimal(15,2),
	TotalDays	int,
	TotalCalendarDays int,
	PayGroup varchar(50)
  )

  insert into #ClaimIDsWithTotalDays
  select ClaimID
	,ClaimPaymentID
	,WeeklySummaryID
	,GrossWeeklyBenefit
	,WeeklyOffset
	,StateOffset
	,WorkersCompOffset
	,NoFaultOffset
	,PartialEarningsAdj
	,OverpaymentReduction
	,PaymentAmount
	,CheckAmount
	,sum(DaysInIndexWeek)
	,sum(CalendarDaysInIndexWeek)
	,PayGroup
  from #WeeklySummaryValues
--  where FullTimePeriod = 0
  group by ClaimID
	,ClaimPaymentID
	,WeeklySummaryID
	,CheckAmount
	,GrossWeeklyBenefit
	,WeeklyOffset
	,StateOffset
	,WorkersCompOffset
	,NoFaultOffset
	,PartialEarningsAdj
	,OverpaymentReduction
	,PaymentAmount
	,PayGroup



  update #WeeklySummaryValues
  set TotalDays = #ClaimIDsWithTotalDays.TotalDays
	,TotalCalendarDays = #ClaimIDsWithTotalDays.TotalCalendarDays
  from #ClaimIDsWithTotalDays
  where #WeeklySummaryValues.ClaimID = #ClaimIDsWithTotalDays.ClaimID
  and #WeeklySummaryValues.ClaimPaymentID = #ClaimIDsWithTotalDays.ClaimPaymentID
  and #WeeklySummaryValues.WeeklySummaryID = #ClaimIDsWithTotalDays.WeeklySummaryID
  and #WeeklySummaryValues.PayGroup = #ClaimIDsWithTotalDays.PayGroup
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
	WorkersCompOffset	decimal(15,2),
	NoFaultOffset		decimal(15,2),
	PartialEarningsAdj	decimal(15,2),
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
	FullTimePeriod			bit,
	PayGroup varchar(50)

);       

--create table #ComponentPayeeDetails
--(
--	ClaimID			int,
--	BeginDate		datetime,
--	EndDate			datetime,
--	ComponentCode	varchar(6),
--	ComponentAmount	decimal(15,2)
--)    

--create table #ComponentPayeeDetailsByCategory
--(
--	ClaimID			int,
--	BeginDate		datetime,
--	EndDate			datetime,
--	ComponentCode	varchar(6),
--	ComponentAmount	decimal(15,2),
--	BenefitComponentAmount decimal(15,2),
--	OffsetComponentAmount decimal(15,2),
--	StateOffsetComponentAmount decimal(15,2)
--)   

--create table #ComponentPayeeDetailsByCategorySummary
--(
--	ClaimID			int,
--	BeginDate		datetime,
--	EndDate			datetime,
--	BenefitComponentAmount decimal(15,2),
--	OffsetComponentAmount decimal(15,2),
--	StateOffsetComponentAmount decimal(15,2)
--)    

--insert into #ComponentPayeeDetails
--select ClaimID,
--	BeginDate,
--	EndDate,
--	ComponentCode,
--	ComponentAmount
--from DataIOComponentPayee p
--where mapJobID = @intJobID
-- And ComponentAmount <> 0                  
-- and EndRowDate = (select max(EndRowDate)
--				from DataIOComponentPayee p2
--				where p.mapjobid = p2.mapjobid
--					and p.claimid = p2.claimid
--					and p.componentcode = p2.componentcode
--					and p.begindate = p2.begindate)



-- insert into #ComponentPayeeDetailsByCategory
-- select ClaimID,
--	cpd.BeginDate,
--	cpd.EndDate,
--	cpd.ComponentCode,
--	ComponentAmount,
--	case
--		when COMPRef.ComponentCategoryCode='BEN' or COMPRef.ComponentCode in ('PER','MISCAD')
--			then ComponentAmount
--		else
--			0
--	end,
--	case
--		when COMPRef.ComponentCategoryCode='OFF' and COMPRef.ComponentCode not in ('PER','SIT') 
--			AND not (COMPRef.ComponentCode in ('EO','SD','ESTSD'))
--				then ComponentAmount
--		else
--			0
--	end,
--	case
--		when COMPRef.ComponentCode in ('EO','SD','ESTSD') 
--			then ComponentAmount
--		else
--			0
--	end

-- from #ComponentPayeeDetails cpd
--      INNER JOIN basComponentRefTable COMPRef                          
--			ON cpd.ComponentCode = COMPRef.ComponentCode 
--				AND COMPRef.mapJobID = @intJobID


--insert into #ComponentPayeeDetailsByCategorySummary
--select ClaimID,
--	BeginDate,
--	EndDate,
--	convert(decimal(15,2),sum(BenefitComponentAmount)),
--	convert(decimal(15,2),sum(OffsetComponentAmount)),
--	convert(decimal(15,2),sum(StateOffsetComponentAmount))
--from #ComponentPayeeDetailsByCategory
--group by ClaimID,
--	BeginDate,
--	EndDate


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
		WorkersCompOffset,
		NoFaultOffset,
		PartialEarningsAdj,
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
			when #WeeklySummaryValues.PaymentBeginDate = #Dates.BeginDate
				and #WeeklySummaryValues.PaymentEndDate = #Dates.EndDate
					then 1
			else
				0
		end,
		#Dates.PayGroup

	from #WeeklySummaryValues
	inner join #Dates
		on #WeeklySummaryValues.PaymentBeginDate >= #Dates.BeginDate
			and #WeeklySummaryValues.PaymentEndDate <= #Dates.EndDate
			and #WeeklySummaryValues.PayGroup = #Dates.PayGroup
		inner join DataIOClaimPayment CP     
			on CP.mapJobID = @intJobID
				and CP.ClaimID = #WeeklySummaryValues.ClaimID
				and CP.ClaimPaymentID = #WeeklySummaryValues.ClaimPaymentID
		Inner Join DataIOInsuredClaimInfo ICI
		 On CP.ClaimID = ICI.ClaimID
		 And CP.mapJobID = ICI.mapJobID
		 Inner Join DataIOMember ME                        
		  On CP.SubscriberID = ME.SubscriberID                        
		  And CP.mapJobID = ME.mapJobID      
		 Left Join DataIOIndividualPlan IP          
		  On IP.mapJobID = CP.mapJobID          
		  And IP.ClaimID = CP.ClaimID                        
	    
	--update PEG
	--set BenefitComponentAmount = CPDCS.BenefitComponentAmount
	--from #WeeklySummaryValuesWithPEG PEG
	--	inner join #ComponentPayeeDetailsByCategorySummary CPDCS
	--		on PEG.ClaimID = CPDCS.ClaimID
	--			and PEG.PaymentBeginDate >= CPDCS.BeginDate
	--			and PEG.PaymentEndDate <= CPDCS.EndDate
	--			and CPDCS.BenefitComponentAmount != 0

	--update PEG
	--set OffsetComponentAmount = CPDCS.OffsetComponentAmount
	--from #WeeklySummaryValuesWithPEG PEG
	--	inner join #ComponentPayeeDetailsByCategorySummary CPDCS
	--		on PEG.ClaimID = CPDCS.ClaimID
	--			and PEG.PaymentBeginDate >= CPDCS.BeginDate
	--			and PEG.PaymentEndDate <= CPDCS.EndDate
	--			and CPDCS.OffsetComponentAmount != 0

	--update PEG
	--set StateOffsetComponentAmount = CPDCS.StateOffsetComponentAmount
	--from #WeeklySummaryValuesWithPEG PEG
	--	inner join #ComponentPayeeDetailsByCategorySummary CPDCS
	--		on PEG.ClaimID = CPDCS.ClaimID
	--			and PEG.PaymentBeginDate >= CPDCS.BeginDate
	--			and PEG.PaymentEndDate <= CPDCS.EndDate
	--			and CPDCS.StateOffsetComponentAmount != 0

	--alter table #WeeklySummaryValuesWithPEG
	--add TotalBenefitComponentAmount decimal(15,2),
	--	TotalOffsetComponentAmount decimal(15,2),
	--	TotalStateOffsetComponentAmount decimal(15,2)

	--update p
	--set TotalBenefitComponentAmount = isnull((select sum(p2.BenefitComponentAmount)
	--									from #WeeklySummaryValuesWithPEG p2
	--									where p.ClaimID = p2.ClaimID
	--									and p2.FullTimePeriod = 1),0)

	--from #WeeklySummaryValuesWithPEG p

	--update p
	--set TotalOffsetComponentAmount = isnull((select sum(p2.OffsetComponentAmount)
	--									from #WeeklySummaryValuesWithPEG p2
	--									where p.ClaimID = p2.ClaimID
	--									and p2.FullTimePeriod = 1),0)

	--from #WeeklySummaryValuesWithPEG p

	--update p
	--set TotalStateOffsetComponentAmount = isnull((select sum(p2.StateOffsetComponentAmount)
	--									from #WeeklySummaryValuesWithPEG p2
	--									where p.ClaimID = p2.ClaimID
	--									and p2.FullTimePeriod = 1),0)

	--from #WeeklySummaryValuesWithPEG p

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
	OriginalWorkersCompOffset	decimal(15,2),
	AllocatedWorkersCompOffset	decimal(15,2),
	OriginalNoFaultOffset		decimal(15,2),
	AllocatedNoFaultOffset		decimal(15,2),
	OriginalPartialEarningsAdj	decimal(15,2),
	AllocatedPartialEarningsAdj	decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalPaymentAmount		decimal(15,2),
	AllocatedPaymentAmount		decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	PEG							varchar(50),
	FullTimePeriod			bit,
	PayGroup varchar(50)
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
	OriginalWorkersCompOffset	decimal(15,2),
	AllocatedWorkersCompOffset	decimal(15,2),
	OriginalNoFaultOffset		decimal(15,2),
	AllocatedNoFaultOffset		decimal(15,2),
	OriginalPartialEarningsAdj	decimal(15,2),
	AllocatedPartialEarningsAdj	decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalPaymentAmount		decimal(15,2),
	AllocatedPaymentAmount		decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	PEG							varchar(50),
	FullTimePeriod			bit,
	PayGroup varchar(50)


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
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				CLD.GrossWeeklyBenefit
				) *  
				convert(decimal(8,6),
					convert(decimal(6,2),DaysInIndexWeek) / 
								convert(decimal(6,2),TotalDays)
					))
	end,
	CLD.WeeklyOffset,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				CLD.WeeklyOffset
				) *  
				convert(decimal(8,6),
					convert(decimal(6,2),DaysInIndexWeek) / 
								convert(decimal(6,2),TotalDays)
					))
	end,
	CLD.StateOffset,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				CLD.StateOffset
				) *  
				convert(decimal(8,6),
					convert(decimal(6,2),DaysInIndexWeek) / 
								convert(decimal(6,2),TotalDays)
					))
	end,
	CLD.WorkersCompOffset,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				CLD.WorkersCompOffset
				) *  
				convert(decimal(8,6),
					convert(decimal(6,2),DaysInIndexWeek) / 
								convert(decimal(6,2),TotalDays)
					))
	end,
	CLD.NoFaultOffset,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				CLD.NoFaultOffset
				) *  
				convert(decimal(8,6),
					convert(decimal(6,2),DaysInIndexWeek) / 
								convert(decimal(6,2),TotalDays)
					))
	end,
	CLD.PartialEarningsAdj,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				CLD.PartialEarningsAdj
				) *  
				convert(decimal(8,6),
					convert(decimal(6,2),DaysInIndexWeek) / 
								convert(decimal(6,2),TotalDays)
					))
	end,
	CLD.OverpaymentReduction,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				CLD.OverpaymentReduction
				) *  
				convert(decimal(8,6),
					convert(decimal(6,2),DaysInIndexWeek) / 
								convert(decimal(6,2),TotalDays)
					))
	end,
	CLD.PaymentAmount,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				CLD.PaymentAmount
				) *  
				convert(decimal(8,6),
					convert(decimal(6,2),DaysInIndexWeek) / 
								convert(decimal(6,2),TotalDays)
					))
	end,
	CLD.CheckAmount,
	CLD.DaysInIndexWeek,
	CLD.CalendarDaysInIndexWeek,
	CLD.NonPayableDays,
	CLD.CalendarNonPayableDays,
	PartialFlag,
	PEG,
	FullTimePeriod,
	#Dates.PayGroup
  From #WeeklySummaryValuesWithPEG CLD    
	inner join #Dates
		on CLD.PaymentBeginDate >= #Dates.BeginDate
			and CLD.PaymentEndDate <= #Dates.EndDate
			and CLD.PayGroup = #Dates.PayGroup
		left join DataIOSTDClaimCoverage stdClaimCov
			on stdClaimCov.mapJobID = @intJobID
				and stdClaimCov.ClaimID = CLD.ClaimID
				and stdClaimCov.EarningsFrequencyModeCode = 'BW'
  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate


update #ClaimsWithAmounts
set OriginalBeginDate = dateadd(dd,1,NonPayablePeriodEndDate),
	NonPayablePeriodBeginDate = null,
	NonPayablePeriodEndDate = null
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null
and OriginalBeginDate <= NonPayablePeriodBeginDate
and OriginalEndDate >= dateadd(dd,1,NonPayablePeriodEndDate)


--update notFullTime
--set OriginalGrossWeeklyBenefit = notFullTime.OriginalGrossWeeklyBenefit - fullTime.AllocatedGrossWeeklyBenefit + notFullTime.BenefitComponentAmount
--from #ClaimsWithAmounts fullTime
--	inner join #ClaimsWithAmounts notFullTime
--		on fullTime.ClaimID = notFullTime.ClaimID
--			and notFullTime.FullTimePeriod = 0
--			and notFullTime.OriginalGrossWeeklyBenefit != 0
--where fullTime.FullTimePeriod = 1
--and fullTime.OriginalGrossWeeklyBenefit != 0

--update notFullTime
--set OriginalWeeklyOffset = notFullTime.OriginalWeeklyOffset - fullTime.AllocatedWeeklyOffset + notFullTime.OffsetComponentAmount
--from #ClaimsWithAmounts fullTime
--	inner join #ClaimsWithAmounts notFullTime
--		on fullTime.ClaimID = notFullTime.ClaimID
--			and notFullTime.FullTimePeriod = 0
--			and notFullTime.OriginalWeeklyOffset != 0
--where fullTime.FullTimePeriod = 1
--and fullTime.OriginalWeeklyOffset != 0

--update notFullTime
--set OriginalStateOffset = notFullTime.OriginalStateOffset - fullTime.AllocatedStateOffset + notFullTime.StateOffsetComponentAmount
--from #ClaimsWithAmounts fullTime
--	inner join #ClaimsWithAmounts notFullTime
--		on fullTime.ClaimID = notFullTime.ClaimID
--			and notFullTime.FullTimePeriod = 0
--			and notFullTime.OriginalStateOffset != 0
--where fullTime.FullTimePeriod = 1
--and fullTime.OriginalStateOffset != 0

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
	OriginalWorkersCompOffset	decimal(15,2),
	AllocatedWorkersCompOffset	decimal(15,2),
	OriginalNoFaultOffset		decimal(15,2),
	AllocatedNoFaultOffset		decimal(15,2),
	OriginalPartialEarningsAdj	decimal(15,2),
	AllocatedPartialEarningsAdj	decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalPaymentAmount		decimal(15,2),
	AllocatedPaymentAmount		decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	PayGroup varchar(50)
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
	OriginalWorkersCompOffset,
	convert(decimal(15,2),sum(AllocatedWorkersCompOffset)) as AllocatedWorkersCompOffset,
	OriginalNoFaultOffset,
	convert(decimal(15,2),sum(AllocatedNoFaultOffset)) as AllocatedNoFaultOffset,
	OriginalPartialEarningsAdj,
	convert(decimal(15,2),sum(AllocatedPartialEarningsAdj)) as AllocatedPartialEarningsAdj,
	OriginalOverpaymentReduction,
	convert(decimal(15,2),sum(AllocatedOverpaymentReduction)) as AllocatedOverpaymentReduction,
	OriginalPaymentAmount,
	convert(decimal(15,2),sum(AllocatedPaymentAmount)) as AllocatedPaymentAmount,
	OriginalCheckAmount,
	PayGroup
  from #ClaimsWithAmounts
  group by ClaimID,
	ClaimPaymentID,
	WeeklySummaryID,
	OriginalGrossWeeklyBenefit,
	OriginalWeeklyOffset,
	OriginalStateOffset,
	OriginalOverpaymentReduction,
	OriginalWorkersCompOffset,
	OriginalNoFaultOffset,
	OriginalPartialEarningsAdj,
	OriginalPaymentAmount,
	OriginalCheckAmount,
	PayGroup

	
	update #ClaimsWithAmounts
	set AllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit + #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit - #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.PayGroup = #ClaimsTotalsWithAmounts.PayGroup
	and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.PayGroup = c2.PayGroup
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
					and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit != 0)

	update #ClaimsWithAmounts
	set AllocatedWeeklyOffset = #ClaimsWithAmounts.AllocatedWeeklyOffset + #ClaimsTotalsWithAmounts.OriginalWeeklyOffset - #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.PayGroup = #ClaimsTotalsWithAmounts.PayGroup
	and #ClaimsTotalsWithAmounts.OriginalWeeklyOffset != #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.PayGroup = c2.PayGroup
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalWeeklyOffset != #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
					and #ClaimsWithAmounts.AllocatedWeeklyOffset != 0)

	update #ClaimsWithAmounts
	set AllocatedStateOffset = #ClaimsWithAmounts.AllocatedStateOffset + #ClaimsTotalsWithAmounts.OriginalStateOffset - #ClaimsTotalsWithAmounts.AllocatedStateOffset
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.PayGroup = #ClaimsTotalsWithAmounts.PayGroup
	and #ClaimsTotalsWithAmounts.OriginalStateOffset != #ClaimsTotalsWithAmounts.AllocatedStateOffset
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.PayGroup = c2.PayGroup
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalStateOffset != #ClaimsTotalsWithAmounts.AllocatedStateOffset
					and #ClaimsWithAmounts.AllocatedStateOffset != 0)



	update #ClaimsWithAmounts
	set AllocatedWorkersCompOffset = #ClaimsWithAmounts.AllocatedWorkersCompOffset + #ClaimsTotalsWithAmounts.OriginalWorkersCompOffset - #ClaimsTotalsWithAmounts.AllocatedWorkersCompOffset
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.PayGroup = #ClaimsTotalsWithAmounts.PayGroup
	and #ClaimsTotalsWithAmounts.OriginalWorkersCompOffset != #ClaimsTotalsWithAmounts.AllocatedWorkersCompOffset
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.PayGroup = c2.PayGroup
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalWorkersCompOffset != #ClaimsTotalsWithAmounts.AllocatedWorkersCompOffset
					and #ClaimsWithAmounts.AllocatedWorkersCompOffset != 0)



	update #ClaimsWithAmounts
	set AllocatedNoFaultOffset = #ClaimsWithAmounts.AllocatedNoFaultOffset + #ClaimsTotalsWithAmounts.OriginalNoFaultOffset - #ClaimsTotalsWithAmounts.AllocatedNoFaultOffset
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.PayGroup = #ClaimsTotalsWithAmounts.PayGroup
	and #ClaimsTotalsWithAmounts.OriginalNoFaultOffset != #ClaimsTotalsWithAmounts.AllocatedNoFaultOffset
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.PayGroup = c2.PayGroup
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalNoFaultOffset != #ClaimsTotalsWithAmounts.AllocatedNoFaultOffset
					and #ClaimsWithAmounts.AllocatedNoFaultOffset != 0)


	update #ClaimsWithAmounts
	set AllocatedPartialEarningsAdj = #ClaimsWithAmounts.AllocatedPartialEarningsAdj + #ClaimsTotalsWithAmounts.OriginalPartialEarningsAdj - #ClaimsTotalsWithAmounts.AllocatedPartialEarningsAdj
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.PayGroup = #ClaimsTotalsWithAmounts.PayGroup
	and #ClaimsTotalsWithAmounts.OriginalPartialEarningsAdj != #ClaimsTotalsWithAmounts.AllocatedPartialEarningsAdj
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.PayGroup = c2.PayGroup
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalPartialEarningsAdj != #ClaimsTotalsWithAmounts.AllocatedPartialEarningsAdj
					and #ClaimsWithAmounts.AllocatedPartialEarningsAdj != 0)


	update #ClaimsWithAmounts
	set AllocatedOverpaymentReduction = #ClaimsWithAmounts.AllocatedOverpaymentReduction + #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction - #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.PayGroup = #ClaimsTotalsWithAmounts.PayGroup
	and #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction != #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.PayGroup = c2.PayGroup
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction != #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
					and #ClaimsWithAmounts.AllocatedOverpaymentReduction != 0)

	update #ClaimsWithAmounts
	set AllocatedPaymentAmount = #ClaimsWithAmounts.AllocatedPaymentAmount + #ClaimsTotalsWithAmounts.OriginalPaymentAmount - #ClaimsTotalsWithAmounts.AllocatedPaymentAmount
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.PayGroup = #ClaimsTotalsWithAmounts.PayGroup
	and #ClaimsTotalsWithAmounts.OriginalPaymentAmount != #ClaimsTotalsWithAmounts.AllocatedPaymentAmount
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.PayGroup = c2.PayGroup
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalPaymentAmount != #ClaimsTotalsWithAmounts.AllocatedPaymentAmount
					and #ClaimsWithAmounts.AllocatedPaymentAmount != 0)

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
	OriginalWorkersCompOffset	decimal(15,2),
	AllocatedWorkersCompOffset	decimal(15,2),
	OriginalNoFaultOffset		decimal(15,2),
	AllocatedNoFaultOffset		decimal(15,2),
	OriginalPartialEarningsAdj	decimal(15,2),
	AllocatedPartialEarningsAdj	decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalPaymentAmount		decimal(15,2),
	AllocatedPaymentAmount		decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	PEG							varchar(50),
	DateID						int,
	PayGroup varchar(50)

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
	max(OriginalWorkersCompOffset)		,
	sum(AllocatedWorkersCompOffset)		,
	max(OriginalNoFaultOffset)		,
	sum(AllocatedNoFaultOffset)		,
	max(OriginalPartialEarningsAdj)		,
	sum(AllocatedPartialEarningsAdj)		,
	max(OriginalOverpaymentReduction) ,
	sum(AllocatedOverpaymentReduction) ,
	max(OriginalPaymentAmount) ,
	sum(AllocatedPaymentAmount) ,
	max(OriginalCheckAmount) ,
	max(DaysInIndexWeek),
	max(CalendarDaysInIndexWeek),
	max(NonPayableDays),
	max(CalendarNonPayableDays),
	max(PartialFlag) as PartialFlag,
	max(PEG) as PEG,
	#Dates.DateID,
	#Dates.PayGroup
from #ClaimsWithAmounts
	inner join #Dates
		on #ClaimsWithAmounts.BeginDate >= #Dates.BeginDate
			and #ClaimsWithAmounts.EndDate <= #Dates.EndDate
			and #ClaimsWithAmounts.PayGroup = #Dates.PayGroup
group by ClaimID,
	ClaimPaymentID,
	#Dates.DateID,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate,
	#Dates.PayGroup

	update #ClaimsWithAmountsPreSummarized
	set AllocatedPaymentAmount = AllocatedGrossWeeklyBenefit + AllocatedWeeklyOffset + AllocatedWorkersCompOffset + AllocatedStateOffset + AllocatedNoFaultOffset + AllocatedOverpaymentReduction + AllocatedPartialEarningsAdj

  insert into #ClaimsWithAmountsSummarized
  select 	ClaimID,
	ClaimPaymentID ,
	BeginDate  ,      
	EndDate   ,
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
	max(OriginalWorkersCompOffset)		,
	max(AllocatedWorkersCompOffset)		,
	max(OriginalNoFaultOffset)		,
	max(AllocatedNoFaultOffset)		,
	max(OriginalPartialEarningsAdj)		,
	max(AllocatedPartialEarningsAdj)		,
	max(OriginalOverpaymentReduction) ,
	max(AllocatedOverpaymentReduction) ,
	max(OriginalPaymentAmount) ,
	max(AllocatedPaymentAmount) ,
	max(OriginalCheckAmount) ,
	max(DaysInIndexWeek),
	max(CalendarDaysInIndexWeek),
	max(NonPayableDays),
	max(CalendarNonPayableDays),
	max(PartialFlag) as PartialFlag,
	max(PEG) as PEG,
	FullTimePeriod,
	PayGroup
from #ClaimsWithAmounts
group by ClaimID,
	ClaimPaymentID,
	BeginDate  ,      
	EndDate   ,
	OriginalBeginDate  ,      
	OriginalEndDate   ,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate ,
	FullTimePeriod,
	PayGroup


update #ClaimsWithAmountsSummarized
set PositiveAllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit
from #ClaimsWithAmountsSummarized
	inner join #ClaimsWithAmounts
		on #ClaimsWithAmountsSummarized.ClaimID = #ClaimsWithAmounts.ClaimID
			and #ClaimsWithAmountsSummarized.ClaimPaymentID = #ClaimsWithAmounts.ClaimPaymentID
			and #ClaimsWithAmountsSummarized.BeginDate = #ClaimsWithAmounts.BeginDate
			and #ClaimsWithAmountsSummarized.EndDate = #ClaimsWithAmounts.EndDate
			and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit > 0


create table #NonPayableDates
(
	ClaimID	int,
	ClaimSummaryID int,
	BeginDate datetime,
	EndDate datetime,
	Sequence int
)


insert into #NonPayableDates
select STD.ClaimID,
	#ClaimsWithAmountsPreSummarized.IdentityID,
	case
		when #ClaimsWithAmountsPreSummarized.BeginDate >= CPD.BeginDate
			then #ClaimsWithAmountsPreSummarized.BeginDate
		else
			CPD.BeginDate
	end,
	case
		when #ClaimsWithAmountsPreSummarized.EndDate <= CPD.EndDate
			then #ClaimsWithAmountsPreSummarized.EndDate
		else
			CPD.EndDate
	end,
	row_number() over(partition by STD.ClaimID,#ClaimsWithAmountsPreSummarized.IdentityID order by CPD.BeginDate)
FROM DataIOSTDClaimCoverage STD
	inner join DataIOClaim C
		on STD.ClaimID = C.ClaimID
			and STD.mapJobID = C.mapJobID
	inner join DataIOClaimPayment CP
		on STD.ClaimID = CP.ClaimID
			and STD.mapJobID = CP.mapJobID
	INNER JOIN DataIOClaimStatus CS
		ON STD.ClaimID = CS.ClaimID
		AND STD.mapJobID = CS.mapJobID
		and DATEADD(dd, DATEDIFF(dd, 0, CS.BeginRowDate), 0) <= @BasRunDate
		and CS.EndRowDate >= @BasRunDate
		and CS.ClaimStatusTypeCode != 'MUERR'
  INNER JOIN DataIOClaimPaymentDetail CPD                   
   ON C.SubscriberID = CPD.SubscriberID                  
   AND C.ClaimID = CPD.ClaimID     
   and CP.ClaimPaymentID = CPD.ClaimPaymentID             
   AND C.mapJobID = CPD.mapJobID     
   and CPD.ComponentCode != 'EP'      
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode 
	AND CPD.mapJobID = COMPRef .mapJobID                       
	and COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  
	inner join #ClaimsWithAmountsPreSummarized
		on #ClaimsWithAmountsPreSummarized.ClaimID = cpd.ClaimID
			and #ClaimsWithAmountsPreSummarized.BeginDate <= cpd.BeginDate
			and #ClaimsWithAmountsPreSummarized.EndDate >= cpd.EndDate
WHERE STD.mapJobID = @intJobID 
	AND STD.mapErrorCode IS NULL
	and DATEADD(dd, DATEDIFF(dd, 0, STD.BeginRowDate), 0) <= @BasRunDate
	and std.EndRowDate >= @BasRunDate

create index ix_NonPayableDates on #NonPayableDates (ClaimID)


create table #NonPayableDatesSummary
(
	ClaimID	int,
	ClaimSummaryID int,
	BeginDate1 datetime,
	EndDate1 datetime,
	BeginDate2 datetime,
	EndDate2 datetime,
	Over2Records char(1)
)

insert into #NonPayableDatesSummary (ClaimID, ClaimSummaryID, BeginDate1, EndDate1)
select ClaimID,
	ClaimSummaryID,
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
and #NonPayableDates.ClaimSummaryID = #NonPayableDatesSummary.ClaimSummaryID
and #NonPayableDates.Sequence = 2

update #NonPayableDatesSummary
set Over2Records = 'Y'
from #NonPayableDates
where #NonPayableDates.ClaimID = #NonPayableDatesSummary.ClaimID
and #NonPayableDates.ClaimSummaryID = #NonPayableDatesSummary.ClaimSummaryID
and #NonPayableDates.Sequence > 2


	select mapRecordID,
		TaxpayerIdentifier,
		mapDataChangeDate,
		mapActionCode,
		OccupationCode,
		DepartmentCode,
		DivisionIdentifier,
		EmployeeIdentifier,
		CompanyCode,
		TaxpayerTypeCode,
		FTE
	into #Record8
	from dwMapRecord8 r8
	where r8.mapjobid = @intJobID
		and r8.mapDataChangeDate = (select max(r82.mapDataChangeDate)
									from dwMapRecord8 r82
									where r8.mapJobID = r82.mapJobID
									and r8.TaxpayerIdentifier = r82.TaxpayerIdentifier
									and r8.OccupationCode = r82.OccupationCode)

	select TaxpayerIdentifier,
		count(*) as RecordCount
	into #MultipleRecord8s
	from #Record8
	group by TaxpayerIdentifier
	having count(*) > 1

	select convert(bigint,mapRecordID) as mapRecordID,
		TaxPayerIdentifier
	into #Record8RecordsToRemove
	from #Record8
	where exists (select *
				from #MultipleRecord8s
				where #Record8.TaxPayerIDentifier = #MultipleRecord8s.TaxpayerIdentifier
					and isnull(#Record8.mapActionCode,'') = 'T')

	delete 
	from #Record8
	where exists (select *
				from #Record8RecordsToRemove
				where #Record8.mapRecordID = #Record8RecordsToRemove.mapRecordID)


	truncate table #MultipleRecord8s


	insert into #MultipleRecord8s
	select TaxpayerIdentifier,
	count(*) as RecordCount
	from #Record8
	group by TaxpayerIdentifier
	having count(*) > 1


	truncate table #Record8RecordsToRemove

	insert into #Record8RecordsToRemove
	select mapRecordID,
		TaxPayerIdentifier
	from #Record8 r8
	where exists (select *
				from #MultipleRecord8s
				where r8.TaxpayerIdentifier = #MultipleRecord8s.TaxpayerIdentifier
					and mapDataChangeDate = (select min(r82.mapDataChangeDate)
									from #Record8 r82
									where r8.TaxpayerIdentifier = r82.TaxpayerIdentifier))
							
	delete
	from #Record8
	where exists (select *
				from #Record8RecordsToRemove
				where #Record8.mapRecordID = #Record8RecordsToRemove.mapRecordID)



  create table #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
  (
	IdentityID	 int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	OriginalBeginDate  date,      
	OriginalEndDate   date,
	NonPayablePeriodBeginDate1	datetime,
	NonPayablePeriodEndDate1		datetime,
	NonPayablePeriodBeginDate2	datetime,
	NonPayablePeriodEndDate2		datetime,
	OriginalGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	PositiveAllocatedGrossWeeklyBenefit	decimal(15,2),
	OriginalWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	OriginalStateOffset		decimal(15,2),
	AllocatedStateOffset		decimal(15,2),
	OriginalWorkersCompOffset	decimal(15,2),
	AllocatedWorkersCompOffset	decimal(15,2),
	OriginalNoFaultOffset		decimal(15,2),
	AllocatedNoFaultOffset		decimal(15,2),
	OriginalPartialEarningsAdj	decimal(15,2),
	AllocatedPartialEarningsAdj	decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalPaymentAmount		decimal(15,2),
	AllocatedPaymentAmount		decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays				int,
	PartialFlag varchar(10),
	PEG							varchar(50),
	EEID	varchar(50),
	NameFirst			varchar(50),
	NameLast			varchar(50),
	Company			varchar(20),
	DeptID			varchar(50),
	EEType			varchar(20),
	FTE				varchar(50),
	CodeToPay varchar(50),
	PayGroup varchar(50)

  )

insert into #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
select #ClaimsWithAmountsPreSummarized.ClaimID,
	#ClaimsWithAmountsPreSummarized.ClaimPaymentID,
	BeginDate,
	EndDate,
	OriginalBeginDate,
	OriginalEndDate,
	#NonPayableDatesSummary.BeginDate1,
	#NonPayableDatesSummary.EndDate1,
	#NonPayableDatesSummary.BeginDate2,
	#NonPayableDatesSummary.EndDate2,
	OriginalGrossWeeklyBenefit,
	AllocatedGrossWeeklyBenefit,
	PositiveAllocatedGrossWeeklyBenefit,
	OriginalWeeklyOffset,
	AllocatedWeeklyOffset,
	OriginalStateOffset,
	AllocatedStateOffset,
	OriginalWorkersCompOffset,
	AllocatedWorkersCompOffset,
	OriginalNoFaultOffset,
	AllocatedNoFaultOffset,
	OriginalPartialEarningsAdj,
	AllocatedPartialEarningsAdj,
	OriginalOverpaymentReduction,
	AllocatedOverpaymentReduction,
	OriginalPaymentAmount,
	AllocatedPaymentAmount,
	OriginalCheckAmount,
	DaysInIndexWeek,
	CalendarDaysInIndexWeek,
	NonPayableDays,
	CalendarNonPayableDays,
	PartialFlag,
	PEG,
	r8.EmployeeIdentifier,
	ltrim(rtrim(me.NameFirst)),
	ltrim(rtrim(me.NameLast)),
	r8.CompanyCode,
	r8.DepartmentCode,
	r8.TaxpayerTypeCode,
	convert(int,convert(decimal(15,2),ltrim(rtrim(r8.FTE)))),
	case
		when BeginDate >= @BeginDate001 and EndDate <= @endDate001 and PayGroup = '001'
			then ''
		when BeginDate >= @BeginDate002 and EndDate <= @endDate002 and PayGroup = '002'
			then ''
		else 'Retro '
		end
		+
		case
		when PEG in (1,3,4)
			then 'Disability'
			else 'Supplemental'
		end,
		#ClaimsWithAmountsPreSummarized.PayGroup

from #ClaimsWithAmountsPreSummarized       
		inner join DataIOClaimPayment CP     
			on CP.mapJobID = @intJobID
				and CP.ClaimID = #ClaimsWithAmountsPreSummarized.ClaimID
				and CP.ClaimPaymentID = #ClaimsWithAmountsPreSummarized.ClaimPaymentID
	 Inner Join DataIOIndividualAgreement IA                          
	  on #ClaimsWithAmountsPreSummarized.ClaimID = IA.ClaimID                          
	  And IA.mapJobID = @intJobID
		Inner Join DataIOInsuredClaimInfo ICI
		 On CP.ClaimID = ICI.ClaimID
		 And CP.mapJobID = ICI.mapJobID
		 Inner Join DataIOMember ME                        
		  On CP.SubscriberID = ME.SubscriberID                        
		  And CP.mapJobID = ME.mapJobID      
		inner join #Record8 r8
			on replace(ME.SSN,'-','') = r8.TaxpayerIdentifier
				and r8.OccupationCode = 'Regular'

		inner join #Divisions D
		on D.DivisionNumber = r8.DivisionIdentifier                   
		--and D.DivisionNumber = convert(int,IA.DivisionID)
	left join #NonPayableDatesSummary
		on #ClaimsWithAmountsPreSummarized.ClaimID = #NonPayableDatesSummary.ClaimID
			and #ClaimsWithAmountsPreSummarized.IdentityID = #NonPayableDatesSummary.ClaimSummaryID



  create table #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGrouped
  (
	IdentityID	 int identity(1,1),
	DatesID		int,
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	NonPayablePeriodBeginDate1	datetime,
	NonPayablePeriodEndDate1		datetime,
	NonPayablePeriodBeginDate2	datetime,
	NonPayablePeriodEndDate2		datetime,
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	AllocatedStateOffset		decimal(15,2),
	AllocatedWorkersCompOffset	decimal(15,2),
	AllocatedNoFaultOffset		decimal(15,2),
	AllocatedPartialEarningsAdj	decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	AllocatedPaymentAmount		decimal(15,2),
	PartialFlag varchar(10),
	PEG							varchar(50),
	EEID	varchar(50),
	NameFirst			varchar(50),
	NameLast			varchar(50),
	Company			varchar(20),
	DeptID			varchar(50),
	EEType			varchar(20),
	FTE				varchar(50),
	CodeToPay varchar(50),
	PayGroup varchar(50)

  )

  insert into #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGrouped
  select #Dates.DateID,
	ClaimID,
	ClaimPaymentID,
	min(#ClaimsWithAmountsSummarizedWithNumberOfDayCounts.BeginDate) as BeginDate,
	max(#ClaimsWithAmountsSummarizedWithNumberOfDayCounts.EndDate) as EndDate,
	max(NonPayablePeriodBeginDate1) as NonPayablePeriodBeginDate1,
	max(NonPayablePeriodEndDate1) as NonPayablePeriodEndDate1,
	max(NonPayablePeriodBeginDate2) as NonPayablePeriodBeginDate2,
	max(NonPayablePeriodEndDate2) as NonPayablePeriodEndDate2,
	sum(AllocatedGrossWeeklyBenefit) as AllocatedGrossWeeklyBenefit,
	sum(AllocatedWeeklyOffset) as AllocatedWeeklyOffset,
	sum(AllocatedStateOffset) as AllocatedStateOffset,
	sum(AllocatedWorkersCompOffset) as AllocatedWorkersCompOffset,
	sum(AllocatedNoFaultOffset) as AllocatedNoFaultOffset,
	sum(AllocatedPartialEarningsAdj) as AllocatedPartialEarningsAdj,
	sum(AllocatedOverpaymentReduction) as AllocatedOverpaymentReduction,
	sum(AllocatedPaymentAmount) as AllocatedPaymentAmount,
	PartialFlag,
	PEG,
	EEID,
	NameFirst,
	NameLast,
	Company,
	DeptID,
	EEType,
	FTE,
	CodeToPay,
	#ClaimsWithAmountsSummarizedWithNumberOfDayCounts.PayGroup
  from #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
	inner join #Dates
		on #ClaimsWithAmountsSummarizedWithNumberOfDayCounts.BeginDate >= #Dates.BeginDate
			and #ClaimsWithAmountsSummarizedWithNumberOfDayCounts.EndDate <= #Dates.EndDate
			and #ClaimsWithAmountsSummarizedWithNumberOfDayCounts.PayGroup = #Dates.PayGroup
  group by #Dates.DateID,
	ClaimID,
	ClaimPaymentID,
	PartialFlag,
	PEG,
	EEID,
	NameFirst,
	NameLast,
	Company,
	DeptID,
	EEType,
	FTE,
	CodeToPay,
	#ClaimsWithAmountsSummarizedWithNumberOfDayCounts.PayGroup


  create table #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplit
  (
	IdentityID	 int identity(1,1),
	DatesID		int,
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	NonPayablePeriodBeginDate1	datetime,
	NonPayablePeriodEndDate1		datetime,
	NonPayablePeriodBeginDate2	datetime,
	NonPayablePeriodEndDate2		datetime,
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefitDisability	decimal(15,2),
	AllocatedGrossWeeklyBenefitSupplemental	decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffsetDisability		decimal(15,2),
	AllocatedWeeklyOffsetSupplemental		decimal(15,2),
	AllocatedStateOffset		decimal(15,2),
	AllocatedStateOffsetDisability		decimal(15,2),
	AllocatedStateOffsetSupplemental		decimal(15,2),
	AllocatedWorkersCompOffset	decimal(15,2),
	AllocatedWorkersCompOffsetDisability	decimal(15,2),
	AllocatedWorkersCompOffsetSupplemental	decimal(15,2),
	AllocatedNoFaultOffset		decimal(15,2),
	AllocatedNoFaultOffsetDisability		decimal(15,2),
	AllocatedNoFaultOffsetSupplemental		decimal(15,2),
	AllocatedPartialEarningsAdj	decimal(15,2),
	AllocatedPartialEarningsAdjDisability	decimal(15,2),
	AllocatedPartialEarningsAdjSupplemental	decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReductionDisability decimal(15,2),
	AllocatedOverpaymentReductionSupplemental decimal(15,2),
	AllocatedPaymentAmount		decimal(15,2),
	AllocatedPaymentAmountDisability decimal(15,2),
	AllocatedPaymentAmountSupplemental decimal(15,2),
	PartialFlag varchar(10),
	PEG							varchar(50),
	EEID	varchar(50),
	NameFirst			varchar(50),
	NameLast			varchar(50),
	Company			varchar(20),
	DeptID			varchar(50),
	EEType			varchar(20),
	FTE				varchar(50),
	CodeToPay varchar(50),
	PayGroup varchar(50)

  )

  insert into #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplit
  select DatesID,
	ClaimID,
	ClaimPaymentID,
	BeginDate,      
	EndDate,
	NonPayablePeriodBeginDate1,
	NonPayablePeriodEndDate1,
	NonPayablePeriodBeginDate2,
	NonPayablePeriodEndDate2,
	AllocatedGrossWeeklyBenefit,
	AllocatedGrossWeeklyBenefit * .60,
	AllocatedGrossWeeklyBenefit * .40,
	AllocatedWeeklyOffset,
	AllocatedWeeklyOffset * .60,
	AllocatedWeeklyOffset * .40,
	AllocatedStateOffset,
	AllocatedStateOffset * .60,
	AllocatedStateOffset * .40,
	AllocatedWorkersCompOffset,
	AllocatedWorkersCompOffset * .60,
	AllocatedWorkersCompOffset * .40,
	AllocatedNoFaultOffset,
	AllocatedNoFaultOffset * .60,
	AllocatedNoFaultOffset * .40,
	AllocatedPartialEarningsAdj,
	AllocatedPartialEarningsAdj * .60,
	AllocatedPartialEarningsAdj * .40,
	AllocatedOverpaymentReduction,
	AllocatedOverpaymentReduction * .60,
	AllocatedOverpaymentReduction * .40,
	AllocatedPaymentAmount,
	AllocatedPaymentAmount * .60,
	AllocatedPaymentAmount * .40,
	PartialFlag,
	PEG,
	EEID,
	NameFirst,
	NameLast,
	Company,
	DeptID,
	EEType,
	FTE,
	CodeToPay,
	PayGroup
from #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGrouped
where PEG in (2,5)
        

  create table #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplitCheck
  (
	IdentityID	 int identity(1,1),
	DatesID		int,
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	NonPayablePeriodBeginDate1	datetime,
	NonPayablePeriodEndDate1		datetime,
	NonPayablePeriodBeginDate2	datetime,
	NonPayablePeriodEndDate2		datetime,
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefitDisability	decimal(15,2),
	AllocatedGrossWeeklyBenefitSupplemental	decimal(15,2),
	AllocatedGrossWeeklyBenefitDisabilityPlusSupplemental	decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffsetDisability		decimal(15,2),
	AllocatedWeeklyOffsetSupplemental		decimal(15,2),
	AllocatedWeeklyOffsetDisabilityPlusSupplemental		decimal(15,2),
	AllocatedStateOffset		decimal(15,2),
	AllocatedStateOffsetDisability		decimal(15,2),
	AllocatedStateOffsetSupplemental		decimal(15,2),
	AllocatedStateOffsetDisabilityPlusSupplemental		decimal(15,2),
	AllocatedWorkersCompOffset	decimal(15,2),
	AllocatedWorkersCompOffsetDisability	decimal(15,2),
	AllocatedWorkersCompOffsetSupplemental	decimal(15,2),
	AllocatedWorkersCompOffsetDisabilityPlusSupplemental	decimal(15,2),
	AllocatedNoFaultOffset		decimal(15,2),
	AllocatedNoFaultOffsetDisability		decimal(15,2),
	AllocatedNoFaultOffsetSupplemental		decimal(15,2),
	AllocatedNoFaultOffsetDisabilityPlusSupplemental		decimal(15,2),
	AllocatedPartialEarningsAdj	decimal(15,2),
	AllocatedPartialEarningsAdjDisability	decimal(15,2),
	AllocatedPartialEarningsAdjSupplemental	decimal(15,2),
	AllocatedPartialEarningsAdjDisabilityPlusSupplemental	decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReductionDisability decimal(15,2),
	AllocatedOverpaymentReductionSupplemental decimal(15,2),
	AllocatedOverpaymentReductionDisabilityPlusSupplemental decimal(15,2),
	AllocatedPaymentAmount		decimal(15,2),
	AllocatedPaymentAmountDisability decimal(15,2),
	AllocatedPaymentAmountSupplemental decimal(15,2),
	AllocatedPaymentAmountDisabilityPlusSupplemental decimal(15,2),
	PartialFlag varchar(10),
	PEG							varchar(50),
	EEID	varchar(50),
	NameFirst			varchar(50),
	NameLast			varchar(50),
	Company			varchar(20),
	DeptID			varchar(50),
	EEType			varchar(20),
	FTE				varchar(50),
	CodeToPay varchar(50),
	PayGroup varchar(50)

  )
		

  insert into #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplitCheck
  select DatesID,
	ClaimID,
	ClaimPaymentID,
	BeginDate,      
	EndDate,
	NonPayablePeriodBeginDate1,
	NonPayablePeriodEndDate1,
	NonPayablePeriodBeginDate2,
	NonPayablePeriodEndDate2,
	AllocatedGrossWeeklyBenefit,
	AllocatedGrossWeeklyBenefitDisability,
	AllocatedGrossWeeklyBenefitSupplemental,
	AllocatedGrossWeeklyBenefitDisability + AllocatedGrossWeeklyBenefitSupplemental,
	AllocatedWeeklyOffset,
	AllocatedWeeklyOffsetDisability,
	AllocatedWeeklyOffsetSupplemental,
	AllocatedWeeklyOffsetDisability + AllocatedWeeklyOffsetSupplemental,
	AllocatedStateOffset,
	AllocatedStateOffsetDisability,
	AllocatedStateOffsetSupplemental,
	AllocatedStateOffsetDisability + AllocatedStateOffsetSupplemental,
	AllocatedWorkersCompOffset,
	AllocatedWorkersCompOffsetDisability,
	AllocatedWorkersCompOffsetSupplemental,
	AllocatedWorkersCompOffsetDisability + AllocatedWorkersCompOffsetSupplemental,
	AllocatedNoFaultOffset,
	AllocatedNoFaultOffsetDisability,
	AllocatedNoFaultOffsetSupplemental,
	AllocatedNoFaultOffsetDisability + AllocatedNoFaultOffsetSupplemental,
	AllocatedPartialEarningsAdj,
	AllocatedPartialEarningsAdjDisability,
	AllocatedPartialEarningsAdjSupplemental,
	AllocatedPartialEarningsAdjDisability + AllocatedPartialEarningsAdjSupplemental,
	AllocatedOverpaymentReduction,
	AllocatedOverpaymentReductionDisability,
	AllocatedOverpaymentReductionSupplemental,
	AllocatedOverpaymentReductionDisability + AllocatedOverpaymentReductionSupplemental,
	AllocatedPaymentAmount,
	AllocatedPaymentAmountDisability,
	AllocatedPaymentAmountSupplemental,
	AllocatedPaymentAmountDisability + AllocatedPaymentAmountSupplemental,
	PartialFlag,
	PEG,
	EEID,
	NameFirst,
	NameLast,
	Company,
	DeptID,
	EEType,
	FTE,
	CodeToPay,
	PayGroup
from #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplit

update #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplitCheck
set AllocatedPaymentAmountDisability = AllocatedPaymentAmountDisability 
	+ (AllocatedPaymentAmount - AllocatedPaymentAmountDisabilityPlusSupplemental),
	AllocatedGrossWeeklyBenefitDisability = AllocatedGrossWeeklyBenefitDisability
	+ (AllocatedGrossWeeklyBenefit - AllocatedGrossWeeklyBenefitDisabilityPlusSupplemental),
	AllocatedNoFaultOffsetDisability = AllocatedNoFaultOffsetDisability
	+ (AllocatedNoFaultOffset - AllocatedNoFaultOffsetDisabilityPlusSupplemental),
	AllocatedOverpaymentReductionDisability = AllocatedOverpaymentReductionDisability
	+ (AllocatedOverpaymentReduction - AllocatedOverpaymentReductionDisabilityPlusSupplemental),
	AllocatedPartialEarningsAdjDisability = AllocatedPartialEarningsAdjDisability
	+ (AllocatedPartialEarningsAdj - AllocatedPartialEarningsAdjDisabilityPlusSupplemental),
	AllocatedStateOffsetDisability = AllocatedStateOffsetDisability
	+ (AllocatedStateOffset - AllocatedStateOffsetDisabilityPlusSupplemental),
	AllocatedWeeklyOffsetDisability = AllocatedWeeklyOffsetDisability
	+ (AllocatedWeeklyOffset - AllocatedWeeklyOffsetDisabilityPlusSupplemental),
	AllocatedWorkersCompOffsetDisability = AllocatedWorkersCompOffsetDisability
	+ (AllocatedWorkersCompOffset - AllocatedWorkersCompOffsetDisabilityPlusSupplemental)
     
	 

  create table #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplitFinal
  (
	IdentityID	 int identity(1,1),
	DatesID		int,
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	NonPayablePeriodBeginDate1	datetime,
	NonPayablePeriodEndDate1		datetime,
	NonPayablePeriodBeginDate2	datetime,
	NonPayablePeriodEndDate2		datetime,
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	AllocatedStateOffset		decimal(15,2),
	AllocatedWorkersCompOffset	decimal(15,2),
	AllocatedNoFaultOffset		decimal(15,2),
	AllocatedPartialEarningsAdj	decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	AllocatedPaymentAmount		decimal(15,2),
	SplitType varchar(50),
	PartialFlag varchar(10),
	PEG							varchar(50),
	EEID	varchar(50),
	NameFirst			varchar(50),
	NameLast			varchar(50),
	Company			varchar(20),
	DeptID			varchar(50),
	EEType			varchar(20),
	FTE				varchar(50),
	CodeToPay varchar(50),
	PayGroup varchar(50)

  )	 
	   	
	insert into #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplitFinal
  select DatesID,
	ClaimID,
	ClaimPaymentID,
	BeginDate,      
	EndDate,
	NonPayablePeriodBeginDate1,
	NonPayablePeriodEndDate1,
	NonPayablePeriodBeginDate2,
	NonPayablePeriodEndDate2,
	AllocatedGrossWeeklyBenefitDisability as AllocatedGrossWeeklyBenefit,
	AllocatedWeeklyOffsetDisability as AllocatedWeeklyOffset,
	AllocatedStateOffsetDisability as AllocatedStateOffset,
	AllocatedWorkersCompOffsetDisability as AllocatedWorkersCompOffset,
	AllocatedNoFaultOffsetDisability as AllocatedNoFaultOffset,
	AllocatedPartialEarningsAdjDisability as AllocatedPartialEarningsAdj,
	AllocatedOverpaymentReductionDisability as AllocatedOverpaymentReduction,
	AllocatedPaymentAmountDisability as AllocatedPaymentAmount,
	'Disability',
	PartialFlag,
	PEG,
	EEID,
	NameFirst,
	NameLast,
	Company,
	DeptID,
	EEType,
	FTE,
	replace(CodeToPay,'Supplemental','Disability'),
	PayGroup
from #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplitCheck		

union

  select DatesID,
	ClaimID,
	ClaimPaymentID,
	BeginDate,      
	EndDate,
	NonPayablePeriodBeginDate1,
	NonPayablePeriodEndDate1,
	NonPayablePeriodBeginDate2,
	NonPayablePeriodEndDate2,
	AllocatedGrossWeeklyBenefitSupplemental as AllocatedGrossWeeklyBenefit,
	AllocatedWeeklyOffsetSupplemental as AllocatedWeeklyOffset,
	AllocatedStateOffsetSupplemental as AllocatedStateOffset,
	AllocatedWorkersCompOffsetSupplemental as AllocatedWorkersCompOffset,
	AllocatedNoFaultOffsetSupplemental as AllocatedNoFaultOffset,
	AllocatedPartialEarningsAdjSupplemental as AllocatedPartialEarningsAdj,
	AllocatedOverpaymentReductionSupplemental as AllocatedOverpaymentReduction,
	AllocatedPaymentAmountSupplemental as AllocatedPaymentAmount,
	'Supplemental',
	PartialFlag,
	PEG,
	EEID,
	NameFirst,
	NameLast,
	Company,
	DeptID,
	EEType,
	FTE,
	CodeToPay,
	PayGroup
from #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplitCheck				
	
 insert into #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplitFinal
  select DatesID,
	ClaimID,
	ClaimPaymentID,
	BeginDate,      
	EndDate,
	NonPayablePeriodBeginDate1,
	NonPayablePeriodEndDate1,
	NonPayablePeriodBeginDate2,
	NonPayablePeriodEndDate2,
	AllocatedGrossWeeklyBenefit,
	AllocatedWeeklyOffset,
	AllocatedStateOffset,
	AllocatedWorkersCompOffset,
	AllocatedNoFaultOffset,
	AllocatedPartialEarningsAdj,
	AllocatedOverpaymentReduction,
	AllocatedPaymentAmount,
	'Disability',
	PartialFlag,
	PEG,
	EEID,
	NameFirst,
	NameLast,
	Company,
	DeptID,
	EEType,
	FTE,
	CodeToPay,
	PayGroup
from #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGrouped	
where PEG in (1,3,4)
	
		   
/******************************************************************                        
Header Record Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Header Record Mapping'                         
                        
Select @key = 'HD'                        
                        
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
 Field2)                        
Select Distinct                        
 @intJobID,                  -- mapJobID                        
 @intJobRunLogID,                -- mapJobRunLogID                        
 0,                    -- mapDirectionFlag                        
 @intSystemID,                 -- mapSystemID                        
 @intClientID,                 -- mapClientID                        
 'HD',                   -- mapRecordType                        
 NULL,                   -- mapActionCode                        
 NULL,                   -- mapErrorCode                        
 @key,                   -- KeyField1                        
 @key,                   -- KeyField2                        
 @key,                   -- KeyField3                        
 'Regular Staff - Payroll  File for Advice to Pay Service',                   -- Field1              
 convert(char(8),@RunDate,101)             -- Field2              

                        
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
,Field27)                        
      

Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'DT',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 NULL,               -- mapErrorCode                
 convert(varchar(20),CP.SubscriberID) + '~' + GCWA.SplitType,     -- KeyField1                  
 CAST(CP.ClaimID as Varchar) , -- KeyField2                  
 convert(varchar(10),GCWA.BeginDate,112) + '-' + convert(varchar(10),GCWA.EndDate,112),      -- KeyField3                   
 ltrim(rtrim(isnull(GCWA.EEID,ICI.EmployeeID))),
 GCWA.NameFirst,
 GCWA.NameLast,
 GCWA.Company,
 GCWA.DeptID,
 GCWA.EEType,
 GCWA.FTE,
 case
	when GCWA.PEG in ( '001','003','004')
		then 'N'
	when GCWA.PEG in ( '002','005')
		then 'Y'
 end,
 convert(decimal(15,2),stdClaimCov.PlanEarningsAmount),
 isnull(PartialFlag,'N'),
 convert(varchar(10),CLI.DisabilityBeginDate,101) as DisabilityDate,
 convert(varchar(10),CLI.DisabilityCertifyEndDate,101) as ApprovedThroughDate,
 convert(varchar(10),GCWA.BeginDate,101),
 convert(varchar(10),GCWA.EndDate,101),
 convert(varchar(10),GCWA.NonPayablePeriodBeginDate1,101),
 convert(varchar(10),GCWA.NonPayablePeriodEndDate1,101),
 convert(varchar(10),GCWA.NonPayablePeriodBeginDate2,101),
 convert(varchar(10),GCWA.NonPayablePeriodEndDate2,101),
 CodeToPay,
 GCWA.AllocatedGrossWeeklyBenefit,
 GCWA.AllocatedStateOffset,
 GCWA.AllocatedWorkersCompOffset,
 GCWA.AllocatedNoFaultOffset,
 GCWA.AllocatedOverpaymentReduction,
 GCWA.AllocatedWeeklyOffset,
 GCWA.AllocatedPartialEarningsAdj,
 GCWA.AllocatedPaymentAmount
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
 Inner Join DataIOIndividualAgreement IA                          
  On C.SubscriberID = IA.SubscriberID                          
  And C.ClaimID = IA.ClaimID                          
  And C.mapJobID = IA.mapJobID          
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
 Inner Join #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplitFinal GCWA    
  on GCWA.ClaimID = CP.ClaimID     
	and GCWA.ClaimPaymentID = CP.ClaimPaymentID     
	and GCWA.AllocatedPaymentAmount != 0  
	inner join #Dates
		on (GCWA.BeginDate >= #Dates.BeginDate
				and GCWA.EndDate <= #Dates.EndDate)
			and GCWA.PayGroup = #Dates.PayGroup
 Left Join DataIOIndividualPlan IP          
  On IP.mapJobID = C.mapJobID          
  And IP.ClaimID = C.ClaimID                        
		left join DataIOSTDClaimCoverage stdClaimCov
			on stdClaimCov.mapJobID = CP.mapJobID
				and stdClaimCov.ClaimID = CP.ClaimID
				and stdClaimCov.EarningsFrequencyModeCode = 'BW'


 Where CP.mapJobID = @intJobID          
 AND CP.ServiceTypeCode in ('PYL')          
  And CPD.ComponentAmount <> 0                      
        

                     
                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
             
			 
                  
/******************************************************************                          
  Trailer Record Mapping                          
*******************************************************************/                          
Set @varLogMsg = 'Trailer Record Mapping'                                        
Select @key = 'T'                        
                        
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
 Field1)                        
Select Distinct                          
 @intJobID,     -- mapJobID                          
 @intJobRunLogID,           -- mapJobRunLogID                          
 0,       -- mapDirectionFlag                          
 @intSystemID,    -- mapSystemID                          
 @intClientID,    -- mapClientID                          
 'TR',      -- mapRecordType                          
 NULL,      -- mapActionCode                          
 NULL,      -- mapErrorCode                          
 @key,      -- KeyField1                          
 @key,      -- KeyField2                          
 @key,      -- KeyField3                        
 'Record Count ' + Convert(varchar,Count(*))             -- File Count              
From DataIOGeneric      
Where mapJobID = @intJobID       
 AND mapClientID = @intClientID       
 And mapRecordType = 'DT'       
 And mapErrorCode Is Null                
    
                       
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                        
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
    
    			 
		            
    

drop table #Dates
drop table #TmpCLD
drop table #ClaimIDsWithTotalDays
drop table #ClaimsWithAmounts
drop table #ClaimsTotalsWithAmounts
drop table #tmpCLDPart2
drop table #WeeklySummaryValuesWithPEG
drop table #WeeklySummaryValues
drop table #ClaimsWithAmountsSummarized
drop table #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
drop table #ClaimsWithAmountsPreSummarized
--drop table #ComponentPayeeDetails
--drop table #ComponentPayeeDetailsByCategory
drop table #Divisions
drop table #NonPayableDates
drop table #NonPayableDatesSummary
drop table #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGrouped   
drop table #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplit
drop table #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplitCheck
drop table #ClaimsWithAmountsSummarizedWithNumberOfDayCountsGroupedSplitFinal
drop table #MultipleRecord8s
drop table #Record8
drop table #Record8RecordsToRemove

    
       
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
