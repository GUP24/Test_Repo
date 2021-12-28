Create Procedure stage.sp_TCS_JobLogic_Norton_P01_Payroll_v2
	(
		@intClientID    as int,
		@intJobID      as int,
		@intSystemID  as int,
		@intJobRunLogID  as int,
		@intTestMode    as int,
		@intAuditMode    as int,
		@intTrackChanges as int)      

As Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for the Norton P01

Inputs  :	@intClientID
			@intJobID
			@intSystemID
			@intJobRunLogID
			@intTestMode
			@intAuditMode
			@intTrackChanges
Returns :	None

Authors :	Sean Macklin	20-Oct-2013

History :

Notes :
*******************************************************************/
Declare @varMessage VarChar(255)
Declare @varSPName VarChar(50)

Declare @varStoredProc VarChar(200)
Declare @varLogMsg  VarChar(500)
Declare @nDetailRecordCount Int
Declare @vcRegValue VarChar(255)

Declare @dtePayrollBeginDate DateTime
Declare @dtePayrollEndDate DateTime
Declare @dteRunDate DateTime 
declare @FullyInsuredPolicyID varchar(255)
declare @FullyInsuredStartDate datetime
Declare @intArchiveLoadLogID int    

/*    
	Declare @intClientID  int    
	Declare @intJobID   int    
	Declare @intJobRunLogID  int    
	Declare @intTestMode  int    
	Declare @intAuditMode  int    
	Declare @intTrackChanges int    
	   
	Set  @intClientID  = 22056
	Set  @intJobID    = 3155
	Set  @intJobRunLogID  = -1
	Set  @intTestMode   = 1
	Set  @intAuditMode  = 0
	Set  @intTrackChanges = 0
*/    

Begin Try

Set @varStoredProc = OBJECT_NAME(@@PROCID)   

/******************************************************************
Set Run Date
*******************************************************************/
Set @varLogMsg = 'Set Run Date'

Exec sp_mapGetDBRegValue @intClientID,
						@intJobID,
						'JobRunDate',
						@vcRegValue Output

If (@vcRegValue is Null or IsDate(@vcRegValue) = 0)
Begin
	Set @dteRunDate = Cast (Convert (VarChar,getdate(),112) As DateTime)
End
Else
Begin
	Set @dteRunDate = Cast (@vcRegValue As DateTime)                   
End

Select	@dtePayrollBeginDate = dateadd (Day, -15, @dteRunDate),
		@dtePayrollEndDate = dateadd (Day, -2, @dteRunDate) + '23:59:59'

if Cast (@dteRunDate As Date) = '2019-12-22'
Begin
	Select	@dtePayrollBeginDate = '2019-12-08 00:00:00.000',
			@dtePayrollEndDate = '2019-12-21 23:59:59.000'
End

Set @vcRegValue = Null

Select @varLogMsg= @varLogMsg + ' ' + Convert (VarChar,@dtePayrollBeginDate, 120) + ' - ' + Convert (VarChar,@dtePayrollEndDate, 120)

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                             

/******************************************************************            
  Set FullyInsuredPolicyID 
*******************************************************************/            
SET @varLogMsg = 'Set FullyInsuredPolicyID'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'FullyInsuredPolicyID', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL)
BEGIN            
 SET @FullyInsuredPolicyID = '00000000'          
END            
ELSE            
BEGIN            
 SET @FullyInsuredPolicyID = @vcRegValue
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + @FullyInsuredPolicyID
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            

/******************************************************************
Set Fully Insured Start Date
*******************************************************************/
Set @varLogMsg = 'Set Fully Insured Start Date'

Exec sp_mapGetDBRegValue @intClientID,
						@intJobID,
						'FullyInsuredDisabilityStartDate',
						@vcRegValue Output

If (@vcRegValue is Null or IsDate(@vcRegValue) = 0)
Begin
	Set @FullyInsuredStartDate = '20190101'
End
Else
Begin
	Set @FullyInsuredStartDate = Cast (@vcRegValue As DateTime)                   
End

Set @vcRegValue = Null

Select @varLogMsg= @varLogMsg + ' ' + Convert (VarChar,@FullyInsuredStartDate, 120) 

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                             
            
	  
DECLARE @AttributeIDsXML AS XML    
    
SET @AttributeIDsXML = CAST('<root><x>' + REPLACE(@FullyInsuredPolicyID,',','</x><x>') + '</x></root>' AS XML) ;    
    
create table #FullyInsuredPolicyIDs    
( PlanID  varchar(20) )    
    
insert into #FullyInsuredPolicyIDs    
SELECT root.x.value('.', 'varchar(20)') AS PlanID    
FROM @AttributeIDsXML.nodes('(/root/x)') as root(x)    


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


DELETE 
FROM ArchiveDataIOGeneric
WHERE mapJobId=@intJobID 
AND mapDirectionFlag=0

INSERT INTO ArchiveDataIOGeneric 
SELECT * 
FROM ArchiveDataIOGenericHistory 
WHERE mapJobId=@intJobID 
AND mapDirectionFlag=0 
and maparchivebeginlogid <= @intArchiveLoadLogID
and maparchiveendlogid >= @intArchiveLoadLogID



