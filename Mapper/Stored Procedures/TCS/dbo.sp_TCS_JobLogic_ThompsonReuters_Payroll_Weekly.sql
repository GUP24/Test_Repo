Create Procedure stage.sp_TCS_JobLogic_ThompsonReuters_Payroll_Weekly                    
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
Purpose : This Proc will run job-specific logic for Thompson Reuters Group Payroll                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 8/22/2017 - QC #207618                      
                        
History :                        
                          
Notes : (Copy of sp_TCS_JobLogic_Unum_Payroll_WeeklyV2)                          
                        
*******************************************************************/                        
     
Declare @intError    int                        
Declare @varMessage    varchar(255)                        
Declare @varSPName    varchar(50)                        
                        
Declare @varStoredProc   varchar(200)                        
Declare @varLogMsg    varchar(500)                        
Declare @vcRegValue    varchar(255)                          
Declare @RunDate    VarChar (10)                        
Declare @key     varchar(30)                          
Declare @intArchiveLoadLogID int                        

DECLARE @dteBeginDate DATETIME         
declare @dteBeginDateString varchar(10)             
DECLARE @dteEndDate DATETIME           
declare @dteEndDateString varchar(10)       

                        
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
 Set @runDate = Convert (VarChar(10),GetDate(),126)                        
End                        
Else                        
Begin                        
 Set @runDate = Convert (VarChar(10),Cast (@vcRegValue As DateTime),126)                        
End                        
                        
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' +@RunDate                        
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                        
If @@ERROR != 0                           
Begin           
 Set @intError = 1                          
 Goto ERRORHANDLER                          
End                        


                   
SET @varLogMsg = 'Set Custom Job Begin Date'                         

                      
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'CustomJobBeginDate',                  
       @vcRegValue OUTPUT                  

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                  
BEGIN                  
	SET @dteBeginDate =   DATEADD(Day,-8,@runDate)   
	set @dteBeginDateString = convert(varchar(10),@dteBeginDate,101)
END                  
ELSE                  
BEGIN                  
 SET @dteBeginDateString = CONVERT(varchar(10), @vcRegValue, 101)                   
 set @dteBeginDate = convert(datetime,@dteBeginDateString)
END                  
                  
SET @vcRegValue = NULL    

set @varLogMsg = @varLogMsg + ' ' + @dteBeginDateString


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
                        

SET @vcRegValue = NULL                        
                        
SET @varLogMsg = 'Set Custom Job End Date'                         

                      
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'CustomJobEndDate',                  
       @vcRegValue OUTPUT                  

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                  
BEGIN                  
	SET @dteEndDate =   DATEADD(Day,-2,@runDate)                      
	set @dteEndDateString = convert(varchar(10),@dteEndDate,101)
END                  
ELSE                  
BEGIN                  
	SET @dteEndDateString = CONVERT(varchar(10), @vcRegValue, 101)                   
	set @dteEndDate = convert(datetime,@dteEndDateString,101)
END                  
                  
SET @vcRegValue = NULL    

set @varLogMsg = @varLogMsg + ' ' + @dteEndDateString

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
               


                        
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
		EmployeeID,
		WorkLocationJurisdictionCode as WorkStateProvince,
		WarehouseLoadTimestamp
into #TmpEmpIDDetails
from tcsindividualinfo
where mapJobID = @intJobID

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
	NonPayablePeriodBeginDate varchar(10),
	NonPayablePeriodEndDate varchar(10),
	OverPaymentAmount decimal(15,2),
	OffsetsAmount decimal(15,2),
	ReductionsAmount decimal(15,2),
	PerAmount decimal(15,2),
	OffsetsAndReductionsAmount decimal(15,2),
	GrossWeeklyBenefit	decimal(15,2),
	PartialBenefitPaymentIndicator varchar(255),
	EligibilityGroupLabelCode nvarchar(3),
	ComponentCode nvarchar(6)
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
 case -- Overpayment Amount
  WHEN COMPRef.ComponentCode in ('OVPR')    THEN                       
   CPD.ComponentAmount
	else
		0
 end,
 case -- Offsets Amount
  WHEN COMPRef.ComponentCategoryCode in ('OFF')  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount
else 0
	end as OffsetsAmount,                     
 case -- Reductions Amount
  WHEN COMPRef.ComponentCategoryCode in ('RED')  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount
else 0
	end as ReductionsAmount,                     
 case -- PerAmount
  WHEN COMPRef.ComponentCode='PER'  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount
else 0
	end,                     
 case -- OffsetsAndReductions Amount
  WHEN COMPRef.ComponentCategoryCode in ('OFF','RED')  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount
else 0
	end as OffsetsAndReductionsAmount,                     
 CASE   --GrossWeeklyBenefit                                          
 WHEN COMPRef.ComponentCategoryCode='BEN'  AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                       
   CPD.ComponentAmount                      
  WHEN COMPRef.ComponentCode in ('OVPR')    THEN                       
   CPD.ComponentAmount
 else 0
 END as GrossWeeklyBenefit,
	case when COMPRef.ComponentCode in ('PBB','RBB') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  then 
		1 
	else 0 
	end,
	IP.EligibilityGroupLabelCode,
	COMPRef.ComponentCode
     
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
		and IA.PayGroupID != '001'		
		and IA.DivisionID != '0010'  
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
 And Convert(VarChar(10),CP.ExtractDate,112) >= @dteBeginDate
 AND Convert(VarChar(10),CP.ExtractDate,112) <= @dteEndDate

------- TEMPORARY ------------------
 --And IA.PolicyId in ( '00599955')      
 --AND IA.PayGroupID = '003'    
 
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
	OverPaymentAmount decimal(15,2),
	OffsetsAmount decimal(15,2),
	ReductionsAmount decimal(15,2),
	PerAmount decimal(15,2),
	OffsetsAndReductionsAmount decimal(15,2),
	GrossWeeklyBenefit	decimal(15,2),
	PartialBenefitPaymentIndicator varchar(255),
	EligibilityGroupLabelCode nvarchar(3),
	ComponentCode nvarchar(6),
	EarningCode varchar(20)
)


insert into #tmpCLDPart2
(ClaimID,
	ClaimPaymentID,
	Per,
	OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	OverPaymentAmount,
	OffsetsAmount,
	ReductionsAmount,
	PerAmount,
	OffsetsAndReductionsAmount,
	GrossWeeklyBenefit,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode
)
select ClaimID,
	ClaimPaymentID,
	convert(bit,1) as Per,
	null as OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	convert(decimal(15,2),sum(OverPaymentAmount)) as OverPaymentAmount,
	convert(decimal(15,2),sum(OffsetsAmount)) as OffsetsAmount,
	convert(decimal(15,2),sum(ReductionsAmount)) as ReductionsAmount,
	convert(decimal(15,2),sum(PerAmount)) as PerAmount,
	convert(decimal(15,2),sum(OffsetsAndReductionsAmount)) as OffsetsAndReductionsAmount,
	convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode

