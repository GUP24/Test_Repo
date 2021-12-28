Create Procedure stage.sp_TCS_JobLogic_Centura_Payroll_232                    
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
Purpose : This Proc will run job-specific logic for Centura Group Payroll                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 8/13/18                     
                        
History :                        
                          
Notes :                       
                        
*******************************************************************/                        
     
Declare @intError    int                        
Declare @varMessage    varchar(255)                        
Declare @varSPName    varchar(50)                        
                        
Declare @varStoredProc   varchar(200)                        
Declare @varLogMsg    varchar(500)                        
Declare @vcRegValue    varchar(255)                          
Declare @RunDate    VarChar (8)                        
Declare @key     varchar(30)                          
Declare @intArchiveLoadLogID int    
declare @BeginExtractDate datetime
declare @EndExtractDate datetime                    
                        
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
 Set @runDate = Convert (VarChar(8),GetDate(),112)                        
End                        
Else                        
Begin                        
 Set @runDate = Convert (VarChar(8),Cast (@vcRegValue As DateTime),112)                        
End                        
                        
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' +@RunDate                        
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End                        
                        
select @BeginExtractDate = dateadd(dd,-8,convert(datetime,@runDate))
select @EndExtractDate = dateadd(dd,-2,convert(datetime,@runDate))

-- Job initially setup to run on Monday's.  Later changed to Friday's.  If it is run on Friday,
-- add 3 days to the begin and end extract dates to get it back to Monday.

if DATEPART(WEEKDAY, @RunDate) = 6 -- Friday
begin
	select @BeginExtractDate = dateadd(dd,3,@BeginExtractDate)
	select @EndExtractDate = dateadd(dd,3,@EndExtractDate)
end

/*************************************************************************                          
 Get Last Load Loag Id                        
*************************************************************************/                          
                          
Exec sp_mapGetDBRegValue @intClientID,                           
 @intJobID,                           
 'RestoreArchiveFromLoadLogID',                          
 @vcRegValue OUTPUT                          
                                 
Set @intArchiveLoadLogID = IsNull(@vcRegValue,-1)                          
          

create table #CompleteDates
(
	DateID			int identity(1,1),
	BeginDate		datetime,
	EndDate			datetime
)


declare @OriginalIndex int = 1
declare @OriginalMaxInt int = 520
declare @OriginalIndexBeginDate datetime
declare @OriginalIndexEndDate datetime

declare @OriginalUnchangedIndexBeginDate datetime
declare @OriginalUnchangedIndexEndDate datetime


select @OriginalIndexEndDate = dateadd(day,7 ,DATEADD(DAY, -2, @runDate)) 
select @OriginalIndexBeginDate = DATEADD(DAY, -6, @OriginalIndexEndDate)

-- Job initially setup to run on Monday's.  Later changed to Friday's.  If it is run on Friday,
-- add 3 days to the begin and end extract dates to get it back to Monday.

if DATEPART(WEEKDAY, @RunDate) = 6 -- Friday
begin
	select @OriginalIndexEndDate = dateadd(dd,3,@OriginalIndexEndDate)
	select @OriginalIndexBeginDate = dateadd(dd,3,@OriginalIndexBeginDate)
end


select @OriginalUnchangedIndexBeginDate = DATEADD(DAY, -7, @OriginalIndexBeginDate)
select @OriginalUnchangedIndexEndDate =  DATEADD(DAY, -7, @OriginalIndexEndDate)

while (@OriginalIndex <= @OriginalMaxInt)
begin
	insert into #CompleteDates
	select @OriginalIndexBeginDate,
		@OriginalIndexEndDate

	select @OriginalIndexBeginDate = dateadd(dd,-7,@OriginalIndexBeginDate)
	select @OriginalIndexEndDate = dateadd(dd,-7,@OriginalIndexEndDate)


	select @OriginalIndex = @OriginalIndex + 1
end


/****************************************    
Building Temp Tables    
****************************************/    

select TaxPayerID as	EmployeeTaxpayerID, 
		EmployeeID
into #TmpEmpID
from tcsindividualinfo_232
where mapJobID = @intJobID

 --SELECT DISTINCT     
 --EmployeeTaxpayerID,    
 --EmployeeID    
 --INTO #TmpEmpID    
 --FROM ArchiveUnumTCSDemoHistory    
 --WHERE mapArchiveIsCurrent = 1    
 --AND CustomerNumber =    
 --(    
 --  SELECT SourceExternalID FROM mapEmployers    
 --  WHERE mapEmployersID = @intClientID    
 --)    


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
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount	decimal(15,2),
	PBBOrRBBComponent int,
	PERComponent int,
	PartialFlag varchar(10)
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
 WHEN COMPRef.ComponentCode in ('PER','MISCAD')  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount
 END as GrossWeeklyBenefit,                                
 CASE --WeeklyOffSet                      
 WHEN COMPRef.ComponentCategoryCode='OFF' and COMPRef.ComponentCode not in ('PER') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.ComponentAmount                      
 END as WeeklyOffset,                               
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
			then 1
		else 
			0
	end as PBBorRBBComponent,
	case
		when COMPRef.ComponentCode in ('PER')
			then 1
		else 
			0
	end as PBBorRBBComponent,
	null as PartialFlag
     
     
 From DataIOClaimPayment_232 CP                    
  Inner Join DataIOClaim_232 C                    
   On CP.ClaimID = C.ClaimID                    
   And CP.SubscriberID = C.SubscriberID                    
   And CP.mapJobID = C.mapJobID                 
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
			--and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM')
  Left Join DataIOIndividualPlan_232 IP      
   On IP.mapJobID = C.mapJobID      
   And IP.ClaimID = C.ClaimID                    
     
 Where CP.mapJobID = @intJobID      
 AND CP.ServiceTypeCode in ('PYL')      
 and cp.reissuecode != 'Y'
 And CPD.ComponentAmount <> 0                  
 And CP.ExtractDate >= @BeginExtractDate
 AND CP.ExtractDate <= @EndExtractDate
 and COMPRef.ComponentCode not in ( 'OVPR')