/******************************************************************    
  Header Record Mapping    
*******************************************************************/    
Set @varLogMsg = 'Header Record Mapping'     
  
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
	@intJobID,											-- mapJobID
	@intJobRunLogID,									-- mapJobRunLogID
	0,													-- mapDirectionFlag
	@intSystemID,										-- mapSystemID
	@intClientID,										-- mapClientID
	'H',												-- mapRecordType
	Null,												-- mapActionCode
	Null,												-- mapErrorCode
	'H',												-- KeyField1
	'H',												-- KeyField2
	'H',												-- KeyField3
	'H',												-- RecordType
	Convert (VarChar(8),@dteRunDate, 112),				-- Create Date
	Convert (VarChar(8),@dtePayrollBeginDate, 112),		-- Reporting Begin Date
	Convert (VarChar(8),@dtePayrollEndDate , 112)		-- Reporting End Date

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
  

  create table #Pass1
(
	ClaimID							int,
	NonPayablePeriodBeginDate		datetime,
	NonPayablePeriodEndDate			datetime,
	NonPayablePeriodPayrollBeginDate	datetime,
	NonPayablePeriodPayrollEndDate	datetime,
	NonPayablePeriodEarlierBeginDate	datetime,
	NonPayablePeriodEarlierEndDate		datetime,
	ClaimPaymentAmount				decimal(15,2),
	PaymentPeriodBeginDate			datetime,
	PaymentPeriodEndDate			datetime,
	DisabilityCertifyEndDate		datetime
)

create table #Pass1WithSPE
(
	ClaimID							int,
	NonPayablePeriodBeginDate		datetime,
	NonPayablePeriodEndDate			datetime,
	NonPayablePeriodPayrollBeginDate	datetime,
	NonPayablePeriodPayrollEndDate	datetime,
	NonPayablePeriodEarlierBeginDate	datetime,
	NonPayablePeriodEarlierEndDate		datetime,
	ClaimPaymentAmount				decimal(15,2),
	PaymentPeriodBeginDate			datetime,
	PaymentPeriodEndDate			datetime,
	DisabilityCertifyEndDate		datetime
)

create table #NonPayableDetails
(
	ClaimID							int,
	NonPayablePeriodBeginDate		datetime,
	NonPayablePeriodEndDate			datetime,
	NonPayablePeriodPayrollBeginDate	datetime,
	NonPayablePeriodPayrollEndDate	datetime,
	NonPayablePeriodEarlierBeginDate	datetime,
	NonPayablePeriodEarlierEndDate		datetime,
	NonPayableDays					int,
	NonPayableDaysAfterPeriodEndDate					int,
	NonPayableDaysEarlier					int
)

create table #NonPayableDetailsWithSPE
(
	ClaimID							int,
	NonPayablePeriodBeginDate		datetime,
	NonPayablePeriodEndDate			datetime,
	NonPayablePeriodPayrollBeginDate	datetime,
	NonPayablePeriodPayrollEndDate	datetime,
	NonPayablePeriodEarlierBeginDate	datetime,
	NonPayablePeriodEarlierEndDate		datetime,
	NonPayableDays					int,
	NonPayableDaysAfterPeriodEndDate					int,
	NonPayableDaysEarlier					int
)

create table #NonPayableSummary
(
	ClaimID							int,
	NonPayableDays					int,
	NonPayableDaysAfterPeriodEndDate					int,
	NonPayableDaysEarlier			int
)

create table #NonPayableSummaryWithSPE
(
	ClaimID							int,
	NonPayableDays					int,
	NonPayableDaysAfterPeriodEndDate					int,
	NonPayableDaysEarlier			int
)

create table #PayableSummary
(
	ClaimID							int,
	ClaimPaymentAmount				decimal(15,2),
	PaymentPeriodBeginDate			datetime,
	PaymentPeriodEndDate			datetime,
	PayableDays						int,
	DisabilityCertifyEndDate		datetime,
	EarlierOfPayrollEndDateOrCertDate	datetime
)

create table #PayableSummaryWithSPE
(
	ClaimID							int,
	ClaimPaymentAmount				decimal(15,2),
	PaymentPeriodBeginDate			datetime,
	PaymentPeriodEndDate			datetime,
	PayableDays						int,
	DisabilityCertifyEndDate		datetime,
	EarlierOfPayrollEndDateOrCertDate	datetime
)

create table #PayableAndNonPayableSummary
(
	ClaimID							int,
	NonPayableDays					int,
	NonPayableDaysAfterPeriodEndDate int,
	NonPayableDaysEarlier					int,
	ClaimPaymentAmount				decimal(15,2),
	PaymentPeriodBeginDate			datetime,
	PaymentPeriodEndDate			datetime,
	PayableDays						int,
	PayablePerDay					decimal(15,2),
	DisabilityCertifyEndDate		datetime,
	EarlierOfPayrollEndDateOrCertDate datetime,
	AdditionalBeginDate				datetime,
	AdditionalEndDate				datetime,
	EarlierBeginDate				datetime,
	EarlierEndDate					datetime
)

create table #PayableAndNonPayableFinalPass1
(
	ClaimID							int,
	ClaimPaymentAmount				decimal(15,2),
	PaymentPeriodBeginDate			datetime,
	PaymentPeriodEndDate			datetime,
	DisabilityCertifyEndDate		datetime,
	EarlierOfPayrollEndDateOrCertDate datetime,
	AdditionalBeginDate				datetime,
	AdditionalEndDate				datetime
)

