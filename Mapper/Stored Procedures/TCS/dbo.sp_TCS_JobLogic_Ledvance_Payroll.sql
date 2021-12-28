CREATE PROCEDURE stage.sp_TCS_JobLogic_Ledvance_Payroll
(
	@intClientID    as int,
	@intJobID      as int,
	@intSystemID  as int,
	@intJobRunLogID  as int,
	@intTestMode    as int,
	@intAuditMode    as int,
	@intTrackChanges as int
)


AS

/******************************************************************
Purpose : This Proc will run logic for OSI STD Payroll (Job Id: 1582)

Returns :   None

Authors : G Finn   05/11/2011

History:

   G FINN - Changed update to mapJobsEmailBpdy to reference bodyid instead of mapjobid (QC#161236)

   G FINN - Changed Email Body (QC# 174647)

   G FINN - Change joins for TCS Coverage data (qc#179265)

   Jeremy Gannaway - Added code to handle FromDate and Gross Pay Amount for tiers (QC# 180008)
   
   Jeremy Gannaway - Converted CTEs to temp tables and added addition join fields to take advantage of indexes
   
   Jeremy Gannaway - Modified to use LastRunDate to support holiday scheduling (QC# 185852)

   Larry Huse - QC 205171 - Replaced ClaimPaymentRecordCreateTimeStamp with ExtractDate to follow standard.

Notes:

*******************************************************************/

DECLARE @intError    INT
DECLARE @varMessage    VARCHAR(255)
DECLARE @varSPName    VARCHAR(50)
DECLARE @varStoredProc   VARCHAR(200)
DECLARE @varLogMsg    VARCHAR(500)
DECLARE @vcRegValue    VARCHAR(255)
DECLARE @dteCurrentDate DATETIME
DECLARE @dtePayrollBeginDate DATETIME
DECLARE @dtePayrollEndDate DATETIME
DECLARE @dteRunDate DATETIME

/*
DECLARE @intClientID  int
DECLARE @intJobID   int
DECLARE @intJobRunLogID  int
DECLARE @intTestMode  int
DECLARE @intAuditMode  int
DECLARE @intTrackChanges int
DECLARE @intSystemID  int

SET  @intClientID  = 20027
SET  @intJobID    = 1582
SET  @intJobRunLogID  = -1
SET  @intTestMode   = 1
SET  @intAuditMode  = 0
SET  @intTrackChanges = 0
SEt  @intSystemID  = 3

exec sp_TCS_JobLogic_OSI_Payroll
@intClientID    ,
       @intJobID      ,
       @intSystemID  ,
       @intJobRunLogID  ,
       @intTestMode    ,
       @intAuditMode    ,
       @intTrackChanges
*/

SET @varStoredProc = 'sp_TCS_JobLogic_OSI_Payroll'

BEGIN TRY
/******************************************************************
  Set Run Date
*******************************************************************/
SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue      @intClientID,
                              @intJobID,
                             'JobRunDate',
                              @vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @dteRunDate = CONVERT(DATE, GetDate())
END
ELSE
BEGIN
	SET @dteRunDate = CONVERT(datetime, @vcRegValue)
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
 Get Prior Weekly Pay Period Dates
*******************************************************************/
SET @varLogMsg = 'Get Prior Weekly Pay Period Dates'

SET @dtePayrollEndDate = @dteRunDate

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'LastRunDate',
							@vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
BEGIN
	SET @dtePayrollBeginDate = DATEADD(day,-6,@dtePayrollEndDate)
END
ELSE
BEGIN
	SET @dtePayrollBeginDate = DATEADD(day,1,CONVERT(DATE, @vcRegValue))
END

SET @dtePayrollEndDate = @dtePayrollEndDate + '23:59:59.000'
SET @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtePayrollBeginDate, 120) + ' - ' + CONVERT(VARCHAR, @dtePayrollEndDate, 120)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*****************************************************************************************************************************
#PaymentAmounts - Store the ClaimPaymentDetail records to allow for later Summing
#Payments - Store higher level data and only include 1 Payment where the Start and End Dates are the same
*****************************************************************************************************************************/