-- And IA.PolicyId in ( '00605886')      
-- AND IA.PayGroupID = '003'    
 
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
			then 1
		else 
			0
	end as PBBorRBBComponent,
	case
		when COMPRef.ComponentCode in ('PER')
			then 1
		else 
			0
	end as PBBorRBBComponent,
	null as PartialFlag
 FROM DataIOClaimPaymentDetail_232 CPD                          
 INNER JOIN  DataIOClaimPayment_232 CP                      
  ON  CPD.ClaimID = CP.ClaimID  
	AND CPD.mapJobID = CP.mapJobID     
	and CPD.ClaimPaymentID = CP.ClaimPaymentID                    
  INNER JOIN basComponentRefTable_232 COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus_232 CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			--and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM')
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
  Convert(VarChar(10),CP.PaymentPeriodEndDate,112) AS ENDDATE,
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
			then 1
		else 
			0
	end as PBBorRBBComponent,
	case
		when COMPRef.ComponentCode in ('PER')
			then 1
		else 
			0
	end as PBBorRBBComponent,
	null as PartialFlag
 FROM DataIOClaimPaymentDetail_232 CPD                          
 INNER JOIN  DataIOClaimPayment_232 CP                      
  ON  CPD.ClaimID = CP.ClaimID  
	AND CPD.mapJobID = CP.mapJobID     
	and CPD.ClaimPaymentID = CP.ClaimPaymentID                    
  INNER JOIN basComponentRefTable_232 COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus_232 CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			--and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM')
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
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount	decimal(15,2),
	PositiveBenefitAmount decimal(15,2),
	PBBOrRBBComponent int,
	PERComponent int,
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
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount			decimal(15,2),
	TotalDays					int,
	DaysInIndexWeek				int,
	NonPayableDays				int,
	PositiveBenefitAmount decimal(15,2),
	PBBOrRBBComponent int,
	PERComponent int,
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
	convert(decimal(15,2),sum(isnull(OverpaymentReduction,0))) as OverpaymentReduction,
	convert(decimal(15,2),sum(isnull(PaymentAmount,0))) as PaymentAmount,
	convert(decimal(15,2),sum(isnull(CheckAmount,0))) as CheckAmount,
	convert(decimal(15,2),sum(case
								when isnull(CheckAmount,0) > 0
									then isnull(CheckAmount,0)
								else
									0
							end)) as PositiveCheckAmount,
	max(PBBOrRBBComponent),
	max(PERComponent),
	null as PartialFlag

from #TmpCLD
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
	BeginDate		datetime,
	EndDate			datetime
)

declare @Index int = 1
declare @MaxInt int = 520
declare @IndexBeginDate datetime
declare @IndexEndDate datetime

select @IndexBeginDate = @BeginExtractDate
select @IndexEndDate = @EndExtractDate

while (@Index <= @MaxInt)
begin
	insert into #Dates
	select @IndexBeginDate,
		@IndexEndDate

	select @IndexBeginDate = dateadd(dd,-7,@IndexBeginDate)
	select @IndexEndDate = dateadd(dd,-7,@IndexEndDate)


	select @Index = @Index + 1
end

insert into #WeeklySummaryValues
select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	NonPayablePeriodBeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
	PartialFlag