create table #PayableAndNonPayableFinalPass2
(
	ClaimID							int,
	ClaimPaymentAmount				decimal(15,2),
	PaymentPeriodBeginDate			datetime,
	PaymentPeriodEndDate			datetime,
	DisabilityCertifyEndDate		datetime,
	EarlierOfPayrollEndDateOrCertDate datetime,
	AdditionalBeginDate				datetime,
	AdditionalEndDate				datetime

)

create table #PayableAndNonPayableSummaryWithSPE
(
	ClaimID							int,
	NonPayableDays					int,
	NonPayableDaysAfterPeriodEndDate int,
	NonPayableDaysEarlier					int,
	ClaimPaymentAmount				decimal(15,2),
	PaymentPeriodBeginDate			datetime,
	PaymentPeriodEndDate			datetime,
	PayableDays						int,
	PayablePerDay					decimal(15,2),
	DisabilityCertifyEndDate		datetime,
	EarlierOfPayrollEndDateOrCertDate datetime,
	AdditionalBeginDate				datetime,
	AdditionalEndDate				datetime,
	EarlierBeginDate				datetime,
	EarlierEndDate					datetime
)

create table #PayableAndNonPayableSummaryPass2
(
	ClaimID							int,
	NonPayableDays					int,
	NonPayableDaysAfterPeriodEndDate int,
	NonPayableDaysEarlier					int,
	ClaimPaymentAmount				decimal(15,2),
	PaymentPeriodBeginDate			datetime,
	PaymentPeriodEndDate			datetime,
	PayableDays						int,
	PayablePerDay					decimal(15,2),
	DisabilityCertifyEndDate		datetime,
	EarlierOfPayrollEndDateOrCertDate datetime,
	AdditionalBeginDate				datetime,
	AdditionalEndDate				datetime,
	AdditionalDays					int,
	EarlierBeginDate				datetime,
	EarlierendDate					datetime,
	EarlierDays						int
)

create table #PayableAndNonPayableSummaryPass3
(
	ClaimID							int,
	NonPayableDays					int,
	NonPayableDaysAfterPeriodEndDate int,
	NonPayableDaysEarlier					int,
	ClaimPaymentAmount				decimal(15,2),
	PaymentPeriodBeginDate			datetime,
	PaymentPeriodEndDate			datetime,
	PayableDays						int,
	PayablePerDay					decimal(15,2),
	DisabilityCertifyEndDate		datetime,
	EarlierOfPayrollEndDateOrCertDate datetime,
	AdditionalBeginDate				datetime,
	AdditionalEndDate				datetime,
	AdditionalDays					int,
	AdditionalAmount				decimal(15,2),
	EarlierBeginDate				datetime,
	EarlierEndDate					datetime,
	EarlierDays						int,
	EarlierAmount					decimal(15,2)
)

create table #PayableAndNonPayableSummaryPass4
(
	ClaimID							int,
	NonPayableDays					int,
	NonPayableDaysAfterPeriodEndDate int,
	ClaimPaymentAmount				decimal(15,2),
	PaymentPeriodBeginDate			datetime,
	PaymentPeriodEndDate			datetime,
	PayableDays						int,
	PayablePerDay					decimal(15,2),
	DisabilityCertifyEndDate		datetime,
	EarlierOfPayrollEndDateOrCertDate datetime,
	AdditionalBeginDate				datetime,
	AdditionalEndDate				datetime,
	AdditionalDays					int,
	AdditionalAmount				decimal(15,2),
	EarlierBeginDate				datetime,
	EarlierEndDate					datetime,
	EarlierDays						int,
	EarlierAmount					decimal(15,2),
	UpdatedBeginDate				datetime,
	UpdatedEndDate					datetime,
	UpdatedAmount					decimal(15,2)
)


insert into #Pass1
Select 
	CP.ClaimId,
  CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') 
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and CP.PaymentPeriodEndDate >= CPD.EndDate  
			THEN  CPD.BeginDate       
  end as       NonPayablePeriodBeginDate ,
  CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') 
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and CP.PaymentPeriodEndDate >= CPD.EndDate  
			THEN  CPD.EndDate       
  end as       NonPayablePeriodEndDate ,
  CASE --NonPayablePeriodPayrollBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') 
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and @dtePayrollEndDate >= CPD.EndDate  
		and CPD.BeginDate <= @dtePayrollEndDate
		and CPD.BeginDate > CP.PaymentPeriodEndDate
			THEN  CPD.BeginDate       
  end as       NonPayablePeriodPayrollBeginDate ,
  CASE --NonPayablePeriodPayrollEndDate
 WHEN COMPRef.ComponentCode in ('NPP') 
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and @dtePayrollEndDate >= CPD.EndDate  
		and CPD.BeginDate <= @dtePayrollEndDate
		and CPD.BeginDate > CP.PaymentPeriodEndDate
			THEN  CPD.EndDate       
  end as       NonPayablePeriodPayrollEndDate ,

  CASE --NonPayablePeriodEarlierBeginDate
 WHEN COMPRef.ComponentCode in ('NPP')		
			
		and CP.PaymentPeriodBeginDate < @dtePayrollBeginDate
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and CPD.BeginDate < @dtePayrollBeginDate
			then case
					when CP.PaymentPeriodBeginDate >= CPD.BeginDate
						then CP.PaymentPeriodBeginDate
					else
						CPD.BeginDate
				end
  end as       NonPayablePeriodEarlierBeginDate ,
  CASE --NonPayablePeriodEarlierEndDate
 WHEN COMPRef.ComponentCode in ('NPP') 
		and CP.PaymentPeriodBeginDate < @dtePayrollBeginDate
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and CPD.BeginDate < @dtePayrollBeginDate
			then case
					when CPD.EndDate <= dateadd(dd,-1,@dtePayrollBeginDate)
						then CPD.EndDate
					else
						dateadd(dd,-1,@dtePayrollBeginDate)
				end
  end as       NonPayablePeriodEarlierEndDate ,

	convert(decimal(15,2),CPD.ComponentAmount) As ClaimPaymentAmount,
	Convert (VarChar(8), CP.PaymentPeriodBeginDate, 112) As PaymentPeriodBeginDate,
	Convert (VarChar(8), CP.PaymentPeriodEndDate, 112) As PaymentPeriodEndDate,
	CI.DisabilityCertifyEndDate