SET @varLogMsg = 'Create temp tables and store the payment details';

SELECT DISTINCT
 CPD.mapRecordId as RecordID,
 CP.ClaimID,
 CP.ClaimPaymentID,
 TCSInd.EmployeeID,
 ME.SubscriberID,
 CASE (CPD.ComponentCode)
 WHEN 'NPP' THEN 'NPP'
 WHEN 'EP' THEN 'ELM'
 WHEN 'SLCNT' THEN '15D'
 ELSE ISNULL(PEG.Code,'UST')
 END as EarningsCode,
 CASE
  WHEN CPD.ComponentCode IN ('SLCNT', 'EP') THEN  CPD.BeginDate
  WHEN CPD.ComponentCode = 'BB' AND BBs.Row > 1 THEN cpd.BeginDate
  ELSE ISNULL((SELECT TOP 1 DATEADD(DAY,1,ENDDATE) FROM DataIOClaimPaymentDetail WHERE mapJobID = @intJobID AND ClaimID = CP.ClaimID AND ClaimPaymentID = CP.ClaimPaymentID AND ComponentCode='SLCNT' ORDER BY ENDDATE DESC), CPD.BeginDate )          -- FROM Date
 END as FromDate,
 CPD.BeginDate as StartDate,
 CPD.EndDate as ToDate,
 CPD.ComponentCode,
 COMPRef.ComponentCategoryCode,
 COMPREF.BasicBenefitIndicatorCode,
 CASE
  WHEN (LEN(TCSInd.WorkStateProvince) >0 ) THEN 'U' + TCSInd.WorkStateProvince
 END as SecondaryJurisdictionCode,
ISNULL(ELIGCOV.PolicyEligibilityGroupClass,IP.EligibilityGroupLabelCode) as PEG,
 REPLACE(ISNULL(ELIGCOV.Earnings,STD.PlanEarningsAmount),'.','') as Earnings,
 CASE
  WHEN COMPRef.ComponentCategoryCode='BEN' THEN CPD.ComponentAmount
 END as PayBenAmt,
 CASE
  WHEN COMPRef.ComponentCategoryCode IN ('OFF','RED') AND CPD.ComponentCode NOT IN ('SLCNT','ERETSD','ERSD','ESTSD','SD','PER') THEN CPD.ComponentCode
 END as OffsetCode,
 CASE
  WHEN COMPRef.ComponentCategoryCode IN ('OFF','RED') AND CPD.ComponentCode NOT IN ('SLCNT','ERETSD','ERSD','ESTSD','SD','PER') THEN CPD.ComponentAmount
 END as OffSetAmt,
 CASE
  WHEN CPD.ComponentCode ='SLCNT'  THEN CPD.ComponentAmount
 END as Offset15Amt,
 CASE
  WHEN CPD.ComponentCode IN ('ERETSD','ERSD','ESTSD','SD') THEN CPD.ComponentAmount
 END as OffstAmt,
 CASE
  WHEN CPD.ComponentCode ='PER'  THEN CPD.ComponentAmount
 END as OffPart
INTO #PaymentAmounts

FROM
 DataIOClaimPayment CP
