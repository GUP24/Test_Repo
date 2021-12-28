Create Procedure stage.sp_TCS_JobLogic_Unum_Payroll_WeeklyV2                    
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
Purpose : This Proc will run job-specific logic for Unum Group Payroll                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Ray Shannon 02-March-2017                        
                        
History :                        
                          
Notes : (Copy of sp_TCS_JobLogic_Unum_Payroll_Weekly)                          
                        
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
 SELECT DISTINCT     
 EmployeeTaxpayerID,    
 EmployeeID    
 INTO #TmpEmpID    
 FROM ArchiveUnumTCSDemoHistory    
 WHERE mapArchiveIsCurrent = 1    
 AND CustomerNumber =    
 (    
   SELECT SourceExternalID FROM mapEmployers    
   WHERE mapEmployersID = @intClientID    
 )    


    create table #TmpCLD
(
	IdentityID int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	ExtractDate varchar(10),
	BeginDate	varchar(10),
	EndDate		varchar(10),
	NonPayablePeriodBeginDate varchar(10),
	NonPayablePeriodEndDate varchar(10),
	PerAmount	decimal(15,2),
	GrossWeeklyBenefit	decimal(15,2)
)

insert INTO #TmpCLD    
 select Distinct     
  C.ClaimID,     
  CP.ClaimPaymentID,
  Convert(VarChar(10),    
  CAST(CP.ExtractDate as DATE),112) AS EXTRACTDATE,     
  Convert(VarChar(10),
	case 
		when COMPRef.ComponentCode in ('OVPR')
			then CP.PaymentPeriodBeginDate
		else
			CPD.BeginDate
	end,112) as BEGINDATE,     
  Convert(VarChar(10),
	case
		when COMPRef.ComponentCode in ('OVPR')
			then CP.PaymentPeriodEndDate
		else
			CPD.EndDate
	end,112) AS ENDDATE,
  convert(varchar(10),CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  convert(varchar(10),CPD.BeginDate,112)
  end) as       NonPayablePeriodBeginDate ,
  convert(varchar(10),CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  convert(varchar(10),CPD.EndDate,112)
  end) as       NonPayablePeriodEndDate, 
 case -- PerAmount
  --WHEN COMPRef.ComponentCode in ('PER','WCT','WCP','ESTWC','ETSS','FSS','PSS','ESTSD','SD','EO','3RDPTY','AUTOLB','NOF','OVPR')  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  -- CPD.ComponentAmount
  WHEN COMPRef.ComponentCode in ('OVPR')    THEN                       
   CPD.ComponentAmount
  WHEN COMPRef.ComponentCategoryCode in ('OFF','RED')  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount
else 0
	end as PerAmount,                     
 CASE   --GrossWeeklyBenefit                                          
 WHEN COMPRef.ComponentCategoryCode='BEN'  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
 else 0
 END as GrossWeeklyBenefit                           

     
     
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
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
  Left Join DataIOIndividualPlan IP      
   On IP.mapJobID = C.mapJobID      
   And IP.ClaimID = C.ClaimID                    
     
 Where CP.mapJobID = @intJobID      
 AND CP.ServiceTypeCode in ('PYL')      
 And CP.ClaimPaymentAmount <> 0                  
 --And Convert(VarChar(10),CP.ExtractDate,112) >= Convert(VarChar(10),DATEADD(DAY, (-7-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)    
 --AND Convert(VarChar(10),CP.ExtractDate,112) <= Convert(VarChar(10),DATEADD(DAY, (6-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)    
 And IA.PolicyId in ( '00599955')      
 AND IA.PayGroupID = '004'    
 
 Order BY C.ClaimID, BeginDate asc    
    

    
create table #tmpCLDPart2
(
	IdentityID int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	Per			bit,
	OriginalPerIdentityID int,
	ExtractDate varchar(10),
	BeginDate	varchar(10),
	EndDate		varchar(10),
	NonPayablePeriodBeginDate varchar(10),
	NonPayablePeriodEndDate varchar(10),
	PerAmount	decimal(15,2),
	GrossWeeklyBenefit	decimal(15,2)
)


insert into #tmpCLDPart2
select ClaimID,
	ClaimPaymentID,
	convert(bit,1) as Per,
	null as OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	convert(decimal(15,2),sum(PerAmount)) as PerAmount,
	convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit

from #TmpCLD
where NonPayablePeriodBeginDate is not null
and PerAmount != 0
group by ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate
having sum(PerAmount) != 0
order by ClaimID, BeginDate asc

insert into #tmpCLDPart2
select ClaimID,
	ClaimPaymentID,
	0 as Per,
	null as OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	convert(decimal(15,2),sum(PerAmount)) as PerAmount,
	convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit
from #TmpCLD
where NonPayablePeriodBeginDate is not null
and GrossWeeklyBenefit != 0
group by ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate
having sum(PerAmount) = 0
order by ClaimID, ClaimPaymentID, BeginDate asc


insert into #tmpCLDPart2
select ClaimID,
	ClaimPaymentID,
	1 as Per,
	null as OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	convert(varchar(10),null) as NonPayablePeriodBeginDate,
	convert(varchar(10),null) as NonPayablePeriodEndDate,
	convert(decimal(15,2),sum(PerAmount)) as PerAmount,
	convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit
from #tmpCLD
where not exists (select *
				from #tmpCLDPart2
				where #tmpCLDPart2.ClaimID = #tmpCLD.ClaimID
				and #tmpCLDPart2.ClaimPaymentID = #tmpCLD.ClaimPaymentID
				and #tmpCLDPart2.Per = 1)
and PerAmount != 0
group by ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate
having sum(PerAmount) != 0

insert into #tmpCLDPart2
select ClaimID,
	ClaimPaymentID,
	0 as Per,
	null as OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	convert(varchar(10),null) as NonPayablePeriodBeginDate,
	convert(varchar(10),null) as NonPayablePeriodEndDate,
	convert(decimal(15,2),sum(PerAmount)) as PerAmount,
	convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit
from #tmpCLD
where not exists (select *
				from #tmpCLDPart2
				where #tmpCLDPart2.ClaimID = #tmpCLD.ClaimID
				and #tmpCLDPart2.ClaimPaymentID = #tmpCLD.ClaimPaymentID
				and #tmpCLDPart2.Per = 0)
and GrossWeeklyBenefit != 0
group by ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate
having sum(PerAmount) = 0

update #tmpCLDPart2
set OriginalPerIdentityID = #TmpCLD.IdentityID
from #TmpCLD
where #TmpCLD.ClaimID = #tmpCLDPart2.ClaimID
and #tmpCLD.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
and #TmpCLD.BeginDate = #tmpCLDPart2.BeginDate
and #TmpCLD.EndDate = #tmpCLDPart2.EndDate
and #TmpCLD.PerAmount != 0
and #tmpCLDPart2.Per = 1
    
/************************************    
Build Temp Table #Dates    
***********************************/    
    
create table #Dates      
(    
 ClaimID int,   
 ClaimPaymentID int,
 Per bit, 
 OriginalPerIdentityID int,
 WeekNumber int,      
 BeginDate  date,      
 EndDate   date,
 NonPayableBeginDate date,
 NonPayableEndDate date,
 DaysInIndexWeek int,
 NonPayableDaysInIndexWeek int,
 TotalDays int,
 PerAmount decimal(15,2),
 GrossWeeklyBenefit decimal(15,2)   
) 



declare ClaimIDCur Cursor For    
Select distinct ClaimID, ClaimPaymentID, Per, OriginalPerIdentityID, BeginDate, EndDate, PerAmount, GrossWeeklyBenefit 
from #tmpCLDPart2    
    
declare @ClaimID int    
declare @ClaimPaymentID int
--declare @WeekNumber int    
declare @BeginDate Date    
declare @EndDate Date    
declare @PerAmount decimal(15,2)
declare @GrossWeeklyBenefit decimal(15,2)    
declare @Per bit
declare @OriginalPerIdentityID int
declare @RangeBeginDate date      
declare @RangeEndDate date        
declare @IndexBeginDate date      
declare @IndexEndDate date       
declare @CalcBeginDate date
declare @CalcEndDate date    
    

Open ClaimIDCur    
Fetch Next from ClaimIDCur into @ClaimID, @ClaimPaymentID, @Per, @OriginalPerIdentityID, @BeginDate, @EndDate, @PerAmount, @GrossWeeklyBenefit
 

    
While(@@FETCH_STATUS = 0)    
begin    
 select @RangeBeginDate =  Convert(VarChar(10),@BeginDate ,112)    
 select @RangeEndDate =  Convert(VarChar(10),@EndDate,112)    
 select @IndexBeginDate =  Convert(VarChar(10),@BeginDate,112)      
 select @IndexEndDate =  Convert(VarChar(10),@EndDate,112)     
     
declare @MaxInt int = datediff(ww,@RangeBeginDate, @RangeEndDate) + 1
--declare @MaxInt int = DATEPART(WEEK, @RangeEndDate) - DATEPART(WEEK, @RangeBeginDate) + 1    
declare @Index int = @MaxInt    
 
 while (@Index >= 1)  
begin  

select @CalcBeginDate = case
	when @Index = 1 then @RangeBeginDate -- start Date of Payment
	when @Index = @MaxInt and DATEPART(DW, @RangeEndDate) = 1  Then  @RangeEndDate
	when @Index = @MaxInt and DATEPART(DW, @RangeEndDate) <> 1  Then DATEADD(wk, DATEDIFF(wk, 7, @RangeEndDate), 6)
	else dateAdd(day,-7,@IndexBeginDate) end

select @CalcEndDate = case	
	When @Index = @MaxInt Then @RangeEndDate -- end Date of Payment 
	else dateAdd(day,-1,@IndexBeginDate) end

select @IndexBeginDate = @CalcBeginDate
select @IndexEndDate = @CalcEndDate

 insert into #Dates  
 select @ClaimID as ClaimID,
 @ClaimPaymentID as ClaimPaymentID,
 @Per,
 @OriginalPerIdentityID,
 @Index,
 @CalcBeginDate,
 @CalcEndDate,
 --case
	--when @Index = 1 then @RangeBeginDate -- start Date of Payment
	--when @Index = @MaxInt and DATEPART(DW, @RangeEndDate) = 1  Then  @RangeEndDate
	--when @Index = @MaxInt and DATEPART(DW, @RangeEndDate) <> 1  Then DATEADD(wk, DATEDIFF(wk, 6, @RangeEndDate), 5)
	--else dateAdd(day,-7,(select #Dates.BeginDate from #Dates where #Dates.WeekNumber = @Index + 1 and ClaimID = @ClaimID ))end,--@IndexEndDate END,
 --case	
	--When @Index = @MaxInt Then @RangeEndDate -- end Date of Payment 
	--else dateAdd(day,-1,(select #Dates.BeginDate from #Dates where #Dates.WeekNumber = @Index + 1 and ClaimID = @ClaimID))end,--@IndexBeginDate End  
	null as NonPayableBeginDate,
	null as NonPayableEndDate,
	0 as DaysInIndexWeek,
	0 as NonPayableDaysInIndexWeek,
	0 as TotalDays,
	@PerAmount,
	@GrossWeeklyBenefit

	

 select @Index = @Index - 1

end  
    
	
	  
update #Dates
set NonPayableBeginDate = #tmpCLD.NonPayablePeriodBeginDate,
	NonPayableEndDate = #Dates.EndDate
from #tmpCLD
where #Dates.ClaimID = #tmpCLD.ClaimID
and #Dates.ClaimPaymentID = #tmpCLD.ClaimPaymentID
and #tmpCLD.NonPayablePeriodBeginDate is not null
and #tmpCLD.NonPayablePeriodBeginDate >= #Dates.BeginDate
and #tmpCLD.NonPayablePeriodBeginDate <= #Dates.EndDate
and #tmpCLD.NonPayablePeriodEndDate > #Dates.EndDate

update #Dates
set NonPayableBeginDate = #Dates.BeginDate,
	NonPayableEndDate = #tmpCLD.NonPayablePeriodEndDate
from #tmpCLD
where #Dates.ClaimID = #tmpCLD.ClaimID
and #Dates.ClaimPaymentID = #tmpCLD.ClaimPaymentID
and #tmpCLD.NonPayablePeriodBeginDate is not null
and #tmpCLD.NonPayablePeriodBeginDate < #Dates.BeginDate
and #tmpCLD.NonPayablePeriodEndDate <= #Dates.EndDate
and #tmpCLD.NonPayablePeriodEndDate >= #Dates.BeginDate

update #Dates
set NonPayableBeginDate = #Dates.BeginDate,
	NonPayableEndDate = #Dates.EndDate
from #tmpCLD
where #Dates.ClaimID = #tmpCLD.ClaimID
and #Dates.ClaimPaymentID = #tmpCLD.ClaimPaymentID
and #tmpCLD.NonPayablePeriodBeginDate is not null
and #tmpCLD.NonPayablePeriodBeginDate < #Dates.BeginDate
and #tmpCLD.NonPayablePeriodEndDate > #Dates.EndDate

update #Dates
set NonPayableBeginDate = #tmpCLD.NonPayablePeriodBeginDate,
	NonPayableEndDate = #tmpCLD.NonPayablePeriodEndDate
from #tmpCLD
where #Dates.ClaimID = #tmpCLD.ClaimID
and #Dates.ClaimPaymentID = #tmpCLD.ClaimPaymentID
and #tmpCLD.NonPayablePeriodBeginDate is not null
and #tmpCLD.NonPayablePeriodBeginDate >= #Dates.BeginDate
and #tmpCLD.NonPayablePeriodEndDate <= #Dates.EndDate

update #Dates
set NonPayableDaysInIndexWeek = (DATEDIFF(dd, NonPayableBeginDate, NonPayableEndDate) + 1) -(DATEDIFF(wk, NonPayableBeginDate, NonPayableEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayableBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayableEndDate) = 'Saturday' THEN 1 ELSE 0 END)
where NonPayableBeginDate is not null

  
  Fetch Next from ClaimIDCur into @ClaimID, @ClaimPaymentID, @Per, @OriginalPerIdentityID, @BeginDate, @EndDate, @PerAmount, @GrossWeeklyBenefit
END    
CLOSE ClaimIDCur    
DEALLOCATE ClaimIDCur    


  update #Dates
  set DaysInIndexWeek = (DATEDIFF(dd, BeginDate, EndDate) + 1) -(DATEDIFF(wk, BeginDate, EndDate) * 2) -(CASE WHEN DATENAME(dw, BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, EndDate) = 'Saturday' THEN 1 ELSE 0 END)


update #Dates
set DaysInIndexWeek = DaysInIndexWeek - NonPayableDaysInIndexWeek


  create table #ClaimIDsWithTotalDays
  (
	ClaimID		int,
	ClaimPaymentID int,
	Per			bit,
	GrossWeeklyBenefit decimal(15,2),
	PerAmount decimal(15,2),
	OriginalPerIdentityID int,
	TotalDays	int
  )

  insert into #ClaimIDsWithTotalDays
  select ClaimID
	,ClaimPaymentID
	,Per
	,GrossWeeklyBenefit
	,PerAmount
	,OriginalPerIdentityID
	,sum(DaysInIndexWeek)
  from #Dates
  group by ClaimID
	,ClaimPaymentID
	,Per
	,GrossWeeklyBenefit
	,PerAmount
	,OriginalPerIdentityID

  update #Dates
  set TotalDays = #ClaimIDsWithTotalDays.TotalDays
  from #ClaimIDsWithTotalDays
  where #Dates.ClaimID = #ClaimIDsWithTotalDays.ClaimID
  and #Dates.ClaimPaymentID = #ClaimIDsWithTotalDays.ClaimPaymentID
  and #Dates.Per = #ClaimIDsWithTotalDays.Per
  and #Dates.GrossWeeklyBenefit = #ClaimIDsWithTotalDays.GrossWeeklyBenefit
  and #Dates.PerAmount = #ClaimIDsWithTotalDays.PerAmount
  and isnull(#Dates.OriginalPerIdentityID,-1) = isnull(#ClaimIDsWithTotalDays.OriginalPerIdentityID,-1)


  create table #ClaimsWithAmounts
  (
	ClaimID		int,
	ClaimPaymentID int,
	WeekNumber int,
	Per			bit,
	OriginalPerIdentityID int,
	BeginDate  date,      
	EndDate   date,
	OriginalPerAmount decimal(15,2),
	OriginalGrossWeeklyBenefit decimal(15,2),
	AllocatedPerAmount decimal(15,2),
	AllocatedGrossWeeklyBenefit decimal(15,2)
  )

  insert into #ClaimsWithAmounts
  select CLD.ClaimID,
	CLD.ClaimPaymentID,
	CLD.WeekNumber,
	Per,
	CLD.OriginalPerIdentityID,
	CLD.BeginDate,
	CLD.EndDate,
	CLD.PerAmount,
	CLD.GrossWeeklyBenefit,
	convert(decimal(15,2),CLD.PerAmount * DaysInIndexWeek / TotalDays),
	convert(decimal(15,2),CLD.GrossWeeklyBenefit * DaysInIndexWeek / TotalDays)

  From DataIOClaimPayment CP                    
	Inner Join #Dates CLD    
		on CLD.ClaimID = CP.ClaimID    
			and CLD.ClaimPaymentID = CP.ClaimPaymentID        
 Where CP.mapJobID = @intJobID      
 AND CP.ServiceTypeCode in ('PYL')      
  And CP.ClaimPaymentAmount <> 0                  
  --And Convert(VarChar(10),CP.ExtractDate,112) >= Convert(VarChar(10),DATEADD(DAY, (-7-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)  
  --AND Convert(VarChar(10),CP.ExtractDate,112) <= Convert(VarChar(10),DATEADD(DAY, (6-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)                      

  create table #ClaimsTotalsWithAmounts
  (
	ClaimID		int,
	ClaimPaymentID int,
	Per bit,
	OriginalPerIdentityID int,
	OriginalPerAmount decimal(15,2),
	OriginalGrossWeeklyBenefit decimal(15,2),
	AllocatedPerAmount decimal(15,2),
	AllocatedGrossWeeklyBenefit decimal(15,2)
  )

  insert into #ClaimsTotalsWithAmounts
  select ClaimID,
	ClaimPaymentID,
	Per,
	OriginalPerIdentityID,
	OriginalPerAmount,
	OriginalGrossWeeklyBenefit,
	convert(decimal(15,2),sum(AllocatedPerAmount)) as AllocatedPerAmount,
	convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) as AllocatedGrossWeeklyBenefit
  from #ClaimsWithAmounts
  group by ClaimID,
	ClaimPaymentID,
	Per,
	OriginalPerIdentityID,
	OriginalPerAmount,
	OriginalGrossWeeklyBenefit


	update #ClaimsWithAmounts
	set AllocatedPerAmount = #ClaimsWithAmounts.AllocatedPerAmount + #ClaimsTotalsWithAmounts.OriginalPerAmount - #ClaimsTotalsWithAmounts.AllocatedPerAmount
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.Per = #ClaimsTotalsWithAmounts.Per
	and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(#ClaimsTotalsWithAmounts.OriginalPerIdentityID,-1)
	and #ClaimsTotalsWithAmounts.OriginalPerAmount != #ClaimsTotalsWithAmounts.AllocatedPerAmount
	and WeekNumber = (select min(WeekNumber)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.Per = c2.Per
					and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(c2.OriginalPerIdentityID,-1)
					and #ClaimsWithAmounts.AllocatedPerAmount != 0)

	update #ClaimsWithAmounts
	set AllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit + #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit - #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.Per = #ClaimsTotalsWithAmounts.Per
	and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(#ClaimsTotalsWithAmounts.OriginalPerIdentityID,-1)
	and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	and WeekNumber = (select min(WeekNumber)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.Per = c2.Per
					and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(c2.OriginalPerIdentityID,-1)
					and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit != 0)



  create table #GroupedClaimsWithAmounts
  (
	GroupID int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	AllocatedAmount decimal(15,2)

  )

  
  create table #SummaryGroupedClaimsWithAmounts
  (
	SummaryID int identity(1,1),
	OriginalOutsideGroupID int,
	OriginalInsideGroupID int,
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	AllocatedAmount decimal(15,2)

  )

  
  insert into #GroupedClaimsWithAmounts
  select ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) 
		+ convert(decimal(15,2),sum(AllocatedPerAmount))
  from #ClaimsWithAmounts
  group by ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate


declare @RowsAffected int = 1

while (@RowsAffected > 0)
begin

	insert into #SummaryGroupedClaimsWithAmounts
  select top 1 outside.GroupID,
	inside.GroupID,
	outside.ClaimID,
	outside.ClaimPaymentID,
	outside.BeginDate,
	outside.EndDate,
	inside.AllocatedAmount + outside.AllocatedAmount
  from #GroupedClaimsWithAmounts outside
	inner join #GroupedClaimsWithAmounts inside
		on outside.ClaimID = inside.ClaimID
			and outside.ClaimPaymentID = inside.ClaimPaymentID
			and outside.BeginDate <= inside.BeginDate
			and outside.EndDate >= inside.EndDate
			and outside.GroupID != inside.GroupID
	where inside.AllocatedAmount + outside.AllocatedAmount != 0
	and inside.AllocatedAmount != 0
	and outside.AllocatedAmount != 0
	and not exists (select *
					from #SummaryGroupedClaimsWithAmounts sumGrp
					where inside.ClaimID = sumGrp.ClaimID
						and inside.ClaimPaymentID = sumGrp.ClaimPaymentID
						and (inside.GroupID = sumGrp.OriginalInsideGroupID
							or inside.GroupID = sumGrp.OriginalOutsideGroupID
							or outside.GroupID = sumGrp.OriginalInsideGroupID
							or outside.GroupID = sumGrp.OriginalOutsideGroupID))

	select @RowsAffected = @@rowcount
end
  



  insert into #SummaryGroupedClaimsWithAmounts
  select -1,
	-1,
	ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	AllocatedAmount 
  from #GroupedClaimsWithAmounts
  where not exists (select *
					from #SummaryGroupedClaimsWithAmounts
					where #SummaryGroupedClaimsWithAmounts.OriginalInsideGroupID = #GroupedClaimsWithAmounts.GroupID)
  and not exists (select *
					from #SummaryGroupedClaimsWithAmounts
					where #SummaryGroupedClaimsWithAmounts.OriginalOutsideGroupID = #GroupedClaimsWithAmounts.GroupID)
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
	AllocatedAmount decimal(15,2)
  )

  create table #CheckSummary
  (
	CheckSummaryID int identity(1,1),
	ClaimID int,
	ClaimPaymentID int,
	DateID	int,
	BeginDate datetime,
	EndDate datetime,
	AllocatedAmount decimal(15,2)
  )


  insert into #CheckDetails
  select sum1.ClaimID,
	sum1.ClaimPaymentID,
	DateID,
	sum1.SummaryID,
	sum1.BeginDate,
	sum1.EndDate,
	sum1.AllocatedAmount
  from #SummaryGroupedClaimsWithAmounts sum1
	inner join #SummaryGroupedClaimsWithAmounts sum2
		on sum1.ClaimID = sum2.ClaimID
			and sum1.ClaimPaymentID = sum2.ClaimPaymentID
			and sum1.SummaryID != sum2.SummaryID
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
		convert(decimal(15,2),sum(AllocatedAmount))
	from #CheckDetails
	group by ClaimID,
		ClaimPaymentID,
		DateID

	delete
	from #SummaryGroupedClaimsWithAmounts
	where exists (select *
				from #CheckDetails
				where #SummaryGroupedClaimsWithAmounts.SummaryID = #CheckDetails.SummaryID)

	insert into #SummaryGroupedClaimsWithAmounts
	select -1,
		-1,
		ClaimID,
		ClaimPaymentID,
		BeginDate,
		EndDate,
		AllocatedAmount
	from #CheckSummary

        
                        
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
 Field8,                        
 Field9,                                    
 Field10)                        
      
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
 '05',               -- RecordType (field1)                      
 RTRIM(EID.EmployeeID) AS EEID,         -- EmployeeID (field2)          
 RTRIM(ME.NameLast) + ', ' + RTRIM(ME.NameFirst),    -- Claimant Name(field3)                      
 case          
 when CP.PaymentTypeCode = 'RGR' THEN 'STD'          
 Else 'STDADJ' end,            -- Earning Code (field4)    
 CASE  
 WHEN GCWA.AllocatedAmount >= 0 THEN RIGHT('00000000000' + Convert(varchar,(replace(GCWA.AllocatedAmount,'.',''))),11)  
 ELSE RIGHT('000000000000' + Convert(varchar,replace((replace(GCWA.AllocatedAmount,'.','')),'-','')),11) END,                                   
 Case When GCWA.AllocatedAmount < 0 Then '-'                               
 Else '+' END,             -- Amount Sign (field6)            
 Convert( char(8),GCWA.BeginDate,112) AS BeginDate,    -- Begin Date (field7)          
 Convert(char(8),GCWA.EndDate,112) as EndDate,     -- End Date (field8)    
 C.ClaimID,null             -- End Date (field8)          
      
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
  And CP.ClaimPaymentAmount <> 0                      
  --And Convert(VarChar(10),CP.ExtractDate,112) >= Convert(VarChar(10),DATEADD(DAY, (-7-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)      
  --AND Convert(VarChar(10),CP.ExtractDate,112) <= Convert(VarChar(10),DATEADD(DAY, (6-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)                          
  And IA.PolicyId in ( '00599955')          
  AND IA.PayGroupID = '004'              
    
          
/***********         
Remove 0 amount records  
***********/        
  
Update DI  
set mapErrorCode = 99  
From DataIOGenericBAS DI   
where DI.Field5 = '00000000000'                
and DI.mapJobID = @intJobID  
           
                     
                        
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
    
       
If @@ERROR != 0                        
 Begin                        
  Set @intError = 1                            
  Goto ERRORHANDLER                            
 End                        
                        
Return                        
                        
ErrorHandler:                        
 --Get the SP name                        
 Select @varSPName = object_name(@@procid)                        
                        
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
