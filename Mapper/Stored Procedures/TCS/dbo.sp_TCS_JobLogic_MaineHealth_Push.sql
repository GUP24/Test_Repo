Create Procedure stage.sp_TCS_JobLogic_MaineHealth_Push                    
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
Purpose : This Proc will run job-specific logic for Maine Health Push Report                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 8/5/2021                  
                        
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
declare @DivisionNumberFilter bit = 0
declare @DivisionNumberCount int = 0
declare @UpdateJobDataConfig bit
declare @JobDataConfigDetailID int
                        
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
  Set UpdateJobDataConfig                       
*******************************************************************/                         
Set @varLogMsg = 'Set UpdateJobDataConfig'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'UpdateJobDataConfig',                        
      @vcRegValue OUTPUT                        
                               
If (@vcRegValue Is Null or isnumeric(@vcRegValue) = 0)                        
Begin                        
 Set @UpdateJobDataConfig = 0                 
End                        
Else                        
Begin                        
 Set @UpdateJobDataConfig = convert(bit,@vcRegValue )                        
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
  Set JobDataConfigDetailID                        
*******************************************************************/                         
Set @varLogMsg = 'Set JobDataConfigDetailID'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'JobDataConfigDetailID',                        
      @vcRegValue OUTPUT                        

If (@vcRegValue Is Null or isnumeric(@vcRegValue) = 0)                        
Begin                        
 Set @JobDataConfigDetailID = 0                 
End                        
Else                        
Begin                        
 Set @JobDataConfigDetailID = convert(int,@vcRegValue )                        
End  

Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@DivisionNumber,101)
                        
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
      'DivisionNumbersIncluded',                        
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

declare @BasRunDate datetime = dateadd(dd,-2,@runDate)
--declare @PriorMonthBasRunDate datetime = dateadd(dd,-1,@runDate)
			      
 select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@BasRunDate)))

				        
select @EndExtractDate = dateadd(dd,-2,@RunDate)
select @BeginExtractDate = dateadd(dd,-6, @EndExtractDate)
select @LastBASRunDate = dateadd(dd,-7,@BasRunDate)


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
		WorkWeekScheduledHourQuantity,
		LoadRecordCreateTimestamp,
		ltrim(rtrim(LastName)) as LastName,
		ltrim(rtrim(FirstName)) as FirstName
into #TmpEmpIDDetails
from tcsindividualinfo
where mapJobID = @intJobID

select EmployeeTaxpayerID,
	EmployeeID,
	WorkStateProvince,
	WorkWeekScheduledHourQuantity,
	LastName,
	FirstName