from #tmpCLDPart2
	inner join #Dates
		on (#tmpCLDPart2.BeginDate >= #Dates.BeginDate
				and #tmpCLDPart2.BeginDate <= #Dates.EndDate)
			or (#tmpCLDPart2.EndDate <= #Dates.EndDate
				and #tmpCLDPart2.EndDate >= #Dates.BeginDate)
where #tmpCLDPart2.BeginDate <= @BeginExtractDate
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
	GrossWeeklyBenefit,
	WeeklyOffset,
	OverpaymentReduction,
	PaymentAmount,
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PositiveBenefitAmount,
	PBBOrRBBComponent,
	PERComponent,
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
			and nonPayableEmpty.PaymentBeginDate = nonPayablePop.PaymentBeginDate
			and nonPayableEmpty.PaymentEndDate = nonPayablePop.PaymentEndDate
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
			and nonPayablePop.NonPayablePeriodBeginDate <= nonPayableEmpty.PaymentBeginDate
			and nonPayablePop.NonPayablePeriodEndDate <= nonPayableEmpty.PaymentEndDate
			and nonPayablePop.NonPayablePeriodEndDate >= nonPayableEmpty.PaymentBeginDate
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
			and nonPayablePop.NonPayablePeriodEndDate > nonPayableEmpty.PaymentEndDate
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

delete
from #WeeklySummaryValues
where CheckAmount = 0

update valuesNonPayableEmpty
set NonPayableDays = 0 - valuesNonPayablePopulated.TotalDays,
	DaysInIndexWeek = valuesNonPayableEmpty.DaysInIndexWeek - valuesNonPayablePopulated.DaysInIndexWeek
	,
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
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null


update #WeeklySummaryValues
set DaysInIndexWeek = (DATEDIFF(dd, PaymentBeginDate, PaymentEndDate) + 1) -(DATEDIFF(wk, PaymentBeginDate, PaymentEndDate) * 2) -(CASE WHEN DATENAME(dw, PaymentBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, PaymentEndDate) = 'Saturday' THEN 1 ELSE 0 END)

update #WeeklySummaryValues
set DaysInIndexWeek = DaysInIndexWeek + NonPayableDays

update #WeeklySummaryValues
set PaymentBeginDate = dateadd(dd,1,NonPayablePeriodEndDate)
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null
and PaymentBeginDate <= NonPayablePeriodBeginDate
and PaymentEndDate >= dateadd(dd,1,NonPayablePeriodEndDate)



create table #WeeklySummaryValuesWithPEGAndUnumChoice
(
	IdentityID			int identity(1,1),
	WeeklySummaryValueID	 int,
	WeeklySummaryID		int,
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentBeginDate	datetime,
	PaymentEndDate		datetime,
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount			decimal(15,2),
	TotalDays					int,
	DaysInIndexWeek				int,
	NonPayableDays				int,
	PEG							varchar(50),
	UnumChoice					varchar(50)

);           
    
	insert into #WeeklySummaryValuesWithPEGAndUnumChoice
	select IdentityID,
		WeeklySummaryID,
		#WeeklySummaryValues.ClaimID,
		#WeeklySummaryValues.ClaimPaymentID,
		PaymentBeginDate,
		PaymentEndDate,
		NonPayablePeriodBeginDate,
		NonPayablePeriodEndDate,
		GrossWeeklyBenefit,
		WeeklyOffset,
		OverpaymentReduction,
		PaymentAmount,
		CheckAmount,
		TotalDays,
		DaysInIndexWeek,
		NonPayableDays,
		IP.EligibilityGroupLabelCode,
		RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2)
	from #WeeklySummaryValues
		inner join DataIOClaimPayment_232 CP     
			on CP.mapJobID = @intJobID
				and CP.ClaimID = #WeeklySummaryValues.ClaimID
		Inner Join DataIOInsuredClaimInfo_232 ICI
		 On CP.ClaimID = ICI.ClaimID
		 And CP.mapJobID = ICI.mapJobID
		 Inner Join DataIOMember_232 ME                        
		  On CP.SubscriberID = ME.SubscriberID                        
		  And CP.mapJobID = ME.mapJobID                        
		 Left Join #tmpEmpID EID    
		  on EID.EmployeeTaxPayerID = REPLACE(ME.SSN,'-','')                 
		left join dwMapRecord8_232 r8
			on r8.mapJobID = @intJobID
				and right('000000000' + RTRIM(isnull(EID.EmployeeID,ICI.EmployeeID)),9)  = r8.EmployeeIdentifier
		 Left Join DataIOIndividualPlan_232 IP          
		  On IP.mapJobID = CP.mapJobID          
		  And IP.ClaimID = CP.ClaimID                        
	    
	update #WeeklySummaryValuesWithPEGAndUnumChoice
	set DaysInIndexWeek = DATEDIFF(dd, PaymentBeginDate, PaymentEndDate) + 1
	where DaysInIndexWeek = 0
	and not exists (select *
					from #WeeklySummaryValuesWithPEGAndUnumChoice w2
					where #WeeklySummaryValuesWithPEGAndUnumChoice.ClaimID = w2.ClaimID
					and w2.DaysInIndexWeek > 0)

	update #WeeklySummaryValues
	set DaysInIndexWeek = DATEDIFF(dd, PaymentBeginDate, PaymentEndDate) + 1
	where DaysInIndexWeek = 0
	and not exists (select *
					from #WeeklySummaryValues w2
					where #WeeklySummaryValues.ClaimID = w2.ClaimID
					and w2.DaysInIndexWeek > 0)

  create table #ClaimIDsWithTotalDays
  (
	ClaimID		int,
	ClaimPaymentID int,
	WeeklySummaryID int,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount decimal(15,2),
	TotalDays	int
  )

  insert into #ClaimIDsWithTotalDays
  select ClaimID
	,ClaimPaymentID
	,WeeklySummaryID
	,GrossWeeklyBenefit
	,WeeklyOffset
	,OverpaymentReduction
	,PaymentAmount
	,CheckAmount
	,sum(DaysInIndexWeek)
  from #WeeklySummaryValues
  group by ClaimID
	,ClaimPaymentID
	,WeeklySummaryID
	,CheckAmount
	,GrossWeeklyBenefit
	,WeeklyOffset
	,OverpaymentReduction
	,PaymentAmount

  update #WeeklySummaryValues
  set TotalDays = #ClaimIDsWithTotalDays.TotalDays
  from #ClaimIDsWithTotalDays
  where #WeeklySummaryValues.ClaimID = #ClaimIDsWithTotalDays.ClaimID
  and #WeeklySummaryValues.ClaimPaymentID = #ClaimIDsWithTotalDays.ClaimPaymentID
  and #WeeklySummaryValues.WeeklySummaryID = #ClaimIDsWithTotalDays.WeeklySummaryID
  and #WeeklySummaryValues.CheckAmount = #ClaimIDsWithTotalDays.CheckAmount

  create table #ClaimsWithAmounts
  (
	IdentityID	 int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	WeeklySummaryID int,
	BeginDate  date,      
	EndDate   date,
	NonPayablePeriodBeginDate datetime,
	NonPayablePeriodEndDate datetime,
	OriginalGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	OriginalWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalPaymentAmount decimal(15,2),
	AllocatedPaymentAmount decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	AllocatedCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	PositiveBenefitAmount decimal(15,2),
	AllocatedPositiveBenefitAmount decimal(15,2),
	PBBOrRBBComponent int,
	PERComponent int,
	PartialFlag varchar(10)
  )

  create table #ClaimsWithAmountsSummarized
  (
	IdentityID	 int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	NonPayablePeriodBeginDate datetime,
	NonPayablePeriodEndDate datetime,
	OriginalGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	PositiveAllocatedGrossWeeklyBenefit	decimal(15,2),
	OriginalWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalPaymentAmount decimal(15,2),
	AllocatedPaymentAmount decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	AllocatedCheckAmount decimal(15,2),
	PositiveAllocatedCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	PositiveBenefitAmount decimal(15,2),
	AllocatedPositiveBenefitAmount decimal(15,2),
	PBBOrRBBComponent int,
	PERComponent int,
	PartialFlag varchar(10)
  )


    insert into #ClaimsWithAmounts
  select CLD.ClaimID,
	CLD.ClaimPaymentID,
	CLD.WeeklySummaryID,
	CLD.PaymentBeginDate,
	CLD.PaymentEndDate,
	CLD.NonPayablePeriodBeginDate,
	CLD.NonPayablePeriodEndDate,
	CLD.GrossWeeklyBenefit,
	convert(decimal(15,2),CLD.GrossWeeklyBenefit * DaysInIndexWeek / TotalDays),
	CLD.WeeklyOffset,
	convert(decimal(15,2),CLD.WeeklyOffset * DaysInIndexWeek / TotalDays),
	CLD.OverpaymentReduction,
	convert(decimal(15,2),CLD.OverpaymentReduction * DaysInIndexWeek / TotalDays),
	CLD.PaymentAmount,
	convert(decimal(15,2),CLD.PaymentAmount * DaysInIndexWeek / TotalDays),
	CLD.CheckAmount,
	convert(decimal(15,2),CLD.CheckAmount * DaysInIndexWeek / TotalDays),
	CLD.DaysInIndexWeek,
	PositiveBenefitAmount,
	convert(decimal(15,2),CLD.PositiveBenefitAmount * DaysInIndexWeek / TotalDays),
	PBBOrRBBComponent,
	PERComponent,
	PartialFlag
  From #WeeklySummaryValues CLD    
 

  create table #ClaimsTotalsWithAmounts
  (
	ClaimID		int,
	ClaimPaymentID int,
	WeeklySummaryID int,
	OriginalGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	OriginalWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalPaymentAmount decimal(15,2),
	AllocatedPaymentAmount decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	AllocatedCheckAmount decimal(15,2),
	PositiveBenefitAmount decimal(15,2),
	AllocatedPositiveBenefitAmount decimal(15,2)
  )

  insert into #ClaimsTotalsWithAmounts
  select ClaimID,
	ClaimPaymentID,
	WeeklySummaryID,
	OriginalGrossWeeklyBenefit,
	convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) as AllocatedGrossWeeklyBenefit,
	OriginalWeeklyOffset,
	convert(decimal(15,2),sum(AllocatedWeeklyOffset)) as AllocatedWeeklyOffset,
	OriginalOverpaymentReduction,
	convert(decimal(15,2),sum(AllocatedOverpaymentReduction)) as AllocatedOverpaymentReduction,
	OriginalPaymentAmount,
	convert(decimal(15,2),sum(AllocatedPaymentAmount)) as AllocatedPaymentAmount,
	OriginalCheckAmount,
	convert(decimal(15,2),sum(AllocatedCheckAmount)) as AllocatedCheckAmount,
	PositiveBenefitAmount,
	convert(decimal(15,2),sum(AllocatedPositiveBenefitAmount)) as AllocatedPositiveBenefitAmount
  from #ClaimsWithAmounts
  group by ClaimID,
	ClaimPaymentID,
	WeeklySummaryID,
	OriginalGrossWeeklyBenefit,
	OriginalWeeklyOffset,
	OriginalOverpaymentReduction,
	OriginalPaymentAmount,
	OriginalCheckAmount,
	PositiveBenefitAmount

	
	update #ClaimsWithAmounts
	set AllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit + #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit - #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalGrossWeeklyBenefit = #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
					and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit != 0)

	update #ClaimsWithAmounts
	set AllocatedWeeklyOffset = #ClaimsWithAmounts.AllocatedWeeklyOffset + #ClaimsTotalsWithAmounts.OriginalWeeklyOffset - #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsTotalsWithAmounts.OriginalWeeklyOffset != #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalWeeklyOffset = #ClaimsTotalsWithAmounts.OriginalWeeklyOffset
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalWeeklyOffset != #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
					and #ClaimsWithAmounts.AllocatedWeeklyOffset != 0)

	update #ClaimsWithAmounts
	set AllocatedOverpaymentReduction = #ClaimsWithAmounts.AllocatedOverpaymentReduction + #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction - #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction != #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalOverpaymentReduction = #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction != #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
					and #ClaimsWithAmounts.AllocatedOverpaymentReduction != 0)



	update #ClaimsWithAmounts
	set AllocatedPaymentAmount = #ClaimsWithAmounts.AllocatedPaymentAmount + #ClaimsTotalsWithAmounts.OriginalPaymentAmount - #ClaimsTotalsWithAmounts.AllocatedPaymentAmount
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsTotalsWithAmounts.OriginalPaymentAmount != #ClaimsTotalsWithAmounts.AllocatedPaymentAmount
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalPaymentAmount = #ClaimsTotalsWithAmounts.OriginalPaymentAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalPaymentAmount != #ClaimsTotalsWithAmounts.AllocatedPaymentAmount
					and #ClaimsWithAmounts.AllocatedPaymentAmount != 0)


	update #ClaimsWithAmounts
	set AllocatedCheckAmount = #ClaimsWithAmounts.AllocatedCheckAmount + #ClaimsTotalsWithAmounts.OriginalCheckAmount - #ClaimsTotalsWithAmounts.AllocatedCheckAmount
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsTotalsWithAmounts.OriginalCheckAmount != #ClaimsTotalsWithAmounts.AllocatedCheckAmount
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalCheckAmount != #ClaimsTotalsWithAmounts.AllocatedCheckAmount
					and #ClaimsWithAmounts.AllocatedCheckAmount != 0)

	update #ClaimsWithAmounts
	set AllocatedPositiveBenefitAmount = #ClaimsWithAmounts.AllocatedPositiveBenefitAmount + #ClaimsTotalsWithAmounts.PositiveBenefitAmount - #ClaimsTotalsWithAmounts.AllocatedPositiveBenefitAmount
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsTotalsWithAmounts.PositiveBenefitAmount != #ClaimsTotalsWithAmounts.AllocatedPositiveBenefitAmount
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.PositiveBenefitAmount = #ClaimsTotalsWithAmounts.PositiveBenefitAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.PositiveBenefitAmount != #ClaimsTotalsWithAmounts.AllocatedPositiveBenefitAmount
					and #ClaimsWithAmounts.AllocatedPositiveBenefitAmount != 0)