from #TmpCLD
where NonPayablePeriodBeginDate is not null
and OffsetsAndReductionsAmount != 0
group by ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode
having sum(OffsetsAndReductionsAmount) != 0
order by ClaimID, BeginDate asc

insert into #tmpCLDPart2
(ClaimID,
	ClaimPaymentID,
	Per,
	OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	OverPaymentAmount,
	OffsetsAmount,
	ReductionsAmount,
	PerAmount,
	OffsetsAndReductionsAmount,
	GrossWeeklyBenefit,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode
)
select ClaimID,
	ClaimPaymentID,
	0 as Per,
	null as OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	convert(decimal(15,2),sum(OverPaymentAmount)) as OverPaymentAmount,
	convert(decimal(15,2),sum(OffsetsAmount)) as OffsetsAmount,
	convert(decimal(15,2),sum(ReductionsAmount)) as ReductionsAmount,
	convert(decimal(15,2),sum(PerAmount)) as PerAmount,
	convert(decimal(15,2),sum(OffsetsAndReductionsAmount)) as OffsetsAndReductionsAmount,
	convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode
from #TmpCLD
where NonPayablePeriodBeginDate is not null
and GrossWeeklyBenefit != 0
group by ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode

having sum(OffsetsAndReductionsAmount) = 0
order by ClaimID, ClaimPaymentID, BeginDate asc


insert into #tmpCLDPart2
(ClaimID,
	ClaimPaymentID,
	Per,
	OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	OverPaymentAmount,
	OffsetsAmount,
	ReductionsAmount,
	PerAmount,
	OffsetsAndReductionsAmount,
	GrossWeeklyBenefit,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode
)
select ClaimID,
	ClaimPaymentID,
	1 as Per,
	null as OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	convert(varchar(10),null) as NonPayablePeriodBeginDate,
	convert(varchar(10),null) as NonPayablePeriodEndDate,
	convert(decimal(15,2),sum(OverPaymentAmount)) as OverPaymentAmount,
	convert(decimal(15,2),sum(OffsetsAmount)) as OffsetsAmount,
	convert(decimal(15,2),sum(ReductionsAmount)) as ReductionsAmount,
	convert(decimal(15,2),sum(PerAmount)) as PerAmount,
	convert(decimal(15,2),sum(OffsetsAndReductionsAmount)) as OffsetsAndReductionsAmount,
	convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode
