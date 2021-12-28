Create Procedure stage.sp_TCS_JobLogic_DanaIncorporated_Payroll                    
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
Purpose : This Proc will run job-specific logic for Dana Incorporated Payroll                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 6/12/20                 
                        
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

   


/******************************************************************                        
  Set Weekly Run                        
*******************************************************************/                         
Set @varLogMsg = 'Set Weekly Run'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'WeeklyRun',                        
      @vcRegValue OUTPUT                        
                               
If (@vcRegValue Is Null or IsNumeric(@vcRegValue) = 0)                        
Begin                        
 Set @WeeklyRun = 1                        
End                        
Else                        
Begin                        
 Set @WeeklyRun = Cast (@vcRegValue As bit)
End                        
                        
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@WeeklyRun,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End                      

declare @BasRunDate datetime = dateadd(dd,-1,@runDate)
declare @PriorMonthBasRunDate datetime
			            
select @BeginExtractDate = convert(datetime,Field1)
	,@EndExtractDate = convert(datetime,Field2)
from mapJobDataConfig jdc
where jdc.mapJobID = @intJobID
and jdc.mapJobDataConfigDetailID = 345
and @RunDate between convert(datetime,Field1) and convert(datetime,Field2)

select @LastBASRunDate = dateadd(dd,-1,@BeginExtractDate)


if @WeeklyRun = 1
begin
	select @EndExtractDate = dateadd(dd,-1,@RunDate)
	select @BeginExtractDate = dateadd(dd,-6, @EndExtractDate)
	select @LastBASRunDate = dateadd(dd,-1,@BeginExtractDate)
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


--DELETE 
--FROM ArchiveDataIOOverpaymentDetail 
--WHERE mapJobId=@intJobID 
--AND mapDirectionFlag=0

--INSERT INTO ArchiveDataIOOverpaymentDetail 
--SELECT * 
--FROM ArchiveDataIOOverpaymentDetailHistory 
--WHERE mapJobId=@intJobID 
--AND mapDirectionFlag=0 
--and maparchivebeginlogid <= @intArchiveLoadLogID
--and maparchiveendlogid >= @intArchiveLoadLogID

select TaxPayerID as	EmployeeTaxpayerID, 
		EmployeeID,
		WorkLocationJurisdictionCode as WorkStateProvince,
		LoadRecordCreateTimestamp
into #TmpEmpIDDetails
from tcsindividualinfo
where mapJobID = @intJobID

select EmployeeTaxpayerID,
	EmployeeID,
	WorkStateProvince
