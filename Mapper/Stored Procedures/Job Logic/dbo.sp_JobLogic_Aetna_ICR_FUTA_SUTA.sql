Create Procedure [stage].[sp_JobLogic_Aetna_ICR_FUTA_SUTA]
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
Purpose : This Proc will run job-specific logic for Aetna_ICR_FUTA_SUTA
		  which is being insourced from OCI as part of the CLI project

Inputs  : ClientID, JobID, TestMode, AuditMode, TrackChanges
Returns : None
Authors : Larry Huse 12/30/2019
Notes   :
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
declare @CustomJobBeginDate datetime

declare @CustomJobEndDate datetime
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

Set @varStoredProc = object_name(@@procid)

/******************************************************************
   Get Include by Policy/Division		TASK0455925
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
		Aetna FUTA- SUTA
		Policy	Product	Divisions to include
		************************************/
		when PolicyID = '00881236' AND DivisionID in (100) then 1
		when PolicyID = '00135036' AND DivisionID in (100) then 1
		when PolicyID = '00135035' AND DivisionID in (100) then 1
		when PolicyID = '00427655' AND DivisionID in (100) then 1
		when PolicyID = '00660838' then 1
		when PolicyID = '00912658' AND DivisionID in (100,110) then 1
		when PolicyID = '00474219' AND DivisionID in (100) then 1
		when PolicyID = '00660845' AND DivisionID in (100) then 1
		when PolicyID = '00474218' AND DivisionID in (100) then 1
		Else 0
	End as Include_PolDiv

into #TmpPolicyDivision
from basIndividualAgreement
where mapJobId = @intJobID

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


/******************************************************************
  Set Custom Job Begin Date
*******************************************************************/
SET @varLogMsg = 'Set Custom Job Begin Date'

EXEC sp_mapGetDBRegValue
@intClientID,
@intJobID,
'CustomJobBeginDate',
@vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
      SET @dtePayrollBeginDate = DATEADD(mm,DATEDIFF(mm,0,DATEADD(mm,-1,@runDate)), 0)
END
ELSE
BEGIN
      SET @dtePayrollBeginDate = CONVERT(datetime, @vcRegValue)
END

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/******************************************************************
  Set Custom Job End Date
*******************************************************************/
SET @varLogMsg = 'Set Custom Job End Date'

EXEC sp_mapGetDBRegValue
@intClientID,
@intJobID,
'CustomJobEndDate',
@vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
      SET @dtePayrollEndDate = DATEADD(ms,-3,DATEADD(mm,DATEDIFF(mm,0,@runDate),0))
END
ELSE
BEGIN
      SET @dtePayrollEndDate = DATEADD(ms,-3,dateadd(dd,1,CONVERT(datetime, @vcRegValue)))
END

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



/******************************************************************
  Create Temp table for Claim List
*******************************************************************/

SET @varLogMsg = 'Create Temp table for Claim List'

CREATE TABLE #ClaimList
(
ClaimID INT,
ClaimPaymentID INT,
TaxContribution DECIMAL(18, 2),
ClaimDate DATE
)

INSERT INTO #ClaimList

--Add LTD Claims
SELECT DISTINCT
LTD.ClaimID,
PS.ClaimPaymentID,
LTD.EmployeeAlterTaxContributionPercent,
PS.ExtractDate

FROM DataIOLTDClaimCoverage LTD
INNER JOIN DataIOClaimPayment CP ON CP.ClaimID = LTD.ClaimID AND CP.mapJobID = LTD.mapJobID
INNER JOIN DataIOClaimPaymentStatus PS ON PS.ClaimID = LTD.ClaimID AND PS.mapJobID = LTD.mapJobID and PS.ClaimPaymentStatusCode not in ('FCOM')
INNER JOIN DataIOClaimPaymentDetail CPD ON CPD.ClaimID = CP.ClaimID AND CPD.ClaimPaymentID = CP.ClaimPaymentID
	AND CPD.mapJobID = CP.mapJobID AND CPD.ExtractDate = PS.ExtractDate

WHERE
LTD.mapJobID = @intJobID
AND PS.ExtractDate BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate
AND CPD.ComponentCode IN ('SSTX','MDTX')
AND PS.ClaimPaymentStatusCode != 'SPND'

UNION

--Add STD Claims
SELECT DISTINCT
STD.ClaimID,
PS.ClaimPaymentID,
STD.EmployeeAlterTaxContributionPercent,
PS.ExtractDate

FROM DataIOSTDClaimCoverage STD
INNER JOIN DataIOClaimPayment CP ON CP.ClaimID = STD.ClaimID AND CP.mapJobID = STD.mapJobID
INNER JOIN DataIOClaimPaymentStatus PS ON PS.ClaimID = STD.ClaimID AND PS.mapJobID = STD.mapJobID and PS.ClaimPaymentStatusCode not in ('FCOM')
INNER JOIN DataIOClaimPaymentDetail CPD ON CPD.ClaimID = CP.ClaimID AND CPD.ClaimPaymentID = CP.ClaimPaymentID
	AND CPD.mapJobID = CP.mapJobID AND CPD.ExtractDate = PS.ExtractDate

WHERE STD.mapJobID = @intJobID
AND PS.ExtractDate BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate
AND CPD.ComponentCode IN ('SSTX','MDTX')
AND PS.ClaimPaymentStatusCode != 'SPND'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Create Temp table for PayType
*******************************************************************/

SET @varLogMsg = 'Create Temp table for PayType'