INNER JOIN  DataIOClaimPaymentDetail CPD
ON CP.ClaimPaymentID  = CPD.ClaimPaymentID AND CP.ClaimID = CPD.ClaimID AND CP.mapJobID = CPD.mapJobID
INNER JOIN basComponentRefTable COMPRef
ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID
INNER JOIN DataIOMember ME
ON CP.SubscriberID = ME.MemberID
AND CP.mapJobID = ME.mapJobID
INNER JOIN DataIOClaimantInfo CLI
ON CP.ClaimID = CLI.ClaimID
AND CP.mapJobID = CLI.mapJobID
INNER JOIN DataIOTCSDemo TCSInd
ON  REPLACE(ME.SSN,'-','') = TCSInd.EmployeeTaxPayerID
AND ME.mapJobID = TCSInd.mapJobID
INNER JOIN DataIOIndividualAgreement IA
ON CP.ClaimID = IA.ClaimID AND CP.mapJobID = IA.mapJobID
LEFT JOIN DataIOTCSCoverage   ELIGCOV
ON TCSInd.EmployeeID = ELIGCOV.EmployeeID
AND IA.mapJobID = ELIGCOV.mapJobID
AND IA.PolicyID = ELIGCOV.Policy
LEFT JOIN DataIOIndividualPlan IP
ON IA.ClaimId= IP.ClaimId
AND IA.mapJobID = IP.mapJobID
INNER JOIN DataIOSTDClaimCoverage STD
ON IA.ClaimId= STD.ClaimId
AND IA.mapJobID = STD.mapJobID
LEFT JOIN carOSIPayrollPEGMapping PEG
ON ISNULL(ELIGCOV.PolicyEligibilityGroupClass,IP.EligibilityGroupLabelCode) = PEG.PEG AND PEG.mapJobsID =@intJobId AND DATEDIFF(week,CLI.DisabilityBeginDate,CPD.BeginDate) < PEG.Weeks

LEFT JOIN
(
 SELECT mapRecordID, BeginDate, EndDate, ClaimPaymentID, ROW_NUMBER() OVER (PARTITION BY ClaimPaymentID ORDER BY BeginDate, EndDate) AS Row
 FROM DataIOClaimPaymentDetail CPD
 WHERE mapJobID = @intJobID
  and ComponentCode = 'BB'
) BBs
ON CPD.mapRecordID = BBs.mapRecordID

WHERE
 CP.mapJobID = @intJobID
AND
 CP.ExtractDate BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate -- lsh 3/4/16 - QC 205171 - Replaced ClaimPaymentRecordCreateTimeStamp with ExtractDate to follow standard.
-- CP.ClaimPaymentRecordCreateTimestamp BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate

and CP.ClaimID != 105495647 -- hard coded


select distinct C.ClaimID,
	CustCare.NameLast,
	CustCare.NameFirst
into #CustomerCareRepDetails
from DataIOClaim C
	inner join DataioMember CustCare
		ON C.UserID = CustCare.LoginUserName
			and C.mapjobid = CustCare.mapJobID
where C.mapjobid = @intJobID


select ClaimID,
	NameLast,
	NameFirst,
	row_number() over (partition by ClaimID order by NameLast) as RowNum
into #CustomerCareReps
from #CustomerCareRepDetails

delete
from #CustomerCareReps
where RowNum > 1


--We only want to display 1 payment record where the Start and End Dates are the same
SELECT distinct
 PAY.ClaimID,
 PAY.ClaimPaymentID,
 PAY.RecordId,
 CP.PaymentPeriodBeginDate as ClaimPaymentBeginDate,
 CP.PaymentPeriodEndDate as ClaimPaymentEndDate,
 C.ClaimReceiveDate,
 IA.DivisionID as Division,
 CLI.DisabilityBeginDate,
 CLI.DisabilityCertifyEndDate as DisabilityEndDate,
 CLI.FulltimeRTWDate,
 CLI.ParttimeRTWDate,
 LTRIM(RTRIM(CustCare.NameLast)) + ', ' + LTRIM(RTRIM(CustCare.NameFirst)) as CustomerCareRep,
 CASE
  WHEN STDClaim.mapRecordId IS NOT NULL THEN 'Y'
  ELSE 'N'
 END as FMLAClaim
INTO #Payments

