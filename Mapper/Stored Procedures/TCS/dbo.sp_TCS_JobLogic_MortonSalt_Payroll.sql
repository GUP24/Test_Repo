Create Procedure stage.sp_TCS_JobLogic_MortonSalt_Payroll                    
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
Purpose : This Proc will run job-specific logic for Morton Salt Payroll                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 10/8/19                    
                        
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
declare @PriorMonthBasRunDate datetime = dateadd(dd,-1,@runDate)
			            
declare @MonthDay int = day(@PriorMonthBasRunDate)

if @MonthDay > 19
begin
	select @BeginExtractDate = dateadd(m,1,dateadd(dd,0,DATEADD(m, DATEDIFF(m, 0, @PriorMonthBasRunDate), 0)))
	select @EndExtractDate = dateadd(dd,14,@BeginExtractDate)
	select @LastBASRunDate = dateadd(dd,-16, @BeginExtractDate)
end

if @MonthDay > 5 and @MonthDay < 19
begin
	select @EndExtractDate = DATEADD(d, -1, DATEADD(m, DATEDIFF(m, 0, @PriorMonthBasRunDate) + 1, 0))
	select @BeginExtractDate = dateadd(dd,15,DATEADD(m, DATEDIFF(m, 0, @PriorMonthBasRunDate), 0) )
	select @LastBASRunDate = dateadd(dd,-16, @BeginExtractDate)
end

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
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount	decimal(15,2),
	PartialFlag varchar(10),
	GrossWeeklyBenefitExclMin decimal(15,2)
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
	AND not (COMPRef.ComponentCode in ('EO','SD','ESTSD')) and CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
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
	CASE   --GrossWeeklyBenefitExclMin                                          
 WHEN COMPRef.ComponentCategoryCode='BEN' and CPD.ComponentCode != 'MIN'  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
 WHEN COMPRef.ComponentCode in ('PER','MISCAD')  and CPD.ComponentCode != 'MIN' AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount
 END as GrossWeeklyBenefitExclMin    
     
     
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
				 And  ((CS.BeginRowDate > @LastBASRunDate and CP.PaymentTypeCode = 'RGR')
					or (CP.ClaimPaymentRecordCreateTimeStamp BETWEEN @BeginExtractDate AND @EndExtractDate
						and CP.PaymentTypeCode = 'SPE'))
				)
				)

 --and COMPRef.ComponentCode not in ( 'OVPR')
	--	And (   CSM.EventCode In ('OP','NT')
	--		 or (     CSM.EventCode   = 'CL'
	--			 And  Convert (Char(10),CS.BeginRowDate,112) > @LastBASRunDate))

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
	end as PartialFlag,
	0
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
	end as PartialFlag,
	0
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
	StateOffset			decimal(15,2),
	OverpaymentReduction decimal(15,2),
	PaymentAmount decimal(15,2),
	CheckAmount	decimal(15,2),
	PartialFlag varchar(10),
	GrossWeeklyBenefitExclMin decimal(15,2)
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
	GrossWeeklyBenefitExclMin decimal(15,2)
)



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
	convert(decimal(15,2),sum(isnull(OverpaymentReduction,0))) as OverpaymentReduction,
	convert(decimal(15,2),max(isnull(PaymentAmount,0))) as PaymentAmount,
	convert(decimal(15,2),sum(isnull(CheckAmount,0))) as CheckAmount,
	max(PartialFlag) as PartialFlag,
	convert(decimal(15,2),sum(isnull(GrossWeeklyBenefitExclMin,0))) as GrossWeeklyBenefitExclMin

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