select l.ClaimID,
	l.AllocatedGrossWeeklyBenefit,
	l.AllocatedCheckAmount,
	p.BeginDate,
	p.EndDate
into #PERRecordsLessThanZero
from #ClaimsWithAmounts l
	inner join #ClaimsWithAmounts p
		on l.ClaimID = p.ClaimID
			and l.BeginDate >= p.BeginDate
			and l.EndDate <= p.EndDate
			and (l.BeginDate > p.BeginDate
				or l.EndDate < p.EndDate)
			and p.AllocatedGrossWeeklyBenefit > 0
where l.AllocatedGrossWeeklyBenefit < 0



  insert into #ClaimsWithAmountsSummarized
  select 	ClaimID,
	ClaimPaymentID ,
	#ClaimsWithAmounts.BeginDate  ,      
	#ClaimsWithAmounts.EndDate   ,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate ,
	max(OriginalGrossWeeklyBenefit)	,
	sum(AllocatedGrossWeeklyBenefit)	,
	0,
	max(OriginalWeeklyOffset)		,
	max(AllocatedWeeklyOffset)		,
	min(OriginalOverpaymentReduction) ,
	min(AllocatedOverpaymentReduction) ,
	max(OriginalPaymentAmount) ,
	max(AllocatedPaymentAmount) ,
	max(OriginalCheckAmount) ,
	sum(AllocatedCheckAmount) ,
	0 ,
	max(DaysInIndexWeek),
	max(PositiveBenefitAmount),
	sum(AllocatedPositiveBenefitAmount),
	max(PBBorRBBComponent),
	max(PERComponent),
	null as PartialFlag