into #TmpEmpID
from #TmpEmpIDDetails
where LoadRecordCreateTimestamp = (select max(LoadRecordCreateTimestamp)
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
	SSOffset			decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount	decimal(15,2),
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
 WHEN COMPRef.ComponentCategoryCode='OFF' and COMPRef.ComponentCode not in ('PER','SIT') 
	AND not (COMPRef.ComponentCode in ('ETSS','PSS','FSS')) and CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.ComponentAmount                      
 END as WeeklyOffset,                               
 CASE   --SS Offset amount                                          
 WHEN COMPRef.ComponentCode in ('ETSS','PSS','FSS')   AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
	* case
		when CPS.ClaimPaymentStatusCode in ('RCOM','SCOM','RIS')                   
			then -1.00
		else
			1.00
	end
 END as SSOffset,                                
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
	end as PartialFlag
     
     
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
	end as PartialFlag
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
	end as PartialFlag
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
	SSOffset			decimal(15,2),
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
	PaymentPeriodBeginDate datetime,
	PaymentPeriodEndDate datetime,
	OriginalPaymentBeginDate	datetime,
	OriginalPaymentEndDate		datetime,
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	SSOffset			decimal(15,2),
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
	convert(decimal(15,2),sum(isnull(SSOffset,0))) as SSOffset,
	convert(decimal(15,2),sum(isnull(OverpaymentReduction,0))) as OverpaymentReduction,
	convert(decimal(15,2),max(isnull(PaymentAmount,0))) as PaymentAmount,
	convert(decimal(15,2),sum(isnull(CheckAmount,0))) as CheckAmount,
	max(PartialFlag) as PartialFlag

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


	if @WeeklyRun = 1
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
		insert into #Dates (BeginDate, EndDate, NumberOfDays)
		select convert(datetime, field1)
			,convert(datetime,Field2)
			,convert(int,Field3)
		from mapJobDataConfig jdc
		where jdc.mapJobID = @intJobID
			and jdc.mapJobDataConfigDetailID = 345
			and convert(datetime,Field1) < @RunDate
		order by convert(datetime,field1)

	end

insert into #WeeklySummaryValues
select #tmpCLDPart2.IdentityID,
	#tmpCLDPart2.ClaimID,
	#tmpCLDPart2.ClaimPaymentID,
	NonPayablePeriodBeginDate,
	#Dates.EndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	#tmpCLDPart2.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	#Dates.BeginDate,
	#tmpCLDPart2.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	#tmpCLDPart2.BeginDate,
	#tmpCLDPart2.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	#tmpCLDPart2.BeginDate,
	#tmpCLDPart2.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	#tmpCLDPart2.BeginDate,
	#tmpCLDPart2.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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
	#Dates.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	SSOffset,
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

--delete
--from #WeeklySummaryValues
--where CheckAmount = 0
----and NonPayablePeriodBeginDate is null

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

delete
from #WeeklySummaryValues
where CalendarDaysInIndexWeek = 0


update #WeeklySummaryValues
set PaymentBeginDate = dateadd(dd,1,NonPayablePeriodEndDate)
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null
and PaymentBeginDate <= NonPayablePeriodBeginDate
and PaymentEndDate >= dateadd(dd,1,NonPayablePeriodEndDate)



alter table #WeeklySummaryValues
add FullTimePeriod bit ,
	TotalDaysInPaymentPeriod int,
	TotalCalendarDaysInPaymentPeriod int

update #WeeklySummaryValues
set TotalDaysInPaymentPeriod = (DATEDIFF(dd, PaymentPeriodBeginDate, PaymentPeriodEndDate) + 1) -(DATEDIFF(wk, PaymentPeriodBeginDate, PaymentPeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, PaymentPeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, PaymentPeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END)
	,TotalCalendarDaysInPaymentPeriod = (DATEDIFF(dd, PaymentPeriodBeginDate, PaymentPeriodEndDate) + 1) 


update #WeeklySummaryValues
set FullTimePeriod = 0

update #WeeklySummaryValues
set DaysInIndexWeek = d.NumberOfDays,
	FullTimePeriod = 1
from #WeeklySummaryValues w
	inner join #Dates d
		on w.PaymentBeginDate = d.BeginDate
			and w.PaymentEndDate = d.EndDate
where @WeeklyRun = 0


  create table #ClaimIDsWithTotalDays
  (
	ClaimID		int,
	ClaimPaymentID int,
	WeeklySummaryID int,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	SSOffset		decimal(15,2),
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
	,SSOffset
	,OverpaymentReduction
	,PaymentAmount
	,CheckAmount
	,sum(DaysInIndexWeek)
	,sum(CalendarDaysInIndexWeek)
  from #WeeklySummaryValues
  --where FullTimePeriod = 0
  group by ClaimID
	,ClaimPaymentID
	,WeeklySummaryID
	,CheckAmount
	,GrossWeeklyBenefit
	,WeeklyOffset
	,SSOffset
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
  --and #WeeklySummaryValues.FullTimePeriod = 0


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
	SSOffset		decimal(15,2),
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
	BenefitComponentAmount			decimal(15,2),
	OffsetComponentAmount			decimal(15,2),
	SSOffsetComponentAmount		decimal(15,2),
	FullTimePeriod			bit,
	PlanEarningsAmount		decimal(15,2),
	TotalDaysInPaymentPeriod int,
	TotalCalendarDaysInPaymentPeriod int

);       

create table #ComponentPayeeDetails
(
	ClaimID			int,
	BeginDate		datetime,
	EndDate			datetime,
	ComponentCode	varchar(6),
	ComponentAmount	decimal(15,2)
)    

create table #ComponentPayeeDetailsByCategory
(
	ClaimID			int,
	BeginDate		datetime,
	EndDate			datetime,
	ComponentCode	varchar(6),
	ComponentAmount	decimal(15,2),
	BenefitComponentAmount decimal(15,2),
	OffsetComponentAmount decimal(15,2),
	SSOffsetComponentAmount decimal(15,2)
)   

create table #ComponentPayeeDetailsByCategorySummary
(
	ClaimID			int,
	BeginDate		datetime,
	EndDate			datetime,
	BenefitComponentAmount decimal(15,2),
	OffsetComponentAmount decimal(15,2),
	SSOffsetComponentAmount decimal(15,2)
)    

 
insert into #ComponentPayeeDetails
select distinct ClaimID,
	BeginDate,
	EndDate,
	ComponentCode,
	ComponentAmount
from DataIOComponentPayee p
where mapJobID = @intJobID
 And ComponentAmount <> 0                  
 and EndRowDate >= @BeginExtractDate 
 and EndRowDate = (select max(EndRowDate)
				from DataIOComponentPayee p2
				where p.mapjobid = p2.mapjobid
					and p.claimid = p2.claimid
					and p.componentcode = p2.componentcode
					and p.begindate = p2.begindate
					and p.EndDate = p2.EndDate)
--and DeleteDate is null

--insert into #ComponentPayeeDetails
--select distinct ClaimID,
--	BeginDate,
--	EndDate,
--	ComponentCode,
--	ComponentAmount
--from DataIOComponentPayee p
--where mapJobID = @intJobID
-- And ComponentAmount <> 0                  
-- and EndRowDate >= @BeginExtractDate 


 insert into #ComponentPayeeDetailsByCategory
 select ClaimID,
	cpd.BeginDate,
	cpd.EndDate,
	cpd.ComponentCode,
	ComponentAmount,
	case
		when COMPRef.ComponentCategoryCode='BEN' or COMPRef.ComponentCode in ('PER','MISCAD')
			then ComponentAmount
		else
			0
	end,
	case
		when COMPRef.ComponentCategoryCode='OFF' and COMPRef.ComponentCode not in ('PER','SIT') 
			AND not (COMPRef.ComponentCode in ('ETSS','PSS','FSS'))
				then ComponentAmount
		else
			0
	end,
	case
		when COMPRef.ComponentCode in ('ETSS','PSS','FSS')
			then ComponentAmount
		else
			0
	end

 from #ComponentPayeeDetails cpd
      INNER JOIN basComponentRefTable COMPRef                          
			ON cpd.ComponentCode = COMPRef.ComponentCode 
				AND COMPRef.mapJobID = @intJobID


insert into #ComponentPayeeDetailsByCategorySummary
select ClaimID,
	BeginDate,
	EndDate,
	convert(decimal(15,2),sum(BenefitComponentAmount)),
	convert(decimal(15,2),sum(OffsetComponentAmount)),
	convert(decimal(15,2),sum(SSOffsetComponentAmount))
from #ComponentPayeeDetailsByCategory
group by ClaimID,
	BeginDate,
	EndDate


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
		SSOffset,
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
			when SSOffset != 0 
				then 1
			else
				0
		end,
		0,
		0,
		0,
		case
			when #WeeklySummaryValues.PaymentBeginDate = #Dates.BeginDate
				and #WeeklySummaryValues.PaymentEndDate = #Dates.EndDate
					then 1
			else
				0
		end,
	STD.PlanEarningsAmount,
	TotalDaysInPaymentPeriod,
	TotalCalendarDaysInPaymentPeriod

	from #WeeklySummaryValues
	inner join #Dates
		on #WeeklySummaryValues.PaymentBeginDate >= #Dates.BeginDate
			and #WeeklySummaryValues.PaymentEndDate <= #Dates.EndDate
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
	inner join DataIOSTDClaimCoverage STD
		on CP.mapJobID = STD.mapJobID
			and CP.ClaimID = STD.ClaimID
				    
	update PEG
	set BenefitComponentAmount = CPDCS.BenefitComponentAmount
	from #WeeklySummaryValuesWithPEG PEG
		inner join #ComponentPayeeDetailsByCategorySummary CPDCS
			on PEG.ClaimID = CPDCS.ClaimID
				and PEG.PaymentBeginDate >= CPDCS.BeginDate
				and PEG.PaymentEndDate <= CPDCS.EndDate
				and CPDCS.BenefitComponentAmount != 0

	update PEG
	set OffsetComponentAmount = CPDCS.OffsetComponentAmount
	from #WeeklySummaryValuesWithPEG PEG
		inner join #ComponentPayeeDetailsByCategorySummary CPDCS
			on PEG.ClaimID = CPDCS.ClaimID
				and PEG.PaymentBeginDate >= CPDCS.BeginDate
				and PEG.PaymentEndDate <= CPDCS.EndDate
				and CPDCS.OffsetComponentAmount != 0

	update PEG
	set SSOffsetComponentAmount = CPDCS.SSOffsetComponentAmount
	from #WeeklySummaryValuesWithPEG PEG
		inner join #ComponentPayeeDetailsByCategorySummary CPDCS
			on PEG.ClaimID = CPDCS.ClaimID
				and PEG.PaymentBeginDate >= CPDCS.BeginDate
				and PEG.PaymentEndDate <= CPDCS.EndDate
				and CPDCS.SSOffsetComponentAmount != 0

	alter table #WeeklySummaryValuesWithPEG
	add TotalBenefitComponentAmount decimal(15,2),
		TotalOffsetComponentAmount decimal(15,2),
		TotalSSOffsetComponentAmount decimal(15,2)

	update p
	set TotalBenefitComponentAmount = isnull((select sum(p2.BenefitComponentAmount)
										from #WeeklySummaryValuesWithPEG p2
										where p.ClaimID = p2.ClaimID
										and p2.FullTimePeriod = 1),0)

	from #WeeklySummaryValuesWithPEG p

	update p
	set TotalOffsetComponentAmount = isnull((select sum(p2.OffsetComponentAmount)
										from #WeeklySummaryValuesWithPEG p2
										where p.ClaimID = p2.ClaimID
										and p2.FullTimePeriod = 1),0)

	from #WeeklySummaryValuesWithPEG p

	update p
	set TotalSSOffsetComponentAmount = isnull((select sum(p2.SSOffsetComponentAmount)
										from #WeeklySummaryValuesWithPEG p2
										where p.ClaimID = p2.ClaimID
										and p2.FullTimePeriod = 1),0)

	from #WeeklySummaryValuesWithPEG p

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
	UnchangedAllocatedGrossWeeklyBenefit	decimal(15,2),
	AllocatedGrossWeeklyBenefit	decimal(15,2),
	OriginalWeeklyOffset		decimal(15,2),
	AllocatedWeeklyOffset		decimal(15,2),
	OriginalSSOffset		decimal(15,2),
	AllocatedSSOffset		decimal(15,2),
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
	BenefitComponentAmount decimal(15,2),
	OffsetComponentAmount decimal(15,2),
	SSOffsetComponentAmount decimal(15,2),
	FullTimePeriod			bit,
	PlanEarningsAmount		decimal(15,2),
	AllocatedPlanEarningsAmount decimal(15,2),
	TotalDaysInPaymentPeriod int,
	TotalCalendarDaysInPaymentPeriod int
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
	OriginalSSOffset		decimal(15,2),
	AllocatedSSOffset		decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	PEG							varchar(50),
	BenefitComponentAmount decimal(15,2),
	OffsetComponentAmount decimal(15,2),
	SSOffsetComponentAmount decimal(15,2),
	FullTimePeriod			bit,
	BenefitPercent decimal(15,4) 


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
	case
					when @WeeklyRun = 1
						then CLD.GrossWeeklyBenefit
					else
						case
							when FullTimePeriod = 1
								then BenefitComponentAmount
							else
								CLD.GrossWeeklyBenefit  - CLD.TotalBenefitComponentAmount
						end
				end,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				case
					when @WeeklyRun = 1
						then CLD.GrossWeeklyBenefit
					else
						BenefitComponentAmount
				end) *  
				convert(decimal(8,6),
					case
						when @WeeklyRun = 1
							then convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)
						else
						   convert(decimal(6,2),DaysInIndexWeek) / 
							   convert(decimal(6,2),TotalDaysInPaymentPeriod)
					end))
	end,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				case
					when @WeeklyRun = 1
						then CLD.GrossWeeklyBenefit
					else
						BenefitComponentAmount
				end) *  
				convert(decimal(8,6),
					case
						when @WeeklyRun = 1
							then convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)
						else
						   convert(decimal(6,2),DaysInIndexWeek) / 
							   convert(decimal(6,2),TotalDaysInPaymentPeriod)
					end))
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
	0,
	BenefitComponentAmount,
	OffsetComponentAmount,
	SSOffsetComponentAmount,
	FullTimePeriod,
	CLD.PlanEarningsAmount,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				CLD.PlanEarningsAmount) *  
				convert(decimal(8,6),
					case
						when @WeeklyRun = 1
							then convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)
						else
							convert(decimal(6,2),DaysInIndexWeek) / 
								convert(decimal(6,2),TotalDaysInPaymentPeriod)
					end))
	end,
	TotalDaysInPaymentPeriod,
	TotalCalendarDaysInPaymentPeriod
  From #WeeklySummaryValuesWithPEG CLD    
	inner join #Dates
		on CLD.PaymentBeginDate >= #Dates.BeginDate
			and CLD.PaymentEndDate <= #Dates.EndDate
		left join DataIOSTDClaimCoverage stdClaimCov
			on stdClaimCov.mapJobID = @intJobID
				and stdClaimCov.ClaimID = CLD.ClaimID
				and stdClaimCov.EarningsFrequencyModeCode = 
					case
						when @WeeklyRun = 1
							then 'WK'
						else
							'SM'
					end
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
	0,
	case
		when FullTimePeriod = 1
			then SSOffsetComponentAmount
		else
			CLD.SSOffset  - CLD.TotalSSOffsetComponentAmount
	end, 
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),
				case
					when @WeeklyRun = 1
						then CLD.SSOffset
					else
						SSOffsetComponentAmount
				end) *  
				convert(decimal(8,6),
					case
						when @WeeklyRun = 1
							then convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)
						else
						   convert(decimal(6,2),DaysInIndexWeek) / 
							   convert(decimal(6,2),TotalDaysInPaymentPeriod)
					end)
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
	1,
	BenefitComponentAmount,
	OffsetComponentAmount,
	SSOffsetComponentAmount,
	FullTimePeriod,
	CLD.PlanEarningsAmount,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				CLD.PlanEarningsAmount) *  
				convert(decimal(8,6),
					case
						when @WeeklyRun = 1
							then convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)
						else
							convert(decimal(6,2),DaysInIndexWeek) / 
								convert(decimal(6,2),TotalDaysInPaymentPeriod)
					end))
	end,
	TotalDaysInPaymentPeriod,
	TotalCalendarDaysInPaymentPeriod
  From #WeeklySummaryValuesWithPEG CLD    
	inner join #Dates
		on CLD.PaymentBeginDate >= #Dates.BeginDate
			and CLD.PaymentEndDate <= #Dates.EndDate
  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate
	and CLD.SSOffset != 0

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
	case
		when FullTimePeriod = 1
			then OffSetComponentAmount
		else
			CLD.WeeklyOffset - CLD.TotalOffsetComponentAmount
	end,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),
				case
					when @WeeklyRun = 1
						then CLD.WeeklyOffset 
					else
						case
							when FullTimePeriod = 1
								then OffSetComponentAmount
							else
								CLD.WeeklyOffset - CLD.TotalOffsetComponentAmount
						end
				end) *  
			
				convert(decimal(8,6),
					case
						when @WeeklyRun = 1
							then convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)
						else
						   convert(decimal(6,2),DaysInIndexWeek) / 
							   convert(decimal(6,2),TotalDaysInPaymentPeriod)
					end)
	end,
	0,
	0,
	CLD.OverpaymentReduction,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),CLD.OverpaymentReduction *  
				convert(decimal(8,6),
					case
						when @WeeklyRun = 1
							then convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)
						else
							convert(decimal(6,2),CalendarDaysInIndexWeek) / convert(decimal(6,2),TotalCalendarDays)
					end))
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
	BenefitComponentAmount,
	OffsetComponentAmount,
	SSOffsetComponentAmount,
	FullTimePeriod,
	CLD.PlanEarningsAmount,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				CLD.PlanEarningsAmount) *  
				convert(decimal(8,6),
					case
						when @WeeklyRun = 1
							then convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)
						else
							convert(decimal(6,2),DaysInIndexWeek) / 
								convert(decimal(6,2),TotalDaysInPaymentPeriod)
					end))
	end,
	TotalDaysInPaymentPeriod,
	TotalCalendarDaysInPaymentPeriod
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