CREATE TABLE #PayType
(
ClaimID Varchar(10),
ClaimPaymentID Varchar(10),
SickPay DECIMAL(18, 2),
SSMD DECIMAL(18, 2)
)

INSERT INTO #PayType
SELECT DISTINCT
CP.ClaimID, --ClaimID
LST.ClaimPaymentID,
CASE   --Sick Pay
	WHEN COMPRef.ComponentCode != 'Ovpr'
		AND (
		COMPRef.BasicBenefitIndicatorCode = 'Y'
		OR COMPRef.ComponentCode IN ('Bb','Pbb','Rbb','Rhbbb','Mpbb','Stdsib')
		OR COMPRef.ComponentCategoryCode IN ('Off','Red','Add','Ben','Min')
		)
	THEN CP.ComponentAmount
END,
CASE   --SSMD
	WHEN COMPRef.ComponentCode IN ('Sstx','Mdtx')
	THEN CP.ComponentAmount
	ELSE '0'
END
FROM DataIOClaimPaymentDetail CP
INNER JOIN basComponentRefTable COMPRef ON CP.ComponentCode = COMPRef.ComponentCode AND CP.mapJobID = COMPRef .mapJobID
INNER JOIN #ClaimList LST ON CP.ClaimPaymentID = LST.ClaimPaymentID

WHERE CP.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Create Temp table for BenAmount
*******************************************************************/

SET @varLogMsg = 'Create Temp table for BenAmount'

CREATE TABLE #BenAmount
(
ClaimID INT,
ClaimPaymentID INT,
BenAmount DECIMAL(18,2),
ClaimDate DATE
)

INSERT INTO #BenAmount

SELECT DISTINCT
LST.ClaimID,
LST.ClaimPaymentID,
--Start of BenAmount
CASE
	WHEN PS.ClaimPaymentStatusCode IN ('Rcom','Ris','Scom') THEN -1 ELSE 1
END
* (
CASE
	WHEN LST.TaxContribution = 0
	THEN PAY.SickPay
	ELSE (PAY.SSMD * -1)/@FICA
END * 100),
--End of BenAmount
LST.ClaimDate

FROM #ClaimList LST
INNER JOIN #PayType PAY ON LST.ClaimID = PAY.ClaimID AND LST.ClaimPaymentID = PAY.ClaimPaymentID
INNER JOIN DataIOClaimPaymentStatus PS ON LST.ClaimPaymentID = PS.ClaimPaymentID AND LST.ClaimID = PS.ClaimID AND PS.mapJobID=@intJobID
	AND PS.ExtractDate = LST.ClaimDate

	INNER JOIN  #TmpPolicyDivision PolDiv On PolDiv.ClaimID =  PS.ClaimID  and PolDiv.mapJobID = PS.mapJobID And PolDiv.Include_PolDiv = 1

WHERE PS.ClaimPaymentStatusCode != 'SPND' AND PS.ExtractDate BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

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

(SELECT DISTINCT
@intJobID,    -- mapJobID
@intJobRunLogID,   -- mapJobRunLogID
'0',      -- mapDirectionFlag
@intSystemID,    -- mapSystemID
@intClientID,    -- mapClientID
'D',     -- mapRecordType
NULL,     -- mapActionCode
NULL,     -- mapErrorCode
ME.MemberID,   -- KeyField1
RIGHT('0000000000' + CONVERT(VARCHAR,CAST(Round(SUM(isnull(AMT.BenAmount,0)),0)AS INT)),10), -- KeyField2
CONVERT(VARCHAR(20),AMT.ClaimDate,112), -- KeyField3

LEFT(UPPER(ME.NameFirst),1)+''+UPPER(ME.NameLast), -- Field1
REPLACE(ME.SSN,'-',''),   -- Field2
NULL,    -- Field3
CASE
	WHEN SUM(AMT.BenAmount) < 0 -- If it's a negative number we need to have the minus at the begining of the field
	THEN '-' + RIGHT('0000000' + CONVERT(VARCHAR,CAST(Round(SUM(isnull(AMT.BenAmount,0))*-1,0)AS INT)),9)
	WHEN RIGHT(SUM(AMT.BenAmount),2) = '50' -- If it's .50 we need to round down
	THEN RIGHT('0000000000' + CONVERT(VARCHAR,CAST(FLOOR(SUM(isnull(AMT.BenAmount,0)))AS INT)),10)
	ELSE ISNULL(RIGHT('0000000000' + CONVERT(VARCHAR,CAST(Round(SUM(isnull(AMT.BenAmount,0)),0)AS INT)),10),'0000000000')
END,     -- Field4
CONVERT(VARCHAR(20),AMT.ClaimDate,112)    -- Field5

FROM #BenAmount AMT
INNER JOIN DataIOClaimantInfo CL  ON AMT.ClaimID=CL.ClaimID AND CL.mapJobID=@intJobID
INNER JOIN DataIOMember ME On  ME.SubscriberID = CL.SubscriberID and ME.mapJobID = CL.mapJobID
     INNER JOIN  #TmpPolicyDivision PolDiv On PolDiv.ClaimID =  CL.ClaimID  and PolDiv.mapJobID = CL.mapJobID And PolDiv.Include_PolDiv = 1

GROUP BY
ME.MemberID,
ME.SSN,
ME.NameFirst,
ME.NameLast,
AMT.ClaimDate
)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

Return

ErrorHandler:
		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)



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
Go
DBA.StageToDBO
GO
