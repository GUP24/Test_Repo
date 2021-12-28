Create Procedure [Stage].[sp_JobLogic_MinuteClinic_ICR_FUTA_SUTA]
      (
       @intClientID    as int,
       @intJobID      as int,
       @intSystemID  as int,
       @intJobRunLogID  as int,
       @intTestMode    as int,
       @intAuditMode    as int,
       @intTrackChanges as int
      )

As Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for MinuteClinic_ICR_FUTA_SUTA
		  which is being insourced from OCI as part of the CLI project

Inputs  : ClientID, JobID, TestMode, AuditMode, TrackChanges

Returns : None

Authors : Patrick Killalea 08/August/2014

Notes:    QC #204965 - Modification to remove logic from restriction of claims
          requiring PolicyFICAMatchIndicatorCode != 'N'.  This was put in place on the CVS file
          as a reverse engineered solution and is not in the specification so per SME I will remove to get Minute Clinic
          policies to appear on the file.

          Fixed 2 code locations, QC #204965.1 and QC #204965.2

		  QC 206991 - LSH 12/21/16 - Added logic to get CustomJobBeginDate and CustomJobEndDate from job registry
		  if specified.
		  QC 206991 - JSP 12/28/2016 - Correct setting of CustomJobEndDate from Job Registry to resemble same logic as BeginDate.

*******************************************************************/

Declare @intError int
Declare @varMessage varchar(255)
Declare @varSPName varchar(50)
Declare @varStoredProc varchar(200)
Declare @varLogMsg  varchar(500)
Declare @varDWGroupID varchar(20)
Declare @key   varchar(30)
Declare @DetailRecords int
Declare @vcRegValue   varchar(255)

DECLARE @runDate DATETIME
declare @BasRunDate datetime
declare @LastBASRunDate datetime
DECLARE @dtePayrollBeginDate DATETIME
DECLARE @dtePayrollEndDate DATETIME
DECLARE @FICA DECIMAL (10,8)

SET @FICA = '0.0765'

 /*
  Declare @intClientID  int
  Declare @intJobID   int
  Declare @intJobRunLogID  int
  Declare @intTestMode  int
  Declare @intAuditMode  int
  Declare @intTrackChanges int
  Declare  @intSystemID   int
  Set  @intClientID  = 20033
  Set  @intJobID    = 4411
  Set  @intSystemID    = 1
  Set  @intJobRunLogID  = -1
  Set  @intTestMode   = 1
  Set  @intAuditMode  = 0
  Set  @intTrackChanges = 0
 */

Set @varStoredProc = object_name(@@PROCID)    


/******************************************************************
   Get Include by Policy/Division		TASK0455927
 *******************************************************************/
 Set  @varLogMsg = 'Include by Policy/Division'
 Set  @intJobRunLogID = @vcRegValue

 Select
	mapJobId,
	ClaimID,
	PolicyID,
	DivisionID,

	Case

		/************************************
		CVS FUTA-SUTA
		Policy	Product	Divisions to include
		************************************/
		when PolicyID = '00881236' AND DivisionID in (100,700,701,702,703,704,705) then 1
		when PolicyID = '00135037' then 1
		when PolicyID = '00135038' then 1
		when PolicyID = '00912658' AND DivisionID in (100,110,700, 701, 702,703,704,705, 710, 711, 712, 713, 714, 715) then 1
		when PolicyID = '00474218' then 1
		/************************************
		Policy	Product	Division not to include
		************************************/
		when PolicyID = '00135036'  then 1
		when PolicyID = '00135035'  then 1
		when PolicyID = '00427655'  then 1
		/************************************
		Minute Clinic policies
		Policy	Product	Divisions to include
		************************************/
		when PolicyID = '00299889' then 1
		when PolicyID = '00299890' then 1
		when PolicyID = '00600349' then 1
		when PolicyID = '00649246' then 1
		when PolicyID = '00682659' then 1
		/************************************
		Aetna policies
		Policy	Product	Divisions to include
		************************************/
		when PolicyID = '00660838' then 1
		when PolicyID = '00474219' then 1
		when PolicyID = '00660845' then 1
		Else 0
	end as Include_PolDiv