From DataIOClaimPayment CP
 INNER JOIN  DataIOClaimPaymentDetail CPD                      
  ON  CPD.ClaimID = CP.ClaimID  
	AND CPD.mapJobID = CP.mapJobID     
	and CPD.ClaimPaymentID = CP.ClaimPaymentID                    
	and CPD.ComponentAmount is not null
	and CPD.ComponentCode not in ( 'OVPR')
Inner Join DataIOClaimantInfo CI    
	On	CP.ClaimID = CI.ClaimID
	And	CP.mapJobID = CI.mapJobID
	And	CP.mapDirectionFlag = CI.mapDirectionFlag    
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM')
			and cps.PaymentStatusRecordCreateTimestamp = (select max(cps2.PaymentStatusRecordCreateTimestamp)
															from DataIOClaimPaymentStatus cps2
															where cps.claimid = cps2.claimid
																and cps.mapjobid = cps2.mapjobid
																and cps.claimpaymentid = cps2.claimpaymentid
																and cps2.PaymentStatusRecordCreateTimestamp < @dteRunDate
																and cps2.claimpaymentstatuscode not in ('SCOM','FCOM'))
Where
		CP.mapJobID = @intJobID
	And	CP.ExtractDate BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate
	and @dteRunDate between CP.BeginRowDate and CP.EndRowDate
	And	CP.mapErrorCode Is Null
	And CP.PaymentTypeCode	<> 'RIS'
	And CP.PaymentTypeCode In ('RGR')

 insert into #Pass1WithSPE
Select 
	CP.ClaimId,
  CASE --NonPayablePeriodBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') 
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and CP.PaymentPeriodEndDate >= CPD.EndDate  
			THEN  CPD.BeginDate       
  end as       NonPayablePeriodBeginDate ,
  CASE --NonPayablePeriodEndDate
 WHEN COMPRef.ComponentCode in ('NPP') 
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and CP.PaymentPeriodEndDate >= CPD.EndDate  
			THEN  CPD.EndDate       
  end as       NonPayablePeriodEndDate ,
  CASE --NonPayablePeriodPayrollBeginDate
 WHEN COMPRef.ComponentCode in ('NPP') 
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and @dtePayrollEndDate >= CPD.EndDate  
		and CPD.BeginDate <= @dtePayrollEndDate
		and CPD.BeginDate > CP.PaymentPeriodEndDate
			THEN  CPD.BeginDate       
  end as       NonPayablePeriodPayrollBeginDate ,
  CASE --NonPayablePeriodPayrollEndDate
 WHEN COMPRef.ComponentCode in ('NPP') 
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and @dtePayrollEndDate >= CPD.EndDate  
		and CPD.BeginDate <= @dtePayrollEndDate
		and CPD.BeginDate > CP.PaymentPeriodEndDate
			THEN  CPD.EndDate       
  end as       NonPayablePeriodPayrollEndDate ,

  CASE --NonPayablePeriodEarlierBeginDate
 WHEN COMPRef.ComponentCode in ('NPP')		
			
		and CP.PaymentPeriodBeginDate < @dtePayrollBeginDate
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and CPD.BeginDate < @dtePayrollBeginDate
			then case
					when CP.PaymentPeriodBeginDate >= CPD.BeginDate
						then CP.PaymentPeriodBeginDate
					else
						CPD.BeginDate
				end
  end as       NonPayablePeriodEarlierBeginDate ,
  CASE --NonPayablePeriodEarlierEndDate
 WHEN COMPRef.ComponentCode in ('NPP') 
		and CP.PaymentPeriodBeginDate < @dtePayrollBeginDate
		AND CP.PaymentPeriodBeginDate <= CPD.BeginDate 
		and CPD.BeginDate < @dtePayrollBeginDate
			then case
					when CPD.EndDate <= dateadd(dd,-1,@dtePayrollBeginDate)
						then CPD.EndDate
					else
						dateadd(dd,-1,@dtePayrollBeginDate)
				end
  end as       NonPayablePeriodEarlierEndDate ,

	convert(decimal(15,2),CPD.ComponentAmount) As ClaimPaymentAmount,
	Convert (VarChar(8), CP.PaymentPeriodBeginDate, 112) As PaymentPeriodBeginDate,
	Convert (VarChar(8), CP.PaymentPeriodEndDate, 112) As PaymentPeriodEndDate,
	CI.DisabilityCertifyEndDate
