CREATE PROCEDURE stage.sp_TCS_JobLogic_Wheaton_Franciscan_Claim
(
       @intClientID		as int,
       @intJobID		as int,
       @intSystemID		as int,
       @intJobRunLogID	as int,
       @intTestMode		as int,
       @intAuditMode	as int,
       @intTrackChanges	as int
)

AS

/*****************************************************************************************************************************
Purpose :   This Proc will run logic for Wheaton Franciscan Claim File  (Job Id: 2713)

Returns :   None

Authors :   S. Dwyer			01/01/2013

History	:	G FINN				04/30/2013 
			-Modified Join on DataIOTCSDemo Table

			G FINN				06/04/2013 
			-Modified to Include NPP Columns and change column order  + additional Join on R8 Data

			G FINN				06/20/2013 
			-Modified Join on Calendar
			
			Jeremy Gannaway		08/19/2013		QC# 181326
			-Cleaned up code format
			-Added DateofLastSalaryChange to Detail records
			
			Jeremy Gannaway		08/11/2014		QC# 195031
			-Modified mapping for Pay Rate
Notes:

*****************************************************************************************************************************/

DECLARE @intError    INT
DECLARE @varMessage    VARCHAR(255)
DECLARE @varSPName    VARCHAR(50)
DECLARE @varStoredProc   VARCHAR(200)
DECLARE @varLogMsg    VARCHAR(500)
DECLARE @vcRegValue    VARCHAR(255)


DECLARE @dteRunDate DATETIME
DECLARE @iClaimRowCount    INT
DECLARE @dtePayrollEndDate DATETIME
DECLARE @dtePayrollBeginDate DATETIME
DECLARE @startDate DATETIME
DECLARE @endDate DATETIME


/*
DECLARE @intClientID  int
DECLARE @intJobID   int
DECLARE @intJobRunLogID  int
DECLARE @intTestMode  int
DECLARE @intAuditMode  int
DECLARE @intTrackChanges int
DECLARE @intSystemID  int

SET  @intClientID  = 2030
SET  @intJobID    = 2713
SET  @intJobRunLogID  = 999
SET  @intTestMode   = 1
SET  @intAuditMode  = 0
SET  @intTrackChanges = 1
SEt  @intSystemID  = 3

exec sp_TCS_JobLogic_Wheaton_Franciscan_Claim
@intClientID    ,
       @intJobID      ,
       @intSystemID  ,
       @intJobRunLogID  ,
       @intTestMode    ,
       @intAuditMode    ,
       @intTrackChanges
*/

SET @varStoredProc = 'sp_TCS_JobLogic_Wheaton_Franciscan_Claim'

BEGIN TRY

/*****************************************************************************************************************************
  Set Run Date
*****************************************************************************************************************************/

SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue    @intClientID,
                            @intJobID,
                            'JobRunDate',
                            @vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
      SET @dteRunDate = GetDate()
END
ELSE
BEGIN
      SET @dteRunDate = CONVERT(datetime, @vcRegValue)
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*****************************************************************************************************************************
  Set Email Subject Line
*****************************************************************************************************************************/

SET @varLogMsg = 'Set Email Subject Line'

UPDATE mapJobsEmailSubject
SET Content = 'WFH Custom ATP File  ' + CONVERT(VARCHAR(10),@dteRunDate,101)
WHERE emailSubjectId=24

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*****************************************************************************************************************************
 Determine Current Reporting Period Start & End Dates
*****************************************************************************************************************************/

SET  @varLogMsg = ' Determime Current Reporting Period '

SET  @dtePayrollEndDate =DATEADD(DAY,-7,DATEADD(wk, DATEDIFF(wk, -2 ,@dteRunDate), -2))

SET  @dtePayrollBeginDate =DATEADD(DAY,-6,  @dtePayrollEndDate)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*****************************************************************************************************************************
Create Temporary Table of Reporting Periods
*****************************************************************************************************************************/

SET  @varLogMsg = ' Create Temporary Table of Reporting Periods '

SET @startDate = DATEADD(WK, -50, DATEADD(DAY,-6,  @dtePayrollEndDate)  )

DECLARE @TempTableReportingPeriodInfo TABLE
(
    PayPeriodBeginDate datetime,
    PayPeriodEndDate datetime,
    PaymentWeek int
);