into #TmpPolicyDivision
from basIndividualAgreement
where mapJobId = @intJobID

CREATE NONCLUSTERED INDEX ix_TmpPolicyDivision_mapJobIDIncludePolDiv_ClaimID
ON #TmpPolicyDivision  ([mapJobId],[Include_PolDiv])
INCLUDE ([ClaimID])

CREATE NONCLUSTERED INDEX ix_TmpPolicyDivision_mapJobIDClaimIDInclude_PolDiv
ON #TmpPolicyDivision  ([mapJobId],[ClaimID],[Include_PolDiv])


 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
   Get JobRunLogID
 *******************************************************************/
Set  @varLogMsg = 'Get JobRunLogID'

Exec sp_mapGetDBRegValue
@intClientID,
@intJobID,
'CurrentJobRunLogID',
@vcRegValue OUTPUT

Set  @intJobRunLogID = @vcRegValue

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Set Run Date
*******************************************************************/
SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue
@intClientID,
@intJobID,
'JobRunDate',
@vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
      SET @runDate = GetDate()
END
ELSE
BEGIN
      SET @runDate = CONVERT(datetime, @vcRegValue)
END

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,dateadd(dd,-1,@runDate))))
select @dtePayrollBeginDate = DATEADD(mm,DATEDIFF(mm,0,DATEADD(mm,-1,@runDate)), 0)
select @dtePayrollEndDate = DATEADD(ms,-3,DATEADD(mm,DATEDIFF(mm,0,@runDate),0))
select @LastBASRunDate = DATEADD(mm,DATEDIFF(mm,0,@dtePayrollBeginDate), 0)
--select @LastBASRunDate = dateadd(hh,3,dateadd(ss,-1,@LastBASRunDate))

create table #ClaimPaymentsWithSSTXorMDTX
(
	ClaimID		int,
	ClaimPaymentID int,
	TaxContribution DECIMAL(18, 2)
)

insert into #ClaimPaymentsWithSSTXorMDTX
select distinct CP.ClaimID,
	CP.ClaimPaymentID,
	LTD.EmployeeAlterTaxContributionPercent
 From DataIOClaimPayment CP                    
	Inner Join DataIOClaim C                    
		On CP.ClaimID = C.ClaimID                    
			And CP.SubscriberID = C.SubscriberID                    
			And CP.mapJobID = C.mapJobID                 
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
			and CPD.ComponentCode IN ('SSTX','MDTX')
			and (year(CPD.EndDate) = year(@dtePayrollEndDate)
				or (year(CPD.EndDate) != year(@dtePayrollEndDate)
					and CPD.ComponentAmount < 0))
	INNER JOIN basComponentRefTable COMPRef                          
		ON CPD.ComponentCode = COMPRef.ComponentCode 
			AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not in ('FCOM', 'ESCH','SPND')
	inner join DataIOLTDClaimCoverage LTD
		on LTD.mapjobid = CP.mapJobID
			and LTD.claimID = cp.ClaimID     
	INNER JOIN  #TmpPolicyDivision PolDiv 
		On PolDiv.ClaimID =  CP.ClaimID  
			and PolDiv.mapJobID = CP.mapJobID 
			And PolDiv.Include_PolDiv = 1

 Where CP.mapJobID = @intJobID      
	--and cp.reissuecode != 'Y'
	And CPD.ComponentAmount <> 0                  
	and CPS.ExtractDate >= @LastBASRunDate
	and CPS.ExtractDate <= @BasRunDate
	and COMPRef.ComponentCode not in ( 'OVPR')

union