From DataIOClaimPayment CP
 INNER JOIN  DataIOClaimPaymentDetail CPD                      
  ON  CPD.ClaimID = CP.ClaimID  
	AND CPD.mapJobID = CP.mapJobID     
	and CPD.ClaimPaymentID = CP.ClaimPaymentID                    
	and CPD.ComponentAmount is not null
	and CPD.ComponentCode not in ( 'OVPR')
Inner Join DataIOClaimantInfo CI    
	On	CP.ClaimID = CI.ClaimID
	And	CP.mapJobID = CI.mapJobID
	And	CP.mapDirectionFlag = CI.mapDirectionFlag    
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM','RCOM')
			and cps.PaymentStatusRecordCreateTimestamp = (select max(cps2.PaymentStatusRecordCreateTimestamp)
															from DataIOClaimPaymentStatus cps2
															where cps.claimid = cps2.claimid
																and cps.mapjobid = cps2.mapjobid
																and cps.claimpaymentid = cps2.claimpaymentid
																and cps2.PaymentStatusRecordCreateTimestamp < @dteRunDate
																and cps2.claimpaymentstatuscode not in ('SCOM','FCOM'))
Where
		CP.mapJobID = @intJobID
	And	CP.ClaimPaymentRecordCreateTimeStamp BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate
	and @dteRunDate between CP.BeginRowDate and CP.EndRowDate
	And	CP.mapErrorCode Is Null
	And CP.PaymentTypeCode	<> 'RIS'
 And CP.PaymentTypeCode In ('SPE')

 insert into #NonPayableDetails
 select distinct ClaimID,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	NonPayablePeriodPayrollBeginDate,
	NonPayablePeriodPayrollEndDate,
	NonPayablePeriodEarlierBeginDate,
	NonPayablePeriodEarlierEndDate,
	case
		when NonPayablePeriodBeginDate is not null
			then datediff(dd,NonPayablePeriodBeginDate,NonPayablePeriodEndDate) + 1
		else
			0
	end,
	case
		when NonPayablePeriodPayrollBeginDate is not null
				then datediff(dd,NonPayablePeriodPayrollBeginDate,NonPayablePeriodPayrollEndDate) + 1
		else
			0
	end,
	case
		when NonPayablePeriodEarlierBeginDate is not null
			then datediff(dd,NonPayablePeriodEarlierBeginDate,NonPayablePeriodEarlierEndDate) + 1
		else
			0
	end
 from #Pass1

  insert into #NonPayableDetailsWithSPE
 select distinct ClaimID,
	NonPayablePeriodBeginDate,
	NonPayablePeriodEndDate,
	NonPayablePeriodPayrollBeginDate,
	NonPayablePeriodPayrollEndDate,
	NonPayablePeriodEarlierBeginDate,
	NonPayablePeriodEarlierEndDate,
	case
		when NonPayablePeriodBeginDate is not null
			then datediff(dd,NonPayablePeriodBeginDate,NonPayablePeriodEndDate) + 1
		else
			0
	end,
	case
		when NonPayablePeriodPayrollBeginDate is not null
				then datediff(dd,NonPayablePeriodPayrollBeginDate,NonPayablePeriodPayrollEndDate) + 1
		else
			0
	end,
	case
		when NonPayablePeriodEarlierBeginDate is not null
			then datediff(dd,NonPayablePeriodEarlierBeginDate,NonPayablePeriodEarlierEndDate) + 1
		else
			0
	end
 from #Pass1WithSPE

insert into #NonPayableSummary
select ClaimID,
	sum(NonPayableDays),
	sum(NonPayableDaysAfterPeriodEndDate),
	sum(NonPayableDaysEarlier)
from #NonPayableDetails
group by ClaimID

insert into #NonPayableSummaryWithSPE
select ClaimID,
	sum(NonPayableDays),
	sum(NonPayableDaysAfterPeriodEndDate),
	sum(NonPayableDaysEarlier)