while (@Index <= @MaxInt)
begin
	insert into #Dates
	select @IndexBeginDate,
		@IndexEndDate,
		datediff(dd,@IndexBeginDate,@IndexEndDate) + 1

	if @WeeklyRun = 0
	begin

		select @MonthDay = day(@IndexLastBASRunDate)

		if @MonthDay > 19
		begin
			select @IndexBeginDate = dateadd(m,1,dateadd(dd,0,DATEADD(m, DATEDIFF(m, 0, @IndexLastBASRunDate), 0)))
			select @IndexEndDate = dateadd(dd,14,@IndexBeginDate)
			select @IndexLastBASRunDate = dateadd(dd,-16, @IndexBeginDate)
		end

		if @MonthDay > 5 and @MonthDay < 19
		begin
			select @IndexEndDate = DATEADD(d, -1, DATEADD(m, DATEDIFF(m, 0, @IndexLastBASRunDate) + 1, 0))
			select @IndexBeginDate = dateadd(dd,15,DATEADD(m, DATEDIFF(m, 0, @IndexLastBASRunDate), 0) )
			select @IndexLastBASRunDate = dateadd(dd,-16, @IndexBeginDate)
		end
	end
	else
	begin
		select @IndexBeginDate = dateadd(dd,-7,@IndexBeginDate)
		select @IndexEndDate = dateadd(dd,-7,@IndexEndDate)
		select @IndexLastBASRunDate = dateadd(dd,-7,@IndexLastBASRunDate)
	end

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
	GrossWeeklyBenefitExclMin 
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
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
	GrossWeeklyBenefitExclMin 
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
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
	GrossWeeklyBenefitExclMin 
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
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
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
	GrossWeeklyBenefitExclMin 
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
	#tmpCLDPart2.BeginDate,
	#Dates.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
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
	GrossWeeklyBenefitExclMin 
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
	#tmpCLDPart2.EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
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
	GrossWeeklyBenefitExclMin 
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
	GrossWeeklyBenefitExclMin 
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
	GrossWeeklyBenefitExclMin 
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
	GrossWeeklyBenefitExclMin 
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
	GrossWeeklyBenefitExclMin 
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
	GrossWeeklyBenefitExclMin 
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
	GrossWeeklyBenefitExclMin 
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
	GrossWeeklyBenefitExclMin 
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


insert into #WeeklySummaryValues
select WeeklySummaryID,
	ClaimID,
	ClaimPaymentID,
	dateadd(dd,1,NonPayablePeriodEndDate),
	PaymentEndDate,
	OriginalPaymentBeginDate,
	OriginalPaymentEndDate,
	null,
	null,
	GrossWeeklyBenefit,
	WeeklyOffset,
	StateOffset,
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
	GrossWeeklyBenefitExclMin