from #tmpCLD
where not exists (select *
				from #tmpCLDPart2
				where #tmpCLDPart2.ClaimID = #tmpCLD.ClaimID
				and #tmpCLDPart2.ClaimPaymentID = #tmpCLD.ClaimPaymentID
				and #tmpCLDPart2.Per = 1)
and OffsetsAndReductionsAmount != 0
group by ClaimID,
	ClaimPaymentID,
	ExtractDate,
	BeginDate,
	EndDate,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode
having sum(OffsetsAndReductionsAmount) != 0

insert into #tmpCLDPart2
(ClaimID,
	ClaimPaymentID,
	Per,
	OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	OverPaymentAmount,
	OffsetsAmount,
	ReductionsAmount,
	PerAmount,
	OffsetsAndReductionsAmount,
	GrossWeeklyBenefit,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode
)
select ClaimID,
	ClaimPaymentID,
	0 as Per,
	null as OriginalPerIdentityID,
	ExtractDate,
	BeginDate,
	EndDate,
	convert(varchar(10),null) as NonPayablePeriodBeginDate,
	convert(varchar(10),null) as NonPayablePeriodEndDate,
	convert(decimal(15,2),sum(OverPaymentAmount)) as OverPaymentAmount,
	convert(decimal(15,2),sum(OffsetsAmount)) as OffsetsAmount,
	convert(decimal(15,2),sum(ReductionsAmount)) as ReductionsAmount,
	convert(decimal(15,2),sum(PerAmount)) as PerAmount,
	convert(decimal(15,2),sum(OffsetsAndReductionsAmount)) as OffsetsAndReductionsAmount,
	convert(decimal(15,2),sum(GrossWeeklyBenefit)) as GrossWeeklyBenefit,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode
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
	EndDate,
	PartialBenefitPaymentIndicator,
	EligibilityGroupLabelCode,
	ComponentCode
having sum(OffsetsAndReductionsAmount) = 0


update #tmpCLDPart2
set EarningCode = 'USENI03'
where GrossWeeklyBenefit != 0
and ComponentCode in ('BB','RBB','PBB')
and EligibilityGroupLabelCode not in ('100','101','102','200','201','202','300')


update #tmpCLDPart2
set EarningCode = 'USELV06'
where GrossWeeklyBenefit != 0
and ComponentCode in ('BB','RBB','PBB')
and EligibilityGroupLabelCode in ( '100','101','102')

update #tmpCLDPart2
set EarningCode = 'USEMS06'
where (GrossWeeklyBenefit != 0
or OffsetsAndReductionsAmount = 0)
and ComponentCode in ('BB','RBB','PBB')
and EligibilityGroupLabelCode in ('200','201','202')

update #tmpCLDPart2
set EarningCode = 'USEML01'
from #tmpCLDPart2
where (GrossWeeklyBenefit != 0
or OffsetsAndReductionsAmount != 0)
and ComponentCode in ('BB','RBB','PBB')
and EligibilityGroupLabelCode in ( '200','201','202')
and exists (select *
			from #tmpCLDPart2 t2
			where #tmpCLDPart2.ClaimID = t2.ClaimID
				and #tmpCLDPart2.ClaimPaymentID = t2.ClaimPaymentID
				and t2.ComponentCode = 'EO'
			)

update #tmpCLDPart2
set EarningCode = 'USEML01'
from #tmpCLDPart2
where (GrossWeeklyBenefit != 0
or OffsetsAndReductionsAmount != 0)
and ComponentCode = 'EO'
and EligibilityGroupLabelCode in ( '200','201','202')
and exists (select *
			from #tmpCLDPart2 t2
			where #tmpCLDPart2.ClaimID = t2.ClaimID
				and #tmpCLDPart2.ClaimPaymentID = t2.ClaimPaymentID
				and t2.ComponentCode in ('BB','RBB','PBB')
			)


update #tmpCLDPart2
set EarningCode = 'USELV08'
where GrossWeeklyBenefit != 0
and ComponentCode in ('BB','RBB','PBB')
and EligibilityGroupLabelCode = '300'


update #tmpCLDPart2
set EarningCode = 'USENI01'
where OffsetsAndReductionsAmount != 0
and ComponentCode in ('SD')

update #tmpCLDPart2
set EarningCode = 'USELV08'
where OffsetsAndReductionsAmount != 0
and ComponentCode in ('STATE')


update #tmpCLDPart2
set EarningCode = 'USEWI01'
where OffsetsAndReductionsAmount != 0
and ComponentCode in ('WC', 'ESTWC')

update #tmpCLDPart2
set EarningCode = tmpWeeklyBenefit.EarningCode 
from #tmpCLDPart2
	inner join #tmpCLDPart2 tmpWeeklyBenefit
		on #tmpCLDPart2.ClaimID = tmpWeeklyBenefit.ClaimID
			and #tmpCLDPart2.ClaimPaymentID = tmpWeeklyBenefit.ClaimPaymentID
			and tmpWeeklyBenefit.ComponentCode in ('BB','RBB','PBB')
where #tmpCLDPart2.ComponentCode in ('PER')
and (#tmpCLDPart2.OffsetsAndReductionsAmount != 0 )
and #tmpCLDPart2.EarningCode is null

update #tmpCLDPart2
set EarningCode = tmpWeeklyBenefit.EarningCode + '~NEG~'
from #tmpCLDPart2
	inner join #tmpCLDPart2 tmpWeeklyBenefit
		on #tmpCLDPart2.ClaimID = tmpWeeklyBenefit.ClaimID
			and #tmpCLDPart2.ClaimPaymentID = tmpWeeklyBenefit.ClaimPaymentID
			and tmpWeeklyBenefit.ComponentCode in ('BB','RBB','PBB')
where #tmpCLDPart2.ComponentCode in ('OVPR')
and (#tmpCLDPart2.OverPaymentAmount != 0)
and #tmpCLDPart2.EarningCode is null

update #tmpCLDPart2
set EarningCode = 'USELV08'
where OffsetsAndReductionsAmount != 0
and EligibilityGroupLabelCode in ( '100','101','102')

update #tmpCLDPart2
set EarningCode = 'USEMS05'
where OffsetsAndReductionsAmount != 0
and EarningCode is null


update #tmpCLDPart2
set OriginalPerIdentityID = #TmpCLD.IdentityID
from #TmpCLD
where #TmpCLD.ClaimID = #tmpCLDPart2.ClaimID
and #tmpCLD.ClaimPaymentID = #tmpCLDPart2.ClaimPaymentID
and #TmpCLD.BeginDate = #tmpCLDPart2.BeginDate
and #TmpCLD.EndDate = #tmpCLDPart2.EndDate
and #TmpCLD.OffsetsAndReductionsAmount != 0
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
	OverPaymentAmount decimal(15,2),
	OffsetsAmount decimal(15,2),
	ReductionsAmount decimal(15,2),
	PerAmount decimal(15,2),
	OffsetsAndReductionsAmount decimal(15,2),
	GrossWeeklyBenefit	decimal(15,2),
	PartialBenefitPaymentIndicator varchar(255),
	EarningCode varchar(20)  
) 




--  SET DATEFIRST 6; -- setting 1st day of week to Saturday      
declare ClaimIDCur Cursor For    
Select distinct ClaimID, ClaimPaymentID, Per, OriginalPerIdentityID, BeginDate, EndDate, 
	OverPaymentAmount,
	OffsetsAmount,
	ReductionsAmount,
	PerAmount,
	OffsetsAndReductionsAmount, 
	GrossWeeklyBenefit,
	EarningCode 
from #tmpCLDPart2    
    
declare @ClaimID int    
declare @ClaimPaymentID int
--declare @WeekNumber int    
declare @BeginDate Date    
declare @EndDate Date    
declare @OverPaymentAmount decimal(15,2)
declare @OffsetsAmount decimal(15,2)
declare @ReductionsAmount decimal(15,2)
declare @PerAmount decimal(15,2)
declare @OffsetsAndReductionsAmount decimal(15,2)
declare @GrossWeeklyBenefit decimal(15,2)    
declare @Per bit
declare @OriginalPerIdentityID int
declare @RangeBeginDate date      
declare @RangeEndDate date        
declare @IndexBeginDate date      
declare @IndexEndDate date       
declare @CalcBeginDate date
declare @CalcEndDate date    
declare @EarningCode varchar(20)
    

Open ClaimIDCur    
Fetch Next from ClaimIDCur into @ClaimID, @ClaimPaymentID, @Per, @OriginalPerIdentityID, @BeginDate, @EndDate, 
	@OverPaymentAmount,
	@OffsetsAmount,
	@ReductionsAmount,
	@PerAmount,
	@OffsetsAndReductionsAmount, @GrossWeeklyBenefit, @EarningCode
 

    
	While(@@FETCH_STATUS = 0)    
	begin    
	 select @RangeBeginDate =  Convert(VarChar(10),@BeginDate ,112)    
	 select @RangeEndDate =  Convert(VarChar(10),@EndDate,112)    
	 select @IndexBeginDate =  Convert(VarChar(10),@BeginDate,112)      
	 select @IndexEndDate =  Convert(VarChar(10),@EndDate,112)     
     
	declare @MaxInt int = datediff(ww,@RangeBeginDate, @RangeEndDate) + 1
--	declare @MaxInt int = DATEPART(WEEK, @RangeEndDate) - DATEPART(WEEK, @RangeBeginDate) + 1    
	declare @Index int = @MaxInt    
 
	 while (@Index >= 1)  
	begin  

	select @CalcBeginDate = case
		when @Index = 1 then @RangeBeginDate -- start Date of Payment
		when @Index = @MaxInt and DATEPART(DW, @RangeEndDate) = 1  Then  @RangeEndDate
		when @Index = @MaxInt and DATEPART(DW, @RangeEndDate) <> 1  Then DATEADD(wk, DATEDIFF(wk, 7, @RangeEndDate), 6)
--		when @Index = @MaxInt and DATEPART(DW, @RangeEndDate) <> 1  Then DATEADD(wk, DATEDIFF(wk, 6, @RangeEndDate), 5)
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
		null as NonPayableBeginDate,
		null as NonPayableEndDate,
		0 as DaysInIndexWeek,
		0 as NonPayableDaysInIndexWeek,
		0 as TotalDays,
		@OverPaymentAmount,
		@OffsetsAmount,
		@ReductionsAmount,
		@PerAmount,
		@OffsetsAndReductionsAmount,
		@GrossWeeklyBenefit,
		null as PartialBenefitPaymentIndicator,
		@EarningCode

	

	 select @Index = @Index - 1

	end  
    
	update #Dates
	set PartialBenefitPaymentIndicator = #tmpCLD.PartialBenefitPaymentIndicator
	from #tmpCLD
	where #Dates.ClaimID = #tmpCLD.ClaimID
	and #Dates.ClaimPaymentID = #tmpCLD.ClaimPaymentID	
	  
	declare CLDIdentityIDCursor Cursor For    
	Select distinct IdentityID
	from #TmpCLD 
	where NonPayablePeriodBeginDate is not null

	declare @OriginalIdentityID int

	Open CLDIdentityIDCursor    
	Fetch Next from CLDIdentityIDCursor into @OriginalIdentityID
		While(@@FETCH_STATUS = 0)    
		begin    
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
				and #tmpCLD.IdentityID = @OriginalIdentityID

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
				and #tmpCLD.IdentityID = @OriginalIdentityID

				update #Dates
				set NonPayableBeginDate = #Dates.BeginDate,
					NonPayableEndDate = #Dates.EndDate
				from #tmpCLD
				where #Dates.ClaimID = #tmpCLD.ClaimID
				and #Dates.ClaimPaymentID = #tmpCLD.ClaimPaymentID
				and #tmpCLD.NonPayablePeriodBeginDate is not null
				and #tmpCLD.NonPayablePeriodBeginDate < #Dates.BeginDate
				and #tmpCLD.NonPayablePeriodEndDate > #Dates.EndDate
				and #tmpCLD.IdentityID = @OriginalIdentityID

				update #Dates
				set NonPayableBeginDate = #tmpCLD.NonPayablePeriodBeginDate,
					NonPayableEndDate = #tmpCLD.NonPayablePeriodEndDate
				from #tmpCLD
				where #Dates.ClaimID = #tmpCLD.ClaimID
				and #Dates.ClaimPaymentID = #tmpCLD.ClaimPaymentID
				and #tmpCLD.NonPayablePeriodBeginDate is not null
				and #tmpCLD.NonPayablePeriodBeginDate >= #Dates.BeginDate
				and #tmpCLD.NonPayablePeriodEndDate <= #Dates.EndDate
				and #tmpCLD.IdentityID = @OriginalIdentityID

				update #Dates
				set NonPayableDaysInIndexWeek = NonPayableDaysInIndexWeek + (DATEDIFF(dd, NonPayableBeginDate, NonPayableEndDate) + 1) -(DATEDIFF(wk, NonPayableBeginDate, NonPayableEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayableBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayableEndDate) = 'Saturday' THEN 1 ELSE 0 END)
				where NonPayableBeginDate is not null
				and Claimid = @ClaimID

				update #Dates
				set NonPayableBeginDate = null,
					NonPayableEndDate = null
				where ClaimID = @ClaimID

		  Fetch Next from CLDIdentityIDCursor into @OriginalIdentityID
		end

	CLOSE CLDIdentityIDCursor    
	DEALLOCATE CLDIdentityIDCursor    


  
  Fetch Next from ClaimIDCur into @ClaimID, @ClaimPaymentID, @Per, @OriginalPerIdentityID, @BeginDate, @EndDate, 
	@OverPaymentAmount,
	@OffsetsAmount,
	@ReductionsAmount,
	@PerAmount,
	@OffsetsAndReductionsAmount, @GrossWeeklyBenefit, @EarningCode
END    
CLOSE ClaimIDCur    
DEALLOCATE ClaimIDCur    

update #Dates
set NonPayableDaysInIndexWeek = (DATEDIFF(dd, NonPayableBeginDate, NonPayableEndDate) + 1) - 
							(DATEDIFF(wk, NonPayableBeginDate, NonPayableEndDate) * 2) -
							(CASE 
								WHEN DATENAME(dw, NonPayableBeginDate) = 'Sunday' 
									THEN 1 ELSE 0 
							END) -
							(CASE 
								WHEN DATENAME(dw, NonPayableEndDate) = 'Saturday' 
									THEN 1 ELSE 0 
							END)
where NonPayableBeginDate is not null


update #Dates
set DaysInIndexWeek = (DATEDIFF(dd, BeginDate, EndDate) + 1) - 
							(DATEDIFF(wk, BeginDate, EndDate) * 2) -
							(CASE 
								WHEN DATENAME(dw, BeginDate) = 'Sunday' 
									THEN 1 ELSE 0 
							END) -
							(CASE 
								WHEN DATENAME(dw, EndDate) = 'Saturday' 
									THEN 1 ELSE 0 
							END)

update #Dates
set NonPayableDaysInIndexWeek = DaysInIndexWeek
where NonPayableDaysInIndexWeek is not null
and NonPayableDaysInIndexWeek > DaysInIndexWeek


update #Dates
set DaysInIndexWeek = DaysInIndexWeek - NonPayableDaysInIndexWeek
	,TotalDays = null



create table #ClaimsWithWeek2
(
	ClaimID int,
	ClaimPaymentID int,
	Per bit,
	OriginalPerIdentityID int
)

insert into #ClaimsWithWeek2
select ClaimID,
	ClaimPaymentID,
	Per,
	OriginalPerIdentityID
from #Dates
where WeekNumber = 2

  create table #ClaimIDsWithTotalDays
  (
	ClaimID		int,
	ClaimPaymentID int,
	Per			bit,
	OverPaymentAmount decimal(15,2),
	OffsetsAmount decimal(15,2),
	ReductionsAmount decimal(15,2),
	PerAmount decimal(15,2),
	GrossWeeklyBenefit decimal(15,2),
	OffsetsAndReductionsAmount decimal(15,2),
	OriginalPerIdentityID int,
	TotalDays	int
  )

  insert into #ClaimIDsWithTotalDays
  select #Dates.ClaimID
	,#Dates.ClaimPaymentID
	,#Dates.Per
	,#Dates.OverPaymentAmount
	,#Dates.OffsetsAmount
	,#Dates.ReductionsAmount
	,#Dates.PerAmount
	,#Dates.GrossWeeklyBenefit
	,#Dates.OffsetsAndReductionsAmount
	,#Dates.OriginalPerIdentityID
	,sum(#Dates.DaysInIndexWeek)
  from #Dates
  where exists (select *
				from #ClaimsWithWeek2
				where #Dates.ClaimID = #ClaimsWithWeek2.ClaimID
					and #Dates.ClaimPaymentID = #ClaimsWithWeek2.ClaimPaymentID
					and #Dates.Per = #ClaimsWithWeek2.Per
					and isnull(#Dates.OriginalPerIdentityID,-1) = isnull(#ClaimsWithWeek2.OriginalPerIdentityID,-1))
  group by #Dates.ClaimID
	,#Dates.ClaimPaymentID
	,#Dates.Per
	,#Dates.OverPaymentAmount
	,#Dates.OffsetsAmount
	,#Dates.ReductionsAmount
	,#Dates.PerAmount
	,#Dates.GrossWeeklyBenefit
	,#Dates.OffsetsAndReductionsAmount
	,#Dates.OriginalPerIdentityID

  update #Dates
  set TotalDays = #ClaimIDsWithTotalDays.TotalDays
  from #ClaimIDsWithTotalDays
  where #Dates.ClaimID = #ClaimIDsWithTotalDays.ClaimID
  and #Dates.ClaimPaymentID = #ClaimIDsWithTotalDays.ClaimPaymentID
  and #Dates.Per = #ClaimIDsWithTotalDays.Per
  and #Dates.OverPaymentAmount = #ClaimIDsWithTotalDays.OverPaymentAmount
  and #Dates.OffsetsAmount = #ClaimIDsWithTotalDays.OffsetsAmount
  and #Dates.ReductionsAmount = #ClaimIDsWithTotalDays.ReductionsAmount
  and #Dates.PerAmount = #ClaimIDsWithTotalDays.PerAmount
  and #Dates.GrossWeeklyBenefit = #ClaimIDsWithTotalDays.GrossWeeklyBenefit
  and #Dates.OffsetsAndReductionsAmount = #ClaimIDsWithTotalDays.OffsetsAndReductionsAmount
  and isnull(#Dates.OriginalPerIdentityID,-1) = isnull(#ClaimIDsWithTotalDays.OriginalPerIdentityID,-1)


  update #Dates
  set TotalDays = DaysInIndexWeek
  where TotalDays is null

  create table #ClaimsWithAmounts
  (
	ClaimID		int,
	ClaimPaymentID int,
	WeekNumber int,
	Per			bit,
	OriginalPerIdentityID int,
	BeginDate  date,      
	EndDate   date,
	EarningCode varchar(20),
	OriginalOverPaymentAmount decimal(15,2),
	OriginalOffsetsAmount decimal(15,2),
	OriginalReductionsAmount decimal(15,2),
	OriginalPerAmount decimal(15,2),
	OriginalOffsetsAndReductionsAmount decimal(15,2),
	OriginalGrossWeeklyBenefit decimal(15,2),
	AllocatedOverPaymentAmount decimal(15,2),
	AllocatedOffsetsAmount decimal(15,2),
	AllocatedReductionsAmount decimal(15,2),
	AllocatedPerAmount decimal(15,2),
	AllocatedOffsetsAndReductionsAmount decimal(15,2),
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
	CLD.EarningCode,
	CLD.OverPaymentAmount,
	CLD.OffsetsAmount,
	CLD.ReductionsAmount,
	CLD.PerAmount,
	CLD.OffsetsAndReductionsAmount,
	CLD.GrossWeeklyBenefit,
	convert(decimal(15,2),CLD.OverPaymentAmount * DaysInIndexWeek / TotalDays),
	convert(decimal(15,2),CLD.OffsetsAmount * DaysInIndexWeek / TotalDays),
	convert(decimal(15,2),CLD.ReductionsAmount * DaysInIndexWeek / TotalDays),
	convert(decimal(15,2),CLD.PerAmount * DaysInIndexWeek / TotalDays),
	convert(decimal(15,2),CLD.OffsetsAndReductionsAmount * DaysInIndexWeek / TotalDays),
	convert(decimal(15,2),CLD.GrossWeeklyBenefit * DaysInIndexWeek / TotalDays)

  From DataIOClaimPayment CP                    
	Inner Join #Dates CLD    
		on CLD.ClaimID = CP.ClaimID    
			and CLD.ClaimPaymentID = CP.ClaimPaymentID        
 Where CP.mapJobID = @intJobID      
 AND CP.ServiceTypeCode in ('PYL')      
  And CP.ClaimPaymentAmount <> 0                  
  And Convert(VarChar(10),CP.ExtractDate,112) >= @dteBeginDate
  AND Convert(VarChar(10),CP.ExtractDate,112) <= @dteEndDate
  and TotalDays != 0

  create table #ClaimsTotalsWithAmounts
  (
	ClaimID		int,
	ClaimPaymentID int,
	Per bit,
	OriginalPerIdentityID int,
	OriginalOverPaymentAmount decimal(15,2),
	OriginalOffsetsAmount decimal(15,2),
	OriginalReductionsAmount decimal(15,2),
	OriginalPerAmount decimal(15,2),
	OriginalOffsetsAndReductionsAmount decimal(15,2),
	OriginalGrossWeeklyBenefit decimal(15,2),
	AllocatedOverPaymentAmount decimal(15,2),
	AllocatedOffsetsAmount decimal(15,2),
	AllocatedReductionsAmount decimal(15,2),
	AllocatedPerAmount decimal(15,2),
	AllocatedOffsetsAndReductionsAmount decimal(15,2),
	AllocatedGrossWeeklyBenefit decimal(15,2)
  )

    insert into #ClaimsTotalsWithAmounts
  select #ClaimsWithAmounts.ClaimID,
	#ClaimsWithAmounts.ClaimPaymentID,
	#ClaimsWithAmounts.Per,
	#ClaimsWithAmounts.OriginalPerIdentityID,
	OriginalOverPaymentAmount,
	OriginalOffsetsAmount,
	OriginalReductionsAmount,
	OriginalPerAmount,
	OriginalOffsetsAndReductionsAmount,
	OriginalGrossWeeklyBenefit,
	convert(decimal(15,2),sum(AllocatedOverPaymentAmount)) as AllocatedOverPaymentAmount,
	convert(decimal(15,2),sum(AllocatedOffsetsAmount)) as AllocatedOffsetsAmount,
	convert(decimal(15,2),sum(AllocatedReductionsAmount)) as AllocatedReductionsAmount,
	convert(decimal(15,2),sum(AllocatedPerAmount)) as AllocatedPerAmount,
	convert(decimal(15,2),sum(AllocatedOffsetsAndReductionsAmount)) as AllocatedOffsetsAndReductionsAmount,
	convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) as AllocatedGrossWeeklyBenefit
  from #ClaimsWithAmounts
  where exists (select *
				from #ClaimsWithWeek2 
				where #ClaimsWithAmounts.ClaimID = #ClaimsWithWeek2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsWithWeek2.ClaimPaymentID
					and #ClaimsWithAmounts.Per = #ClaimsWithWeek2.Per
					and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(#ClaimsWithWeek2.OriginalPerIdentityID,-1))
	
  group by #ClaimsWithAmounts.ClaimID,
	#ClaimsWithAmounts.ClaimPaymentID,
	#ClaimsWithAmounts.Per,
	#ClaimsWithAmounts.OriginalPerIdentityID,
	OriginalOverPaymentAmount,
	OriginalOffsetsAmount,
	OriginalReductionsAmount,
	OriginalPerAmount,
	OriginalOffsetsAndReductionsAmount,
	OriginalGrossWeeklyBenefit

  insert into #ClaimsTotalsWithAmounts
  select #ClaimsWithAmounts.ClaimID,
	#ClaimsWithAmounts.ClaimPaymentID,
	#ClaimsWithAmounts.Per,
	#ClaimsWithAmounts.OriginalPerIdentityID,
	convert(decimal(15,2),sum(OriginalOverPaymentAmount)),
	convert(decimal(15,2),sum(OriginalOffsetsAmount)),
	convert(decimal(15,2),sum(OriginalReductionsAmount)),
	convert(decimal(15,2),sum(OriginalPerAmount)),
	convert(decimal(15,2),sum(OriginalOffsetsAndReductionsAmount)),
	convert(decimal(15,2),sum(OriginalGrossWeeklyBenefit)),
	convert(decimal(15,2),sum(AllocatedOverPaymentAmount)) as AllocatedOverPaymentAmount,
	convert(decimal(15,2),sum(AllocatedOffsetsAmount)) as AllocatedOffsetsAmount,
	convert(decimal(15,2),sum(AllocatedReductionsAmount)) as AllocatedReductionsAmount,
	convert(decimal(15,2),sum(AllocatedPerAmount)) as AllocatedPerAmount,
	convert(decimal(15,2),sum(AllocatedOffsetsAndReductionsAmount)) as AllocatedOffsetsAndReductionsAmount,
	convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) as AllocatedGrossWeeklyBenefit
  from #ClaimsWithAmounts
  where not exists (select *
					from #ClaimsWithWeek2 
					where #ClaimsWithAmounts.ClaimID = #ClaimsWithWeek2.ClaimID
						and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsWithWeek2.ClaimPaymentID
						and #ClaimsWithAmounts.Per = #ClaimsWithWeek2.Per
						and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(#ClaimsWithWeek2.OriginalPerIdentityID,-1)
					)
	
  group by #ClaimsWithAmounts.ClaimID,
	#ClaimsWithAmounts.ClaimPaymentID,
	#ClaimsWithAmounts.Per,
	#ClaimsWithAmounts.OriginalPerIdentityID,
	OriginalOverPaymentAmount,
	OriginalOffsetsAmount,
	OriginalReductionsAmount,
	OriginalPerAmount,
	OriginalOffsetsAndReductionsAmount,
	OriginalGrossWeeklyBenefit



	update #ClaimsWithAmounts
	set AllocatedOverPaymentAmount = #ClaimsWithAmounts.AllocatedOverPaymentAmount 
			+ #ClaimsTotalsWithAmounts.OriginalOverPaymentAmount 
			- #ClaimsTotalsWithAmounts.AllocatedOverPaymentAmount
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.Per = #ClaimsTotalsWithAmounts.Per
	and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(#ClaimsTotalsWithAmounts.OriginalPerIdentityID,-1)
	and #ClaimsTotalsWithAmounts.OriginalOverPaymentAmount != #ClaimsTotalsWithAmounts.AllocatedOverPaymentAmount
	and WeekNumber = (select min(WeekNumber)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.Per = c2.Per
					and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(c2.OriginalPerIdentityID,-1)
					and #ClaimsWithAmounts.AllocatedOverPaymentAmount != 0)



	update #ClaimsWithAmounts
	set AllocatedOffsetsAmount = #ClaimsWithAmounts.AllocatedOffsetsAmount 
			+ #ClaimsTotalsWithAmounts.OriginalOffsetsAmount 
			- #ClaimsTotalsWithAmounts.AllocatedOffsetsAmount
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.Per = #ClaimsTotalsWithAmounts.Per
	and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(#ClaimsTotalsWithAmounts.OriginalPerIdentityID,-1)
	and #ClaimsTotalsWithAmounts.OriginalOffsetsAmount != #ClaimsTotalsWithAmounts.AllocatedOffsetsAmount
	and WeekNumber = (select min(WeekNumber)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.Per = c2.Per
					and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(c2.OriginalPerIdentityID,-1)
					and #ClaimsWithAmounts.AllocatedOffsetsAmount != 0)



	update #ClaimsWithAmounts
	set AllocatedReductionsAmount = #ClaimsWithAmounts.AllocatedReductionsAmount 
			+ #ClaimsTotalsWithAmounts.OriginalReductionsAmount 
			- #ClaimsTotalsWithAmounts.AllocatedReductionsAmount
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.Per = #ClaimsTotalsWithAmounts.Per
	and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(#ClaimsTotalsWithAmounts.OriginalPerIdentityID,-1)
	and #ClaimsTotalsWithAmounts.OriginalReductionsAmount != #ClaimsTotalsWithAmounts.AllocatedReductionsAmount
	and WeekNumber = (select min(WeekNumber)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.Per = c2.Per
					and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(c2.OriginalPerIdentityID,-1)
					and #ClaimsWithAmounts.AllocatedReductionsAmount != 0)



	update #ClaimsWithAmounts
	set AllocatedPerAmount = #ClaimsWithAmounts.AllocatedPerAmount 
			+ #ClaimsTotalsWithAmounts.OriginalPerAmount 
			- #ClaimsTotalsWithAmounts.AllocatedPerAmount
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
	set AllocatedOffsetsAndReductionsAmount = #ClaimsWithAmounts.AllocatedOffsetsAndReductionsAmount 
			+ #ClaimsTotalsWithAmounts.OriginalOffsetsAndReductionsAmount 
			- #ClaimsTotalsWithAmounts.AllocatedOffsetsAndReductionsAmount
	from #ClaimsTotalsWithAmounts
	where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID
	and #ClaimsWithAmounts.ClaimPaymentID = #ClaimsTotalsWithAmounts.ClaimPaymentID
	and #ClaimsWithAmounts.Per = #ClaimsTotalsWithAmounts.Per
	and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(#ClaimsTotalsWithAmounts.OriginalPerIdentityID,-1)
	and #ClaimsTotalsWithAmounts.OriginalOffsetsAndReductionsAmount != #ClaimsTotalsWithAmounts.AllocatedOffsetsAndReductionsAmount
	and WeekNumber = (select min(WeekNumber)
				from #ClaimsWithAmounts c2
				where #ClaimsWithAmounts.ClaimID = c2.ClaimID
					and #ClaimsWithAmounts.ClaimPaymentID = c2.ClaimPaymentID
					and #ClaimsWithAmounts.Per = c2.Per
					and isnull(#ClaimsWithAmounts.OriginalPerIdentityID,-1) = isnull(c2.OriginalPerIdentityID,-1)
					and #ClaimsWithAmounts.AllocatedOffsetsAndReductionsAmount != 0)

	update #ClaimsWithAmounts
	set AllocatedGrossWeeklyBenefit = #ClaimsWithAmounts.AllocatedGrossWeeklyBenefit 
			+ #ClaimsTotalsWithAmounts.OriginalGrossWeeklyBenefit 
			- #ClaimsTotalsWithAmounts.AllocatedGrossWeeklyBenefit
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

	--alter table #ClaimsWithAmounts add EarningCode varchar(50)


  create table #GroupedClaimsWithAmounts
  (
	GroupID int identity(1,1),
	ClaimID		int,
	ClaimPaymentID int,
	BeginDate  date,      
	EndDate   date,
	EarningCode varchar(20),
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
	EarningCode varchar(20),
	AllocatedAmount decimal(15,2),
	PartialBenefitPaymentIndicator varchar(255),
	ListOfIDs varchar(100)

  )

  
  insert into #GroupedClaimsWithAmounts
  select ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	EarningCode,
	convert(decimal(15,2),sum(AllocatedOffsetsAmount)) 
		+ convert(decimal(15,2),sum(AllocatedReductionsAmount)) 
		+ convert(decimal(15,2),sum(AllocatedGrossWeeklyBenefit)) 
  from #ClaimsWithAmounts
  group by ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	EarningCode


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
	outside.EarningCode,
	inside.AllocatedAmount + outside.AllocatedAmount,
	null as PartialBenefitPaymentIndicator,
	convert(varchar(10),inside.GroupID) + ',' + convert(varchar(10),outside.GroupID) + ','
  from #GroupedClaimsWithAmounts outside
	inner join #GroupedClaimsWithAmounts inside
		on outside.ClaimID = inside.ClaimID
			and outside.ClaimPaymentID = inside.ClaimPaymentID
			and outside.EarningCode = inside.EarningCode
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
						and inside.EarningCode = sumGrp.EarningCode
						and (inside.GroupID = sumGrp.OriginalInsideGroupID
							or inside.GroupID = sumGrp.OriginalOutsideGroupID
							or outside.GroupID = sumGrp.OriginalInsideGroupID
							or outside.GroupID = sumGrp.OriginalOutsideGroupID))

	select @RowsAffected = @@rowcount
end
  
	update #SummaryGroupedClaimsWithAmounts
	set AllocatedAmount = #SummaryGroupedClaimsWithAmounts.AllocatedAmount + inside.AllocatedAmount,
		ListOfIDs = ListOfIDs + convert(varchar(10),inside.GroupID) + ','
	from #GroupedClaimsWithAmounts outside
		inner join #GroupedClaimsWithAmounts inside
			on outside.ClaimID = inside.ClaimID
				and outside.ClaimPaymentID = inside.ClaimPaymentID
				and outside.EarningCode = inside.EarningCode
				and outside.BeginDate <= inside.BeginDate
				and outside.EndDate >= inside.EndDate
				and outside.GroupID != inside.GroupID
	where inside.AllocatedAmount + outside.AllocatedAmount != 0
	and inside.AllocatedAmount != 0
	and outside.AllocatedAmount != 0
	and #SummaryGroupedClaimsWithAmounts.ClaimID = inside.ClaimID
	and #SummaryGroupedClaimsWithAmounts.ClaimPaymentID = inside.ClaimPaymentID
	and #SummaryGroupedClaimsWithAmounts.EarningCode = inside.EarningCode
	and #SummaryGroupedClaimsWithAmounts.OriginalInsideGroupID != inside.GroupID
	and #SummaryGroupedClaimsWithAmounts.OriginalOutsideGroupID != inside.GroupID
	and (#SummaryGroupedClaimsWithAmounts.OriginalInsideGroupID = outside.GroupID
		or #SummaryGroupedClaimsWithAmounts.OriginalOutsideGroupID = outside.GroupID)


	update #SummaryGroupedClaimsWithAmounts
	set AllocatedAmount = #SummaryGroupedClaimsWithAmounts.AllocatedAmount + outside.AllocatedAmount,
		ListOfIDs = ListOfIDs + convert(varchar(10),outside.GroupID) + ','
	from #GroupedClaimsWithAmounts outside
		inner join #GroupedClaimsWithAmounts inside
			on outside.ClaimID = inside.ClaimID
				and outside.ClaimPaymentID = inside.ClaimPaymentID
				and outside.EarningCode = inside.EarningCode
				and outside.BeginDate <= inside.BeginDate
				and outside.EndDate >= inside.EndDate
				and outside.GroupID != inside.GroupID
	where inside.AllocatedAmount + outside.AllocatedAmount != 0
	and inside.AllocatedAmount != 0
	and outside.AllocatedAmount != 0
	and #SummaryGroupedClaimsWithAmounts.ClaimID = inside.ClaimID
	and #SummaryGroupedClaimsWithAmounts.ClaimPaymentID = inside.ClaimPaymentID
	and #SummaryGroupedClaimsWithAmounts.EarningCode = inside.EarningCode
	and #SummaryGroupedClaimsWithAmounts.OriginalInsideGroupID != outside.GroupID
	and #SummaryGroupedClaimsWithAmounts.OriginalOutsideGroupID != outside.GroupID
	and (#SummaryGroupedClaimsWithAmounts.OriginalInsideGroupID = inside.GroupID
		or #SummaryGroupedClaimsWithAmounts.OriginalOutsideGroupID = inside.GroupID)

	declare @CombinedIDs varchar(max)

	select @CombinedIDs = coalesce(@CombinedIDs + ',','') + ListOfIDs
	from #SummaryGroupedClaimsWithAmounts


	create table #Results
	(
		GroupID varchar(10)
	)

	declare @intLocation int
	while (charindex(',',@CombinedIDs,0) > 0)
	begin
		set @intLocation = charindex(',', @CombinedIDs, 0)
		insert into #Results
		select rtrim(ltrim(substring(@CombinedIDs, 0, @intlocation)))
		set @CombinedIDs = stuff(@CombinedIDs, 1, @intLocation, '')
	end

	insert into #Results
	select rtrim(ltrim(@CombinedIDs))

	delete
	from #Results
	where GroupID = ''


  insert into #SummaryGroupedClaimsWithAmounts
  select -1,
	-1,
	ClaimID,
	ClaimPaymentID,
	BeginDate,
	EndDate,
	EarningCode,
	AllocatedAmount,
	null as PartialBenefitPaymentIndicator,
	null as ListOfIDs 
  from #GroupedClaimsWithAmounts
  where not exists (select *
			from #Results
			where #GroupedClaimsWithAmounts.GroupID = convert(int,#Results.GroupID))
  and AllocatedAmount != 0

  update #SummaryGroupedClaimsWithAmounts
  set EarningCode = replace(EarningCode,'~NEG~','')


  create table #CheckDetails
  (
	CheckID int identity(1,1),
	ClaimID int,
	ClaimPaymentID int,
	DateID	int,
	SummaryID int,
	BeginDate datetime,
	EndDate datetime,
	EarningCode varchar(20),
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
	EarningCode varchar(20),
	AllocatedAmount decimal(15,2)
  )


  insert into #CheckDetails
  select distinct sum1.ClaimID,
	sum1.ClaimPaymentID,
	DateID,
	sum1.SummaryID,
	sum1.BeginDate,
	sum1.EndDate,
	sum1.EarningCode,
	sum1.AllocatedAmount
  from #SummaryGroupedClaimsWithAmounts sum1
	inner join #SummaryGroupedClaimsWithAmounts sum2
		on sum1.ClaimID = sum2.ClaimID
			and sum1.ClaimPaymentID = sum2.ClaimPaymentID
			and sum1.SummaryID != sum2.SummaryID
			and ((sum1.AllocatedAmount > 0 and sum2.AllocatedAmount > 0)
				or (sum1.AllocatedAmount < 0 and sum2.AllocatedAmount < 0))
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
		EarningCode,
		convert(decimal(15,2),sum(AllocatedAmount))
	from #CheckDetails
	group by ClaimID,
		ClaimPaymentID,
		DateID,
		EarningCode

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
		EarningCode,
		AllocatedAmount,
		null as PartialBenefitPaymentIndicator,
	null as ListOfIDs
	from #CheckSummary

update #SummaryGroupedClaimsWithAmounts
set PartialBenefitPaymentIndicator = #tmpCLD.PartialBenefitPaymentIndicator
from #tmpCLD
where #SummaryGroupedClaimsWithAmounts.ClaimID = #tmpCLD.ClaimID
and #SummaryGroupedClaimsWithAmounts.ClaimPaymentID = #tmpCLD.ClaimPaymentID	
and GrossWeeklyBenefit != 0
        
                        
/******************************************************************                        
Header Record Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Header Record Mapping'                         
                        
Select @key = 'H'                        
                        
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
 'H',                -- RecordType                      
 CONVERT(varchar(10), @runDate, 126),    -- Create Date                      
 CONVERT(varchar(10), @dteBeginDate, 126),   -- Reporting Begin Date                      
 CONVERT(varchar(10), @dteEndDate, 126)    -- Reporting End Date             
                        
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
 Field10,
 Field11,
 Field12)                        
      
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
 convert(varchar(10),GCWA.BeginDate,126) + '-' + convert(varchar(10),GCWA.EndDate,126),      -- KeyField3                   
 'D',               -- RecordType (field1)                      
 RTRIM(isnull(EID.EmployeeID,ICI.EmployeeID)) AS EEID,         -- EmployeeID (field2)          
 RTRIM(ME.NameLast),    -- Last Name (field3)                      
 RTRIM(ME.NameFirst),    -- First Name (field4)    
GCWA.EarningCode,            -- Earning Code (field5)    
 Convert( char(10),GCWA.BeginDate,126) AS BeginDate,    -- Begin Date (field6)          
 Convert(char(10),GCWA.EndDate,126) as EndDate,     -- End Date (field7)    
 Convert(varchar,GCWA.AllocatedAmount),		-- Dollar Amount (benefit and offset) (field8)
case
	when GCWA.EarningCode = 'USENI01'
		then WorkStateProvince
 end,		-- Work State (field9)
  case
	when PartialBenefitPaymentIndicator = 1
		then 'Y'
	else
		'N'
end,		-- Partial Benefit Payment Indicator (field10)
 C.ClaimID,		-- BAS Claim Number (field11)
 CP.ClaimPaymentAmount             -- Net Benefit amount for period (field12)          
      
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
  And EMP.TaxPayerID = C.SubscriberID               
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
 Left Join DataIOIndividualPlan IP          
  On IP.mapJobID = C.mapJobID          
  And IP.ClaimID = C.ClaimID                        
 Where CP.mapJobID = @intJobID          
 AND CP.ServiceTypeCode in ('PYL')          
  And CP.ClaimPaymentAmount <> 0                      
  And Convert(VarChar(10),CP.ExtractDate,112) >= @dteBeginDate
  AND Convert(VarChar(10),CP.ExtractDate,112) <= @dteEndDate
  
  ------- TEMPORARY -------------
  --And IA.PolicyId in ( '00136109')          
  --AND IA.PayGroupID = '003'              
    
          
/***********         
Remove 0 amount records  
***********/        
  
Update DI  
set mapErrorCode = 99  
From DataIOGenericBAS DI   
where convert(decimal,DI.Field8) = 0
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
Select @key = 'TR'                        
                        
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
 Field2)                        
Select Distinct                          
 @intJobID,     -- mapJobID                          
 @intJobRunLogID,           -- mapJobRunLogID                          
 0,       -- mapDirectionFlag                          
 @intSystemID,    -- mapSystemID                          
 @intClientID,    -- mapClientID                          
 'T',      -- mapRecordType                          
 NULL,      -- mapActionCode                          
 NULL,      -- mapErrorCode                          
 @key,      -- KeyField1                          
 @key,      -- KeyField2                          
 @key,      -- KeyField3                        
 'T',      -- RecordType              
 RIGHT('0000000000' + Convert(varchar,Count(*)),10)             -- File Count              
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
drop table #ClaimsWithWeek2
drop table #Results
    
       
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
