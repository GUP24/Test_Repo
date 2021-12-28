Create Procedure stage.sp_TCS_JobLogic_KellyServices_Contract_FML                                                                                                
      (                                                                                                
       @intClientID  as int,
       @intJobID  as int,
       @intSystemID  as int,
       @intJobRunLogID  as int,
       @intTestMode  as int,
       @intAuditMode  as int,
       @intTrackChanges as int
      )                                                                                                
                                                                                                
                                                                                                
As                                                                                                
Begin 
 
/****************************************************************** 
Purpose : This Proc will run FML job-specific logic for Kelly Services FML 
 
Inputs : ClientID 
  JobID 
  TestMode 
  AuditMode 
  TrackChanges 
 
Returns : None 
 
Authors : Larry Huse 3/25/2020
 
History : 
 
Notes : 
 
*******************************************************************/ 
 
Declare @intError    int 
Declare @varMessage    varchar(255) 
Declare @varSPName    varchar(50) 
 
Declare @varStoredProc   varchar(200) 
Declare @varLogMsg    varchar(500) 
Declare @vcRegValue    varchar(255) 
Declare @dteRunDate    DateTime 
Declare @dteReportingPeriodStart  DateTime 
Declare @dteReportingPeriodEnd   DateTime 
Declare @key     varchar(30) 
declare @DivisionNumber varchar(255)   
 
 
DECLARE @intCountOfDetailRecords   int 
 
/* 
 Declare @intClientID  int 
 Declare @intJobID   int 
 Declare @intJobRunLogID  int 
 Declare @intTestMode  int 
 Declare @intAuditMode  int 
 Declare @intTrackChanges int 
 
 Set  @intClientID  = 20036 
 SET @intJobID  = 3407 
 SET @intJobRunLogID  = -1 
 SET @intTestMode   = 1 
 SET @intAuditMode  = 0 
 SET @intTrackChanges = 0 
*/ 
Begin Try 
 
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
 Set @dteRunDate = convert(datetime,convert(varchar(8),getdate(),112))
End 
Else 
Begin 
 Set @dteRunDate = Convert (DateTime, @vcRegValue) 
End 
 
SET @vcRegValue = NULL 
 
select @dteReportingPeriodEnd = dateadd(dd,-3,@dteRunDate)
select @dteReportingPeriodStart = dateadd(dd,-6, @dteReportingPeriodEnd)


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
                        
create table #Divisions
(
	DivisionNumber	int
)

insert into #Divisions
select convert(int,items) as DivisionNumber
from split(@DivisionNumber,',')


/***************************************************
Get Employee Information from TCSIndividualInfo  
***************************************************/
Set @varLogMsg = 'Get Employee Information from TCSIndividualInfo'      

Select

	Ev.EventID
	,convert(varchar(20),ltrim(rtrim(convert(varchar(20),isnull(TCS.EmployeeID,Emp.EmployeeID))))) as EmployeeID
	,EMP.TaxPayerID
	,ROW_NUMBER() OVER(PARTITION BY Ev.EventID,TCS.TaxpayerID ORDER BY TCS.BeginRowDate DESC) AS RowNumber

Into #EmployeeInfo
FROM DataIOFMLEvent Ev        
 
	JOIN DataIOFMLEmployee Emp                
	ON Emp.mapJobID   = Ev.mapJobID      
	AND emp.mapJobRunLogID = ev.mapJobRunLogID                                                                           
	And  Emp.PartyID   = Ev.EmployeePartyID    
	
  LEFT JOIN tcsIndividualInfo TCS
  ON TCS.mapJobID   = Ev.mapJobID  
  and TCS.TaxpayerID = EMP.TaxPayerID	
 
where
	Ev.MapJobID = @intJobID  

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           


/***************************************************
Get Latest Reduced Hours  
***************************************************/
Set @varLogMsg = 'Get Latest Reduced Hours'  


Select 
	Lv.EventID,		
	Lv.PeriodID,
	Lv.HoursPerWeekScheduledOffQuantity			as REDUCED_HOURS
into #ReducedHours 
From DataIOFMLLeave Lv           
Where
	Lv.MapJobID = @intJobID
	
Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           


/***************************************************
Get STD Claim - Approved (BAS DATA)
***************************************************/

Set @varLogMsg = 'Get STD Claim - Approved (BAS DATA)'  

		    Select Distinct
				Lv.mapJobID,
                Lv.EventID,
                Lv.PeriodID,
                Max (STD.ClaimID) as ClaimID,
                Max (Case  When CS.ClaimId Is Not Null And CLI.ClaimId Is Not Null  Then 'Approved' Else Lv.CurrentStatus End) As LeaveStatus
			into #STDClaim
            From DataIOFMLLeave Lv
     Inner Join DataIOFMLEvent Ev
                  On    Ev.mapJobId = Lv.mapJobId
                  And Ev.EventId = Lv.EventId
            Inner Join DataIOFMLEventSTDClaim STD
                  On    STD.mapJobId = Lv.mapJobId
                  And   STD.EventId = Lv.EventId
            Inner Join DataIOFMLRefLeaveClassification CL
                  On    CL.mapJobId = Lv.mapJobId
                  And CL.ClassificationID = Lv.ClassificationID
            Inner Join DataIOClaim CLM
                  On    CLM.mapjobid = Lv.mapJobId
                  And   CLM.ClaimId = STD.ClaimId
			inner join DataIOIndividualAgreement IA
				on CLM.mapJobID = IA.mapJobID
					and CLM.ClaimID = IA.ClaimID
					and IA.PayGroupID = '003'   
            Left Join dataioclaimstatus CS
                  On    CS.mapjobid = Lv.mapJobId
                  And   CS.ClaimId = STD.ClaimId
                  And CS.BeginRowDate <= Lv.EndDate
                  And CS.EndRowDate >= Lv.BeginDate
                  And CS.ClaimStatusTypeCode     = 'PAYINP'
            Left Join DataIOClaimantInfo CLI
                  On    CLI.mapJobID = STD.mapJobID
                  And   CLI.ClaimID = STD.ClaimID
                  And CLI.DisabilityCertifyEndDate >= Lv.EndDate
            Where Lv.mapJobID = @intJobID
                  And CL.LongDescription Like '%STD%'
                  And CLM.AdminAreaCode In ('STD','SIS')
            Group By
				Lv.mapJobID,
                Lv.EventID,
                Lv.PeriodID 

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           


/***************************************************
Get STD Claim - Closed and MAX duration reached (BAS DATA) 
***************************************************/

Set @varLogMsg = 'Get STD Claim - Closed and MAX duration reached (BAS DATA) '  

Select Distinct
	Lv.mapJobID,
    Lv.EventID,
    Lv.PeriodID,
    Max (STD.ClaimID) as ClaimID,
	Max (CLM.SubscriberID) as SubscriberID,
    Max (Case  When CS.ClaimId Is Not Null And CLI.ClaimId Is Not Null  Then 'Approved' Else Lv.CurrentStatus End) As LeaveStatus

into #STD_MAXED

From DataIOFMLLeave Lv
Inner Join DataIOFMLEvent Ev
        On    Ev.mapJobId = Lv.mapJobId
        And Ev.EventId = Lv.EventId
Inner Join DataIOFMLEventSTDClaim STD
        On    STD.mapJobId = Lv.mapJobId
        And   STD.EventId = Lv.EventId