FROM
#PaymentAmounts PAY
INNER JOIN DataIOClaimPayment CP
ON CP.ClaimID=PAY.ClaimID AND CP.ClaimPaymentID=PAY.ClaimPaymentID AND CP.mapJobID = @intJobID
INNER JOIN DataIOClaim C
ON C.ClaimID=PAY.ClaimID AND C.mapJobID = @intJobID
INNER JOIN DataIOMember ME
ON C.SubscriberID = ME.MemberID
AND C.mapJobID = ME.mapJobID
INNER JOIN DataIOClaimantInfo CLI
ON C.ClaimID = CLI.ClaimID
AND C.mapJobID = CLI.mapJobID
INNER JOIN DataIOIndividualAgreement IA
ON C.ClaimID = IA.ClaimID AND C.mapJobID = IA.mapJobID
left join #CustomerCareReps CustCare
	on C.Claimid = CustCare.ClaimID
--LEFT JOIN DataIOMember CustCare
--ON C.UserID = CustCare.LoginUserName AND C.mapJobID=CustCare.mapJobID
LEFT JOIN DataIOFMLEventSTDClaim STDClaim ON STDClaim.mapjobid=@intJobID AND STDClaim.ClaimId=C.ClaimID
INNER JOIN
  (SELECT
  RecordID, Rank() OVER (PARTITION BY ClaimPaymentId, StartDate,ToDate  ORDER BY FromDate ASC) AS PaymentOrder
  FROM
  #PaymentAmounts
  ) AS Latest
ON Latest.RecordID = PAY.RecordID
WHERE
 Latest.PaymentOrder= 1                  AND
PAY.ComponentCode <> ('Min')
AND
(
PAY.ComponentCode IN ('Bb','Rbb','Pbb','Ep','NPP','Slcnt')
OR
PAY.ComponentCategoryCode='Ben'
OR
PAY.BasicBenefitIndicatorCode='Y'
)

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*****************************************************************************************************************************
Insert the detail records
*****************************************************************************************************************************/
SET @varLogMsg = 'Insert the detail records';