select distinct CP.ClaimID,
	CP.ClaimPaymentID,
	STD.EmployeeAlterTaxContributionPercent
 From DataIOClaimPayment CP                    
	Inner Join DataIOClaim C                    
		On CP.ClaimID = C.ClaimID                    
			And CP.SubscriberID = C.SubscriberID                    
			And CP.mapJobID = C.mapJobID                 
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
			and CPD.ComponentCode IN ('SSTX','MDTX')
			and (year(CPD.EndDate) = year(@dtePayrollEndDate)
				or (year(CPD.EndDate) != year(@dtePayrollEndDate)
					and CPD.ComponentAmount < 0))
	INNER JOIN basComponentRefTable COMPRef                          
		ON CPD.ComponentCode = COMPRef.ComponentCode 
			AND CPD.mapJobID = COMPRef .mapJobID                       
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not in ('FCOM', 'ESCH','SPND')
	inner join DataIOSTDClaimCoverage STD
		on STD.mapjobid = CP.mapJobID
			and STD.claimID = cp.ClaimID     
	INNER JOIN  #TmpPolicyDivision PolDiv 
		On PolDiv.ClaimID =  CP.ClaimID  
			and PolDiv.mapJobID = CP.mapJobID 
			And PolDiv.Include_PolDiv = 1

 Where CP.mapJobID = @intJobID      
	--and cp.reissuecode != 'Y'
	And CPD.ComponentAmount <> 0                  
	and CPS.ExtractDate >= @LastBASRunDate
	and CPS.ExtractDate <= @BasRunDate
	and COMPRef.ComponentCode not in ( 'OVPR')

CREATE TABLE #PayAmounts
(
ClaimPaymentDetailID bigint,
ClaimID Varchar(10),
ClaimPaymentID Varchar(10),
BenefitAmount DECIMAL(18, 2),
SSMD DECIMAL(18, 2),
TaxContribution DECIMAL(18, 2),
PaymentDate datetime
)


INSERT INTO #PayAmounts
SELECT distinct CPD.mapRecordID,
CPD.ClaimID, 
CPD.ClaimPaymentID,

CASE   --Benefit Amount
	WHEN COMPRef.ComponentCode != 'Ovpr'
		AND (
		COMPRef.BasicBenefitIndicatorCode = 'Y'
		OR COMPRef.ComponentCode IN ('Bb','Pbb','Rbb','Rhbbb','Mpbb','Stdsib')
		OR COMPRef.ComponentCategoryCode IN ('Off','Red','Add','Ben','Min')
		)
	THEN CPD.ComponentAmount *
		CASE
			WHEN CPS.ClaimPaymentStatusCode IN ('Rcom','Ris','Scom') 
				THEN -1 
			ELSE 1
		END
	else
		0
END,
CASE   --SSMD
	WHEN COMPRef.ComponentCode IN ('Sstx','Mdtx')
	THEN CPD.ComponentAmount *
		CASE
			WHEN CPS.ClaimPaymentStatusCode IN ('Rcom','Ris','Scom') 
				THEN -1 
			ELSE 1
		END
	ELSE 
		0
END,
CPSSTX.TaxContribution,
CP.ExtractDate
FROM DataIOClaimPayment CP
inner join DataIOClaimPaymentDetail CPD
		ON CP.SubscriberID = CPD.SubscriberID                  
			AND CP.ClaimID = CPD.ClaimID                  
			AND CP.ClaimPaymentID = CPD.ClaimPaymentID                  
			AND CP.mapJobID = CPD.mapJobID     
			and CPD.ComponentCode != 'EP'      
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not in ('FCOM','ESCH','SPND')
			and CPS.EndRowDate >= @dtePayrollEndDate
INNER JOIN basComponentRefTable COMPRef 
	ON CPD.ComponentCode = COMPRef.ComponentCode 
		AND CPD.mapJobID = COMPRef .mapJobID
INNER JOIN #ClaimPaymentsWithSSTXorMDTX CPSSTX 
	ON CPD.ClaimPaymentID = CPSSTX.ClaimPaymentID
		and CPD.ClaimID = CPSSTX.ClaimID

 Where CP.mapJobID = @intJobID      
	--and cp.reissuecode != 'Y'
	And CPD.ComponentAmount <> 0                  
	And CPS.ExtractDate >= @LastBASRunDate
	AND CPS.ExtractDate <= @BasRunDate
	and COMPRef.ComponentCode not in ( 'OVPR')