from #NonPayableDetailsWithSPE
group by ClaimID

 insert into #PayableSummary
 select ClaimID,
	sum(ClaimPaymentAmount),
	min(PaymentPeriodBeginDate),
	max(PaymentPeriodEndDate),
	datediff(dd,min(PaymentPeriodBeginDate),max(PaymentPeriodEndDate)) + 1,
	DisabilityCertifyEndDate,
	case
		when @dtePayrollEndDate <= DisabilityCertifyEndDate
			then @dtePayrollEndDate
		else
			DisabilityCertifyEndDate
	end
 from #Pass1
 group by ClaimID,
	DisabilityCertifyEndDate

 insert into #PayableSummaryWithSPE
 select ClaimID,
	sum(ClaimPaymentAmount),
	min(PaymentPeriodBeginDate),
	max(PaymentPeriodEndDate),
	datediff(dd,min(PaymentPeriodBeginDate),max(PaymentPeriodEndDate)) + 1,
	DisabilityCertifyEndDate,
	case
		when @dtePayrollEndDate <= DisabilityCertifyEndDate
			then @dtePayrollEndDate
		else
			DisabilityCertifyEndDate
	end
 from #Pass1WithSPE
 group by ClaimID,
	DisabilityCertifyEndDate

 insert into #PayableAndNonPayableSummary
 select #PayableSummary.ClaimID,
	#NonPayableSummary.NonPayableDays,
	#NonPayableSummary.NonPayableDaysAfterPeriodEndDate,
	#NonPayableSummary.NonPayableDaysEarlier,
	ClaimPaymentAmount,
	case
		when a.Field62 is not null
			then dateadd(dd,1,convert(datetime,a.Field62))
		else
			PaymentPeriodBeginDate
	end as PaymentPeriodBeginDate,
	PaymentPeriodEndDate,
	PayableDays,
	convert(decimal(15,2),ClaimPaymentAmount / convert(decimal(15,2),PayableDays - NonPayableDays)),
	DisabilityCertifyEndDate,
	EarlierOfPayrollEndDateOrCertDate,
	case
		when PaymentPeriodEndDate < EarlierOfPayrollEndDateOrCertDate
			then dateadd(dd,1,PaymentPeriodEndDate)
	end as AdditionalBeginDate,
	case
		when PaymentPeriodEndDate < EarlierOfPayrollEndDateOrCertDate
			then EarlierOfPayrollEndDateOrCertDate
	end as AdditionalEndDate,
	convert(datetime,a.Field61) as EarlierBeginDate,
	convert(datetime,a.Field62) as EarlierEndDate
	--case
	--	when PaymentPeriodBeginDate < @dtePayrollBeginDate
	--		then PaymentPeriodBeginDate
	--end as EarlierBeginDate,
	--case
	--	when PaymentPeriodBeginDate < @dtePayrollBeginDate
	--		then dateadd(dd,-1,@dtePayrollBeginDate)
	--end as EarlierEndDate
 from #PayableSummary
	left join #NonPayableSummary
		on #NonPayableSummary.ClaimID = #PayableSummary.ClaimID
	left join ArchiveDataIOGeneric a
		on a.mapjobID = @intJobID
			and a.mapRecordType = 'D'
			and a.Field61 is not null
			and #PayableSummary.ClaimID = convert(int,a.KeyField2)
			and a.Field61 is not null

 insert into #PayableAndNonPayableSummaryWithSPE
 select #PayableSummaryWithSPE.ClaimID,
	#NonPayableSummaryWithSPE.NonPayableDays,
	#NonPayableSummaryWithSPE.NonPayableDaysAfterPeriodEndDate,
	#NonPayableSummaryWithSPE.NonPayableDaysEarlier,
	ClaimPaymentAmount,
	case
		when a.Field62 is not null
			then dateadd(dd,1,convert(datetime,a.Field62))
		else
			PaymentPeriodBeginDate
	end as PaymentPeriodBeginDate,
	PaymentPeriodEndDate,
	PayableDays,
	convert(decimal(15,2),ClaimPaymentAmount / convert(decimal(15,2),PayableDays - NonPayableDays)),
	DisabilityCertifyEndDate,
	EarlierOfPayrollEndDateOrCertDate,
	case
		when PaymentPeriodEndDate < EarlierOfPayrollEndDateOrCertDate
			then dateadd(dd,1,PaymentPeriodEndDate)
	end as AdditionalBeginDate,
	case
		when PaymentPeriodEndDate < EarlierOfPayrollEndDateOrCertDate
			then EarlierOfPayrollEndDateOrCertDate
	end as AdditionalEndDate,
	convert(datetime,a.Field61) as EarlierBeginDate,
	convert(datetime,a.Field62) as EarlierEndDate
	--case
	--	when PaymentPeriodBeginDate < @dtePayrollBeginDate
	--		then PaymentPeriodBeginDate
	--end as EarlierBeginDate,
	--case
	--	when PaymentPeriodBeginDate < @dtePayrollBeginDate
	--		then dateadd(dd,-1,@dtePayrollBeginDate)
	--end as EarlierEndDate
 from #PayableSummaryWithSPE
	left join #NonPayableSummaryWithSPE
		on #NonPayableSummaryWithSPE.ClaimID = #PayableSummaryWithSPE.ClaimID
	left join ArchiveDataIOGeneric a
		on a.mapjobID = @intJobID
			and a.mapRecordType = 'D'
			and a.Field61 is not null
			and #PayableSummaryWithSPE.ClaimID = convert(int,a.KeyField2)
			and a.Field61 is not null

insert into #PayableAndNonPayableSummaryPass2
select ClaimID,
	NonPayableDays,
	NonPayableDaysAfterPeriodEndDate,
	NonPayableDaysEarlier,
	ClaimPaymentAmount,
	PaymentPeriodBeginDate,
	PaymentPeriodEndDate,
	PayableDays,
	PayablePerDay,
	DisabilityCertifyEndDate,
	EarlierOfPayrollEndDateOrCertDate,
	AdditionalBeginDate,
	AdditionalEndDate,
	case
		when AdditionalBeginDate is not null
			then datediff(dd,AdditionalBeginDate,AdditionalEndDate) + 1
		else
			0
	end,
	EarlierBeginDate,
	EarlierEndDate,
	case
		when EarlierBeginDate is not null
			then datediff(dd,EarlierBeginDate,EarlierEndDate) + 1
		else
			0
	end
from #PayableAndNonPayableSummary