INSERT INTO DataIOGenericFMLA
(
   [mapJobID]
  ,[mapJobRunLogID]
  ,[mapDirectionFlag]
  ,[mapSystemID]
  ,[mapClientID]
  ,[mapRecordType]
  ,[mapActionCode]
  ,[mapErrorCode]
  ,[KeyField1]
  ,[KeyField2]
  ,[KeyField3]
  ,[Field1]
  ,[Field2]
  ,[Field3]
  ,[Field4]
  ,[Field5]
  ,[Field6]
  ,[Field7]
  ,[Field8]
  ,[Field9]
  ,[Field10]
  ,[Field11]
  ,[Field12]
  ,[Field13]
  ,[Field14]
  ,[Field15]
  ,[Field16]
  ,[Field17]
  ,[Field18]
  ,[Field19]
  ,[Field20]
  ,[Field21]
  ,[Field22]
  ,[Field23]
  ,[Field24]
  ,[Field25]
  ,[Field26]
  ,[Field27]
  ,[Field28]
  ,[Field29]
  ,[Field30]
  ,[Field31]
  ,[Field32]
  ,[Field33]
)
SELECT DISTINCT
   @intJobID
  ,@intJobRunLogID
  ,0
  ,@intSystemID
  ,@intClientID
  ,'D'
  ,NULL
  ,NULL
  ,PAY.ClaimID
  ,PAY.ClaimPaymentID
  ,convert(varchar(20),PAY.FromDate,112) + '-' + CONVERT(VARCHAR(20),PAY.ToDate,112)
  ,PAY.EmployeeID
  ,PAY.EarningsCode
  ,NULL
  ,CASE (PAY.EarningsCode)
    WHEN 'NPP' THEN STR(0,9)
    WHEN '15D' THEN STR(0,9)
    WHEN 'ELM' THEN STR(0,9)
    ELSE STR(REPLACE(
    (
   SELECT ISNULL(SUM(PAYBENAMT),0) + ISNULL(SUM(OFFSETAMT),0)+ISNULL(SUM(OFFSTAMT),0)+ISNULL(SUM(OFFPART),0)
   FROM #PaymentAmounts
   WHERE ClaimPaymentID=PAY.ClaimPaymentID  
	AND FromDate BETWEEN PAY.FromDate AND PAY.ToDate
    )
   +
   (
   SELECT ISNULL(SUM(OFFSET15AMT),0)
   FROM #PaymentAmounts
   WHERE ClaimPaymentID=PAY.ClaimPaymentID 
	AND FromDate BETWEEN PAY.StartDate AND PAY.ToDate
   )
       ,'.',''),9)
   END

  ,NULL
  ,NULL
  ,REPLACE(CONVERT(VARCHAR(10),PAY.FromDate,101),'/','')
  ,REPLACE(CONVERT(VARCHAR(10),PAY.ToDate,101),'/','')
  ,CASE (PAY.EarningsCode)
  WHEN '15D' THEN
    (
    STR(REPLACE(ISNULL(OFFSET15AMT,0),'.',''),9)
     )
  ELSE STR(0,9)
   END
  ,RIGHT('0000'
 + CAST(ABS(DateDiff(dd,  DATEADD(DAY,-1,CP.DisabilityBeginDate),PAY.ToDate))
 - (SELECT ISNULL(SUM(DATEDIFF(DAY,BeginDate,EndDate)),0)
  FROM DataIOClaimPaymentDetail
  WHERE ClaimID=PAY.ClaimID AND ComponentCode='NPP' AND mapJobId=@intJobID)  AS VARCHAR(4)) ,4)
  ,REPLACE(CONVERT(VARCHAR(10),CP.DisabilityEndDate,101),'/','')
  ,REPLACE(CONVERT(VARCHAR(10),CP.FullTimeRTWDate,101),'/','')
  ,CP.FMLAClaim
  ,PAY.ClaimID
  ,PAY.PEG
  ,CP.Division
  ,STR(ISNULL(PAY.Earnings ,0),9)
  ,STR(ISNULL(REPLACE(ISNULL((SELECT SUM(ComponentAmount)
   FROM DataIOComponentPayee COMP
      INNER JOIN basComponentRefTable COMPRef2
		ON COMP.ComponentCode = COMPRef2.ComponentCode 
			AND COMP.mapJobID = COMPRef2.mapJobID 
			AND COMPRef2.ComponentCategoryCode='BEN'
      WHERE COMP.ClaimID=PAY.ClaimID 
		AND COMP.BeginDate <= PAY.StartDate  
		AND COMP.EndDate >= PAY.ToDate 
		AND COMP.BeginRowDate <= @dteRunDate
		and COMP.EndRowDate >= @dteRunDate
		AND COMP.mapJobID =@intJobID)
    ,(SELECT SUM(ComponentAmount)
     FROM DataIOComponentPayeeHst COMP
     INNER JOIN basComponentRefTable COMPRef2
		ON COMP.ComponentCode = COMPRef2.ComponentCode 
			AND COMP.mapJobID = COMPRef2.mapJobID 
			AND COMPRef2.ComponentCategoryCode='BEN'
     WHERE COMP.ClaimID=PAY.ClaimID 
		AND COMP.BeginDate <= PAY.StartDate  
		AND COMP.EndDate >= PAY.ToDate 
		AND COMP.BeginRowDate <= @dteRunDate
		and COMP.EndRowDate >= @dteRunDate
		AND COMP.mapJobID = @intJobID)),'.',''),0),9)

  ,RIGHT('0000' +
   CAST((DATEDIFF(dd, PAY.FromDate, PAY.ToDate) + 1)
    -(DATEDIFF(wk, PAY.FromDate, PAY.ToDate) * 2)
    -(CASE WHEN DATENAME(dw, PAY.FromDate) = 'Sunday' THEN 1 ELSE 0 END)
    -(CASE WHEN DATENAME(dw, PAY.ToDate) = 'Saturday' THEN 1 ELSE 0  END ) AS VARCHAR) ,4)
  ,CASE (PAY.EarningsCode)
  WHEN 'NPP' THEN NULL
  ELSE
  (
    SELECT CASE WHEN SUM(ISNULL(OFFSTAMT,0))<>0 THEN PAY.SecondaryJurisdictionCode ELSE NULL END
    FROM #PaymentAmounts
    WHERE ClaimPaymentID=PAY.ClaimPaymentID
   )
  END
  ,CASE (PAY.EarningsCode)
    WHEN 'NPP' THEN STR(0,9)
    ELSE
  (
    SELECT STR(REPLACE(ISNULL(SUM(OFFSTAMT),0),'.',''),9)
    FROM #PaymentAmounts
    WHERE ClaimPaymentID=PAY.ClaimPaymentID
   )
   END
  ,CASE 
    WHEN EXISTS (SELECT TOP 1 * 
				FROM #PaymentAmounts 
				WHERE ClaimPaymentID<>PAY.ClaimPaymentID 
					AND EmployeeId = PAY.EmployeeID 
					AND ClaimPaymentEndDate > CP.ClaimPaymentBeginDate)  
			THEN 'Y'
    ELSE 'N'
   END
  ,(
   SELECT
   CASE
    WHEN ISNULL(SUM(OFFPART),0) = 0 THEN 'N'
    ELSE 'Y'
   END
   FROM
    #PaymentAmounts
	WHERE ClaimPaymentID=PAY.ClaimPaymentID 
		AND FromDate BETWEEN PAY.FromDate AND PAY.TODate
 )
  ,CASE (PAY.EarningsCode)
   WHEN 'NPP' THEN STR(0,9)
   ELSE
    (
  SELECT STR(REPLACE(ISNULL(SUM(OFFPART),0),'.',''),9)
  FROM #PaymentAmounts
  WHERE ClaimPaymentID=PAY.ClaimPaymentID 
	AND FromDate BETWEEN PAY.FromDate AND PAY.ToDate
     )
   END
  ,REPLACE(CONVERT(VARCHAR(10),CP.DisabilityBeginDate ,101),'/','')
  ,REPLACE(CONVERT(VARCHAR(10),CP.ClaimReceiveDate  ,101),'/','')
  ,NULL
  ,CP.CustomerCareRep
  ,CASE (PAY.EarningsCode)
  WHEN 'NPP' THEN NULL
  ELSE
    (
    SELECT OFFSETCODE FROM (SELECT OFFSETCODE,ROW_NUMBER() OVER(ORDER BY RecordID) AS 'RowNumber'
    FROM #PaymentAmounts
    WHERE ClaimPaymentID=PAY.ClaimPaymentID 
		AND OFFSETCODE IS NOT NULL) as OrderList
    WHERE OrderList.RowNumber=1
    )
   END
  ,CASE (PAY.EarningsCode)
   WHEN 'NPP' THEN STR(0,9)
   ELSE
   (
    SELECT STR(REPLACE(ISNULL(SUM(OFFSETAMT),0),'.',''),9)
    FROM (SELECT OFFSETAMT,ROW_NUMBER() OVER(ORDER BY RecordID) AS 'RowNumber'
   FROM #PaymentAmounts 
   WHERE ClaimPaymentID=PAY.ClaimPaymentID 
	AND OFFSETAMT IS NOT NULL)
    AS OrderList WHERE OrderList.RowNumber=1
    )
 END
  ,CASE (PAY.EarningsCode)
   WHEN 'NPP' THEN NULL
   ELSE
    (
   SELECT OFFSETCODE
   FROM (SELECT OFFSETCODE,ROW_NUMBER() OVER(ORDER BY RecordID) AS 'RowNumber'
   FROM #PaymentAmounts 
   WHERE ClaimPaymentID=PAY.ClaimPaymentID 
	AND OFFSETCODE IS NOT NULL)
   AS OrderList WHERE OrderList.RowNumber=2
   )
   END
  ,CASE (PAY.EarningsCode)
   WHEN 'NPP' THEN STR(0,9)
   ELSE
    (
  SELECT STR(REPLACE(ISNULL(SUM(OFFSETAMT),0),'.',''),9)
  FROM (SELECT OFFSETAMT,ROW_NUMBER() OVER(ORDER BY RecordID) AS 'RowNumber'
  FROM #PaymentAmounts 
  WHERE ClaimPaymentID=PAY.ClaimPaymentID 
	AND OFFSETAMT IS NOT NULL)
  AS OrderList WHERE OrderList.RowNumber=2
  )
 END
  ,CASE
   WHEN (SELECT ISNULL(SUM(OFFPART),0) 
		FROM #PaymentAmounts 
		WHERE ClaimPaymentID=PAY.ClaimPaymentID)  =0 THEN NULL
   ELSE REPLACE(CONVERT(VARCHAR(10),CP.PartTimeRTWDate,101),'/','')
   END