WITH dates(Date) AS
(
    SELECT @startdate as Date
    UNION ALL
    SELECT DATEADD(wk,1,[Date])
    FROM dates
    WHERE DATE < @dtePayrollEndDate

)
INSERT INTO @TempTableReportingPeriodInfo
(
    PayPeriodBeginDate,
    PayPeriodEndDate,
    PaymentWeek
)
SELECT Date , DATEADD(DAY,6,DATE), DATEPART(wk,Date)
FROM dates
OPTION (MAXRECURSION 0)

DECLARE @TempTablePaymentInfo TABLE
(
    ClaimPaymentID int,
    ClaimID int,
    PaymentStartDate datetime,
    PaymentEndDate datetime

)

INSERT INTO @TempTablePaymentInfo
(
    ClaimPaymentID,
    ClaimID,
    PaymentStartDate,
    PaymentEndDate
)

SELECT  CP.ClaimPaymentID,
        CP.ClaimID,
        CP.PaymentPeriodBeginDate,
        CP.PaymentPeriodEndDate
FROM DataIOClaimPayment CP
WHERE CP.mapJobID = @intJobID
	AND CP.PaymentPeriodBeginDate <= @dtePayrollEndDate
	AND CP.PaymentTypeCode NOT IN('RIS')

DECLARE @TempTableReportingPeriodPaymentInfo TABLE(
	ClaimPaymentID int,
	ClaimID int,
	PaymentStartDate datetime,
	PaymentEndDate datetime,
	PaymentStartWeek int,
	PaymentEndWeek int,
	PayPeriodBeginDate datetime,
	PayPeriodEndDate datetime,
	PaymentWeek int,
	DaysPayable int,
	ActualPaymentStartDate datetime,
	ActualPaymentEndDate datetime,
	NPPStartDate datetime,
	NPPEndDate datetime ,
	NPPRank SMALLINT
)

INSERT INTO @TempTableReportingPeriodPaymentInfo
(
	ClaimPaymentID,
	ClaimID,
	PaymentStartDate,
	PaymentEndDate,
	PayPeriodBeginDate,
	PayPeriodEndDate,
	PaymentWeek,
	DaysPayable,
	ActualPaymentStartDate,
	ActualPaymentEndDate,
	NPPStartDate,
	NPPEndDate,
	NPPRank
)

SELECT  P.ClaimPaymentID,
		P.ClaimID,
		P.PaymentStartDate,
		P.PaymentEndDate,
		RP.PayPeriodBeginDate,
		RP.PayPeriodEndDate,
		RP.PaymentWeek,
		DATEDIFF(DAY,
			DBO.mapMaxDate(P.PaymentStartDate,RP.PayPeriodBeginDate),
			DBO.mapMinDate(P.PaymentEndDate,RP.PayPeriodEndDate)
		)+1,
		DBO.mapMaxDate(P.PaymentStartDate,RP.PayPeriodBeginDate),
		DBO.mapMinDate(P.PaymentEndDate,RP.PayPeriodEndDate),
		CASE WHEN CPD.BeginDate IS NOT NULL THEN DBO.mapMax3Date(P.PaymentStartDate,RP.PayPeriodBeginDate,CPD.BeginDate)END ,
		CASE WHEN CPD.BeginDate IS NOT NULL THEN DBO.mapMin3Date(P.PaymentEndDate,RP.PayPeriodEndDate,CPD.EndDate) END,
		ROW_NUMBER() OVER (PARTITION BY P.ClaimID,P.ClaimPaymentID,RP.PaymentWeek ORDER BY DBO.mapMax3Date(P.PaymentStartDate,RP.PayPeriodBeginDate,CPD.BeginDate))

FROM @TempTablePaymentInfo P INNER JOIN @TempTableReportingPeriodInfo RP
ON
 (
  RP.PayPeriodBeginDate BETWEEN P.PaymentStartDate and  P.PaymentEndDate
  OR
  RP.PayPeriodEndDate     BETWEEN P.PaymentStartDate and  P.PaymentEndDate
  OR
  P.PaymentStartDate BETWEEN RP.PayPeriodBeginDate and  RP.PayPeriodEndDate
  OR
  P.PaymentEndDate     BETWEEN RP.PayPeriodBeginDate and  RP.PayPeriodEndDate
 )