insert into #PayableAndNonPayableSummaryPass3
select ClaimID,
	NonPayableDays,
	NonPayableDaysAfterPeriodEndDate,
	NonPayableDaysEarlier,
	ClaimPaymentAmount,
	PaymentPeriodBeginDate,
	PaymentPeriodEndDate,
	PayableDays,
	PayablePerDay,
	DisabilityCertifyEndDate,
	EarlierOfPayrollEndDateOrCertDate,
	AdditionalBeginDate,
	AdditionalEndDate,
	AdditionalDays,
	convert(decimal(15,2),AdditionalDays - NonPayableDaysAfterPeriodEndDate) * PayablePerDay,
	EarlierBeginDate,
	EarlierEndDate,
	EarlierDays,
	convert(decimal(15,2),EarlierDays - NonPayableDaysEarlier) * PayablePerDay
from #PayableAndNonPayableSummaryPass2

insert into #PayableAndNonPayableSummaryPass4
select ClaimID,
	NonPayableDays,
	NonPayableDaysAfterPeriodEndDate,
	ClaimPaymentAmount,
	PaymentPeriodBeginDate,
	PaymentPeriodEndDate,
	PayableDays,
	PayablePerDay,
	DisabilityCertifyEndDate,
	EarlierOfPayrollEndDateOrCertDate,
	AdditionalBeginDate,
	AdditionalEndDate,
	AdditionalDays,
	AdditionalAmount,
	EarlierBeginDate,
	EarlierEndDate,
	EarlierDays,
	EarlierAmount,
	PaymentPeriodBeginDate,
	case
		when EarlierOfPayrollEndDateOrCertDate > PaymentPeriodEndDate
			then EarlierOfPayrollEndDateOrCertDate
		else
			PaymentPeriodEndDate
	end,
	ClaimPaymentAmount + AdditionalAmount - EarlierAmount
from #PayableAndNonPayableSummaryPass3

insert into #PayableAndNonPayableFinalPass1
select ClaimID, 
	UpdatedAmount, 
	PaymentPeriodBeginDate,
	PaymentPeriodEndDate,
	DisabilityCertifyEndDate,
	EarlierOfPayrollEndDateOrCertDate,
	AdditionalBeginDate,
	AdditionalEndDate
from #PayableAndNonPayableSummaryPass4

insert into #PayableAndNonPayableFinalPass1
select ClaimID, 
	ClaimPaymentAmount, 
	PaymentPeriodBeginDate,
	PaymentPeriodEndDate,
	DisabilityCertifyEndDate,
	EarlierOfPayrollEndDateOrCertDate,
	null as AdditionalBeginDate,
	null as AdditionalEndDate
from #PayableAndNonPayableSummaryWithSPE

insert into #PayableAndNonPayableFinalPass2
select ClaimID,
	convert(decimal(15,2),sum(ClaimPaymentAmount)),
	convert(datetime,min(PaymentPeriodBeginDate)),
	convert(datetime,max(PaymentPeriodEndDate)),
	DisabilityCertifyEndDate,
	EarlierOfPayrollEndDateOrCertDate,
	convert(datetime,min(AdditionalBeginDate)),
	convert(datetime,max(AdditionalEndDate))
from #PayableAndNonPayableFinalPass1
group by ClaimID,
	DisabilityCertifyEndDate,
	EarlierOfPayrollEndDateOrCertDate


/******************************************************************    
  Detail Record Mapping    
*******************************************************************/    
     
Set @varLogMsg = 'Detail Record Mapping'     
    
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
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field61,
	Field62)