CREATE TABLE #PayAmountsSummary
(
ClaimID Varchar(10),
BenefitAmount DECIMAL(18, 2),
SSMD DECIMAL(18, 2),
TaxContribution DECIMAL(18, 2),
PaymentDate datetime
)

insert into #PayAmountsSummary
select ClaimID,
	convert(decimal(15,2),sum(BenefitAmount)),
	convert(decimal(15,2),sum(SSMD)),
	TaxContribution,
	PaymentDate
from #PayAmounts
Group by ClaimID,
	TaxContribution,
	PaymentDate


CREATE TABLE #Final
(
ClaimID INT,
TaxableBenefitAmount DECIMAL(18,2),
PaymentDate datetime
)

insert into #Final
select ClaimID,
	CASE
		WHEN TaxContribution = 0
			THEN BenefitAmount
		ELSE (SSMD * -1)/@FICA
	END * 100,
	PaymentDate
from #PayAmountsSummary

delete
from #Final
where TaxableBenefitAmount = 0


/******************************************************************
 Detail Insert
*******************************************************************/

SET @varLogMsg = 'Detail Insert'

INSERT INTO DataIOGenericBAS (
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
Field5)

SELECT DISTINCT
@intJobID,    -- mapJobID
@intJobRunLogID,   -- mapJobRunLogID
'0',      -- mapDirectionFlag
@intSystemID,    -- mapSystemID
@intClientID,    -- mapClientID
'D',     -- mapRecordType
NULL,     -- mapActionCode
NULL,     -- mapErrorCode
ME.MemberID,   -- KeyField1
RIGHT('0000000000' + CONVERT(VARCHAR,CAST(Round(AMT.TaxableBenefitAmount,0)AS INT)),10), -- KeyField2
AMT.ClaimID, -- KeyField3

LEFT(UPPER(ME.NameFirst),1)+''+UPPER(ME.NameLast), -- Field1
REPLACE(ME.SSN,'-',''),   -- Field2
NULL,    -- Field3
CASE
	WHEN AMT.TaxableBenefitAmount < 0 -- If it's a negative number we need to have the minus at the begining of the field
	THEN '-' + RIGHT('0000000' + CONVERT(VARCHAR,CAST(Round(AMT.TaxableBenefitAmount*-1,0)AS INT)),9)
	WHEN RIGHT(AMT.TaxableBenefitAmount,2) = '50' -- If it's .50 we need to round down
	THEN RIGHT('0000000000' + CONVERT(VARCHAR,CAST(FLOOR(AMT.TaxableBenefitAmount)AS INT)),10)
	ELSE ISNULL(RIGHT('0000000000' + CONVERT(VARCHAR,CAST(Round(AMT.TaxableBenefitAmount,0)AS INT)),10),'0000000000')
END,     -- Field4
CONVERT(VARCHAR(20),AMT.PaymentDate,112)    -- Field5

FROM #Final AMT
INNER JOIN DataIOClaimantInfo CL  ON AMT.ClaimID=CL.ClaimID AND CL.mapJobID=@intJobID
INNER JOIN DataIOMember ME On  ME.SubscriberID = CL.SubscriberID and ME.mapJobID = CL.mapJobID
	INNER JOIN  #TmpPolicyDivision PolDiv On PolDiv.ClaimID =  CL.ClaimID  and PolDiv.mapJobID = CL.mapJobID And PolDiv.Include_PolDiv = 1


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

drop table #ClaimPaymentsWithSSTXorMDTX
drop table #Final
drop table #PayAmounts
drop table #PayAmountsSummary
drop table #TmpPolicyDivision

Return

ErrorHandler:
 --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



 -- Store the Error Message in the var
 Select @varMessage = Case @intError
       When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
       Else 'General Error at ' + Cast(@intError as varchar)
      End

 --This will Raise the Error with the SP Name :: Error Message Set Above
 Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')

 /*************************************************************************
 Log Error and Conclude Job Logging to mapDataProcessorMonitor
 *************************************************************************/
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0


 RaisError (@varMessage, 16, 1)

 Return
End

go
dba.stagetodbo
go