Inner Join DataIOFMLRefLeaveClassification CL
        On    CL.mapJobId = Lv.mapJobId
        And CL.ClassificationID = Lv.ClassificationID
Inner Join DataIOClaim CLM
        On    CLM.mapjobid = Lv.mapJobId
        And   CLM.ClaimId = STD.ClaimId

Inner Join  DataIOclaimstatus CS						
        On  CS.mapjobid = Lv.mapJobId
        And CS.ClaimId = STD.ClaimId
		AND CS.ClaimStatusEventCode = 'CL' 
		AND CS.EndRowDate = '9999-12-31 23:59:59.990'
		And CS.ClaimStatusTypeCode  in ('TERM')
		AND CS.ClaimStatusReasonCode = '183'

Left Join DataIOClaimantInfo CLI
        On  CLI.mapJobID = STD.mapJobID
        And CLI.ClaimID = STD.ClaimID
        And CLI.DisabilityCertifyEndDate >= Lv.EndDate
		
Where Lv.mapJobID = @intJobID
        And CL.LongDescription Like '%STD%'
        And CLM.AdminAreaCode In ('STD','SIS')

Group By
	Lv.mapJobID,
    Lv.EventID,
    Lv.PeriodID, 
	CLM.SubscriberID

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           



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

select @IndexBeginDate = @dteReportingPeriodStart
select @IndexEndDate = @dteReportingPeriodEnd


while (@Index <= @MaxInt)
begin
	insert into #Dates
	select @IndexBeginDate,
		@IndexEndDate,
		datediff(dd,@IndexBeginDate,@IndexEndDate) + 1

	select @IndexBeginDate = dateadd(dd,-7,@IndexBeginDate)
	select @IndexEndDate = dateadd(dd,-7,@IndexEndDate)

	select @Index = @Index + 1

end


create table #Details
(
	DetailsID				int identity(1,1),
	EmployeeID				varchar(20),
	EventID					int,
	PeriodID				int,
	IntermittentAbsenceID	int,
	TaxPayerID				varchar(20),
	PeriodTypeCode			varchar(5),
	ProtectionStatusDescription varchar(20),
	ShortDescription		varchar(20),
	STD						varchar(10),
	BeginDate				datetime,
	EndDate					datetime,
	Hours					decimal(10,2),
	HoursPerDay				decimal(10,2)

)

create table #DetailsByWeek
(
	EmployeeID				varchar(20),
	EventID					int,
	PeriodID				int,
	IntermittentAbsenceID	int,
	TaxPayerID				varchar(20),
	PeriodTypeCode			varchar(5),
	ProtectionStatusDescription varchar(20),
	STD						varchar(10),
	BeginDate				datetime,
	EndDate					datetime,
	Hours					decimal(10,2),
	WeekBeginDate			datetime,
	WeekEndDate				datetime,
	WeeklyHours				decimal(10,2),
	DateID					int,
	HoursPerDay				decimal(10,2),
	DetailsID				int

)



create table #DetailsByWeekWithoutIntermittentAbsenceID
(
	EmployeeID				varchar(20),
	PeriodID				int,
	TaxPayerID				varchar(20),
	PeriodTypeCode			varchar(5),
	ProtectionStatusDescription varchar(20),
	STD						varchar(10),
	BeginDate				datetime,
	EndDate					datetime,
	Hours					decimal(10,2),
	WeekBeginDate			datetime,
	WeekEndDate				datetime,
	WeeklyHours				decimal(10,2),
	DateID					int

)


create table #SummaryByWeek
(
	SummaryByWeekID			int identity(1,1),
	EmployeeID				varchar(20),
	TaxPayerID				varchar(20),
	Intermittent			bit,
	ProtectionStatusDescription varchar(20),
	STD						varchar(10),
	BeginDate				datetime,
	EndDate					datetime,
	Hours					decimal(10,2),
	WeekBeginDate			datetime,
	WeekEndDate				datetime,
	WeeklyHours				decimal(10,2),
	DateID					int


)

/***************************************************
Populate Details Table
***************************************************/

Set @varLogMsg = 'Populate Details Table '  


insert into #Details
select #EmployeeInfo.EmployeeID
	,Ev.EventID
	,L.PeriodID
	,case
		when L.PeriodTypeCode = 'INT'
			then Lv.IntermittentAbsenceID
	end
	,convert(varchar(11),rtrim(Emp.TaxPayerID)) as TaxPayerID
	,l.PeriodTypeCode
	,Lps.ProtectionStatusDescription
	,sr.ShortDescription
	,case
		when std.ClaimID is not null
			then 'STD'
	end as STD
	,convert(varchar(10),convert(datetime,
		case
				when L.PeriodTypeCode in ('Red','FULL')
					then l.BeginDate
				else
					lv.BeginDate
				end),101) as BeginDate
	,case
		when 
			case
				when L.PeriodTypeCode in ('Red','FULL')
					then l.EndDate
				else
					lv.EndDate
			end
				 = '3000-12-31'
			then null
		else
			convert(varchar(10),convert(datetime,case
				when L.PeriodTypeCode in ('Red','FULL')
					then l.EndDate
				else
					lv.EndDate
			end),101)
	end as EndDate
	,convert(varchar,convert(decimal(12,2),case 
		when L.PeriodTypeCode = 'Red' then
			convert(decimal(5,2),isnull(L.HoursPerWeekScheduledOffQuantity,0)) / 5.00 
				* ( (convert(int,datediff(dd, l.BeginDate, case
															when l.EndDate <= @dteReportingPeriodEnd
																then l.EndDate
															else
																@dteReportingPeriodEnd
															end) ) / 7) * 5 
					+ case
						when (datediff(dd, l.BeginDate, case
															when l.EndDate <= @dteReportingPeriodEnd
																then l.EndDate
															else
																@dteReportingPeriodEnd
															end) ) % 7 < 5
							then (datediff(dd, l.BeginDate, case
															when l.EndDate <= @dteReportingPeriodEnd
																then l.EndDate
															else
																@dteReportingPeriodEnd
															end) ) % 7 + 1
						else
							5
					end )

		when L.PeriodTypeCode = 'FULL' then
			8.00
				* ( (convert(int,datediff(dd, l.BeginDate, case
															when l.EndDate <= @dteReportingPeriodEnd
																then l.EndDate
															else
																@dteReportingPeriodEnd
															end) ) / 7) * 5 
					+ case
						when (datediff(dd, l.BeginDate, case
															when l.EndDate <= @dteReportingPeriodEnd
																then l.EndDate
															else
																@dteReportingPeriodEnd
															end) ) % 7 < 5
							then (datediff(dd, l.BeginDate, case
															when l.EndDate <= @dteReportingPeriodEnd
																then l.EndDate
															else
																@dteReportingPeriodEnd
															end) ) % 7 + 1
						else
							5
					end )
		else
			Lv.HoursAbsentQuantity
	end)) as Hours,
	convert(decimal(10,2),
	case 
		when L.PeriodTypeCode = 'Red' then
			convert(decimal(5,2),isnull(L.HoursPerWeekScheduledOffQuantity,0)) / 5.00 
		else
			8.00
	end) as HoursPerDay