from #ClaimsWithAmounts
	inner join #CompleteDates
		on #ClaimsWithAmounts.BeginDate >= #CompleteDates.BeginDate
			and #ClaimsWithAmounts.EndDate <= #CompleteDates.EndDate
group by ClaimID,
	ClaimPaymentID,
	#ClaimsWithAmounts.BeginDate  ,      
	#ClaimsWithAmounts.EndDate   ,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate ,
	#CompleteDates.DateID
having sum(AllocatedGrossWeeklyBenefit) > 0

update #ClaimsWithAmountsSummarized
set PartialFlag = 'Y'
where PBBOrRBBComponent = 1 
	and PERComponent = 1

update #ClaimsWithAmountsSummarized
set AllocatedGrossWeeklyBenefit = #ClaimsWithAmountsSummarized.AllocatedGrossWeeklyBenefit
								+ #PERRecordsLessThanZero.AllocatedGrossWeeklyBenefit,
	AllocatedCheckAmount = #ClaimsWithAmountsSummarized.AllocatedCheckAmount
								+ #PERRecordsLessThanZero.AllocatedCheckAmount
from #PERRecordsLessThanZero
where #ClaimsWithAmountsSummarized.ClaimID = #PERRecordsLessThanZero.ClaimID
and #ClaimsWithAmountsSummarized.BeginDate = #PERRecordsLessThanZero.BeginDate
and #ClaimsWithAmountsSummarized.EndDate = #PERRecordsLessThanZero.EndDate									



update #ClaimsWithAmountsSummarized
set PositiveAllocatedCheckAmount = #ClaimsWithAmounts.AllocatedCheckAmount
from #ClaimsWithAmountsSummarized
	inner join #ClaimsWithAmounts
		on #ClaimsWithAmountsSummarized.ClaimID = #ClaimsWithAmounts.ClaimID
			and #ClaimsWithAmountsSummarized.ClaimPaymentID = #ClaimsWithAmounts.ClaimPaymentID
			and #ClaimsWithAmountsSummarized.BeginDate = #ClaimsWithAmounts.BeginDate
			and #ClaimsWithAmountsSummarized.EndDate = #ClaimsWithAmounts.EndDate
			and #ClaimsWithAmounts.AllocatedCheckAmount > 0