Select 
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'D',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode
	CL.MemberID,									-- KeyField1
	CL.ClaimID,										-- KeyField2
	CL.ClaimID,										-- KeyField3
	RTrim (IsNull (TCSInd.EmployeeID,ICI.EmployeeId)),		-- EMPLOYEE
	Convert (VarChar(8), DisabilityBeginDate, 112),	-- BEN-START-DATE
	case
		when fi.PlanID is not null
			then '075'
		else
		Case IP.EligibilityGroupLabelCode
			When '001' Then '065'
			When '002' Then '075'
			When '003' Then '100'
			When '004' Then '100'
		end
	End,											-- BEN-RATE
	final2.ClaimPaymentAmount,
	--sum(CP.ClaimPaymentAmount),							-- PYMT-GROSS-AMT
	convert(varchar(8),final2.PaymentPeriodBeginDate,112),
	Convert (VarChar(8),
	case
		when FI.PlanID is not null
			then case
					when EarlierOfPayrollEndDateOrCertDate > PaymentPeriodEndDate
						then EarlierOfPayrollEndDateOrCertDate
					else
						PaymentPeriodEndDate
				end
		else
			final2.PaymentPeriodEndDate
	end,112),
	--CP.PaymentPeriodBeginDate,						-- PYMT-FROM-DATE
	--CP.PaymentPeriodEndDate,						--PYMT-TO-DATE
	Convert (VarChar(8), DateAdd(Day,1,IsNull(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), 112),	-- BEN-EFFECT-DATE
	Convert (VarChar(8),@dtePayrollEndDate , 112),	-- EFFECT-DATE
	Right (MEM.SSN,4),								-- Last 4 of SSN
	convert(varchar(8),final2.AdditionalBeginDate,112),
	convert(varchar(8),final2.AdditionalEndDate,112)
From DataIOClaim CL
	INNER JOIN DataIOIndividualAgreement IA
		ON CL.ClaimID = IA.ClaimID
		AND CL.mapJobID = IA.mapJobID
Inner Join DataIOIndividualPlan IP
	On IP.ClaimID = CL.ClaimID
	And IP.mapJobID = CL.mapJobID
Inner Join DataIOClaimantInfo CI    
	On	CL.ClaimID = CI.ClaimID
	And	CL.mapJobID = CI.mapJobID
	And	CL.mapDirectionFlag = CI.mapDirectionFlag    
Inner Join DataIOMember MEM
	On	CL.MemberID = MEM.MemberID
	And	CL.mapJobID = MEM.mapJobID
	And	CL.mapDirectionFlag = MEM.mapDirectionFlag
Left Outer Join DataIOTCSDemo TCSInd   
	On	Replace (MEM.SSN,'-','') = TCSInd.EmployeeTaxPayerID   
	And CL.mapJobID = TCSInd.mapJobID
Inner Join DataIOInsuredClaimInfo ICI
	On ICI.mapJobId = CL.mapJobId
	And ICI.ClaimId = CL.ClaimId
	And	ICI.mapDirectionFlag = CL.mapDirectionFlag
Inner Join DataIOSTDClaimCoverage STD
	On	CL.ClaimID = STD.ClaimID
	And	STD.mapJobID = @intJobID 
Inner Join DataIOClaimStatus CS
	On	CS.ClaimID = CL.ClaimID
	And	CS.mapJobID = CL.mapJobId
	and CS.BeginRowDate <= @dtePayrollEndDate
	and CS.EndRowDate >= @dtePayrollEndDate
	--and CS.ExtractDate between @dtePayrollBeginDate and @dtePayrollEndDate	
	--and CS.ExtractDate = (select max(CS2.ExtractDate)
	--						from DataIOClaimStatus CS2
	--						where CS.ClaimID = CS2.ClaimID
	--						and CS.mapJobID = CS2.mapJobID
	--						and CS2.ExtractDate between @dtePayrollBeginDate and @dtePayrollEndDate)
inner join #PayableAndNonPayableFinalPass2 final2
	on CL.ClaimID = final2.ClaimID
left join #FullyInsuredPolicyIDs fi
	on fi.PlanID = IA.PolicyID               
Where	CL.mapJobID = @intJobID
	And	CL.mapErrorCode Is Null
	And final2.ClaimPaymentAmount > 0.04
	and ((fi.PlanID is not null and CI.DisabilityBeginDate >= @FullyInsuredStartDate)
		or fi.PlanID is null)
--group by	CL.MemberID,	
--	CL.ClaimID,				
--	CL.ClaimID,				
--	IsNull (TCSInd.EmployeeID,ICI.EmployeeId),		
--	DisabilityBeginDate,
--	fi.PlanID,	
--	IP.EligibilityGroupLabelCode,
--	pass4.PaymentPeriodBeginDate,	
--	pass4.PaymentPeriodEndDate,	
--	IsNull(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate),
--	MEM.SSN



	
Set @nDetailRecordCount=@@ROWCOUNT

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Trailer Record Mapping
*******************************************************************/
Set @varLogMsg = 'Trailer Record Mapping'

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
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'T',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode
	'T',											-- KeyField1
	'T',											-- KeyField2
	'T',											-- KeyField3
	'T',											-- RecordType
	REPLACE(STR(@nDetailRecordCount, 8), ' ', '0')	-- Number of Records

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     


/******************************************************************    
  Disclaimer Record Mapping    
*******************************************************************/    
     
Set @varLogMsg = 'Disclaimer Record Mapping'     
    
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
	Field4,
	Field5,
	Field6)
Select 
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'L',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode
	'L',									-- KeyField1
	'L',										-- KeyField2
	'L',										-- KeyField3
	'Disclaimer: ',								-- Field1
	'As of ' + convert(varchar(8),@dteRunDate,112) + ' a new payroll format is provided at the request of and for the convenience of Policy holder Norton Healthcare, Inc. ',								-- Field2
	'The dates for payroll periods have been changed to reflect the dates Unum has approved an individual''s claim for benefits. ',								-- Field3
	'The date on which the payroll file is furnished is prior to and includes a claim approval period in the future which corresponds with the policyholder''s payroll period. ',								-- Field4
	'If for any reason the claimant is no longer eligible for the future benefits, Unum and Policyholder shall notify each other immediately so corrections may be made to the benefit and payroll record. ',								-- Field5
	'By requesting and receiving the new payroll format, policyholder agrees that it will correct any over payments which occur because of the new payroll format.'								-- Field6

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     

drop table #Pass1
drop table #PayableSummary
drop table #PayableAndNonPayableSummary
drop table #NonPayableDetails
drop table #NonPayableSummary
drop table #PayableAndNonPayableSummaryPass2
drop table #PayableAndNonPayableSummaryPass3
drop table #PayableAndNonPayableSummaryPass4

drop table #Pass1WithSPE
drop table #NonPayableDetailsWithSPE
drop table #NonPayableSummaryWithSPE
drop table #PayableAndNonPayableSummaryWithSPE
drop table #PayableSummaryWithSPE
drop table #PayableAndNonPayableFinalPass1
drop table #PayableAndNonPayableFinalPass2



End Try

Begin Catch
	--Get the SP Name from the SysObjects Table
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as VarChar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as VarChar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	RAISERROR(@varMessage, 16, 1)

End Catch
End

go
dba.stagetodbo
go