into #TmpEmpID
from #TmpEmpIDDetails
where LoadRecordCreateTimestamp = (select max(LoadRecordCreateTimestamp)
								from #TmpEmpIDDetails details2
								where #TmpEmpIDDetails.EmployeeTaxpayerID = details2.EmployeeTaxpayerID)

CREATE NONCLUSTERED INDEX ix_TmpEmpID_EmployeeTaxpayerID_Multiples
ON #TmpEmpID ([EmployeeTaxpayerID])
INCLUDE ([EmployeeID],[WorkStateProvince],[WorkWeekScheduledHourQuantity],[LastName],[FirstName])

    create table #TmpCLD
(
	IdentityID int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	ExtractDate varchar(10),
	BeginDate	varchar(10),
	EndDate		varchar(10),
	DivisionName varchar(255),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	PartialFlag varchar(10),
	SaveOneWeekOfPTO varchar(1),
	SSN varchar(25)
)

insert INTO #TmpCLD    
 select Distinct     
  C.ClaimID,     
  CP.ClaimPaymentID,
  Convert(VarChar(10),    
  CAST(CP.ExtractDate as DATE),112) AS EXTRACTDATE,     
  Convert(VarChar(10),CPD.BeginDate,112) as BEGINDATE,     
  Convert(VarChar(10),CPD.EndDate,112) AS ENDDATE,
  pd.FirstDivisionName + ' ' + pd.SecondDivisionName as DivisionName,
  CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.BeginDate       
  end as       NonPayablePeriodBeginDate ,
  CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.EndDate       
  end as       NonPayablePeriodEndDate ,
	case
		when CLI.PartTimeRTWDate is not null
			then 'Y'
	end as PartialFlag,
	case
		when IA.PayGroupID = '004'
			then 'Y'
	end
	,ME.SSN
     
     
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
	inner join DataIOPolicyDivision pd
		on cp.mapJobID = pd.mapJobID
			and ia.PolicyID = pd.PolicyID
			and ia.DivisionID = pd.DivisionID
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
 And CP.ExtractDate > @LastBASRunDate
 AND CP.ExtractDate <= @BasRunDate
 and COMPRef.ComponentCode not in ( 'OVPR')
		And (   CSM.EventCode In ('OP','NT')
			 or (     CSM.EventCode   = 'CL'
				 And  Convert (Char(10),CS.BeginRowDate,112) > @LastBASRunDate))
 and exists (select *
				from #Divisions
				where IA.DivisionID = #Divisions.DivisionNumber)
 Order BY C.ClaimID, BeginDate asc    
    

insert INTO #TmpCLD    
 select Distinct     
  CP.ClaimID,     
  CP.ClaimPaymentID,
  Convert(VarChar(10),    
  CAST(CP.ExtractDate as DATE),112) AS EXTRACTDATE,     
  Convert(VarChar(10),CPD.BeginDate,112) as BEGINDATE,     
  Convert(VarChar(10),CPD.EndDate,112) AS ENDDATE,
  pd.FirstDivisionName + ' ' + pd.SecondDivisionName as DivisionName,
  CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.BeginDate       
  end as       NonPayablePeriodBeginDate ,
  CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.EndDate       
  end as       NonPayablePeriodEndDate ,
	case
		when CLI.PartTimeRTWDate is not null
			then 'Y'
	end as PartialFlag,
	case
		when IA.PayGroupID = '004'
			then 'Y'
	end,
	ME.SSN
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
  Inner Join DataIOMember ME                    
   On CP.SubscriberID = ME.SubscriberID                    
   And CP.mapJobID = ME.mapJobID                    
  Inner Join DataIOClaimantInfo CLI      
   On CLI.SubscriberID = C.SubscriberID      
   And CLI.ClaimID = C.ClaimID      
   And CLI.mapJobID = C.mapJobID      
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOPolicyDivision pd
		on cp.mapJobID = pd.mapJobID
			and ia.PolicyID = pd.PolicyID
			and ia.DivisionID = pd.DivisionID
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
 and exists (select *
				from #Divisions
				where IA.DivisionID = #Divisions.DivisionNumber)
     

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
  pd.FirstDivisionName + ' ' + pd.SecondDivisionName as DivisionName,
  CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.BeginDate       
  end as       NonPayablePeriodBeginDate ,
  CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
  CPD.EndDate       
  end as       NonPayablePeriodEndDate ,
	case
		when CLI.PartTimeRTWDate is not null
			then 'Y'
	end as PartialFlag,
	case
		when IA.PayGroupID = '004'
			then 'Y'
	end,
	ME.SSN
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
  Inner Join DataIOMember ME                    
   On CP.SubscriberID = ME.SubscriberID                    
   And CP.mapJobID = ME.mapJobID                    
  Inner Join DataIOClaimantInfo CLI      
   On CLI.SubscriberID = C.SubscriberID      
   And CLI.ClaimID = C.ClaimID      
   And CLI.mapJobID = C.mapJobID      
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOPolicyDivision pd
		on cp.mapJobID = pd.mapJobID
			and ia.PolicyID = pd.PolicyID
			and ia.DivisionID = pd.DivisionID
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
 and exists (select *
				from #Divisions
				where IA.DivisionID = #Divisions.DivisionNumber)
     

    
create table #tmpCLDPart2
(
	IdentityID int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	ExtractDate varchar(10),
	BeginDate	varchar(10),
	EndDate		varchar(10),
	DivisionName varchar(255),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	PartialFlag varchar(10),
	SaveOneWeekOfPTO varchar(1),
	SSN varchar(25)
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
	DivisionName varchar(255),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	TotalDays					int,
	TotalCalendarDays			int,
	DaysInIndexWeek				int,
	CalendarDaysInIndexWeek				int,
	NonPayableDays				int,
	CalendarNonPayableDays				int,
	PartialFlag varchar(10),
	SaveOneWeekOfPTO varchar(1),
	SSN varchar(25)

);           


insert into #tmpCLDPart2
select ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	max(PartialFlag) as PartialFlag,
	SaveOneWeekOfPTO,
	SSN

from #TmpCLD
group by ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	SaveOneWeekOfPTO,
	SSN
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

	select @IndexBeginDate = dateadd(dd,-7,@IndexBeginDate)
	select @IndexEndDate = dateadd(dd,-7,@IndexEndDate)
	select @IndexLastBASRunDate = dateadd(dd,-7,@IndexLastBASRunDate)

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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #tmpCLDPart2.BeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #tmpCLDPart2.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, #tmpCLDPart2.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2)  as TotalCalendarDays,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) -(DATEDIFF(wk, #Dates.BeginDate, #Dates.EndDate) * 2) -(CASE WHEN DATENAME(dw, #Dates.BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, #Dates.EndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, #Dates.BeginDate, #Dates.EndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	DivisionName,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate, 
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as TotalDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) as TotalCalendarDays,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) -(DATEDIFF(wk, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayablePeriodBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayablePeriodEndDate) = 'Saturday' THEN 1 ELSE 0 END) as DaysInIndexWeek,
	(DATEDIFF(dd, NonPayablePeriodBeginDate, NonPayablePeriodEndDate) + 1) as CalendarDaysInIndexWeek,
	0 as NonPayableDays,
	0 as CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	SSN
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
	TotalDays	int,
	TotalCalendarDays int
  )

  insert into #ClaimIDsWithTotalDays
  select ClaimID
	,ClaimPaymentID
	,WeeklySummaryID
	,sum(DaysInIndexWeek)
	,sum(CalendarDaysInIndexWeek)
  from #WeeklySummaryValues
  group by ClaimID
	,ClaimPaymentID
	,WeeklySummaryID



  update #WeeklySummaryValues
  set TotalDays = #ClaimIDsWithTotalDays.TotalDays
	,TotalCalendarDays = #ClaimIDsWithTotalDays.TotalCalendarDays
  from #ClaimIDsWithTotalDays
  where #WeeklySummaryValues.ClaimID = #ClaimIDsWithTotalDays.ClaimID
  and #WeeklySummaryValues.ClaimPaymentID = #ClaimIDsWithTotalDays.ClaimPaymentID
  and #WeeklySummaryValues.WeeklySummaryID = #ClaimIDsWithTotalDays.WeeklySummaryID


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
	DivisionName		varchar(255),
	NonPayablePeriodBeginDate	datetime,
	NonPayablePeriodEndDate		datetime,
	TotalDays					int,
	TotalCalendarDays					int,
	DaysInIndexWeek				int,
	CalendarDaysInIndexWeek		int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	SaveOneWeekOfPTO varchar(1),
	PEG							varchar(50),
	SSN varchar(25)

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
		DivisionName,
		NonPayablePeriodBeginDate,
		NonPayablePeriodEndDate,
		TotalDays,
		TotalCalendarDays,
		DaysInIndexWeek,
		CalendarDaysInIndexWeek,
		NonPayableDays,
		CalendarNonPayableDays,
		PartialFlag,
		SaveOneWeekOfPTO,
		IP.EligibilityGroupLabelCode,
		#WeeklySummaryValues.SSN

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
	where (#WeeklySummaryValues.NonPayablePeriodBeginDate is null              
		or #WeeklySummaryValues.NonPayablePeriodEndDate < PaymentBeginDate
		or #WeeklySummaryValues.NonPayablePeriodBeginDate > PaymentEndDate)
	    


	insert into #WeeklySummaryValuesWithPEG
	select IdentityID,
		WeeklySummaryID,
		#WeeklySummaryValues.ClaimID,
		#WeeklySummaryValues.ClaimPaymentID,
		PaymentBeginDate,
		dateadd(dd,-1,NonPayablePeriodBeginDate),
		OriginalPaymentBeginDate,
		OriginalPaymentEndDate,
		DivisionName,
		NonPayablePeriodBeginDate,
		NonPayablePeriodEndDate,
		TotalDays,
		TotalCalendarDays,
		DaysInIndexWeek,
		CalendarDaysInIndexWeek,
		NonPayableDays,
		CalendarNonPayableDays,
		PartialFlag,
		SaveOneWeekOfPTO,
		IP.EligibilityGroupLabelCode,
		#WeeklySummaryValues.SSN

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
	where #WeeklySummaryValues.NonPayablePeriodBeginDate > PaymentBeginDate
		and #WeeklySummaryValues.NonPayablePeriodEndDate >= PaymentEndDate



	insert into #WeeklySummaryValuesWithPEG
	select IdentityID,
		WeeklySummaryID,
		#WeeklySummaryValues.ClaimID,
		#WeeklySummaryValues.ClaimPaymentID,
		dateadd(dd,1,NonPayablePeriodEndDate),
		PaymentEndDate,
		OriginalPaymentBeginDate,
		OriginalPaymentEndDate,
		DivisionName,
		NonPayablePeriodBeginDate,
		NonPayablePeriodEndDate,
		TotalDays,
		TotalCalendarDays,
		DaysInIndexWeek,
		CalendarDaysInIndexWeek,
		NonPayableDays,
		CalendarNonPayableDays,
		PartialFlag,
		SaveOneWeekOfPTO,
		IP.EligibilityGroupLabelCode,
		#WeeklySummaryValues.SSN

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
	where #WeeklySummaryValues.NonPayablePeriodEndDate > PaymentBeginDate
		and #WeeklySummaryValues.NonPayablePeriodEndDate < PaymentEndDate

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
	DivisionName varchar(255),
	NonPayablePeriodBeginDate datetime,
	NonPayablePeriodEndDate datetime,
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	SaveOneWeekOfPTO varchar(1),
	PEG							varchar(50),
	SSN varchar(25)

  )

  
  
  insert into #ClaimsWithAmounts
  select CLD.ClaimID,
	CLD.ClaimPaymentID,
	CLD.WeeklySummaryID,
	CLD.PaymentBeginDate,
	CLD.PaymentEndDate,
	CLD.OriginalPaymentBeginDate,
	CLD.OriginalPaymentEndDate,
	CLD.DivisionName,
	CLD.NonPayablePeriodBeginDate,
	CLD.NonPayablePeriodEndDate,
	CLD.DaysInIndexWeek,
	CLD.CalendarDaysInIndexWeek,
	CLD.NonPayableDays,
	CLD.CalendarNonPayableDays,
	PartialFlag,
	SaveOneWeekOfPTO,
	PEG,
	SSN
  From #WeeklySummaryValuesWithPEG CLD    
	inner join #Dates
		on CLD.PaymentBeginDate >= #Dates.BeginDate
			and CLD.PaymentEndDate <= #Dates.EndDate
		left join DataIOSTDClaimCoverage stdClaimCov
			on stdClaimCov.mapJobID = @intJobID
				and stdClaimCov.ClaimID = CLD.ClaimID
				and stdClaimCov.EarningsFrequencyModeCode = 'WK'
  where isnull(NonPayablePeriodBeginDate,OriginalPaymentBeginDate) >= OriginalPaymentBeginDate
	and isnull(NonPayablePeriodEndDate,OriginalPaymentEndDate) <= OriginalPaymentEndDate

update #ClaimsWithAmounts
set OriginalBeginDate = dateadd(dd,1,NonPayablePeriodEndDate)
where NonPayablePeriodBeginDate is not null
and NonPayablePeriodEndDate is not null
and OriginalBeginDate <= NonPayablePeriodBeginDate
and OriginalEndDate >= dateadd(dd,1,NonPayablePeriodEndDate)



  create table #ClaimsWithAmountsPreSummarized
  (
	IdentityID	 int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	OriginalBeginDate  date,      
	OriginalEndDate   date,
	DivisionName varchar(255),
	NonPayablePeriodBeginDate datetime,
	NonPayablePeriodEndDate datetime,
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	SaveOneWeekOfPTO varchar(1),
	PEG							varchar(50),
	DateID						int,
	WeekStart	datetime,
	WeekEnd		datetime,
	SSN varchar(25)

  )


  insert into #ClaimsWithAmountsPreSummarized
  select 	ClaimID,
	ClaimPaymentID ,
	min(#ClaimsWithAmounts.BeginDate)  ,      
	max(#ClaimsWithAmounts.EndDate)   ,
	min(#ClaimsWithAmounts.OriginalBeginDate)  ,      
	max(#ClaimsWithAmounts.OriginalEndDate)   ,
	DivisionName,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate ,
	max(DaysInIndexWeek),
	max(CalendarDaysInIndexWeek),
	max(NonPayableDays),
	max(CalendarNonPayableDays),
	max(PartialFlag) as PartialFlag,
	SaveOneWeekOfPTO,
	max(PEG) as PEG,
	#Dates.DateID,
	#Dates.BeginDate,
	#Dates.EndDate,
	SSN
from #ClaimsWithAmounts
	inner join #Dates
		on #ClaimsWithAmounts.BeginDate >= #Dates.BeginDate
			and #ClaimsWithAmounts.EndDate <= #Dates.EndDate
group by ClaimID,
	ClaimPaymentID,
	#Dates.DateID,
	DivisionName,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate,
	#Dates.BeginDate,
	#Dates.EndDate,
	SaveOneWeekOfPTO,
	SSN

  create table #ClaimsWithAmountsWithDisabilityApproveThru
  (
	IdentityID	 int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	OriginalBeginDate  date,      
	OriginalEndDate   date,
	DivisionName varchar(255),
	NonPayablePeriodBeginDate datetime,
	NonPayablePeriodEndDate datetime,
	DaysInIndexWeek int,
	CalendarDaysInIndexWeek int,
	NonPayableDays				int,
	CalendarNonPayableDays		int,
	PartialFlag varchar(10),
	SaveOneWeekOfPTO varchar(1),
	PEG							varchar(50),
	WeekStart datetime,
	WeekEnd datetime,
	DisabilityApproveThru datetime,
	SSN varchar(25),
	ScheduledWorkHours varchar(25),
	DeliveryDate datetime

  )

;with cte 
as
(
select Ci.ClaimID,
	
	min(ci.DisabilityCertifyEndDate) as DisabilityApproveThru
FROM DataIOSTDClaimCoverage STD
	INNER JOIN DataIOClaimStatus CS
		ON STD.ClaimID = CS.ClaimID
		AND STD.mapJobID = CS.mapJobID
		and DATEADD(dd, DATEDIFF(dd, 0, CS.BeginRowDate), 0) <= @BasRunDate
		and CS.EndRowDate >= @BasRunDate
		and CS.ClaimStatusTypeCode != 'MUERR'
	Inner Join DataIOClaimantInfo CI  
		On		STD.SubscriberID = CI.SubscriberID  
			and	STD.ClaimID = CI.ClaimID  
			and	STD.mapJobID = CI.mapJobID  
			and	STD.mapDirectionFlag = CI.mapDirectionFlag  
			and DATEADD(dd, DATEDIFF(dd, 0, CI.BeginRowDate), 0) <= @BasRunDate
			and CI.EndRowDate >= @BasRunDate
	Inner Join DataIOInsuredClaimInfo ICI
	 On STD.ClaimID = ICI.ClaimID 
	 And STD.mapJobID = ICI.mapJobID 
WHERE STD.mapJobID = @intJobID 
	AND STD.mapErrorCode IS NULL
		and DATEADD(dd, DATEDIFF(dd, 0, STD.BeginRowDate), 0) <= @BasRunDate
		and STD.EndRowDate >= @BasRunDate
group by ci.claimid, STD.PlanMaximumDurationDate
)

insert into #ClaimsWithAmountsWithDisabilityApproveThru
select #ClaimsWithAmountsPreSummarized.ClaimID		,
	ClaimPaymentID ,
	BeginDate  ,      
	EndDate   ,
	OriginalBeginDate ,      
	OriginalEndDate   ,
	DivisionName ,
	NonPayablePeriodBeginDate ,
	NonPayablePeriodEndDate ,
	DaysInIndexWeek ,
	CalendarDaysInIndexWeek ,
	NonPayableDays				,
	CalendarNonPayableDays		,
	PartialFlag ,
	SaveOneWeekOfPTO ,
	PEG			,
	WeekStart	,
	WeekEnd		,
	DisabilityApproveThru ,
	SSN,
	null,
	null
from #ClaimsWithAmountsPreSummarized
	left join cte
		on #ClaimsWithAmountsPreSummarized.ClaimID = cte.ClaimID

create table #DeliveryDates
(
	ClaimID		int,
	EndDate datetime,
	MaxEndDate datetime,
	DeliveryDate datetime
)

insert into #DeliveryDates
select distinct std.claimid, 
	ev.EndDate,
	max(ev.EndDate) over (partition by std.claimid),
	ev.actualdeliverydate
from DataIOFMLEvent Ev
            Inner Join DataIOFMLEventSTDClaim STD
                  On    STD.mapJobId = ev.mapJobId
                  And   STD.EventId = ev.EventId
where ev.mapjobid = @intJobID
and actualdeliverydate is not null

delete
from #DeliveryDates
where EndDate != MaxEndDate

update #ClaimsWithAmountsWithDisabilityApproveThru
set DeliveryDate = #DeliveryDates.DeliveryDate
from #ClaimsWithAmountsWithDisabilityApproveThru
	inner join #DeliveryDates
		on #ClaimsWithAmountsWithDisabilityApproveThru.ClaimID = #DeliveryDates.ClaimID

select Distinct
           CL.ClaimID,
		   convert(datetime,max(Ev.ActualDeliveryDate) over(partition by CL.ClaimID)) as ActualDeliveryDate
	into #MissingDeliveryDates
        From DataIOClaim Cl
        Inner Join DataIOClaimantInfo CLI
            On    CLI.SubscriberID = CL.SubscriberID
            And CLI.ClaimID = CL.ClaimID
            And CLI.mapJobID = CL.mapJobID
        Inner Join DataIOMember ME
            On    ME.SubscriberID = CL.SubscriberID
            And ME.mapJobID = CL.mapJobID
        Inner Join DataIOFMLEmployee Emp
            On    Emp.mapJobID = CLI.mapJobID
            And EMP.TaxPayerID = Replace (Me.SSN,'-','')
        Inner Join DataIOFMLEvent Ev
            On    Ev.mapJobID = CLI.mapJobID
            And Ev.EmployeePartyID = EMP.PartyID
            And ABS (DateDiff (day,CLI.LastWorkDate,Ev.LastWorkDate)) < 7
		inner join #ClaimsWithAmountsWithDisabilityApproveThru
			on #ClaimsWithAmountsWithDisabilityApproveThru.ClaimID = CL.ClaimID
				and #ClaimsWithAmountsWithDisabilityApproveThru.DeliveryDate is null
        Where CL.mapJobID = @intJobID

update #ClaimsWithAmountsWithDisabilityApproveThru
set DeliveryDate = #MissingDeliveryDates.ActualDeliveryDate
from #ClaimsWithAmountsWithDisabilityApproveThru
	inner join #MissingDeliveryDates
		on #MissingDeliveryDates.ClaimID = #ClaimsWithAmountsWithDisabilityApproveThru.ClaimID


create table #JDCScheduledHours
(
	ClaimID		int,
	ScheduledWorkHours varchar(50)
)

insert into #JDCScheduledHours
select convert(int,Field1),
	Field2
from mapJobDataConfig
where mapJobID = @intjobid
and mapJobDataConfigDetailID = @JobDataConfigDetailID

update #ClaimsWithAmountsWithDisabilityApproveThru
	set ScheduledWorkHours = #JDCScheduledHours.ScheduledWorkHours
from #ClaimsWithAmountsWithDisabilityApproveThru
	inner join #JDCScheduledHours
		on #ClaimsWithAmountsWithDisabilityApproveThru.ClaimID = #JDCScheduledHours.ClaimID

if @UpdateJobDataConfig = 1
begin

	delete
	from mapper_config..mapJobDataConfig
	where mapJobID = @intJobID
		and mapJobDataConfigDetailID = @JobDataConfigDetailID
		and exists (select *
					from #ClaimsWithAmountsWithDisabilityApproveThru
							Join #tmpEmpID EID    
								on EID.EmployeeTaxPayerID = REPLACE(SSN,'-','')   
									and isnull(EID.WorkWeekScheduledHourQuantity,0) != 0              
					where #ClaimsWithAmountsWithDisabilityApproveThru.ClaimID = Field1
					)

	insert into mapper_config..mapJobDataConfig (mapJobDataConfigDetailID, mapClientID, mapJobID, ActiveConfiguration,Field1,Field2)
	select distinct @JobDataConfigDetailID,
		@intClientID,
		@intJobID,
		1,
		#ClaimsWithAmountsWithDisabilityApproveThru.ClaimID,
		EID.WorkWeekScheduledHourQuantity
	from #ClaimsWithAmountsWithDisabilityApproveThru
		Join #tmpEmpID EID    
			on EID.EmployeeTaxPayerID = REPLACE(SSN,'-','')   
				and isnull(EID.WorkWeekScheduledHourQuantity,0) != 0              
	where not exists (select *
						from mapper_config..mapJobDataConfig
						where mapJobID = @intJobID
							and mapJobDataConfigDetailID = @JobDataConfigDetailID
							and Field1 = #ClaimsWithAmountsWithDisabilityApproveThru.ClaimID)

	delete
	from mapJobDataConfig
	where mapjobid = @intJobID
	and mapJobDataConfigDetailID = @JobDataConfigDetailID

	insert into mapJobDataConfig (mapJobDataConfigID, mapJobDataConfigDetailID, mapClientID, mapJobID, ActiveConfiguration,Field1,Field2)
	select mapJobDataConfigID,
		mapJobDataConfigDetailID,
		mapClientID,
		mapJobID,
		ActiveConfiguration,
		Field1,
		Field2
	from Mapper_Config..mapJobDataConfig
	where mapjobid = @intJobID
	and mapJobDataConfigDetailID = @JobDataConfigDetailID


end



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

)
      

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
 case
	when len(ltrim(rtrim(isnull(ICI.EmployeeID, EID.EmployeeID)))) > 4
		then substring(ltrim(rtrim(isnull(ICI.EmployeeID, EID.EmployeeID))),len(ltrim(rtrim(isnull(ICI.EmployeeID, EID.EmployeeID))))-4,5)
end,
 ltrim(rtrim(replace(replace(replace(upper(ME.NameLast),',',''),'.',''),'''',''))),
 ltrim(rtrim(replace(replace(replace(upper(ME.NameFirst),',',''),'.',''),'''',''))),
 convert(varchar(10),CLI.LastWorkDate,101),
 convert(varchar(10),CLI.DisabilityBeginDate,101),
 convert(varchar(10),GCWA.DeliveryDate,101),						-- Delivery Date
 convert(varchar(10),ISNULL(DATEADD(DAY,1,STD.UserEliminationPeriodEndDate),DATEADD(DAY,1,STD.PlanEliminationPeriodEndDate)),101),
 convert(varchar(10),ISNULL(DATEADD(DAY,1,STD.UserEliminationPeriodEndDate),DATEADD(DAY,1,STD.PlanEliminationPeriodEndDate)),101),
 convert(varchar(10),GCWA.BeginDate,101),
 convert(varchar(10),GCWA.EndDate,101),
 isnull(GCWA.ScheduledWorkHours,EID.WorkWeekScheduledHourQuantity),
 null,
 GCWA.DivisionName,
 CP.ClaimID

From DataIOClaimPayment CP                        
 Inner Join DataIOClaim C                        
  On CP.ClaimID = C.ClaimID                        
  And CP.SubscriberID = C.SubscriberID                        
  And CP.mapJobID = C.mapJobID                     
	inner join DataIOSTDClaimCoverage STD
		on CP.mapJobID = STD.mapJobID
			and CP.ClaimID = STD.ClaimID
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
 Inner Join #ClaimsWithAmountsWithDisabilityApproveThru GCWA    
  on GCWA.ClaimID = CP.ClaimID     
	and GCWA.ClaimPaymentID = CP.ClaimPaymentID     
 Left Join #tmpEmpID EID    
  on EID.EmployeeTaxPayerID = REPLACE(ME.SSN,'-','')    
	and GCWA.ScheduledWorkHours is null             

 Where CP.mapJobID = @intJobID          
 --AND CP.ServiceTypeCode in ('PYL')          
--  And CPD.ComponentAmount <> 0                      

                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
             
   

drop table #Dates
drop table #TmpCLD
drop table #ClaimIDsWithTotalDays
drop table #ClaimsWithAmounts
drop table #tmpCLDPart2
drop table #WeeklySummaryValuesWithPEG
drop table #WeeklySummaryValues
drop table #ClaimsWithAmountsPreSummarized
drop table #Divisions    
drop table #ClaimsWithAmountsWithDisabilityApproveThru
drop table #TmpEmpIDDetails
drop table #tmpEmpID
drop table #JDCScheduledHours
drop table #DeliveryDates
       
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
