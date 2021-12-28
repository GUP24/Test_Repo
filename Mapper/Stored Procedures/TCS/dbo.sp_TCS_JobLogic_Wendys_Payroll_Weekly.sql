Create Procedure stage.sp_TCS_JobLogic_Wendys_Payroll_Weekly                    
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
Purpose : This Proc will run job-specific logic for Wendy's Group Payroll                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 10/31/17 - TASK #TASK0195230                        
                        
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
                        
select @BeginExtractDate = dateadd(dd,-14,convert(datetime,@runDate))
select @EndExtractDate = dateadd(dd,-1,convert(datetime,@runDate))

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

select @OriginalIndexEndDate = dateadd(day,14 ,DATEADD(DAY, -3, @runDate)) 
select @OriginalIndexBeginDate = DATEADD(DAY, -6, @OriginalIndexEndDate)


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
from tcsindividualinfo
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
	CheckAmount	decimal(15,2),
	PlanEarningsAmount decimal(15,2),
	CheckAmountExclMinAdj decimal(15,2),
	MinAdj decimal(15,2)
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
  CPD.ComponentAmount,
  STD.PlanEarningsAmount,
  case
	when COMPRef.ComponentCode != 'MIN'
		then CPD.ComponentAmount
	else
		0
	end,
  case
	when COMPRef.ComponentCode = 'MIN'
		then CPD.ComponentAmount
	else
		0
	end
     
     
 From DataIOClaimPayment CP                    
  Inner Join DataIOClaim C                    
   On CP.ClaimID = C.ClaimID                    
   And CP.SubscriberID = C.SubscriberID                    
   And CP.mapJobID = C.mapJobID                 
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
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM')
	inner join DataIOSTDClaimCoverage STD
		on CP.mapJobID = STD.mapJobID
			and CP.ClaimID = STD.ClaimID
  Left Join DataIOIndividualPlan IP      
   On IP.mapJobID = C.mapJobID      
   And IP.ClaimID = C.ClaimID                    
     
 Where CP.mapJobID = @intJobID      
 AND CP.ServiceTypeCode in ('PYL')      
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
  CPD.ComponentAmount,
  STD.PlanEarningsAmount,
  case
	when COMPRef.ComponentCode != 'MIN'
		then CPD.ComponentAmount
	else
		0
	end,
  case
	when COMPRef.ComponentCode = 'MIN'
		then CPD.ComponentAmount
	else
		0
	end
 FROM DataIOClaimPaymentDetail CPD                          
 INNER JOIN  DataIOClaimPayment CP                      
  ON  CPD.ClaimID = CP.ClaimID  
	AND CPD.mapJobID = CP.mapJobID     
	and CPD.ClaimPaymentID = CP.ClaimPaymentID                    
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM')
			--and ((@UrgentRun = 0 and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM'))
			--	or @UrgentRun = 1)
	inner join DataIOSTDClaimCoverage STD
		on CP.mapJobID = STD.mapJobID
			and CP.ClaimID = STD.ClaimID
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
  isnull(CPD.ComponentAmount,0),
  STD.PlanEarningsAmount,
  case
	when COMPRef.ComponentCode != 'MIN'
		then CPD.ComponentAmount
	else
		0
	end,
  case
	when COMPRef.ComponentCode = 'MIN'
		then CPD.ComponentAmount
	else
		0
	end
 FROM DataIOClaimPaymentDetail CPD                          
 INNER JOIN  DataIOClaimPayment CP                      
  ON  CPD.ClaimID = CP.ClaimID  
	AND CPD.mapJobID = CP.mapJobID     
	and CPD.ClaimPaymentID = CP.ClaimPaymentID                    
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM')
			--and ((@UrgentRun = 0 and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM'))
			--	or @UrgentRun = 1)
	inner join DataIOSTDClaimCoverage STD
		on CP.mapJobID = STD.mapJobID
			and CP.ClaimID = STD.ClaimID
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
	CheckAmount	decimal(15,2),
	PlanEarningsAmount decimal(15,2),
	CheckAmountExclMinAdj decimal(15,2),
	MinAdj decimal(15,2)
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
	DaysInIndexWeek int,
	PlanEarningsAmount decimal(15,2),
	CheckAmountExclMinAdj decimal(15,2),
	MinAdj decimal(15,2)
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
	CheckAmount			decimal(15,2),
	TotalDays					int,
	DaysInIndexWeek				int,
	NonPayableDays				int,
	PlanEarningsAmount decimal(15,2),
	CheckAmountExclMinAdj decimal(15,2),
	MinAdj decimal(15,2)

);           


insert into #tmpCLDPart2
select ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	convert(decimal(15,2),sum(CheckAmount)) as CheckAmount,
	convert(decimal(15,2),sum(PlanEarningsAmount)) as PlanEarningsAmount,
	convert(decimal(15,2),sum(CheckAmountExclMinAdj)) as CheckAmountExclMinAdj,
	convert(decimal(15,2),sum(MinAdj)) as MinAdj

from #TmpCLD
group by ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate
--having sum(CheckAmount) != 0
order by ClaimID, BeginDate asc

insert into #tmpCLDPart2NegativeItemsOutsidePositiveItemsDates
select outside.IdentityID,
	inside.IdentityID,
	outside.ClaimID,
	outside.ClaimPaymentID,
	inside.ExtractDate,
	inside.BeginDate,
	inside.EndDate,
	inside.NonPayablePeriodBeginDate,
	inside.NonPayablePeriodEndDate,
	outside.CheckAmount,
	(DATEDIFF(dd, outside.BeginDate, outside.EndDate) + 1) -(DATEDIFF(wk, outside.BeginDate, outside.EndDate) * 2) -(CASE WHEN DATENAME(dw, outside.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, outside.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, inside.BeginDate, inside.EndDate) + 1) -(DATEDIFF(wk, inside.BeginDate, inside.EndDate) * 2) -(CASE WHEN DATENAME(dw, inside.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, inside.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	outside.PlanEarningsAmount,
	Outside.CheckAmountExclMinAdj,
	outside.MinAdj
from #tmpCLDPart2 outside
	inner join #tmpCLDPart2 inside
		on outside.ClaimID = inside.ClaimID
			and outside.ClaimPaymentID = inside.ClaimPaymentID
			and outside.BeginDate <= inside.BeginDate
			and outside.EndDate >= inside.EndDate
			and outside.IdentityID != inside.IdentityID
where (inside.CheckAmount + outside.CheckAmount != 0 or (inside.BeginDate != outside.BeginDate or inside.EndDate != outside.EndDate))
	and inside.CheckAmount > 0
	and outside.CheckAmount < 0 


insert into #tmpCLDPart2
select ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	CheckAmount * DaysInIndexWeek / TotalDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj * DaysInIndexWeek / TotalDays,
	MinAdj
from #tmpCLDPart2NegativeItemsOutsidePositiveItemsDates
	
delete
from #tmpCLDPart2
where exists (select *
			from #tmpCLDPart2NegativeItemsOutsidePositiveItemsDates
			where #tmpCLDPart2.IdentityID = #tmpCLDPart2NegativeItemsOutsidePositiveItemsDates.NegativeIdentityID)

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

	select @IndexBeginDate = dateadd(dd,-14,@IndexBeginDate)
	select @IndexEndDate = dateadd(dd,-14,@IndexEndDate)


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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
from DataIOClaimPayment CP 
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
from DataIOClaimPayment CP 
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
from DataIOClaimPayment CP 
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
from DataIOClaimPayment CP 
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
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
	CheckAmount as CheckAmount,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	0 as NonPayableDays,
	PlanEarningsAmount,
	CheckAmountExclMinAdj,
	MinAdj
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

delete
from #WeeklySummaryValues
where CheckAmount = 0

update valuesNonPayableEmpty
set NonPayableDays = 0 - valuesNonPayablePopulated.TotalDays,
	DaysInIndexWeek = valuesNonPayableEmpty.DaysInIndexWeek - valuesNonPayablePopulated.DaysInIndexWeek,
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


    

  create table #ClaimIDsWithTotalDays
  (
	ClaimID		int,
	ClaimPaymentID int,
	WeeklySummaryID int,
	CheckAmount decimal(15,2),
	TotalDays	int
  )

  insert into #ClaimIDsWithTotalDays
  select ClaimID
	,ClaimPaymentID
	,WeeklySummaryID
	,CheckAmount
	,sum(DaysInIndexWeek)
  from #WeeklySummaryValues
  group by ClaimID
	,ClaimPaymentID
	,WeeklySummaryID
	,CheckAmount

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
	OriginalCheckAmount decimal(15,2),
	AllocatedCheckAmount decimal(15,2),
	PlanEarningsAmount decimal(15,2),
	AllocatedPlanEarningsAmount decimal(15,2),
	BenefitPercent decimal(15,4),
	OriginalCheckAmountExclMinAdj decimal(15,2),
	AllocatedCheckAmountExclMinAdj decimal(15,2),
	MinAdj decimal(15,2)
  )

  insert into #ClaimsWithAmounts
  select CLD.ClaimID,
	CLD.ClaimPaymentID,
	CLD.WeeklySummaryID,
	CLD.PaymentBeginDate,
	CLD.PaymentEndDate,
	CLD.CheckAmount,
	convert(decimal(15,2),CLD.CheckAmount * DaysInIndexWeek / TotalDays),
	CLD.PlanEarningsAmount,
	convert(decimal(15,2),CLD.PlanEarningsAmount * DaysInIndexWeek / 10),
	round(case
		when DaysInIndexWeek = 0
			then 0
		else 
			convert(decimal(15,2),CLD.CheckAmount * DaysInIndexWeek / TotalDays) / 
				convert(decimal(15,2),CLD.PlanEarningsAmount * DaysInIndexWeek / 10)
	end,2),
	CLD.CheckAmountExclMinAdj,
	convert(decimal(15,2),CLD.CheckAmountExclMinAdj * DaysInIndexWeek / TotalDays),
	MinAdj
  From #WeeklySummaryValues CLD    

  create table #ClaimsTotalsWithAmounts
  (
	ClaimID		int,
	ClaimPaymentID int,
	WeeklySummaryID int,
	OriginalCheckAmount decimal(15,2),
	AllocatedCheckAmount decimal(15,2),
	OriginalCheckAmountExclMinAdj decimal(15,2),
	AllocatedCheckAmountExclMinAdj decimal(15,2),
  )

  insert into #ClaimsTotalsWithAmounts
  select ClaimID,
	ClaimPaymentID,
	WeeklySummaryID,
	OriginalCheckAmount,
	convert(decimal(15,2),sum(AllocatedCheckAmount)) as AllocatedCheckAmount,
	OriginalCheckAmountExclMinAdj,
	convert(decimal(15,2),sum(AllocatedCheckAmountExclMinAdj)) as AllocatedCheckAmount
  from #ClaimsWithAmounts
  group by ClaimID,
	ClaimPaymentID,
	WeeklySummaryID,
	OriginalCheckAmount,
	OriginalCheckAmountExclMinAdj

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
	set AllocatedCheckAmountExclMinAdj = #ClaimsWithAmounts.AllocatedCheckAmountExclMinAdj + #ClaimsTotalsWithAmounts.OriginalCheckAmountExclMinAdj - #ClaimsTotalsWithAmounts.AllocatedCheckAmountExclMinAdj
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsTotalsWithAmounts.OriginalCheckAmountExclMinAdj != #ClaimsTotalsWithAmounts.AllocatedCheckAmountExclMinAdj
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmountExclMinAdj = #ClaimsTotalsWithAmounts.OriginalCheckAmountExclMinAdj
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and #ClaimsTotalsWithAmounts.OriginalCheckAmountExclMinAdj != #ClaimsTotalsWithAmounts.AllocatedCheckAmountExclMinAdj
					and #ClaimsWithAmounts.AllocatedCheckAmountExclMinAdj != 0)


  create table #GroupedClaimsWithAmounts
  (
	GroupID int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	AllocatedAmount decimal(15,2),
	BenefitPercent decimal(15,4),
	AllocatedCheckAmountExclMinAdj decimal(15,2),
	MinAdj decimal(15,2)

  )

  
  create table #SummaryGroupedClaimsWithAmounts
  (
	SummaryID int identity(1,1),
	OriginalOutsideGroupID int,
	OriginalInsideGroupID int,
	OriginalInside2GroupID int,
	OriginalInside3GroupID int,
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	AllocatedAmount decimal(15,2),
	BenefitPercent decimal(15,4),
	MinAdj decimal(15,2)

  )

  
  insert into #GroupedClaimsWithAmounts
  select ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	convert(decimal(15,2),sum(AllocatedCheckAmount)),
	BenefitPercent,
	convert(decimal(15,2),sum(AllocatedCheckAmountExclMinAdj)),
	0
  from #ClaimsWithAmounts
  group by ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	BenefitPercent

	update #GroupedClaimsWithAmounts
	set MinAdj = #ClaimsWithAmounts.MinAdj
	from #GroupedClaimsWithAmounts
		inner join #ClaimsWithAmounts
			on #GroupedClaimsWithAmounts.ClaimID = #ClaimsWithAmounts.ClaimID
				and #GroupedClaimsWithAmounts.ClaimPaymentID = #ClaimsWithAmounts.ClaimPaymentID
				and #ClaimsWithAmounts.MinAdj != 0


declare @RowsAffected int = 1

while (@RowsAffected > 0)
begin

insert into #SummaryGroupedClaimsWithAmounts
	select top 1 outside.GroupID,
	inside.GroupID,
	inside2.GroupID,
	inside3.GroupID,
	outside.ClaimID,
	outside.ClaimPaymentID,
	outside.BeginDate,
	outside.EndDate,
	inside.AllocatedAmount + outside.AllocatedAmount + isnull(inside2.AllocatedAmount,0) + isnull(inside3.AllocatedAmount,0),
	outside.BenefitPercent,
	inside.MinAdj
  from #GroupedClaimsWithAmounts outside
	inner join #GroupedClaimsWithAmounts inside
		on outside.ClaimID = inside.ClaimID
			and outside.ClaimPaymentID = inside.ClaimPaymentID
			and outside.BeginDate <= inside.BeginDate
			and outside.EndDate >= inside.EndDate
			and outside.GroupID != inside.GroupID
	left join #GroupedClaimsWithAmounts inside2
		on outside.ClaimID = inside2.ClaimID
			and outside.ClaimPaymentID = inside2.ClaimPaymentID
			and outside.BeginDate <= inside2.BeginDate
			and outside.EndDate >= inside2.EndDate
			and outside.GroupID != inside2.GroupID
			and inside.GroupID != inside2.GroupID
	left join #GroupedClaimsWithAmounts inside3
		on outside.ClaimID = inside3.ClaimID
			and outside.ClaimPaymentID = inside3.ClaimPaymentID
			and outside.BeginDate <= inside3.BeginDate
			and outside.EndDate >= inside3.EndDate
			and outside.GroupID != inside3.GroupID
			and inside.GroupID != inside3.GroupID
			and inside2.GroupID != inside3.GroupID
	where inside.AllocatedAmount + outside.AllocatedAmount + isnull(inside2.AllocatedAmount,0) + isnull(inside3.AllocatedAmount,0) != 0
	and inside.AllocatedAmount != 0
	and outside.AllocatedAmount != 0
	and not exists (select *
					from #SummaryGroupedClaimsWithAmounts sumGrp
					where inside.ClaimID = sumGrp.ClaimID
						and inside.ClaimPaymentID = sumGrp.ClaimPaymentID
						and (inside.GroupID = sumGrp.OriginalInsideGroupID
							or inside.GroupID = sumGrp.OriginalOutsideGroupID
							or isnull(inside2.GroupID,0) = sumGrp.OriginalInsideGroupID
							or isnull(inside2.GroupID,0) = sumGrp.OriginalOutsideGroupID
							or isnull(inside3.GroupID,0) = sumGrp.OriginalInsideGroupID
							or isnull(inside3.GroupID,0) = sumGrp.OriginalOutsideGroupID
							or outside.GroupID = sumGrp.OriginalInsideGroupID
							or outside.GroupID = sumGrp.OriginalOutsideGroupID
							))

	select @RowsAffected = @@rowcount
end
  



  insert into #SummaryGroupedClaimsWithAmounts
  select -1,
	-1,
	-1,
	-1,
	ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	AllocatedAmount,
	BenefitPercent,
	MinAdj
  from #GroupedClaimsWithAmounts
  where not exists (select *
					from #SummaryGroupedClaimsWithAmounts
					where #SummaryGroupedClaimsWithAmounts.OriginalInsideGroupID = #GroupedClaimsWithAmounts.GroupID)
  and not exists (select *
					from #SummaryGroupedClaimsWithAmounts
					where #SummaryGroupedClaimsWithAmounts.OriginalOutsideGroupID = #GroupedClaimsWithAmounts.GroupID)
  and not exists (select *
					from #SummaryGroupedClaimsWithAmounts
					where isnull(#SummaryGroupedClaimsWithAmounts.OriginalInside2GroupID,0) = #GroupedClaimsWithAmounts.GroupID)
  and not exists (select *
					from #SummaryGroupedClaimsWithAmounts
					where isnull(#SummaryGroupedClaimsWithAmounts.OriginalInside3GroupID,0) = #GroupedClaimsWithAmounts.GroupID)
  and AllocatedAmount != 0

  create table #CheckDetails
  (
	CheckID int identity(1,1),
	ClaimID int,
	ClaimPaymentID int,
	DateID	int,
	SummaryID int,
	BeginDate datetime,
	EndDate datetime,
	AllocatedAmount decimal(15,2),
	BenefitPercent decimal(15,4),
	MinAdj decimal(15,2)
  )

  create table #CheckSummary
  (
	CheckSummaryID int identity(1,1),
	ClaimID int,
	ClaimPaymentID int,
	DateID	int,
	BeginDate datetime,
	EndDate datetime,
	AllocatedAmount decimal(15,2),
	BenefitPercent decimal(15,4),
	MinAdj decimal(15,2)
  )


  insert into #CheckDetails
  select sum1.ClaimID,
	sum1.ClaimPaymentID,
	DateID,
	sum1.SummaryID,
	sum1.BeginDate,
	sum1.EndDate,
	sum1.AllocatedAmount,
	sum1.BenefitPercent,
	sum1.MinAdj
  from #SummaryGroupedClaimsWithAmounts sum1
	inner join #SummaryGroupedClaimsWithAmounts sum2
		on sum1.ClaimID = sum2.ClaimID
			and sum1.ClaimPaymentID = sum2.ClaimPaymentID
			and sum1.SummaryID != sum2.SummaryID
			and sum1.BenefitPercent = sum2.BenefitPercent
	inner join #CompleteDates compDates
		on sum1.BeginDate >= compDates.BeginDate
			and sum1.EndDate <= compDates.EndDate
			and sum2.BeginDate >= compDates.BeginDate
			and sum2.EndDate <= compDates.EndDate

	insert into #CheckSummary
	select ClaimID,
		ClaimPaymentID,
		DateID,
		min(BeginDate),
		max(EndDate),
		convert(decimal(15,2),sum(AllocatedAmount)),
		BenefitPercent,
		MinAdj
	from #CheckDetails
	group by ClaimID,
		ClaimPaymentID,
		DateID,
		BenefitPercent,
		MinAdj

	delete
	from #SummaryGroupedClaimsWithAmounts
	where exists (select *
				from #CheckDetails
				where #SummaryGroupedClaimsWithAmounts.SummaryID = #CheckDetails.SummaryID)

	insert into #SummaryGroupedClaimsWithAmounts
	select -1,
		-1,
		-1,
		-1,
		ClaimID,
		ClaimPaymentID,
		BeginDate,
		EndDate,
		AllocatedAmount,
		BenefitPercent,
		MinAdj
	from #CheckSummary


	create table #SummaryRecordsToUpdate
	(
		SummaryID	int,
		ClaimID		int,
		ClaimPaymentID int,
		MinAdj		decimal(15,2),
		RemainingMinAdj	decimal(15,2),
		Adjustment decimal(15,2),
		PositiveAllocatedAmount decimal(15,2),
		NegativeAdjustmentAllocated decimal(15,2)
	)

	create table #SummaryRecordsToUpdateTotals
	(
		MinSummaryID int,
		ClaimID		int,
		ClaimPaymentID int,
		MinAdj		decimal(15,2),
		Adjustment decimal(15,2)
	)

	insert into #SummaryRecordsToUpdate
	select SummaryID,
		ClaimID,
		ClaimPaymentID,
		MinAdj,
		MinAdj,
		0,
		0,
		0
	from #SummaryGroupedClaimsWithAmounts
	where MinAdj > 0
	and AllocatedAmount < 0
	
	update #SummaryRecordsToUpdate
	set Adjustment = case
						when abs(AllocatedAmount) <= #SummaryRecordsToUpdate.MinAdj
							then abs(AllocatedAmount)
					else
						#SummaryRecordsToUpdate.MinAdj
					end

	from #SummaryRecordsToUpdate
		inner join #SummaryGroupedClaimsWithAmounts
			on #SummaryRecordsToUpdate.SummaryID = #SummaryGroupedClaimsWithAmounts.SummaryID

	insert into #SummaryRecordsToUpdateTotals
	select min(SummaryID),
		ClaimID,
		ClaimPaymentID,
		MinAdj,
		convert(decimal(15,2),sum(Adjustment))
	from #SummaryRecordsToUpdate
	group by ClaimID,
		ClaimPaymentID,
		MinAdj


	insert into #SummaryRecordsToUpdate
	select SummaryID,
		ClaimID,
		ClaimPaymentID,
		MinAdj,
		MinAdj,
		0,
		AllocatedAmount,
		0
	from #SummaryGroupedClaimsWithAmounts
	where MinAdj > 0
	and AllocatedAmount > 0


DECLARE updateRemainingAdjCursor CURSOR
READ_ONLY
FOR 
select u.SummaryID,
	u.ClaimID,
	u.ClaimPaymentID,
	u.MinAdj,
	u.RemainingMinAdj,
	u.Adjustment,
	u.PositiveAllocatedAmount,
	u.NegativeAdjustmentAllocated,
	t.Adjustment 
from #summaryRecordsToUpdate u
	inner join #SummaryRecordsToUpdateTotals t
		on u.claimid = t.claimid
			and u.claimpaymentid = t.claimpaymentid
order by SummaryID

DECLARE @SummaryID int, @ClaimID int, @ClaimPaymentID int, @MinAdj decimal(15,2)
declare @RemainingMinAdj decimal(15,2), @Adjustment decimal(15,2)
declare @PositiveAllocatedAmount decimal(15,2)
declare @NegativeAdjustmentAllocated decimal(15,2)
declare @CalculatedAdj decimal(15,2)
declare @CalculatedRemainingAdj decimal(15,2)
declare @TotalNegativeAdjustmentToAllocate decimal(15,2)

OPEN updateRemainingAdjCursor

FETCH NEXT FROM updateRemainingAdjCursor INTO @SummaryID, @ClaimID, @ClaimPaymentID, @MinAdj, 
											@RemainingMinAdj, @Adjustment, @PositiveAllocatedAmount, 
											@NegativeAdjustmentAllocated, @TotalNegativeAdjustmentToAllocate
WHILE (@@fetch_status <> -1)
BEGIN
	IF (@@fetch_status <> -2)
	BEGIN
		if @Adjustment > 0 and @RemainingMinAdj > 0
		begin
			select @CalculatedAdj = case
									when @RemainingMinAdj >= @Adjustment
										then @Adjustment
									else
										@RemainingMinAdj
								end

			select @CalculatedRemainingAdj = @RemainingMinAdj - @Adjustment

			update #SummaryRecordsToUpdate
			set RemainingMinAdj = @CalculatedRemainingAdj
			where ClaimID = @ClaimID
				and ClaimPaymentID = @ClaimPaymentID
				and Adjustment > 0
				and RemainingMinAdj > 0

			update #SummaryGroupedClaimsWithAmounts
			set AllocatedAmount = AllocatedAmount + @CalculatedAdj
			where SummaryID = @SummaryID
				
		end

		if @PositiveAllocatedAmount > 0 and @TotalNegativeAdjustmentToAllocate > @NegativeAdjustmentAllocated
		begin
			update #SummaryGroupedClaimsWithAmounts
			set AllocatedAmount = AllocatedAmount - @TotalNegativeAdjustmentToAllocate
			where claimid = @ClaimID
				and ClaimPaymentID = @ClaimPaymentID
				and SummaryID = @SummaryID

			update #SummaryRecordsToUpdate
			set NegativeAdjustmentAllocated = @TotalNegativeAdjustmentToAllocate
			where ClaimID = @ClaimID
				and ClaimPaymentID = @ClaimPaymentID
				and PositiveAllocatedAmount > 0
		end
			
	END
	FETCH NEXT FROM updateRemainingAdjCursor INTO @SummaryID, @ClaimID, @ClaimPaymentID, @MinAdj, 
											@RemainingMinAdj, @Adjustment, @PositiveAllocatedAmount, 
											@NegativeAdjustmentAllocated, @TotalNegativeAdjustmentToAllocate
END

CLOSE updateRemainingAdjCursor
DEALLOCATE updateRemainingAdjCursor
        
delete
from #SummaryGroupedClaimsWithAmounts
where AllocatedAmount = 0

                        
/******************************************************************                        
Header Record Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Header Record Mapping'                         
                        
Select @key = 'HD'                        
                        
Insert Into DataIOGenericBAS (                        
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
 Field4)                        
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
 '01',                   -- Field1              
 'STD Claims',                 -- Field2              
 convert(char(8),@RunDate,112),             -- Field3              
 null                   -- Field4              
                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                        
If @@ERROR != 0                         
Begin                        
 Set @intError = 1                         
 Goto ERRORHANDLER                         
End                        
                        
              
                        
/******************************************************************                        
 Detail Mapping - Payments                        
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Payments'                        
                
Insert Into DataIOGenericBAS (                        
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
 Field6,            
 Field7,            
 Field8)                        
      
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
 CAST(CP.ClaimID as Varchar) , -- KeyField2                  
 convert(varchar(10),GCWA.BeginDate,112) + '-' + convert(varchar(10),GCWA.EndDate,112),      -- KeyField3                   
 right('0000000' + RTRIM(isnull(EID.EmployeeID,ICI.EmployeeID)),7) AS EEID,         -- EmployeeID (field1)          
 replace(ME.SSN,'-','') as SSN,	-- SSN (Field2)
 0 as Hours, -- Hours (Field3)
 case
	when IP.EligibilityGroupLabelCode in ( '011', '012', '013')
		then 'BOND'
	else
		'DIS'
end as Element, -- Element (Field4)
c.ClaimID, -- ClaimID (Field5)
REPLACE(RTRIM(REPLACE(REPLACE(RTRIM(REPLACE(GCWA.AllocatedAmount,'0',' ')),' ','0'),'.',' ')),' ','.'), -- Amount (Field6)
replace(Convert( char(10),GCWA.BeginDate,110),'-',''), -- Payment From Date (Field7)
replace(Convert( char(10),GCWA.EndDate,110),'-','') -- Payment To Date (Field8)
      
From DataIOClaimPayment CP                        
 Inner Join DataIOClaim C                        
  On CP.ClaimID = C.ClaimID                        
  And CP.SubscriberID = C.SubscriberID                        
  And CP.mapJobID = C.mapJobID                     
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
  And EMP.TaxPayerID = C.SubscriberID       -- Replace (Me.SSN,'-','')        
 INNER JOIN DataIOClaimPaymentDetail CPD                       
  ON CP.SubscriberID = CPD.SubscriberID                      
  AND CP.ClaimID = CPD.ClaimID                      
  AND CP.mapJobID = CPD.mapJobID        
Inner Join DataIOInsuredClaimInfo ICI
 On C.ClaimID = ICI.ClaimID
 And C.mapJobID = ICI.mapJobID
 Inner Join #SummaryGroupedClaimsWithAmounts GCWA    
  on GCWA.ClaimID = CP.ClaimID     
	and GCWA.ClaimPaymentID = CP.ClaimPaymentID       
 Left Join #tmpEmpID EID    
  on EID.EmployeeTaxPayerID = REPLACE(ME.SSN,'-','')                 
 --Inner Join #Dates CLD        
 -- on CLD.ClaimID = C.ClaimID                
 Left Join DataIOIndividualPlan IP          
  On IP.mapJobID = C.mapJobID          
  And IP.ClaimID = C.ClaimID                        
 Where CP.mapJobID = @intJobID          
 AND CP.ServiceTypeCode in ('PYL')          
  And CPD.ComponentAmount <> 0                      
  And Convert(VarChar(10),CP.ExtractDate,112) >= @BeginExtractDate
  AND Convert(VarChar(10),CP.ExtractDate,112) <= @EndExtractDate
--  And IA.PolicyId in ( '00599955')          
--  AND IA.PayGroupID = '003'              
    
          
--/***********         
--Remove 0 amount records  
--***********/        
  
--Update DI  
--set mapErrorCode = 99  
--From DataIOGenericBAS DI   
--where DI.Field5 = '00000000000'                
--and DI.mapJobID = @intJobID  
           
                     
                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                        
If @@ERROR != 0                         
Begin                        
 Set @intError = 1                         
 Goto ERRORHANDLER                         
End                        
                        
                 
                        
/******************************************************************                          
  Trailer Record Mapping                          
*******************************************************************/                          
Set @varLogMsg = 'Trailer Record Mapping'                                        
Select @key = 'T'                        
                        
Insert Into DataIOGenericBAS (                        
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
 Field4)                        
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
 '99',      -- RecordType              
 RIGHT('0000000000' + Convert(varchar,Count(*)),10),             -- File Count              
 RIGHT('000000000000000' + (REPLACE(Convert(varchar,SUM(cast(Field5 as decimal(18,2)) * case when Field6 = '-' then -1.00 else 1.00 end )),'.','')),15), -- Amount              
 null              
From DataIOGenericBAS      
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
drop table #GroupedClaimsWithAmounts
drop table #SummaryGroupedClaimsWithAmounts
drop table #TmpEmpID
drop table #CompleteDates
drop table #CheckDetails
drop table #CheckSummary
drop table #tmpCLDPart2NegativeItemsOutsidePositiveItemsDates
drop table #WeeklySummaryValues    
       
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
go