FROM
 #PaymentAmounts PAY
INNER JOIN
 #Payments CP ON CP.RecordId = PAY.RecordId

WHERE

PAY.ComponentCode <> ('Min')
AND
(
PAY.ComponentCode IN ('Bb','Rbb','Pbb','Ep','NPP','Slcnt')
OR
PAY.ComponentCategoryCode='Ben'
OR
PAY.BasicBenefitIndicatorCode='Y'
)

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*****************************************************************************************************************************
 Determine all SSN's which should have a 15D record where they do not and include it in the Email Body  - Only perform for the first claim payment
*****************************************************************************************************************************/
SET @varLogMsg = 'Update EMail Body';

DECLARE @EmployeeList varchar(8000)
SELECT  @EmployeeList = COALESCE(@EmployeeList + '<CRLF>', '') + 
						CAST(Field1 AS varchar(10))
FROM
 DataIOGenericFMLA GEN
INNER JOIN
 carOSIPayrollPEGMapping mapPEG ON GEN.Field15 = mapPEG.PEG
WHERE
 Gen.MapJobId=@intJobID AND mapPEG.SalaryContinuanceRequired=1
 AND NOT EXISTS (SELECT TOP 1 * FROM DataIOClaimPaymentDetail WHERE mapJobId=@intJobID AND ComponentCOde = 'SLCNT' AND ClaimId=Gen.KeyField1)
 AND NOT EXISTS (SELECT TOP 1 * FROM DataIOClaimPaymentDetail WHERE mapJobId=@intJobID AND ClaimPaymentId<>Gen.KeyField2 AND ClaimId=Gen.KeyField1)