from DataIOFMLEvent Ev
	inner join #EmployeeInfo
		on Ev.EventID = #EmployeeInfo.EventID
	left join dbo.mapJobsRegistry jrJobRunDate
		on ev.MapJobID = jrJobRunDate.mapJobsID
			and jrJobRunDate.KeyValue = 'JobRunDate'
	Inner Join DataIOFMLLeave L
		On L.mapJobID = Ev.mapJobID
			And L.EventID = Ev.EventID
			and l.BeginDate <= @dteRunDate
			and year(l.BeginDate) >= 2020
			--and l.EndDate <= @dteRunDate
	inner join dbo.DataIOFMLRefReasonForLeave RFL
		on RFL.mapJobID = Ev.mapJobID
			and RFL.ID = Ev.ReasonForLeaveID
	Inner Join DataIOFMLEmployee Emp
		On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
			and Emp.ReportGroupID in (5,6,7)
	--Inner Join DataIOFMLEventSTDClaim STDClaim
	--		On    STDClaim.mapJobId = Ev.mapJobId
	--		And   STDClaim.EventId = Ev.EventId
	--  Inner Join DataIOClaim C                    
	--   On STDClaim.ClaimID = C.ClaimID                    
	--   And STDClaim.mapJobID = C.mapJobID                 
	--  Inner Join DataIOIndividualAgreement IA                      
	--   On C.SubscriberID = IA.SubscriberID                      
	--   And C.ClaimID = IA.ClaimID                      
	--   And C.mapJobID = IA.mapJobID    
		inner join dwMapRecord8 r8
			on r8.mapJobID = @intJobID
				and replace(Emp.TaxPayerID,'-','') = r8.TaxpayerIdentifier
				and r8.OccupationCode = 'Contract'
		inner join #Divisions D
		on D.DivisionNumber = r8.DivisionIdentifier                   
		--and D.DivisionNumber = convert(int,IA.DivisionID)
	left Join DataIOFMLLeaveProtectionStatus Lps
	  	On	Lps.mapjobid = L.mapJobID 
	  		And	Lps.EventID = L.EventID
	  		And	Lps.PeriodID = L.PeriodID
			--and Lps.ProtectionStatusDescription Like 'Approved%'
		Left Join DataIOFMLRefProtectionStatusReason SR
			On	SR.mapJobId = Lps.mapJobId
			And	SR.ID = Lps.ProtectionStatusReasonID
	left join DataIOFMLLeaveIntermittentAbsence Lv
		on Lv.mapJobID = L.mapJobID
			and Lv.EventID = L.EventID
			And Lv.PeriodID = L.PeriodID
			and lv.BeginDate <= @dteRunDate
			and lv.EndDate <= @dteRunDate
	Left Outer Join DataIOFMLRefLeaveClassification CL
		On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = L.ClassificationID
	left join #STDClaim STD
		on L.EventID = STD.EventID
			and L.PeriodID = STD.PeriodID
			and not exists (select *
							from #STD_MAXED STDMAX
							where L.EventID = STDMAX.EventID
								and L.PeriodID = STDMAX.PeriodID)
Where	Ev.mapJobID = @intJobID
	and ltrim(rtrim(isnull(L.CurrentStatus,''))) in ('APPROVED')
	and ltrim(rtrim(isnull(Ev.CompleteClosedReasonCode,''))) not in ('Set up in Error','Employee Cancelled')
--	and ltrim(rtrim(isnull(Ev.CompleteClosedReasonCode,''))) not in ('Set up in Error','Employee Cancelled','Denial')
	and (rtrim(RFL.shortDescription) in ('Jury Duty','Military','Military Caregiver')
	or CL.FMLACoverageIndicatorCode = 'Y')
	and ((l.periodtypecode = 'int' and lv.periodid is not null)
		or (l.periodtypecode != 'int'))

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           



delete
from #Details
where ProtectionStatusDescription not like 'APPROVED%' 

update #Details
set ProtectionStatusDescription = 'APPROVED'

CREATE NONCLUSTERED INDEX ix_Details_BeginDateEndDate_Multiples
ON #Details  ([BeginDate],[EndDate])
INCLUDE ([DetailsID],[EmployeeID],[EventID],[PeriodID],[IntermittentAbsenceID],[TaxPayerID],[PeriodTypeCode],[ProtectionStatusDescription],[STD],[Hours],[HoursPerDay])

CREATE NONCLUSTERED INDEX ix_Details_STD_EmployeeIDBeginDateEndDate
ON #Details  ([STD])
INCLUDE ([EmployeeID],[BeginDate],[EndDate])

CREATE NONCLUSTERED INDEX ix_Details
ON #Details  ([EmployeeID],[STD],[BeginDate],[EndDate])

CREATE NONCLUSTERED INDEX ix_Details_PeriodTypeCode_EmployeeIDBeginDateEndDate
ON #Details  ([STD],[PeriodTypeCode])
INCLUDE ([EmployeeID],[BeginDate],[EndDate])


delete a
from #Details a
where exists (select *
				from #Details b
				where a.EmployeeID = b.EmployeeID
					and b.STD is null
					and a.BeginDate >= b.BeginDate
					and a.EndDate <= b.EndDate
				)

and a.STD = 'STD'			
and a.PeriodTypeCode != 'int'

delete a
from #Details a
where exists (select *
			from #Details b
			where a.EmployeeID = b.EmployeeID
				and b.STD is null
				and a.BeginDate = b.BeginDate
				and a.EndDate = b.EndDate
				and a.PeriodTypeCode = b.PeriodTypeCode
				and a.EventID < b.EventID)
and a.STD is null
and a.PeriodTypeCode != 'int'


select EventID,
	BeginDate,
	EndDate,
	DetailsID,
	row_number() over(partition by EventID, BeginDate, EndDate, IntermittentAbsenceID order by Hours desc) as RowNum
--	row_number() over(partition by EventID, BeginDate, EndDate, IntermittentAbsenceID order by ShortDescription) as RowNum
into #Duplicates
from #Details

CREATE NONCLUSTERED INDEX ix_Duplicates
ON #Duplicates ([RowNum])
INCLUDE ([DetailsID])