LEFT JOIN DataIOClaimPaymentDetail CPD
ON CPD.ClaimID = P.ClaimID AND CPD.ClaimPaymentID = P.ClaimPaymentID AND CPD.mapJobID = @intJobID  AND CPD.ComponentCode = 'NPP'
AND (
  DBO.mapMaxDate(P.PaymentStartDate,RP.PayPeriodBeginDate) BETWEEN cpd.BeginDate and cpd.EndDate
  OR
  DBO.mapMinDate(P.PaymentEndDate,RP.PayPeriodEndDate) BETWEEN cpd.BeginDate and cpd.EndDate)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*****************************************************************************************************************************
    Add the Header Records
*****************************************************************************************************************************/
SET @varLogMsg = 'Add the Payment Records';
INSERT INTO DataIOGenericBAS
(
	 [mapJobID]
	,[mapJobRunLogID]
	,[mapDirectionFlag]
	,[mapSystemID]
	,[mapClientID]
	,[mapRecordType]
	,[KeyField1]
	,[KeyField2]
	,[KeyField3]
	,[Field1]
)
SELECT
	 @intJobID
	,@intJobRunLogID
	,0
	,@intSystemID
	,@intClientID
	,'H'
	,'H1'
	,'H'
	,'H'
	,''

UNION SELECT
	 @intJobID
	,@intJobRunLogID
	,0
	,@intSystemID
	,@intClientID
	,'H'
	,'H2'
	,'H'
	,'H'
	,''

UNION SELECT
	 @intJobID
	,@intJobRunLogID
	,0
	,@intSystemID
	,@intClientID
	,'H'
	,'H3'
	,'H'
	,'H'
	,'Wheaton Franciscan'

UNION SELECT
	 @intJobID
	,@intJobRunLogID
	,0
	,@intSystemID
	,@intClientID
	,'H'
	,'H4'
	,'H'
	,'H'
	,'Advice to Pay'

UNION SELECT
	 @intJobID
	,@intJobRunLogID
	,0
	,@intSystemID
	,@intClientID
	,'H'
	,'H5'
	,'H'
	,'H'
	,'Review Period: ' + CONVERT(VARCHAR(20), @dtePayrollBeginDate,101) + ' - ' + CONVERT(VARCHAR(20), @dtePayrollEndDate,101)
UNION SELECT
	 @intJobID
	,@intJobRunLogID
	,0
	,@intSystemID
	,@intClientID
	,'H'
	,'H6'
	,'H'
	,'H'
	,''

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*****************************************************************************************************************************
    Add the Payment Records
*****************************************************************************************************************************/
SET @varLogMsg = 'Add the Payment Records';
INSERT INTO DataIOGenericBAS
(
	 [mapJobID]
	,[mapJobRunLogID]
	,[mapDirectionFlag]
	,[mapSystemID]
	,[mapClientID]
	,[mapRecordType]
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
)

SELECT DISTINCT
	@intJobID
	,@intJobRunLogID
	,0
	,@intSystemID
	,@intClientID
	,'PY'
	,CL.ClaimID
	,P.ClaimPaymentID
	,P.ActualPaymentStartDate
	,CL.ClaimID																		--Claim Number
	,TD.EmployeeID																	--EEID
	,(RTRIM(ME.NameLast) +' '+ RTRIM(ME.NameFirst) +' '+ LEFT(ME.NameMiddle, 1))	--Claimant Name
	,ME.SSN																			--SSN
	,M.OCICurrentStatus																--Current Status
	,IA.DivisionID																	--Division #
	,R8.ProcessLevelCode															--Process Level
	,R8.DepartmentCode																--Dept #
	,R8.SalaryClassIdentifier														--Salary Y/N
	,CONVERT(VARCHAR(20), CI.DisabilityBeginDate ,101)								--Disability Date
	,CONVERT(VARCHAR(20),DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,
		STD.PlanEliminationPeriodEndDate)),101)										--Benefit Begin Date
	,CONVERT(VARCHAR(20), P.NPPStartDate ,101)										--Non-Payable Start Date 1
	,CONVERT(VARCHAR(20), P.NPPEndDate,101)											--Non-Payable End Date 1
	,CONVERT(VARCHAR(20), P2.NPPStartDate ,101)										--Non-Payable Start Date 2
	,CONVERT(VARCHAR(20), P2.NPPEndDate,101)										--Non-Payable End Date 2
	,CONVERT(VARCHAR(20), P3.NPPStartDate ,101)										--Non-Payable Start Date 3
	,CONVERT(VARCHAR(20),P3.NPPEndDate,101)											--Non-Payable End Date 3
	,CONVERT(VARCHAR(20), CI.PartTimeRTWDate ,101)									--Part Time RTW Date
	,CONVERT(VARCHAR(20),P.ActualPaymentStartDate,101)								--Payment Start Date
	,CONVERT(VARCHAR(20),P.ActualPaymentEndDate,101)								--Payment End Date
	,CONVERT(VARCHAR(20),CI.DisabilityCertifyEndDate,101)							--Approved Through Date
	,P.DaysPayable -
		ISNULL(DATEDIFF(DAY,P.NPPStartDate,P.NPPEndDate)+1,0) -
		ISNULL(DATEDIFF(DAY,P2.NPPStartDate,P2.NPPEndDate)+1,0) -
		ISNULL(DATEDIFF(DAY,P3.NPPStartDate,P3.NPPEndDate)+1,0)						--DaysPayable
	,R8.FTE																			--FTE
	,CASE 
		WHEN CONVERT(DATETIME, TD.DateofLastSalaryChange) <= CI.DisabilityBeginDate 
		THEN CONVERT(VARCHAR, R8.PayRate)
		ELSE ''
	 END																			--Pay Rate
	,TD.DateofLastSalaryChange														--Date of Last Salary Change
	