UPDATE mapJobsEmailBody
SET Content =
'<CRLF> Hello All,<CRLF><CRLF> Attached is the Payroll Protected Zip File with Payroll Data For ' + CONVERT(VARCHAR(10),@dteRunDate,101) +
'.<CRLF><CRLF> The Following SSN(s) have been flagged as someone that has an error.<CRLF><CRLF><CRLF>' +
'eeid <CRLF><CRLF>' + ISNULL(@EmployeeList,'') +
'<CRLF><CRLF> Please Let us know if you have any questions. <CRLF><CRLF> Thank You, <CRLF><CRLF> Production Operations'

WHERE emailBodyId=10

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Set LastRunDate Registry Key For Next Run
*******************************************************************/
SET @varLogMsg = 'Set LastRunDate Registry Key For Next Run'	

UPDATE mapJobsRegistry
SET Value = CONVERT(VARCHAR, @dteRunDate, 101),
	DataChangeDate = GETDATE(),
	AuditLogonID = 'sp_TCS_JobLogic_OSI_Payroll'
WHERE mapJobsId = @intJobID
	And	KeyValue = 'LastRunDate'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

drop table #PaymentAmounts
drop table #Payments
drop table #CustomerCareReps
drop table #CustomerCareRepDetails


END TRY
BEGIN CATCH
	--Get the SP name
	SELECT @varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	RAISERROR(@varMessage, 16, 1)

END CATCH;
RETURN




go
dba.stagetodbo
go