update notFullTime
set OriginalGrossWeeklyBenefit = notFullTime.OriginalGrossWeeklyBenefit - fullTime.AllocatedGrossWeeklyBenefit + notFullTime.BenefitComponentAmount
from #ClaimsWithAmounts fullTime
	inner join #ClaimsWithAmounts notFullTime
		on fullTime.ClaimID = notFullTime.ClaimID
			and notFullTime.FullTimePeriod = 0
			and notFullTime.OriginalGrossWeeklyBenefit != 0
where fullTime.FullTimePeriod = 1
and fullTime.OriginalGrossWeeklyBenefit != 0

update notFullTime
set OriginalWeeklyOffset = notFullTime.OriginalWeeklyOffset - fullTime.AllocatedWeeklyOffset + notFullTime.OffsetComponentAmount
from #ClaimsWithAmounts fullTime
	inner join #ClaimsWithAmounts notFullTime
		on fullTime.ClaimID = notFullTime.ClaimID
			and notFullTime.FullTimePeriod = 0
			and notFullTime.OriginalWeeklyOffset != 0
where fullTime.FullTimePeriod = 1
and fullTime.OriginalWeeklyOffset != 0

update notFullTime
set OriginalSSOffset = notFullTime.OriginalSSOffset - fullTime.AllocatedSSOffset + notFullTime.SSOffsetComponentAmount
from #ClaimsWithAmounts fullTime
	inner join #ClaimsWithAmounts notFullTime
		on fullTime.ClaimID = notFullTime.ClaimID
			and notFullTime.FullTimePeriod = 0
			and notFullTime.OriginalSSOffset != 0