update #ClaimsWithAmountsSummarized
set PositiveAllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit
from #ClaimsWithAmountsSummarized
	inner join #ClaimsWithAmounts
		on #ClaimsWithAmountsSummarized.ClaimID = #ClaimsWithAmounts.ClaimID
			and #ClaimsWithAmountsSummarized.ClaimPaymentID = #ClaimsWithAmounts.ClaimPaymentID
			and #ClaimsWithAmountsSummarized.BeginDate = #ClaimsWithAmounts.BeginDate
			and #ClaimsWithAmountsSummarized.EndDate = #ClaimsWithAmounts.EndDate
			and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit > 0

              
                        
/******************************************************************                        
 Detail Mapping - Detail                        
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Detail'                        
                
Insert Into DataIOGenericBAS_232 (                        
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
,Field28)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'DT',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 case
	when GCWA.AllocatedCheckAmount = 0
		then '99'
end,               -- mapErrorCode                
 CP.SubscriberID,     -- KeyField1                  
 CAST(CP.ClaimID as Varchar) , -- KeyField2                  
 convert(varchar(10),GCWA.BeginDate,112) + '-' + convert(varchar(10),GCWA.EndDate,112),      -- KeyField3    
 isnull(jdc.Field4,
	case
		when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '01'
			and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1500
				then '516'
		when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '02'
			and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1750
				then '517'
	end)
  as PayCode, -- Field1
 right('000000000' + RTRIM(isnull(EID.EmployeeID,ICI.EmployeeID)),9) AS EEID,         -- EmployeeID (field2)          
 ltrim(rtrim(ME.NameLast)), -- Field3
 ltrim(rtrim(ME.NameFirst)), -- Field4
 convert(varchar(20),C.ClaimReceiveDate,101), -- Field5
 convert(varchar(20),CLI.DisabilityBeginDate,101), -- Field6
 CASE 
 WHEN stdClaimCov.UserEliminationPeriodEndDate IS NULL 
  THEN CONVERT(VARCHAR(10), DATEADD(d, 1, stdClaimCov.PlanEliminationPeriodEndDate), 101) 
 ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, stdClaimCov.UserEliminationPeriodEndDate), 101) 
END, -- Benefit Start Date

 R8.BillingPropertyIdentifier,  -- (SalaryOrHourlyIndicator) Field7
convert(varchar(20),CLI.FullTimeRTWDate,101), -- Field8
Convert( char(10),GCWA.BeginDate,101), -- Payment From Date (Field9)
Convert( char(10),GCWA.EndDate,101), -- Payment To Date (Field10)
convert(money,GCWA.AllocatedGrossWeeklyBenefit), -- Gross Benefit in Period -- Field11
convert(money,GCWA.AllocatedWeeklyOffset), -- Offsets -- Field12
convert(money,GCWA.AllocatedOverpaymentReduction), -- Overpayment reduction -- Field13
convert(money,GCWA.AllocatedCheckAmount), -- Payment Amount -- Field14
case
	when GCWA.BeginDate < @OriginalUnchangedIndexBeginDate
		then 'Y'
	else
		'N'
end, -- Retro --  Field15
PartialFlag, -- Partial Flag
convert(varchar(10),GCWA.NonPayablePeriodBeginDate,101), -- Non-payable period begin
convert(varchar(10),GCWA.NonPayablePeriodEndDate,101), -- Non-payable period end
convert(decimal(10,2),case
		when isnull(jdc.Field4,
			case
				when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '01'
					and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1500
						then '516'
				when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '02'
					and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1750
						then '517'
			end) = '520'
		then DaysInIndexWeek * convert(decimal(8,4),R8.DivisionName) / 100.00 / 5.00
end), -- EIB Hours
convert(decimal(10,2),case
	when isnull(jdc.Field4,
		case
			when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '01'
				and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1500
					then '516'
			when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '02'
				and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1750
					then '517'
		end) != '520'
			then DaysInIndexWeek * convert(decimal(8,4),R8.DivisionName) / 100.00 / 5.00
end), -- STD Hours
convert(varchar(20),convert(varchar(20),convert(money,R8.AnnualSalaryAmount),1)),
convert(decimal(8,2),convert(decimal(8,4),R8.DivisionName) / 100.00),
convert(varchar(20),convert(varchar(20),convert(money,R8.WageRate),1)),
convert(decimal(18,2),convert(decimal(12,2),R8.ManagerIdentifier) / 100.00),
CP.ClaimID,
@OriginalUnchangedIndexBeginDate,
@OriginalUnchangedIndexEndDate


From DataIOClaimPayment_232 CP                        
 Inner Join DataIOClaim_232 C                        
  On CP.ClaimID = C.ClaimID                        
  And CP.SubscriberID = C.SubscriberID                        
  And CP.mapJobID = C.mapJobID                     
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
 Left Join DataIOFMLEmployee_232 Emp                                            
  On Emp.mapJobID = CLI.mapJobID                                            
  And EMP.TaxPayerID = C.SubscriberID       -- Replace (Me.SSN,'-','')        
 INNER JOIN DataIOClaimPaymentDetail_232 CPD                       
  ON CP.SubscriberID = CPD.SubscriberID                      
  AND CP.ClaimID = CPD.ClaimID                      
  AND CP.mapJobID = CPD.mapJobID        
Inner Join DataIOInsuredClaimInfo_232 ICI
 On C.ClaimID = ICI.ClaimID
 And C.mapJobID = ICI.mapJobID
 Inner Join #ClaimsWithAmountsSummarized GCWA    
  on GCWA.ClaimID = CP.ClaimID     
	and GCWA.ClaimPaymentID = CP.ClaimPaymentID       
 --Inner Join #SummaryGroupedClaimsWithAmounts GCWA    
 -- on GCWA.ClaimID = CP.ClaimID     
	--and GCWA.ClaimPaymentID = CP.ClaimPaymentID       
 Left Join #tmpEmpID EID    
  on EID.EmployeeTaxPayerID = REPLACE(ME.SSN,'-','')                 
 Left Join DataIOIndividualPlan_232 IP          
  On IP.mapJobID = C.mapJobID          
  And IP.ClaimID = C.ClaimID                        
		left join dwMapRecord8_232 r8
			on r8.mapJobID = @intJobID
				and right('000000000' + RTRIM(isnull(EID.EmployeeID,ICI.EmployeeID)),9)  = r8.EmployeeIdentifier
		left join DataIOSTDClaimCoverage_232 stdClaimCov
			on stdClaimCov.mapJobID = CP.mapJobID
				and stdClaimCov.ClaimID = CP.ClaimID
				and stdClaimCov.EarningsFrequencyModeCode = 'WK'
		left join dbo.mapJobDataConfig jdc
			on jdc.mapjobid = @intJobID
				and jdc.mapjobdataconfigdetailid = 2426
				and IP.EligibilityGroupLabelCode = jdc.Field1
				and ((jdc.Field2 is not null and isnull(jdc.Field2,'-1') = RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2))
					or jdc.Field2 is null)
				and ((jdc.Field3 is not null and isnull(jdc.Field3,0) = convert(decimal(15,2),AllocatedPositiveBenefitAmount / (stdClaimCov.PlanEarningsAmount * convert(decimal(4,2),DaysInIndexWeek) / 5.00)) * 100)
					or jdc.Field3 is null)

 Where CP.mapJobID = @intJobID          
 AND CP.ServiceTypeCode in ('PYL')          
  And CPD.ComponentAmount <> 0                      
  And Convert(VarChar(10),CP.ExtractDate,112) >= @BeginExtractDate
  AND Convert(VarChar(10),CP.ExtractDate,112) <= @EndExtractDate
--  And IA.PolicyId in ( '00599955')          
--  AND IA.PayGroupID = '003'              

and DaysInIndexWeek != 0
        

                     
                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
         
         
/******************************************************************                        
 Detail Mapping - X01                        
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - X01'                        
                
Insert Into DataIOGenericBAS_232 (                        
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
,Field15)                        
      
      Select Distinct                      
 @intJobID,              -- mapJobID                      
 @intJobRunLogID,            -- mapJobRunLogID          
 0,                -- mapDirectionFlag                      
 @intSystemID,             -- mapSystemID                      
 @intClientID,             -- mapClientID                                 
 'X01',               -- mapRecordType                                   
 NULL,               -- mapActionCode                      
 case
	when GCWA.AllocatedCheckAmount = 0
		then '99'
end,               -- mapErrorCode                
 CP.SubscriberID,     -- KeyField1                  
 CAST(CP.ClaimID as Varchar) , -- KeyField2                  
 convert(varchar(10),GCWA.BeginDate,112) + '-' + convert(varchar(10),GCWA.EndDate,112),      -- KeyField3    
 isnull(jdc.Field4,
	case
		when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '01'
			and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1500
				then '516'
		when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '02'
			and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1750
				then '517'
	end)
  as PayCode, -- Field1
 right('000000000' + RTRIM(isnull(EID.EmployeeID,ICI.EmployeeID)),9) AS EEID,         -- EmployeeID (field2)          
 ltrim(rtrim(ME.NameLast)), -- Field3
 ltrim(rtrim(ME.NameFirst)), -- Field4
 convert(varchar(20),C.ClaimReceiveDate,101), -- Field5
 convert(varchar(20),CLI.DisabilityBeginDate,101), -- Field6
 CASE 
 WHEN stdClaimCov.UserEliminationPeriodEndDate IS NULL 
  THEN CONVERT(VARCHAR(10), DATEADD(d, 1, stdClaimCov.PlanEliminationPeriodEndDate), 101) 
 ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, stdClaimCov.UserEliminationPeriodEndDate), 101) 
END, -- Benefit Start Date
Convert( char(10),GCWA.BeginDate,101), -- Payment From Date (Field9)
Convert( char(10),GCWA.EndDate,101), -- Payment To Date (Field10)
convert(decimal(10,2),case
		when isnull(jdc.Field4,
			case
				when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '01'
					and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1500
						then '516'
				when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '02'
					and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1750
						then '517'
			end) = '520'
		then DaysInIndexWeek * convert(decimal(8,4),R8.DivisionName) / 100.00 / 5.00
end), -- EIB Hours
convert(decimal(10,2),case
	when isnull(jdc.Field4,
		case
			when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '01'
				and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1500
					then '516'
			when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '02'
				and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1750
					then '517'
		end) != '520'
			then DaysInIndexWeek * convert(decimal(8,4),R8.DivisionName) / 100.00 / 5.00
end), -- STD Hours
convert(decimal(10,2),case
		when isnull(jdc.Field4,
			case
				when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '01'
					and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1500
						then '516'
				when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '02'
					and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1750
						then '517'
			end) = '520'
		then DaysInIndexWeek * convert(decimal(8,4),R8.DivisionName) / 100.00 / 5.00
end)
+ convert(decimal(10,2),case
	when isnull(jdc.Field4,
		case
			when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '01'
				and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1500
					then '516'
			when IP.EligibilityGroupLabelCode = '003' and isnull(RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2),'-1') = '02'
				and convert(money,GCWA.PositiveAllocatedGrossWeeklyBenefit) /DaysInIndexWeek * 5.00  = 1750
					then '517'
		end) != '520'
			then DaysInIndexWeek * convert(decimal(8,4),R8.DivisionName) / 100.00 / 5.00
end), -- Sum of Hours
CP.ClaimID,
@OriginalUnchangedIndexBeginDate,
@OriginalUnchangedIndexEndDate


-- replace(ME.SSN,'-','') as SSN,	-- SSN (Field2)
-- 0 as Hours, -- Hours (Field3)
-- case
--	when IP.EligibilityGroupLabelCode in ( '011', '012')
--		then 'BOND'
--	else
--		'DIS'
--end as Element, -- Element (Field4)
--c.ClaimID, -- ClaimID (Field5)
--REPLACE(RTRIM(REPLACE(REPLACE(RTRIM(REPLACE(GCWA.AllocatedCheckAmount,'0',' ')),' ','0'),'.',' ')),' ','.') -- Amount (Field6)
      
From DataIOClaimPayment_232 CP                        
 Inner Join DataIOClaim_232 C                        
  On CP.ClaimID = C.ClaimID                        
  And CP.SubscriberID = C.SubscriberID                        
  And CP.mapJobID = C.mapJobID                     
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
 Left Join DataIOFMLEmployee_232 Emp                                            
  On Emp.mapJobID = CLI.mapJobID                                            
  And EMP.TaxPayerID = C.SubscriberID       -- Replace (Me.SSN,'-','')        
 INNER JOIN DataIOClaimPaymentDetail_232 CPD                       
  ON CP.SubscriberID = CPD.SubscriberID                      
  AND CP.ClaimID = CPD.ClaimID                      
  AND CP.mapJobID = CPD.mapJobID        
Inner Join DataIOInsuredClaimInfo_232 ICI
 On C.ClaimID = ICI.ClaimID
 And C.mapJobID = ICI.mapJobID
 Inner Join #ClaimsWithAmountsSummarized GCWA    
  on GCWA.ClaimID = CP.ClaimID     
	and GCWA.ClaimPaymentID = CP.ClaimPaymentID       
 --Inner Join #SummaryGroupedClaimsWithAmounts GCWA    
 -- on GCWA.ClaimID = CP.ClaimID     
	--and GCWA.ClaimPaymentID = CP.ClaimPaymentID       
 Left Join #tmpEmpID EID    
  on EID.EmployeeTaxPayerID = REPLACE(ME.SSN,'-','')                 
 Left Join DataIOIndividualPlan_232 IP          
  On IP.mapJobID = C.mapJobID          
  And IP.ClaimID = C.ClaimID                        
		left join dwMapRecord8_232 r8
			on r8.mapJobID = @intJobID
				and right('000000000' + RTRIM(isnull(EID.EmployeeID,ICI.EmployeeID)),9)  = r8.EmployeeIdentifier
		left join DataIOSTDClaimCoverage_232 stdClaimCov
			on stdClaimCov.mapJobID = CP.mapJobID
				and stdClaimCov.ClaimID = CP.ClaimID
				and stdClaimCov.EarningsFrequencyModeCode = 'WK'
		left join dbo.mapJobDataConfig jdc
			on jdc.mapjobid = @intJobID
				and jdc.mapjobdataconfigdetailid = 2426
				and IP.EligibilityGroupLabelCode = jdc.Field1
				and ((jdc.Field2 is not null and isnull(jdc.Field2,'-1') = RIGHT(REPLICATE('0', 2) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 2))
					or jdc.Field2 is null)
				and ((jdc.Field3 is not null and isnull(jdc.Field3,0) = convert(decimal(15,2),PositiveBenefitAmount / (stdClaimCov.PlanEarningsAmount * convert(decimal(4,2),DaysInIndexWeek) / 5.00)) * 100)
					or jdc.Field3 is null)


 Where CP.mapJobID = @intJobID          
 AND CP.ServiceTypeCode in ('PYL')          
  And CPD.ComponentAmount <> 0                      
  And Convert(VarChar(10),CP.ExtractDate,112) >= @BeginExtractDate
  AND Convert(VarChar(10),CP.ExtractDate,112) <= @EndExtractDate
--  And IA.PolicyId in ( '00599955')          
--  AND IA.PayGroupID = '003'              

and DaysInIndexWeek != 0		 
		                
If @@ERROR != 0                         
Begin                        
 Set @intError = 1                         
 Goto ERRORHANDLER                         
End                        
                        
                 
                   
    

drop table #Dates
drop table #TmpCLD
drop table #ClaimIDsWithTotalDays
drop table #ClaimsWithAmounts
drop table #ClaimsTotalsWithAmounts
drop table #tmpCLDPart2
drop table #TmpEmpID
drop table #CompleteDates
drop table #WeeklySummaryValuesWithPEGAndUnumChoice
drop table #tmpCLDPart2NegativeItemsOutsidePositiveItemsDates
drop table #WeeklySummaryValues
drop table #ClaimsWithAmountsSummarized
drop table #PERRecordsLessThanZero    
       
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