from #WeeklySummaryValues
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null
and PaymentBeginDate < NonPayablePeriodBeginDate
and PaymentEndDate >= dateadd(dd,1,NonPayablePeriodBeginDate)
and PaymentEndDate > NonPayablePeriodEndDate
and not exists (select *
				from #WeeklySummaryValues w2
				where #WeeklySummaryValues.ClaimID = w2.ClaimID
					and #WeeklySummaryValues.ClaimPaymentID = w2.ClaimPaymentID
					and dateadd(dd,1,#WeeklySummaryValues.NonPayablePeriodEndDate) <= w2.NonPayablePeriodBeginDate
					and w2.NonPayablePeriodBeginDate >= #WeeklySummaryValues.PaymentBeginDate
					and #WeeklySummaryValues.WeeklySummaryID != w2.WeeklySummaryID)


insert into #WeeklySummaryValues
select distinct #WeeklySummaryValues.WeeklySummaryID,
	#WeeklySummaryValues.ClaimID,
	#WeeklySummaryValues.ClaimPaymentID,
	dateadd(dd,1,#WeeklySummaryValues.NonPayablePeriodEndDate),
	dateadd(dd,-1,w2.NonPayablePeriodBeginDate),
	#WeeklySummaryValues.OriginalPaymentBeginDate,
	#WeeklySummaryValues.OriginalPaymentEndDate,
	null,
	null,
	#WeeklySummaryValues.GrossWeeklyBenefit,
	#WeeklySummaryValues.WeeklyOffset,
	#WeeklySummaryValues.StateOffset,
	#WeeklySummaryValues.OverpaymentReduction,
	#WeeklySummaryValues.PaymentAmount,
	#WeeklySummaryValues.CheckAmount,
	#WeeklySummaryValues.TotalDays,
	#WeeklySummaryValues.TotalCalendarDays,
	#WeeklySummaryValues.DaysInIndexWeek,
	#WeeklySummaryValues.CalendarDaysInIndexWeek,
	#WeeklySummaryValues.NonPayableDays,
	#WeeklySummaryValues.CalendarNonPayableDays,
	#WeeklySummaryValues.PartialFlag,
	#WeeklySummaryValues.GrossWeeklyBenefitExclMin
from #WeeklySummaryValues
	inner join #WeeklySummaryValues w2
		on #WeeklySummaryValues.ClaimID = w2.ClaimID
					and #WeeklySummaryValues.ClaimPaymentID = w2.ClaimPaymentID
					and dateadd(dd,1,#WeeklySummaryValues.NonPayablePeriodEndDate) <= w2.NonPayablePeriodBeginDate
					and w2.NonPayablePeriodBeginDate >= #WeeklySummaryValues.PaymentBeginDate
					and #WeeklySummaryValues.WeeklySummaryID != w2.WeeklySummaryID
where #WeeklySummaryValues.NonPayablePeriodBeginDate is not null
and #WeeklySummaryValues.NonPayablePeriodEndDate is not null
and #WeeklySummaryValues.PaymentBeginDate < #WeeklySummaryValues.NonPayablePeriodBeginDate
and #WeeklySummaryValues.PaymentEndDate >= dateadd(dd,1,#WeeklySummaryValues.NonPayablePeriodBeginDate)
and #WeeklySummaryValues.PaymentEndDate > #WeeklySummaryValues.NonPayablePeriodEndDate


update #WeeklySummaryValues
set PaymentBeginDate = dateadd(dd,1,NonPayablePeriodEndDate)
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null
and PaymentBeginDate = NonPayablePeriodBeginDate
and PaymentEndDate >= dateadd(dd,1,NonPayablePeriodEndDate)

update #WeeklySummaryValues
set PaymentEndDate = dateadd(dd,-1,NonPayablePeriodBeginDate)
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null
and PaymentBeginDate < NonPayablePeriodBeginDate
and PaymentEndDate >= dateadd(dd,1,NonPayablePeriodBeginDate)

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

--update #WeeklySummaryValues
--set PaymentBeginDate = dateadd(dd,1,NonPayablePeriodEndDate)
--where NonPayablePeriodBeginDate is not null
--and NonPayablePeriodEndDate is not null
--and PaymentBeginDate <= NonPayablePeriodBeginDate
--and PaymentEndDate >= dateadd(dd,1,NonPayablePeriodEndDate)


alter table #WeeklySummaryValues
add FullTimePeriod bit 

update #WeeklySummaryValues
set FullTimePeriod = 0

update #WeeklySummaryValues
set FullTimePeriod = 1
from #Dates
where #WeeklySummaryValues.PaymentBeginDate = #Dates.BeginDate
and #WeeklySummaryValues.PaymentEndDate = #Dates.EndDate
and @WeeklyRun = 0



  create table #ClaimIDsWithTotalDays
  (
	ClaimID		int,
	ClaimPaymentID int,
	WeeklySummaryID int,
	GrossWeeklyBenefit	decimal(15,2),
	WeeklyOffset		decimal(15,2),
	StateOffset		decimal(15,2),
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
	,OverpaymentReduction
	,PaymentAmount
	,CheckAmount
	,sum(DaysInIndexWeek)
	,sum(CalendarDaysInIndexWeek)
  from #WeeklySummaryValues
  where FullTimePeriod = 0
  group by ClaimID
	,ClaimPaymentID
	,WeeklySummaryID
	,CheckAmount
	,GrossWeeklyBenefit
	,WeeklyOffset
	,StateOffset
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
  and #WeeklySummaryValues.FullTimePeriod = 0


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
	StateOffsetComponentAmount		decimal(15,2),
	FullTimePeriod			bit,
	GrossWeeklyBenefitExclMin decimal(15,2)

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
	StateOffsetComponentAmount decimal(15,2)
)   

create table #ComponentPayeeDetailsByCategorySummary
(
	ClaimID			int,
	BeginDate		datetime,
	EndDate			datetime,
	BenefitComponentAmount decimal(15,2),
	OffsetComponentAmount decimal(15,2),
	StateOffsetComponentAmount decimal(15,2)
)    

insert into #ComponentPayeeDetails
select ClaimID,
	BeginDate,
	EndDate,
	ComponentCode,
	ComponentAmount
from DataIOComponentPayee p
where mapJobID = @intJobID
 And ComponentAmount <> 0                  
 and EndRowDate = (select max(EndRowDate)
				from DataIOComponentPayee p2
				where p.mapjobid = p2.mapjobid
					and p.claimid = p2.claimid
					and p.componentcode = p2.componentcode
					and p.begindate = p2.begindate)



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
			AND not (COMPRef.ComponentCode in ('EO','SD','ESTSD'))
				then ComponentAmount
		else
			0
	end,
	case
		when COMPRef.ComponentCode in ('EO','SD','ESTSD') 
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
	convert(decimal(15,2),sum(StateOffsetComponentAmount))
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
		StateOffset,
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
		GrossWeeklyBenefitExclMin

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
	set StateOffsetComponentAmount = CPDCS.StateOffsetComponentAmount
	from #WeeklySummaryValuesWithPEG PEG
		inner join #ComponentPayeeDetailsByCategorySummary CPDCS
			on PEG.ClaimID = CPDCS.ClaimID
				and PEG.PaymentBeginDate >= CPDCS.BeginDate
				and PEG.PaymentEndDate <= CPDCS.EndDate
				and CPDCS.StateOffsetComponentAmount != 0

	alter table #WeeklySummaryValuesWithPEG
	add TotalBenefitComponentAmount decimal(15,2),
		TotalOffsetComponentAmount decimal(15,2),
		TotalStateOffsetComponentAmount decimal(15,2)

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
	set TotalStateOffsetComponentAmount = isnull((select sum(p2.StateOffsetComponentAmount)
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
	OriginalStateOffset		decimal(15,2),
	AllocatedStateOffset		decimal(15,2),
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
	StateOffsetComponentAmount decimal(15,2),
	FullTimePeriod			bit,
	OriginalGrossWeeklyBenefitExclMin	decimal(15,2),
	UnchangedAllocatedGrossWeeklyBenefitExclMin	decimal(15,2),
	AllocatedGrossWeeklyBenefitExclMin	decimal(15,2)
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
	StateOffsetComponentAmount decimal(15,2),
	FullTimePeriod			bit,
	OriginalGrossWeeklyBenefitExclMin	decimal(15,2),
	AllocatedGrossWeeklyBenefitExclMin	decimal(15,2),
	PositiveAllocatedGrossWeeklyBenefitExclMin	decimal(15,2)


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
							convert(decimal(6,2),CalendarDaysInIndexWeek) / 
								convert(decimal(6,2),NumberOfDays)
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
							convert(decimal(6,2),CalendarDaysInIndexWeek) / 
								convert(decimal(6,2),NumberOfDays)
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
	StateOffsetComponentAmount,
	FullTimePeriod,
	case
					when @WeeklyRun = 1
						then CLD.GrossWeeklyBenefitExclMin
					else
						case
							when FullTimePeriod = 1
								then BenefitComponentAmount
							else
								CLD.GrossWeeklyBenefitExclMin  - CLD.TotalBenefitComponentAmount
						end
				end,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				case
					when @WeeklyRun = 1
						then CLD.GrossWeeklyBenefitExclMin
					else
						BenefitComponentAmount
				end) *  
				convert(decimal(8,6),
					case
						when @WeeklyRun = 1
							then convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)
						else
							convert(decimal(6,2),CalendarDaysInIndexWeek) / 
								convert(decimal(6,2),NumberOfDays)
					end))
	end,
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),convert(decimal(15,2),
				case
					when @WeeklyRun = 1
						then CLD.GrossWeeklyBenefitExclMin
					else
						BenefitComponentAmount
				end) *  
				convert(decimal(8,6),
					case
						when @WeeklyRun = 1
							then convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)
						else
							convert(decimal(6,2),CalendarDaysInIndexWeek) / 
								convert(decimal(6,2),NumberOfDays)
					end))
	end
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
			then StateOffsetComponentAmount
		else
			CLD.StateOffset  - CLD.TotalStateOffsetComponentAmount
	end, 
	case
		when TotalDays = 0
			then 0
		else
			convert(decimal(15,2),
				case
					when @WeeklyRun = 1
						then CLD.StateOffset
					else
						StateOffsetComponentAmount
				end) *  
				convert(decimal(8,6),
					case
						when @WeeklyRun = 1
							then convert(decimal(6,2),DaysInIndexWeek) / convert(decimal(6,2),TotalDays)
						else
							convert(decimal(6,2),CalendarDaysInIndexWeek) / 
								convert(decimal(6,2),NumberOfDays)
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
	StateOffsetComponentAmount,
	FullTimePeriod,
	0,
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
							convert(decimal(6,2),CalendarDaysInIndexWeek) / 
								convert(decimal(6,2),
									case
										when FullTimePeriod = 1
											then NumberOfDays
										else
											TotalCalendarDays
									end)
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
	StateOffsetComponentAmount,
	FullTimePeriod,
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
set OriginalStateOffset = notFullTime.OriginalStateOffset - fullTime.AllocatedStateOffset + notFullTime.StateOffsetComponentAmount
from #ClaimsWithAmounts fullTime
	inner join #ClaimsWithAmounts notFullTime
		on fullTime.ClaimID = notFullTime.ClaimID
			and notFullTime.FullTimePeriod = 0
			and notFullTime.OriginalStateOffset != 0
where fullTime.FullTimePeriod = 1
and fullTime.OriginalStateOffset != 0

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
	OriginalOverpaymentReduction decimal(15,2),
	AllocatedOverpaymentReduction decimal(15,2),
	OriginalCheckAmount decimal(15,2),
	OffsetOrOverpayment		bit,
	StateDisabilityOffset	bit,
	BenefitComponentAmount decimal(15,2),
	OffsetComponentAmount decimal(15,2),
	StateOffsetComponentAmount decimal(15,2)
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
	OriginalOverpaymentReduction,
	convert(decimal(15,2),sum(AllocatedOverpaymentReduction)) as AllocatedOverpaymentReduction,
	OriginalCheckAmount,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	BenefitComponentAmount,
	OffsetComponentAmount,
	StateOffsetComponentAmount
  from #ClaimsWithAmounts
  --where FullTimePeriod = 0
  group by ClaimID,
	ClaimPaymentID,
	WeeklySummaryID,
	OriginalGrossWeeklyBenefit,
	OriginalWeeklyOffset,
	OriginalStateOffset,
	OriginalOverpaymentReduction,
	OriginalCheckAmount,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	BenefitComponentAmount,
	OffsetComponentAmount,
	StateOffsetComponentAmount

	
	update #ClaimsWithAmounts
	set AllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit + #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit - #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	and #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit != #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
					and c2.FullTimePeriod = 0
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
	and #ClaimsTotalsWithAmounts.OriginalWeeklyOffset != #ClaimsTotalsWithAmounts.AllocatedWeeklyOffset
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
					and c2.FullTimePeriod = 0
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
	and #ClaimsTotalsWithAmounts.OriginalStateOffset != #ClaimsTotalsWithAmounts.AllocatedStateOffset
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
					and c2.FullTimePeriod = 0
					and #ClaimsTotalsWithAmounts.OriginalStateOffset != #ClaimsTotalsWithAmounts.AllocatedStateOffset
					and #ClaimsWithAmounts.AllocatedStateOffset != 0)


	update #ClaimsWithAmounts
	set AllocatedOverpaymentReduction = #ClaimsWithAmounts.AllocatedOverpaymentReduction + #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction - #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
	and #ClaimsWithAmounts.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment 
	and #ClaimsWithAmounts.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset 
	and #ClaimsTotalsWithAmounts.OriginalOverpaymentReduction != #ClaimsTotalsWithAmounts.AllocatedOverpaymentReduction
	and IdentityID = (select min(IdentityID)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and c2.OriginalCheckAmount = #ClaimsTotalsWithAmounts.OriginalCheckAmount
					and c2.WeeklySummaryID = #ClaimsTotalsWithAmounts.WeeklySummaryID
					and c2.OffsetOrOverpayment = #ClaimsTotalsWithAmounts.OffsetOrOverpayment
					and c2.StateDisabilityOffset = #ClaimsTotalsWithAmounts.StateDisabilityOffset
					and c2.FullTimePeriod = 0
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
	BenefitComponentAmount decimal(15,2),
	OffsetComponentAmount decimal(15,2),
	StateOffsetComponentAmount decimal(15,2),
	OriginalGrossWeeklyBenefitExclMin	decimal(15,2),
	AllocatedGrossWeeklyBenefitExclMin	decimal(15,2),
	PositiveAllocatedGrossWeeklyBenefitExclMin	decimal(15,2)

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
	BenefitComponentAmount,
	OffsetComponentAmount,
	StateOffsetComponentAmount,
	max(OriginalGrossWeeklyBenefitExclMin)	,
	sum(AllocatedGrossWeeklyBenefitExclMin)	,
	0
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
	BenefitComponentAmount,
	OffsetComponentAmount,
	StateOffsetComponentAmount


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
	BenefitComponentAmount,
	OffsetComponentAmount,
	StateOffsetComponentAmount,
	FullTimePeriod,
	max(OriginalGrossWeeklyBenefitExclMin)	,
	sum(AllocatedGrossWeeklyBenefitExclMin)	,
	0
from #ClaimsWithAmounts
group by ClaimID,
	ClaimPaymentID,
	BeginDate  ,      
	EndDate   ,
	OriginalBeginDate  ,      
	OriginalEndDate   ,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate ,
	OffsetOrOverpayment,
	StateDisabilityOffset,
	BenefitComponentAmount,
	OffsetComponentAmount,
	StateOffsetComponentAmount,
	FullTimePeriod


update #ClaimsWithAmountsSummarized
set PositiveAllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.UnchangedAllocatedGrossWeeklyBenefit
from #ClaimsWithAmountsSummarized
	inner join #ClaimsWithAmounts
		on #ClaimsWithAmountsSummarized.ClaimID = #ClaimsWithAmounts.ClaimID
			and #ClaimsWithAmountsSummarized.ClaimPaymentID = #ClaimsWithAmounts.ClaimPaymentID
			and #ClaimsWithAmountsSummarized.BeginDate = #ClaimsWithAmounts.BeginDate
			and #ClaimsWithAmountsSummarized.EndDate = #ClaimsWithAmounts.EndDate
			and #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit > 0

update #ClaimsWithAmountsSummarized
set PositiveAllocatedGrossWeeklyBenefitExclMin = #ClaimsWithAmounts.UnchangedAllocatedGrossWeeklyBenefitExclMin
from #ClaimsWithAmountsSummarized
	inner join #ClaimsWithAmounts
		on #ClaimsWithAmountsSummarized.ClaimID = #ClaimsWithAmounts.ClaimID
			and #ClaimsWithAmountsSummarized.ClaimPaymentID = #ClaimsWithAmounts.ClaimPaymentID
			and #ClaimsWithAmountsSummarized.BeginDate = #ClaimsWithAmounts.BeginDate
			and #ClaimsWithAmountsSummarized.EndDate = #ClaimsWithAmounts.EndDate
			and #ClaimsWithAmounts.UnchangedAllocatedGrossWeeklyBenefitExclMin > 0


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
	FinalAmount decimal(15,2),
	OriginalGrossWeeklyBenefitExclMin	decimal(15,2),
	AllocatedGrossWeeklyBenefitExclMin	decimal(15,2),
	PositiveAllocatedGrossWeeklyBenefitExclMin	decimal(15,2)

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
	OriginalStateOffset,
	AllocatedStateOffset,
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
	convert(decimal(15,2),
	case
		when OffsetOrOverpayment = 0 and StateDisabilityOffset = 0
			then AllocatedGrossWeeklyBenefit
		when OffsetOrOverpayment = 1
			then AllocatedWeeklyOffset + AllocatedOverpaymentReduction
		when StateDisabilityOffset = 1
			then AllocatedStateOffset
	end),
	OriginalGrossWeeklyBenefitExclMin,
	AllocatedGrossWeeklyBenefitExclMin,
	PositiveAllocatedGrossWeeklyBenefitExclMin

from #ClaimsWithAmountsSummarized       

delete
from #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
where DaysInIndexWeek = 0
and @WeeklyRun = 1

delete
from #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
where BeginDate = NonPayablePeriodBeginDate
and EndDate = NonPayablePeriodEndDate
and @WeeklyRun = 0
           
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
,Field11)                        
      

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
 CAST(CP.ClaimID as Varchar) + '-' + isnull(jdc.Field5,'') + Case When GCWA.FinalAmount < 0 Then '-'                               
 Else '+' END , -- KeyField2                  
 convert(varchar(10),GCWA.BeginDate,112) + '-' + convert(varchar(10),GCWA.EndDate,112),      -- KeyField3                   
 '05',               -- RecordType (field1)                      
 REPLACE(ME.SSN,'-','')  AS EEID,         -- EmployeeID (field2)          
 RTRIM(ME.NameLast) + ', ' + RTRIM(ME.NameFirst),    -- Claimant Name(field3)      
 null as EarningsGroupCode,
 null as EarningsGroup,                
 jdc.Field5,               
 CASE  
 WHEN GCWA.FinalAmount >= 0 THEN RIGHT('00000000000' + Convert(varchar,(replace(GCWA.FinalAmount,'.',''))),11)  
 ELSE RIGHT('000000000000' + Convert(varchar,replace((replace(GCWA.FinalAmount,'.','')),'-','')),11) END,                                   
 Case When GCWA.FinalAmount < 0 Then '-'                               
 Else '+' END,             -- Amount Sign (field6)            
 Convert( char(8),GCWA.BeginDate,112) AS BeginDate,    -- Begin Date (field7)          
 Convert(char(8),GCWA.EndDate,112) as EndDate,     -- End Date (field8)    
 C.ClaimID             -- End Date (field8)          
      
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
		left join dbo.mapJobDataConfig jdc
			on jdc.mapjobid = @intJobID
				and jdc.mapjobdataconfigdetailid = 288
				and ((jdc.Field1 is not null 
					and IP.EligibilityGroupLabelCode = jdc.Field1
						and ((jdc.Field4 is not null
								and OffsetOrOverpayment = 0 and StateDisabilityOffset = 0
								and convert(decimal(15,2),isnull(jdc.Field4,0) )
								= convert(decimal(15,2),PositiveAllocatedGrossWeeklyBenefitExclMin 
									/ (stdClaimCov.PlanEarningsAmount 
										* convert(decimal(4,2),case
																when @WeeklyRun = 1
																	then DaysInIndexWeek
																else
																	CalendarDaysInIndexWeek
																end) / case
														when @WeeklyRun = 1 then 5.00
													else
														#Dates.NumberOfDays 
														end)) * 100)
--							or jdc.Field4 is null)) removed and replaced with following on 1/12/01 b/c of The only state offset code we have setup is STDOS.  Please use this code for any state offset.
							or (jdc.Field4 is null and OffsetOrOverpayment = 0 and StateDisabilityOffset = 0)))

					or (jdc.Field1 is null 
						and (((jdc.Field2 is not null or jdc.Field3 is not null)
								and ((GCWA.OffsetOrOverpayment = 1 
									and jdc.Field2 = '1')
								or (GCWA.StateDisabilityOffset = 1
									and jdc.Field3 = '1')))
							or (jdc.Field2 is null and jdc.Field3 is null))))
								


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
 RIGHT('000000000000000' + (REPLACE(Convert(varchar,convert(decimal(15,0),SUM(cast(Field7 as decimal(15,0)) * case when Field8 = '-' then -1.00 else 1.00 end ))),'.','')),15), -- Amount              
 null              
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
drop table #tmpCLDPart2NegativeItemsOutsidePositiveItemsDates
drop table #WeeklySummaryValues
drop table #ClaimsWithAmountsSummarized
drop table #ClaimsWithAmountsSummarizedWithNumberOfDayCounts
drop table #ClaimsWithAmountsPreSummarized
drop table #ComponentPayeeDetails
drop table #ComponentPayeeDetailsByCategory
    
    
       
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