where fullTime.FullTimePeriod = 1
and fullTime.OriginalSSOffset != 0


alter table #ClaimsWithAmounts
add BenefitPercent decimal(15,4) 

update #ClaimswithAmounts
set BenefitPercent = 0

update #ClaimsWithAmounts
set BenefitPercent = convert(decimal(15,4),
		convert(decimal(15,2),OriginalGrossWeeklyBenefit)
			/ convert(decimal(15,2),AllocatedPlanEarningsAmount))
where AllocatedPlanEarningsAmount != 0

update #ClaimsWithAmounts
set AllocatedGrossWeeklyBenefit = AllocatedGrossWeeklyBenefit,
	AllocatedOverpaymentReduction = AllocatedOverpaymentReduction ,
	AllocatedSSOffset = AllocatedSSOffset,
	AllocatedWeeklyOffset = AllocatedWeeklyOffset 


 -- create table #ClaimsTotalsWithAmounts
 -- (
	--ClaimID		int,
	--ClaimPaymentID int,
	--WeeklySummaryID int,
	--OriginalGrossWeeklyBenefit	decimal(15,2),
	--AllocatedGrossWeeklyBenefit	decimal(15,2),
	--OriginalWeeklyOffset		decimal(15,2),
	--AllocatedWeeklyOffset		decimal(15,2),
	--OriginalSSOffset		decimal(15,2),
	--AllocatedSSOffset		decimal(15,2),
	--OriginalOverpaymentReduction decimal(15,2),
	--AllocatedOverpaymentReduction decimal(15,2),
	--OriginalCheckAmount decimal(15,2),
	--OffsetOrOverpayment		bit,
	--StateDisabilityOffset	bit,
	--BenefitComponentAmount decimal(15,2),
	--OffsetComponentAmount decimal(15,2),
	--SSOffsetComponentAmount decimal(15,2)
 -- )

 -- insert into #ClaimsTotalsWithAmounts
 -- select ClaimID,
	--ClaimPaymentID,
	--WeeklySummaryID,
	--OriginalGrossWeeklyBenefit,
	--convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) as AllocatedGrossWeeklyBenefit,
	--OriginalWeeklyOffset,
	--convert(decimal(15,2),sum(AllocatedWeeklyOffset)) as AllocatedWeeklyOffset,
	--OriginalSSOffset,
	--convert(decimal(15,2),sum(AllocatedSSOffset)) as AllocatedStateWithold,
	--OriginalOverpaymentReduction,
	--convert(decimal(15,2),sum(AllocatedOverpaymentReduction)) as AllocatedOverpaymentReduction,
	--OriginalCheckAmount,
	--OffsetOrOverpayment,
	--StateDisabilityOffset,
	--BenefitComponentAmount,
	--OffsetComponentAmount,
	--SSOffsetComponentAmount
 -- from #ClaimsWithAmounts
 -- --where FullTimePeriod = 0
 -- group by ClaimID,
	--ClaimPaymentID,
	--WeeklySummaryID,
	--OriginalGrossWeeklyBenefit,
	--OriginalWeeklyOffset,
	--OriginalSSOffset,
	--OriginalOverpaymentReduction,
	--OriginalCheckAmount,
	--OffsetOrOverpayment,
	--StateDisabilityOffset,
	--BenefitComponentAmount,
	--OffsetComponentAmount,
	--SSOffsetComponentAmount

	
	--update #ClaimsWithAmounts
	--set AllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit + #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit - #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	--from #ClaimsTotalsWithAmounts
	--where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	--and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	--and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	--and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	--and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	--and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	--and IdentityID = (select min(IdentityID)
	--			from #ClaimsWithAmounts c2
	--			where #ClaimsWithAmounts.ClaimID = c2.ClaimID
	--				and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
	--				and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
	--				and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	--				and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
	--				and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
	--				and c2.FullTimePeriod = 0
	--				and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	--				and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit != 0)

	--update #ClaimsWithAmounts
	--set AllocatedWeeklyOffset = #ClaimsWithAmounts.AllocatedWeeklyOffset + #ClaimsTotalsWithAmounts.OriginalWeeklyOffset - #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
	--from #ClaimsTotalsWithAmounts
	--where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	--and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	--and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	--and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	--and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	--and #ClaimsTotalsWithAmounts.OriginalWeeklyOffset != #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
	--and IdentityID = (select min(IdentityID)
	--			from #ClaimsWithAmounts c2
	--			where #ClaimsWithAmounts.ClaimID = c2.ClaimID
	--				and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
	--				and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
	--				and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	--				and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
	--				and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
	--				and c2.FullTimePeriod = 0
	--				and #ClaimsTotalsWithAmounts.OriginalWeeklyOffset != #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
	--				and #ClaimsWithAmounts.AllocatedWeeklyOffset != 0)

	--update #ClaimsWithAmounts
	--set AllocatedSSOffset = #ClaimsWithAmounts.AllocatedSSOffset + #ClaimsTotalsWithAmounts.OriginalSSOffset - #ClaimsTotalsWithAmounts.AllocatedSSOffset
	--from #ClaimsTotalsWithAmounts
	--where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	--and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	--and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	--and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	--and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	--and #ClaimsTotalsWithAmounts.OriginalSSOffset != #ClaimsTotalsWithAmounts.AllocatedSSOffset
	--and IdentityID = (select min(IdentityID)
	--			from #ClaimsWithAmounts c2
	--			where #ClaimsWithAmounts.ClaimID = c2.ClaimID
	--				and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
	--				and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
	--				and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	--				and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
	--				and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
	--				and c2.FullTimePeriod = 0
	--				and #ClaimsTotalsWithAmounts.OriginalSSOffset != #ClaimsTotalsWithAmounts.AllocatedSSOffset
	--				and #ClaimsWithAmounts.AllocatedSSOffset != 0)


	--update #ClaimsWithAmounts
	--set AllocatedOverpaymentReduction = #ClaimsWithAmounts.AllocatedOverpaymentReduction + #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction - #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
	--from #ClaimsTotalsWithAmounts
	--where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	--and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	--and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	--and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	--and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	--and #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction != #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
	--and IdentityID = (select min(IdentityID)
	--			from #ClaimsWithAmounts c2
	--			where #ClaimsWithAmounts.ClaimID = c2.ClaimID
	--				and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
	--				and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
	--				and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	--				and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
	--				and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
	--				and c2.FullTimePeriod = 0
	--				and #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction != #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
	--				and #ClaimsWithAmounts.AllocatedOverpaymentReduction != 0)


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
	OriginalSSOffset		decimal(15,2),
	AllocatedSSOffset		decimal(15,2),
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
	BenefitComponentAmount decimal(15,2),
	OffsetComponentAmount decimal(15,2),
	SSOffsetComponentAmount decimal(15,2),
	BenefitPercent decimal(15,4) 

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
	max(OriginalSSOffset)		,
	sum(AllocatedSSOffset)		,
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
	BenefitComponentAmount,
	OffsetComponentAmount,
	SSOffsetComponentAmount,
	BenefitPercent
from #ClaimsWithAmounts
	inner join #Dates
		on #ClaimsWithAmounts.BeginDate >= #Dates.BeginDate
			and #ClaimsWithAmounts.EndDate <= #Dates.EndDate
group by ClaimID,
	ClaimPaymentID,
	#Dates.DateID,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate,
	BenefitComponentAmount,
	OffsetComponentAmount,
	SSOffsetComponentAmount,
	BenefitPercent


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
	sum(AllocatedWeeklyOffset)		,
	max(OriginalSSOffset)		,
	sum(AllocatedSSOffset)		,
	max(OriginalOverpaymentReduction) ,
	sum(AllocatedOverpaymentReduction) ,
	max(OriginalCheckAmount) ,
	max(DaysInIndexWeek),
	max(CalendarDaysInIndexWeek),
	max(NonPayableDays),
	max(CalendarNonPayableDays),
	max(PartialFlag) as PartialFlag,
	max(PEG) as PEG,
	BenefitComponentAmount,
	OffsetComponentAmount,
	SSOffsetComponentAmount,
	FullTimePeriod,
	BenefitPercent
from #ClaimsWithAmounts
group by ClaimID,
	ClaimPaymentID,
	BeginDate  ,      
	EndDate   ,
	OriginalBeginDate  ,      
	OriginalEndDate   ,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate ,
	BenefitComponentAmount,
	OffsetComponentAmount,
	SSOffsetComponentAmount,
	FullTimePeriod,
	BenefitPercent


update #ClaimsWithAmountsSummarized
set PositiveAllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.UnchangedAllocatedGrossWeeklyBenefit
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
	OriginalSSOffset		decimal(15,2),
	AllocatedSSOffset		decimal(15,2),
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays				int,
	PartialFlag varchar(10),
	PEG							varchar(50),
	AllocatedPaymentAmount decimal(15,2),
	BenefitPercent decimal(15,4)

  )

insert into #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
select ClaimID,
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
	OriginalSSOffset,
	AllocatedSSOffset,
	OriginalOverpaymentReduction,
	AllocatedOverpaymentReduction,
	OriginalCheckAmount,
	DaysInIndexWeek,
	CalendarDaysInIndexWeek,
	NonPayableDays,
	CalendarNonPayableDays,
	PartialFlag,
	PEG,
	convert(decimal(15,2),
		AllocatedGrossWeeklyBenefit 
			+ AllocatedWeeklyOffset 
			+ AllocatedOverpaymentReduction 
			+ AllocatedSSOffset
	),
	BenefitPercent


from #ClaimsWithAmountsSummarized       

delete
from #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
where DaysInIndexWeek = 0
and @WeeklyRun = 1

                 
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
,Field50
,Field51
,Field52)                        
      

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
 CAST(CP.ClaimID as Varchar) + '_' + cast(GCWA.BenefitPercent as varchar) , -- KeyField2                  
 convert(varchar(10),GCWA.BeginDate,112) + '-' + convert(varchar(10),GCWA.EndDate,112),      -- KeyField3                   
 ltrim(rtrim(ME.NameLast)),
 ltrim(rtrim(ME.NameFirst)),
 ltrim(rtrim(ME.NameMiddle)),
 isnull(nullif(ICI.EmployeeID,''),EID.EmployeeID),
 C.SourceSystemClaimID,
 convert(int,RIGHT(IA.DivisionID,4)),
 GCWA.PEG,
 convert(varchar(10),CLI.DisabilityBeginDate,101),
 stdClaimCov.PlanEarningsAmount,
 convert(varchar(10),CLI.DisabilityCertifyEndDate,101),
 convert(varchar(10),CPS.BatchCycleDate,101),
 convert(varchar(10),GCWA.NonPayablePeriodBeginDate,101),
 convert(varchar(10),GCWA.NonPayablePeriodEndDate,101),
 convert(varchar(10),GCWA.BeginDate,101),
 convert(varchar(10),GCWA.EndDate,101),
 GCWA.AllocatedGrossWeeklyBenefit,
 GCWA.AllocatedSSOffset,
 GCWA.AllocatedOverpaymentReduction,
 GCWA.AllocatedWeeklyOffset,
 GCWA.AllocatedPaymentAmount,
 CP.ClaimID,
 GCWA.BeginDate,
 convert(varchar(100),'Reporting Period ' + convert(varchar(10),@BeginExtractDate,101) + ' - ' + convert(varchar(10),@EndExtractDate,101))
 
     
      
From DataIOClaimPayment CP                        
 Inner Join DataIOClaim C                        
  On CP.ClaimID = C.ClaimID                        
  And CP.SubscriberID = C.SubscriberID                        
  And CP.mapJobID = C.mapJobID                     
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM','RIS')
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
  left join #TmpEmpID EID
	on replace(ME.SSN,'-','') = replace(EID.EmployeeTaxpayerID,'-','')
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
 Inner Join #ClaimsWithAmountsSummarizedWithNumberOfDayCounts GCWA    
  on GCWA.ClaimID = CP.ClaimID     
	and GCWA.ClaimPaymentID = CP.ClaimPaymentID     
	--and GCWA.AllocatedCheckAmount != 0  
	inner join #Dates
		on GCWA.BeginDate >= #Dates.BeginDate
			and GCWA.EndDate <= #Dates.EndDate
 Left Join DataIOIndividualPlan IP          
  On IP.mapJobID = C.mapJobID          
  And IP.ClaimID = C.ClaimID                        
		left join DataIOSTDClaimCoverage stdClaimCov
			on stdClaimCov.mapJobID = CP.mapJobID
				and stdClaimCov.ClaimID = CP.ClaimID
				and stdClaimCov.EarningsFrequencyModeCode = 
					case
						when @WeeklyRun = 1
							then 'WK'
						else
							'SM'
					end



 Where CP.mapJobID = @intJobID          
 AND CP.ServiceTypeCode in ('PYL')          
  And CPD.ComponentAmount <> 0                      
order by cp.claimid, GCWA.BeginDate

                     
                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
             
			         
    

drop table #Dates
drop table #TmpCLD
drop table #ClaimIDsWithTotalDays
drop table #ClaimsWithAmounts
--drop table #ClaimsTotalsWithAmounts
drop table #tmpCLDPart2
drop table #WeeklySummaryValuesWithPEG
drop table #tmpCLDPart2NegativeItemsOutsidePositiveItemsDates
drop table #WeeklySummaryValues
drop table #ClaimsWithAmountsSummarized
drop table #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
drop table #ClaimsWithAmountsPreSummarized
drop table #ComponentPayeeDetails
drop table #ComponentPayeeDetailsByCategory
drop table #TmpEmpIDDetails
drop table #TmpEmpID
drop table #ComponentPayeeDetailsByCategorySummary
    
    
       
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