delete
from #Details
where exists (select *
				from #Duplicates
				where #Details.DetailsID = #Duplicates.DetailsID
				and #Duplicates.RowNum > 1)

insert into #DetailsByWeek
select distinct EmployeeID,
	EventID,
	PeriodID,
	case
		when PeriodTypeCode = 'int'
			then IntermittentAbsenceID
	end as IntermittentAbsenceID,
--	IntermittentAbsenceID,
	TaxPayerID,
	PeriodTypeCode,
	ProtectionStatusDescription,
	STD,
	#Details.BeginDate,
	#Details.EndDate,
	Hours,
	#Details.BeginDate,
	#Dates.EndDate,
	null,
	#Dates.DateID,
	HoursPerDay,
	DetailsID
from #Details
	inner join #Dates
		on (#Details.BeginDate >= #Dates.BeginDate
			and #Details.BeginDate <= #Dates.EndDate)
			or (#Details.EndDate <= #Dates.EndDate
				and #Details.EndDate >= #Dates.BeginDate)
where #Details.BeginDate >= #Dates.BeginDate
and #Details.BeginDate <= #Dates.EndDate
and #Details.EndDate >= #Dates.EndDate


insert into #DetailsByWeek
select distinct EmployeeID,
	EventID,
	PeriodID,
	case
		when PeriodTypeCode = 'int'
			then IntermittentAbsenceID
	end as IntermittentAbsenceID,
--	IntermittentAbsenceID,
	TaxPayerID,
	PeriodTypeCode,
	ProtectionStatusDescription,
	STD,
	#Details.BeginDate,
	#Details.EndDate,
	Hours,
	#Dates.BeginDate,
	#Details.EndDate,
	null,
	#Dates.DateID,
	HoursPerDay,
	DetailsID
from #Details
	inner join #Dates
		on (#Details.BeginDate >= #Dates.BeginDate
			and #Details.BeginDate <= #Dates.EndDate)
			or (#Details.EndDate <= #Dates.EndDate
				and #Details.EndDate >= #Dates.BeginDate)
where #Details.BeginDate < #Dates.BeginDate
and #Details.EndDate <= #Dates.EndDate
and #Details.EndDate >= #Dates.BeginDate


insert into #DetailsByWeek
select distinct EmployeeID,
	EventID,
	PeriodID,
	case
		when PeriodTypeCode = 'int'
			then IntermittentAbsenceID
	end as IntermittentAbsenceID,
--	IntermittentAbsenceID,
	TaxPayerID,
	PeriodTypeCode,
	ProtectionStatusDescription,
	STD,
	#Details.BeginDate,
	#Details.EndDate,
	Hours,
	#Dates.BeginDate,
	#Dates.EndDate,
	null,
	#Dates.DateID,
	HoursPerDay,
	DetailsID
from #Details
	inner join #Dates
		on (#Details.BeginDate >= #Dates.BeginDate
			and #Details.BeginDate <= #Dates.EndDate)
			or (#Details.EndDate <= #Dates.EndDate
				and #Details.EndDate >= #Dates.BeginDate)
			or (#Details.BeginDate < #Dates.BeginDate
				and #Details.EndDate > #Dates.EndDate)
where #Details.BeginDate < #Dates.BeginDate
and #Details.EndDate > #Dates.EndDate


insert into #DetailsByWeek
select distinct EmployeeID,
	EventID,
	PeriodID,
	case
		when PeriodTypeCode = 'int'
			then IntermittentAbsenceID
	end as IntermittentAbsenceID,
--	IntermittentAbsenceID,
	TaxPayerID,
	PeriodTypeCode,
	ProtectionStatusDescription,
	STD,
	#Details.BeginDate,
	#Details.EndDate,
	Hours,
	#Details.BeginDate,
	#Details.EndDate,
	null,
	#Dates.DateID,
	HoursPerDay,
	DetailsID
from #Details
	inner join #Dates
		on (#Details.BeginDate >= #Dates.BeginDate
			and #Details.BeginDate <= #Dates.EndDate)
			or (#Details.EndDate <= #Dates.EndDate
				and #Details.EndDate >= #Dates.BeginDate)
where #Details.BeginDate >= #Dates.BeginDate
and #Details.BeginDate <= #Dates.EndDate
and #Details.EndDate < #Dates.EndDate

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_PeriodtypeCode_EmployeeIDDateID
ON #DetailsByWeek  ([PeriodTypeCode])
INCLUDE ([EmployeeID],[DateID])

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_EmployeeID_DateID_Multiples
ON #DetailsByWeek  ([EmployeeID],[DateID])
INCLUDE ([WeekBeginDate],[WeekEndDate],[HoursPerDay],[DetailsID])

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_PeriodTypeCode_EmployeeIDHoursDateID
ON #DetailsByWeek  ([PeriodTypeCode])
INCLUDE ([EmployeeID],[Hours],[DateID])

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_PeriodTypeCode_Multiples
ON #DetailsByWeek ([PeriodTypeCode])
INCLUDE ([EmployeeID],[WeekBeginDate],[WeekEndDate],[DateID],[HoursPerDay],[DetailsID])

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_IntermittentAbsenceID
ON #DetailsByWeek  ([IntermittentAbsenceID])

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_IntermittentAbsenceID_Multiples
ON #DetailsByWeek  ([IntermittentAbsenceID])
INCLUDE ([BeginDate],[EndDate],[Hours],[WeekBeginDate],[WeekEndDate])

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_PeriodTypeCodeWeeklyHours_EmployeeIDBeginDateEndDateDateID
ON #DetailsByWeek  ([PeriodTypeCode],[WeeklyHours])
INCLUDE ([EmployeeID],[BeginDate],[EndDate],[DateID])

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_WeeklyHours
ON #DetailsByWeek  ([WeeklyHours])

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_IntermittentAbsenceID_WeekBeginDateWeekEndDateWeeklyHours
ON #DetailsByWeek  ([IntermittentAbsenceID])
INCLUDE ([WeekBeginDate],[WeekEndDate],[WeeklyHours])

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_IntermittentAbsenceID_EmployeeIDWeeklyHoursDateID
ON #DetailsByWeek  ([IntermittentAbsenceID])
INCLUDE ([EmployeeID],[WeeklyHours],[DateID])

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_PeriodTypeCode_EmployeeIDHoursDetailsID
ON #DetailsByWeek  ([PeriodTypeCode])
INCLUDE ([EmployeeID],[Hours],[DetailsID])

CREATE NONCLUSTERED INDEX ix_DetailsByWeek_IntermittentAbsenceID_EmployeeIDBeginDateEndDateHoursWeeklyHours
ON #DetailsByWeek ([IntermittentAbsenceID])
INCLUDE ([EmployeeID],[BeginDate],[EndDate],[Hours],[WeeklyHours])


select EmployeeID, DateID, HoursPerDay
into #MultipleWeeksForEvent
from #DetailsByWeek
where PeriodTypeCode != 'int'
group by EmployeeID, DateID, HoursPerDay
having count(*) > 1
order by EmployeeID

select #DetailsByWeek.EmployeeID,
	#DetailsByWeek.DateID,
	row_number() over(partition by #DetailsByWeek.EmployeeID, #DetailsByWeek.DateID order by #DetailsByWeek.WeekBeginDate) as RowNum,
	datediff(dd, #DetailsByWeek.WeekBeginDate, #DetailsByWeek.WeekEndDate) + 1 as DaysInWeek,
	#DetailsByWeek.WeekBeginDate,
	#DetailsByWeek.HoursPerDay,
	DetailsID
into #MultipleWeeksForEventWithDaysInWeek
from #DetailsByWeek
	inner join #MultipleWeeksForEvent
		on #DetailsByWeek.EmployeeID = #MultipleWeeksForEvent.EmployeeID
			and #DetailsByWeek.DateID = #MultipleWeeksForEvent.DateID
			and #DetailsByWeek.HoursPerDay = #MultipleWeeksForEvent.HoursPerDay

select EmployeeID, 
		DateID, 
		HoursPerDay, 
		convert(int,null) as DetailsID, 
		convert(int,sum(DaysInWeek)) as TotalWeekDays, 
		max(WeekBeginDate) as MaxWeekBeginDate,
		(convert(int,sum(DaysInWeek)) - 5) * HoursPerDay as ExcessHours
into #MultipleWeeksForEventWithMoreThan5Days
from #MultipleWeeksForEventWithDaysInWeek
group by EmployeeID, DateID, HoursPerDay
having sum(DaysInWeek) > 5
order by EmployeeID

update #MultipleWeeksForEventWithMoreThan5Days
set DetailsID = #DetailsByWeek.DetailsID
from #MultipleWeeksForEventWithMoreThan5Days
	inner join #DetailsByWeek
		on #DetailsByWeek.EmployeeID = #MultipleWeeksForEventWithMoreThan5Days.EmployeeID
			and #DetailsByWeek.DateID = #MultipleWeeksForEventWithMoreThan5Days.DateID
			and #DetailsByWeek.WeekBeginDate = #MultipleWeeksForEventWithMoreThan5Days.MaxWeekBeginDate


select EmployeeID, DateID, convert(decimal(12,2),sum(Hours)) as Hours
into #MultipleWeeksForEventIntermittent
from #DetailsByWeek
where PeriodTypeCode = 'int'
group by EmployeeID, DateID
order by EmployeeID


select #DetailsByWeek.EmployeeID,
	#DetailsByWeek.DetailsID,
	#DetailsByWeek.DateID,
	convert(decimal(12,2),
		case
			when (datediff(dd, #DetailsByWeek.WeekBeginDate, #DetailsByWeek.WeekEndDate) + 1) <= 5
				then (datediff(dd, #DetailsByWeek.WeekBeginDate, #DetailsByWeek.WeekEndDate) + 1)
			else
				5
		end * HoursPerDay + #MultipleWeeksForEventIntermittent.Hours - 40.00) as ExcessHours
into #IntermittentExcessHours
from #DetailsByWeek
	inner join #MultipleWeeksForEventIntermittent
		on #DetailsByWeek.EmployeeID = #MultipleWeeksForEventIntermittent.EmployeeID
			and #DetailsByWeek.DateID = #MultipleWeeksForEventIntermittent.DateID
where #DetailsByWeek.PeriodTypeCode != 'int'
and (datediff(dd, #DetailsByWeek.WeekBeginDate, #DetailsByWeek.WeekEndDate) + 1) * HoursPerDay + #MultipleWeeksForEventIntermittent.Hours - 40.00 > 0



--update #DetailsByWeek
--set Hours = Hours - (#DetailsByWeek.HoursPerDay * (TotalWeekDays - 5))
--from #DetailsByWeek
--	inner join #MultipleWeeksForEventWithMoreThan5Days
--		on #DetailsByWeek.EmployeeID = #MultipleWeeksForEventWithMoreThan5Days.EmployeeID
--			and #DetailsByWeek.DetailsID = #MultipleWeeksForEventWithMoreThan5Days.DetailsID
			
--update #DetailsByWeek
--set Hours = Hours - #IntermittentExcessHours.ExcessHours
--from #DetailsByWeek
--	inner join #IntermittentExcessHours
--		on #DetailsByWeek.EmployeeID = #IntermittentExcessHours.EmployeeID
--			and #DetailsByWeek.DetailsID = #IntermittentExcessHours.DetailsID

update #DetailsByWeek
set WeeklyHours = (datediff(dd,WeekBeginDate,WeekEndDate) + 1) * 8
where IntermittentAbsenceID is null

update #DetailsByWeek
set WeeklyHours = 40
where WeeklyHours > 40

update #DetailsByWeek
set WeeklyHours = Hours * (datediff(dd,WeekBeginDate, WeekEndDate) + 1) / (datediff(dd,BeginDate,EndDate) + 1)
where IntermittentAbsenceID is not null

update #DetailsByWeek
set WeeklyHours = WeeklyHours - ExcessHours
from #DetailsByWeek
	inner join #IntermittentExcessHours
		on #DetailsByWeek.EmployeeID = #IntermittentExcessHours.EmployeeID
			and #DetailsByWeek.DateID = #IntermittentExcessHours.DateID
where IntermittentAbsenceID is null

update #DetailsByWeek
set WeeklyHours = Hours
where WeeklyHours > Hours

--update #DetailsByWeek
--set Hours = Hours - (#DetailsByWeek.HoursPerDay * (TotalWeekDays - 5))
--from #DetailsByWeek
--	inner join #MultipleWeeksForEventWithMoreThan5Days
--		on #DetailsByWeek.EmployeeID = #MultipleWeeksForEventWithMoreThan5Days.EmployeeID
--			and #DetailsByWeek.DetailsID = #MultipleWeeksForEventWithMoreThan5Days.DetailsID
			
create table #MultipleWeekWithDetailsCount
(
	EmployeeID varchar(20),
	DateID int,
	DetailsIDCount int,
	ExcessWeeklyHours decimal(15,2)
)

insert into #MultipleWeekWithDetailsCount
select d.EmployeeID, d.DateID, (select count(distinct DetailsID)
								from #MultipleWeeksForEventWithMoreThan5Days m2
								where m.EmployeeID = m2.EmployeeID) as DetailsIDCount, convert(decimal(15,2),sum(d.WeeklyHours)) - 40 as ExcessWeeklyHours
from #DetailsByWeek d
	inner join #MultipleWeeksForEventWithMoreThan5Days m
		on d.EmployeeID = m.EmployeeID
			and d.DateID = m.DateID
group by d.EmployeeID, d.DateID, m.EmployeeID
having sum(d.WeeklyHours) > 40

create table #MultipleWeekWithSumOfExcessWeeklyHours
(
	EmployeeID varchar(20),
	ExcessWeeklyHours decimal(15,2)
)

insert into #MultipleWeekWithSumOfExcessWeeklyHours
select EmployeeID, sum(excessWeeklyHours)
from #MultipleWeekWithDetailsCount
group by EmployeeID


create table #MultipleWeekWithDetails
(
	EmployeeID varchar(20),
	DateID int,
	DetailsID int,
	ExcessWeeklyHours decimal(15,2)
)

insert into #MultipleWeekWithDetails
select distinct d.EmployeeID, d.DateID, d.DetailsID, m.ExcessWeeklyHours
from #DetailsByWeek d
	inner join #MultipleWeekWithDetailsCount m
		on d.EmployeeID = m.EmployeeID
			and d.DateID = m.DateID

create table #WeeklyHoursToAllocate
(
	IdentityID int identity(1,1),
	EmployeeID varchar(20),
	DateID int,
	DetailsID int,
	Hours decimal(15,2),
	ExcessWeeklyHours decimal(15,2),
	RemainingWeeklyHours decimal(15,2)
)


create table #WeeklyHoursToAllocateWithRowNumber
(
	IdentityID int identity(1,1),
	EmployeeID varchar(20),
	DateID int,
	DetailsID int,
	Hours decimal(15,2),
	ExcessWeeklyHours decimal(15,2),
	RemainingWeeklyHours decimal(15,2),
	RowNumber int
)


insert into #WeeklyHoursToAllocate
select distinct d.EmployeeID, 
		md.DateID,
		d.detailsID, 
		d.Hours, 
		md.ExcessWeeklyHours, 
		md.ExcessWeeklyHours as RemainingExcessWeeklyHours
from #DetailsByWeek d
	inner join #MultipleWeekWithDetails md
		on d.EmployeeID = md.EmployeeID
			and d.DetailsID = md.DetailsID
	--inner join #MultipleWeekWithSumOfExcessWeeklyHours mw
	--	on d.EmployeeID = mw.EmployeeID
			--and mw.ExcessWeeklyHours <= d.Hours
	inner join #MultipleWeekWithDetailsCount mc
		on d.EmployeeID = mc.EmployeeID
			and mc.DetailsIDCount > 1
where  PeriodTypeCode != 'INT'

insert into #WeeklyHoursToAllocateWithRowNumber
select EmployeeID,
	DateID,
	DetailsID,
	Hours,
	ExcessWeeklyHours,
	RemainingWeeklyHours,
	ROW_NUMBER() over (partition by EmployeeID, DateID order by Hours desc) as RowNumber
from #WeeklyHoursToAllocate


declare @RowIndex int = 1
declare @MaxRowIndex int 

select @MaxRowIndex = max(RowNumber)
from #WeeklyHoursToAllocateWithRowNumber

create table #AllocationDetails
(
	EmployeeID varchar(20),
	DateID int,
	RowNumber int,
	DetailsID int,
	AllocatedHours decimal(15,2),
	NewHours decimal(15,2)
)

while @RowIndex <= @MaxRowIndex
begin
	
	delete
	from #AllocationDetails

	insert into #AllocationDetails
	select distinct #DetailsByWeek.EmployeeID,
		#WeeklyHoursToAllocateWithRowNumber.DateID,
		@RowIndex,
		#WeeklyHoursToAllocateWithRowNumber.DetailsID,
		case
			when #DetailsByWeek.Hours >= RemainingWeeklyHours
				then RemainingWeeklyHours
			else
				#DetailsByWeek.Hours
		end,
		case
			when #DetailsByWeek.Hours >= ExcessWeeklyHours
				then #DetailsByWeek.Hours - ExcessWeeklyHours
			else
				0
		end
	from #DetailsByWeek
		inner join #WeeklyHoursToAllocateWithRowNumber
			on #DetailsByWeek.EmployeeID = #WeeklyHoursToAllocateWithRowNumber.EmployeeID
				and #WeeklyHoursToAllocateWithRowNumber.RowNumber = @RowIndex
				and #DetailsByWeek.DetailsID = #WeeklyHoursToAllocateWithRowNumber.DetailsID
				and #DetailsByWeek.DateID = #WeeklyHoursToAllocateWithRowNumber.DateID
				and #WeeklyHoursToAllocateWithRowNumber.RemainingWeeklyHours > 0

	update d
	set Hours = #AllocationDetails.NewHours
	from #DetailsByWeek d
		inner join #AllocationDetails
			on d.EmployeeID = #AllocationDetails.EmployeeID
				and d.DetailsID = #AllocationDetails.DetailsID
				--and d.DateID = #AllocationDetails.DateID
				and #AllocationDetails.RowNumber = @RowIndex

	update w
	set RemainingWeeklyHours = RemainingWeeklyHours - a.AllocatedHours
	from #WeeklyHoursToAllocateWithRowNumber w
		inner join #AllocationDetails a
			on w.EmployeeID = a.EmployeeID
				and w.DateID = a.DateID


	select @RowIndex = @RowIndex + 1
end


create table #ContinuousLeavesWithTooManyWeeklyHours
(
	EmployeeID				varchar(20),
	BeginDate				datetime,
	EndDate					datetime,
	Hours					decimal(10,2),
	TotalWeeklyHours		decimal(10,2),
	HourShortage as Hours - TotalWeeklyHours 
)

create table #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber
(
	RowNumberHoursLessThan0				int,
	RowNumberHoursGreaterThan0				int,
	EmployeeID				varchar(20),
	BeginDate				datetime,
	EndDate					datetime,
	Hours					decimal(10,2),
	TotalWeeklyHours		decimal(10,2),
	HourShortage as Hours - TotalWeeklyHours 
)


create table #DetailRecordsToUpdate
(
	EmployeeID		varchar(20),
	EventID			int,
	BeginDate		datetime,
	EndDate			datetime,
	Hours			decimal(15,2),
	WeekBeginDate	datetime,
	WeekEndDate		datetime,
	DateID			int,
	NewWeeklyHours	decimal(15,2)
)


create table #DateIDsWithTooManyWeeklyHours
(
	EmployeeID				varchar(20),
	DateID					int
)

declare @RowCount int = 0
declare @LoopCount int = 0

while (@RowCount > 0 or @LoopCount = 0) and @LoopCount < 25
begin

	declare @updatedCount int

	delete
	from #DateIDsWithTooManyWeeklyHours

	insert into #DateIDsWithTooManyWeeklyHours
	select EmployeeID,
		DateID
	from #DetailsByWeek 
	group by EmployeeID,
		DateID
	having sum(WeeklyHours) > 40

	delete
	from #ContinuousLeavesWithTooManyWeeklyHours

	delete
	from #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber

	insert into #ContinuousLeavesWithTooManyWeeklyHours
	select EmployeeID, 
		BeginDate, 
		EndDate, 
		Hours, 
		sum(WeeklyHours) as TotalWeeklyHours
	from #DetailsByWeek
	where intermittentabsenceid is null
	group by EmployeeID, BeginDate, EndDate, Hours
	having sum(WeeklyHours) != Hours

	insert into #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber
	select ROW_NUMBER() over(partition by EmployeeID order by BeginDate, EndDate),
		0,
		EmployeeID,
		BeginDate,
		EndDate,
		Hours,
		TotalWeeklyHours
	from #ContinuousLeavesWithTooManyWeeklyHours
	where HourShortage < 0

	insert into #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber
	select 0,
		ROW_NUMBER() over(partition by EmployeeID order by BeginDate, EndDate),
		EmployeeID,
		BeginDate,
		EndDate,
		Hours,
		TotalWeeklyHours
	from #ContinuousLeavesWithTooManyWeeklyHours
	where HourShortage > 0


	select @RowCount = count(*)
	from #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber
	
	update #DetailsByWeek
	set WeeklyHours = case
			when #DetailsByWeek.WeeklyHours + HourShortage >= 40
				then 40
			else
				#DetailsbyWeek.WeeklyHours + HourShortage 
		end
	from #DetailsByWeek
		inner join #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber
			on #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.EmployeeID = #DetailsByWeek.EmployeeID
				and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.BeginDate = #DetailsByWeek.BeginDate
				and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.EndDate = #DetailsByWeek.EndDate
				and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.RowNumberHoursGreaterThan0 = 1
		left join (select d2.EmployeeID,
					d2.dateID,
					convert(decimal(15,2),sum(WeeklyHours)) as WeeklyHours
					from #DetailsByWeek d2
					where d2.PeriodTypeCode = 'int'
					group by d2.EmployeeID,
						d2.DateID) dw2
						on #DetailsByWeek.EmployeeID = dw2.EmployeeID
							and #DetailsByWeek.DateID = dw2.DateID
		
	where #DetailsByWeek.PeriodtypeCode != 'int'
	and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.HourShortage > 0
	and #DetailsByWeek.WeeklyHours < 40
	and #DetailsByWeek.DateID = (select max(dw2.DateID)
									from #DetailsByWeek dw2
									where #DetailsByWeek.EmployeeID = dw2.EmployeeID
									and dw2.PeriodTypeCode != 'int'
									and dw2.WeeklyHours < 40
									and not exists (select *
													from #IntermittentExcessHours
													where dw2.EmployeeID = #IntermittentExcessHours.EmployeeID
														and dw2.DateID = #IntermittentExcessHours.DateID))

	delete
	from #DetailRecordsToUpdate

	insert into #DetailRecordsToUpdate
	select 	#DetailsByWeek.EmployeeID,
		#DetailsByWeek.EventID,
		#DetailsByWeek.BeginDate,
		#DetailsByWeek.EndDate,
		#DetailsByWeek.Hours,
		#DetailsByWeek.WeekBeginDate,
		#DetailsByWeek.WeekEndDate,
		#DetailsByWeek.DateID,
		case
			when #DetailsByWeek.WeeklyHours + HourShortage >= 0
				then #DetailsByWeek.WeeklyHours + HourShortage
			else
				0
		end
	from #DetailsByWeek
			inner join #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber
				on #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.EmployeeID = #DetailsByWeek.EmployeeID
					and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.BeginDate = #DetailsByWeek.BeginDate
					and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.EndDate = #DetailsByWeek.EndDate
					and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.RowNumberHoursLessThan0 = 1
		where #DetailsByWeek.PeriodtypeCode != 'int'
		and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.HourShortage < 0
		and #DetailsByWeek.WeeklyHours > 0
		and #DetailsByWeek.DateID = (select min(d3.DateID)
					from #DetailsByWeek d3
					where #DetailsByWeek.EmployeeID = d3.EmployeeID
					and #DetailsByWeek.BeginDate = d3.BeginDate
					and #DetailsByWeek.EndDate = d3.EndDate
					and d3.WeeklyHours > 0
					and exists (select *
								from #DateIDsWithTooManyWeeklyHours too
								where d3.EmployeeID = too.EmployeeID
								and d3.DateID = too.DateID))


	update d
	set WeeklyHours = u.NewWeeklyHours
	from #DetailsByWeek d
		inner join #DetailRecordsToUpdate u
			on d.EmployeeID = u.EmployeeID
				and d.BeginDate = u.BeginDate
				and d.EndDate = u.EndDate
				and d.EventID = u.EventID
				and d.Hours = u.Hours
				and d.DateID = u.DateID
				and d.WeekBeginDate = u.WeekBeginDate
				and d.WeekEndDate = u.WeekEndDate

	update #DetailsByWeek
	set WeeklyHours = case
			when #DetailsByWeek.WeeklyHours + HourShortage >= 0
				then #DetailsByWeek.WeeklyHours + HourShortage
			else
				0
		end
	from #DetailsByWeek
		inner join #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber
			on #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.EmployeeID = #DetailsByWeek.EmployeeID
				and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.BeginDate = #DetailsByWeek.BeginDate
				and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.EndDate = #DetailsByWeek.EndDate
				and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.RowNumberHoursLessThan0 = 1
	where #DetailsByWeek.PeriodtypeCode != 'int'
	and #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber.HourShortage < 0
	and #DetailsByWeek.WeeklyHours > 0
	and #DetailsByWeek.DateID = (select min(d2.DateID)
								from #DetailsByWeek d2
								where #DetailsByWeek.BeginDate = d2.BeginDate
								and #DetailsByWeek.EndDate = d2.EndDate
								and #DetailsByWeek.EmployeeID = d2.EmployeeID
								and d2.WeeklyHours > 0)
	and not exists (select *
					from #DetailRecordsToUpdate u
					where #DetailsByWeek.EmployeeID = u.EmployeeID
				and #DetailsByWeek.BeginDate = u.BeginDate
				and #DetailsByWeek.EndDate = u.EndDate
				and #DetailsByWeek.EventID = u.EventID
				and #DetailsByWeek.Hours = u.Hours)

	select @LoopCount = @LoopCount + 1
end


insert into #DetailsByWeekWithoutIntermittentAbsenceID
select distinct EmployeeID,
	PeriodID,
	TaxPayerID,
	PeriodTypeCode,
	ProtectionStatusDescription,
	STD,
	BeginDate,
	EndDate,
	Hours,
	WeekBeginDate,
	WeekEndDate,
	WeeklyHours,
	DateID
from #DetailsByWeek

CREATE NONCLUSTERED INDEX ix_DetailsByWeekWithoutIntermittentAbsenceID_PeriodTypeCode_EmployeeIDWeeklyHoursDateID
ON #DetailsByWeekWithoutIntermittentAbsenceID  ([PeriodTypeCode])
INCLUDE ([EmployeeID],[WeeklyHours],[DateID])


select EmployeeID,
	DateID,
	convert(decimal(12,2),sum(WeeklyHours)) as WeeklyHours
into #ExcessIntermittentHoursSummary
from #DetailsByWeekWithoutIntermittentAbsenceID
where PeriodTypeCode = 'int'
group by EmployeeID,
	DateID
having convert(decimal(12,2),sum(WeeklyHours)) > 40


insert into #SummaryByWeek
select EmployeeID,
	TaxPayerID,
	case
		when PeriodTypeCode = 'int'
			then 1
		else
			0
	end,
	ProtectionStatusDescription,
	STD,
	BeginDate,
	EndDate,
	sum(Hours) as Hours,
	min(WeekBeginDate) as WeekBeginDate,
	max(WeekEndDate) as WeekEndDate,
	sum(WeeklyHours) as WeeklyHours,
	DateID
from #DetailsByWeekWithoutIntermittentAbsenceID
group by EmployeeID,
	TaxPayerID,
	ProtectionStatusDescription,
	STD,
	DateID,
	BeginDate,
	EndDate,
	PeriodTypeCode

CREATE NONCLUSTERED INDEX ix_SummaryByWeek_WeeklyHours_EmployeeIDDateID
ON #SummaryByWeek  ([WeeklyHours])
INCLUDE ([EmployeeID],[DateID])

CREATE NONCLUSTERED INDEX ix_SummaryByWeek_EmployeeIDDateID_Multiples
ON #SummaryByWeek  ([EmployeeID],[DateID])
INCLUDE ([TaxPayerID],[ProtectionStatusDescription],[BeginDate],[EndDate],[Hours],[WeekBeginDate],[WeekEndDate],[WeeklyHours])

CREATE NONCLUSTERED INDEX ix_SummaryByWeek_STD_WeeklyHours
ON #SummaryByWeek  ([STD])
INCLUDE ([WeeklyHours])

CREATE NONCLUSTERED INDEX ix_SummaryByWeek_BeginDate
ON #SummaryByWeek  ([BeginDate])

CREATE NONCLUSTERED INDEX ix_SummaryByWeek_IntermittentWeeklyHours_Multiples
ON #SummaryByWeek  ([Intermittent],[WeeklyHours])
INCLUDE ([SummaryByWeekID],[EmployeeID],[BeginDate],[EndDate],[DateID])

CREATE NONCLUSTERED INDEX ix_SummaryByWeek_DateID_EmployeeIDSTDWeeklyHours
ON #SummaryByWeek  ([DateID])
INCLUDE ([EmployeeID],[STD],[WeeklyHours])


create table #MultipleRecordsCheck
(
	EmployeeID			varchar(20),
	DateID			int
)

insert into #MultipleRecordsCheck
select EmployeeID,
	DateID
from #SummaryByWeek
where WeeklyHours < 40
group by EmployeeID,
	DateID
having count(*) > 1

insert into #SummaryByWeek
select EmployeeID,
	TaxPayerID,
	1,
	ProtectionStatusDescription,
	'NEWRECORD',
	min(BeginDate) as BeginDate,
	max(EndDate) as EndDate,
	sum(Hours) as Hours,
	min(WeekBeginDate) as WeekBeginDate,
	max(WeekEndDate) as WeekEndDate,
	sum(WeeklyHours) as WeeklyHours,
	DateID
from #SummaryByWeek
where exists (select *
				from #MultipleRecordsCheck
				WHERE #SummaryByWeek.EmployeeID = #MultipleRecordsCheck.EmployeeID
					AND #SummaryByWeek.DateID = #MultipleRecordsCheck.DateID)
group by EmployeeID,
	TaxPayerID,
	ProtectionStatusDescription,
	DateID

delete
from #SummaryByWeek
where exists (select *
				from #MultipleRecordsCheck
				WHERE #SummaryByWeek.EmployeeID = #MultipleRecordsCheck.EmployeeID
					AND #SummaryByWeek.DateID = #MultipleRecordsCheck.DateID)
and isnull(STD,'') != 'NEWRECORD'

update #SummaryByWeek
set STD = null,
	WeeklyHours = case
					when WeeklyHours > 40
						then 40
					else
						WeeklyHours
					end
where STD = 'NEWRECORD'

delete
from #SummaryByWeek
where BeginDate > @dteRunDate

delete
from #MultipleRecordsCheck

insert into #MultipleRecordsCheck
select EmployeeID,
	DateID
from #SummaryByWeek
group by EmployeeID,
	DateID
having count(*) > 1

create table #ExcessHours
(
	SummaryByWeekID int,
	EmployeeID	varchar(20),
	BeginDate	datetime,
	EndDate		datetime,
	WeeklyHours decimal(10,2)
)

create table #DeficitHours
(
	SummaryByWeekID int,
	EmployeeID	varchar(20),
	BeginDate	datetime,
	EndDate		datetime,
	CurrentWeeklyHours decimal(10,2),
	ExcessHours decimal(10,2))

insert into #ExcessHours
select #SummaryByWeek.SummaryByWeekID,
	#SummaryByWeek.EmployeeID,
	#SummaryByWeek.BeginDate,
	#SummaryByWeek.EndDate,
	WeeklyHours
from #SummaryByWeek
	inner join #MultipleRecordsCheck
		on #SummaryByWeek.EmployeeID = #MultipleRecordsCheck.EmployeeID
			and #SummaryByWeek.DateID = #MultipleRecordsCheck.DateID
where #SummaryByWeek.Intermittent = 0
and #SummaryByWeek.WeeklyHours < 40

insert into #DeficitHours
select #SummaryByWeek.SummaryByWeekID,
	#SummaryByWeek.EmployeeID,
	#SummaryByWeek.BeginDate,
	#SummaryByWeek.EndDate,
	#SummaryByWeek.WeeklyHours,
	excessSummaryByWeek.WeeklyHours
from #SummaryByWeek
	inner join #MultipleRecordsCheck
		on #SummaryByWeek.EmployeeID = #MultipleRecordsCheck.EmployeeID
			and #SummaryByWeek.DateID = (select top 1 s2.DateID
											from #SummaryByWeek s2
											where #SummaryByWeek.EmployeeID = s2.EmployeeID
												and s2.WeeklyHours < 40
												and abs(s2.DateID - #MultipleRecordsCheck.DateID) = 1)
	inner join #SummaryByWeek excessSummaryByWeek
		on #SummaryByWeek.EmployeeID = excessSummaryByWeek.EmployeeID
			and excessSummaryByWeek.DateID = #MultipleRecordsCheck.DateID
			and excessSummaryByWeek.WeeklyHours < 40
where #SummaryByWeek.Intermittent = 0
and #SummaryByWeek.WeeklyHours < 40

update #SummaryByWeek
set WeeklyHours = 0
from #SummaryByWeek
	inner join #ExcessHours
		on #SummaryByWeek.EmployeeID = #ExcessHours.EmployeeID
			and #SummaryByWeek.SummaryByWeekID = #ExcessHours.SummaryByWeekID

update #SummaryByWeek
set WeeklyHours = #SummaryByWeek.WeeklyHours + #DeficitHours.ExcessHours
from #SummaryByWeek
	inner join #DeficitHours
		on #SummaryByWeek.EmployeeID = #DeficitHours.EmployeeID
			and #SummaryByWeek.SummaryByWeekID = #DeficitHours.SummaryByWeekID



update #SummaryByWeek
set WeeklyHours = 40
from #SummaryByWeek
	inner join #ExcessIntermittentHoursSummary
		on #SummaryByWeek.EmployeeID = #ExcessIntermittentHoursSummary.EmployeeID
			and #SummaryByWeek.DateID = #ExcessIntermittentHoursSummary.DateID

delete
from #SummaryByWeek
where WeeklyHours = 0

update #SummaryByWeek
set WeeklyHours = case
					when WeeklyHours > 40
						then 40
					else
						WeeklyHours
					end


	select EmployeeID,
		DateID
	into #ExtraWeeklyHours
	from #SummaryByWeek 
	group by EmployeeID,
		DateID
	having sum(WeeklyHours) > 40
	
	select s.SummaryByWeekID,
		s.EmployeeID,
		s.DateID,
		BeginDate,
		EndDate,
		WeeklyHours,
		ROW_NUMBER() over(partition by s.EmployeeID, s.DateID order by WeeklyHours asc) as RowNumber
	into #RecordsToRemove
	from #SummaryByWeek s
		inner join #ExtraWeeklyHours e
			on s.EmployeeID = e.EmployeeID
				and s.DateID = e.DateID
	where Intermittent = 0

	delete
	from #SummaryByWeek
	where exists (select *
				from #RecordsToRemove r
				where #SummaryByWeek.SummaryByWeekID = r.SummaryByWeekID
					and r.RowNumber = 1)

		  
/******************************************************************                        
 Detail Mapping - Detail                        
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Detail'                        
                
Insert Into DataIOGenericFMLA (                        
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
 EmployeeID,
 convert(varchar(10),#Dates.BeginDate,112),
 convert(varchar(10),#Dates.EndDate,112),
 EmployeeID,
 convert(varchar(10),#Dates.EndDate,101),
 #SummaryByWeek.WeeklyHours,
 convert(varchar(20),
	case
		when #SummaryByWeek.STD is null
			then 'INTFML'
		else
			'PDDISABIL'
	end)
from #SummaryByWeek
	inner join #Dates
		on #SummaryByWeek.DateID = #Dates.DateID
where #SummaryByWeek.EmployeeID != '4001645169'

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           

drop table #Divisions
drop table #EmployeeInfo
drop table #ReducedHours
drop table #STD_MAXED
drop table #STDClaim
drop table #Dates
drop table #Details
drop table #DetailsByWeek
drop table #SummaryByWeek
drop table #MultipleRecordsCheck
drop table #DetailsByWeekWithoutIntermittentAbsenceID
drop table #ContinuousLeavesWithTooManyWeeklyHours
drop table #MultipleWeeksForEvent
drop table #MultipleWeeksForEventWithDaysInWeek
drop table #MultipleWeeksForEventWithMoreThan5Days
drop table #Duplicates
drop table #MultipleWeeksForEventIntermittent
drop table #IntermittentExcessHours
drop table #ExcessIntermittentHoursSummary
drop table #ExcessHours
drop table #DeficitHours
drop table #MultipleWeekWithDetailsCount
drop table #MultipleWeekWithDetails
drop table #MultipleWeekWithSumOfExcessWeeklyHours
drop table #WeeklyHoursToAllocate
drop table #WeeklyHoursToAllocateWithRowNumber
drop table #AllocationDetails
drop table #DateIDsWithTooManyWeeklyHours
drop table #ContinuousLeavesWithTooManyWeeklyHoursWithRowNumber
drop table #DetailRecordsToUpdate
drop table #ExtraWeeklyHours
drop table #RecordsToRemove

END Try 
/********************************************************************************************** 
**********************************************************************************************/ 







 
Begin Catch 
 
  --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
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
 
End Catch 
End 
go
dba.stagetodbo
go