FROM DataIOClaim CL
LEFT JOIN DataIOMember ME
ON ME.MemberID = CL.MemberID AND ME.mapJobID = @intJobID
LEFT JOIN DataIOIndividualAgreement IA
ON CL.ClaimID = IA.ClaimID AND IA.mapJobID = @intJobID
LEFT JOIN DataIOSTDClaimCoverage STD
  ON  STD.ClaimID = CL.ClaimID
  AND STD.mapJobID  = @intJobID
LEFT JOIN DataIOClaimantInfo CI
ON CL.ClaimID = CI.ClaimID AND CI.mapJobID = @intJobID
LEFT JOIN DataIOClaimStatus CS
ON CL.ClaimID=CS.ClaimID AND CS.mapJobID=@intJobID AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CS.ClaimID AND mapJobId    =@intJobID)
LEFT JOIN carOCIBASClaimStatusMapping M
ON M.BASEventCode = CS.ClaimStatusEventCode AND M.BASTypeCode = CS.ClaimStatusTypeCode AND M.BASReasonCode = CS.ClaimStatusReasonCode
INNER JOIN  @TempTableReportingPeriodPaymentInfo P ON P.ClaimID = CL.ClaimID AND P.NPPRank=1
LEFT JOIN  @TempTableReportingPeriodPaymentInfo P2 ON P2.ClaimID = P.ClaimID AND P2.ClaimPaymentID = P.ClaimPaymentID AND P2.PaymentWeek = P.PaymentWeek AND P2.NPPRank=2
LEFT JOIN  @TempTableReportingPeriodPaymentInfo P3 ON P3.ClaimID = P.ClaimID AND P3.ClaimPaymentID = P.ClaimPaymentID AND P3.PaymentWeek = P.PaymentWeek AND P3.NPPRank=3
LEFT JOIN DataIOTCSDemo TD ON TD.EmployeeTaxpayerID = replace(ME.SSN,'-','')   AND TD.mapJobID = @intJobID
LEFT JOIN dwMapRecord8 R8 ON R8.EmployeeIdentifier = TD.EmployeeID AND R8.mapJobId = @intJobID
AND R8.CustomerIdentifier = (SELECT SourceExternalID
                        FROM mapEmployers me
                        INNER JOIN mapJobs mj
                        ON me.mapEmployersID = mj.mapEmployersID
                        WHERE mj.mapJobsID = @intJobID)

WHERE CL.mapJobID = @intJobID
AND IA.DivisionID NOT IN ('0501','0540','0565')--for non-Iowa report only

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

END TRY

BEGIN CATCH
   --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)
   
   -- Store the Error Message in the var
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   /*****************************************************************************************************************************
    Log Error and Conclude Job Logging to mapDataProcessorMonitor
   *************************************************************************/
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

   RAISERROR(@varMessage, 16, 1)

END CATCH;

RETURN

go
dba.stagetodbo
go
