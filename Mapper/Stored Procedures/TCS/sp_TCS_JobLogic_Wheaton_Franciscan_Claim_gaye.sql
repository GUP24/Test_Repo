CREATE PROCEDURE [STAGE].[sp_TCS_JobLogic_Wheaton_Franciscan_Claim_gaye] 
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

/*****************************************************************************************************************************
Purpose :   This Proc will run logic for Wheaton Franciscan Claim File  (Job Id: 2713)

Returns :   None

Authors :   S. Dwyer   12/07/2012

History:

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
 Determine Current Reporting Period Start & End Dates
*****************************************************************************************************************************/

SET  @varLogMsg = ' Determime Current Reporting Period '

SET  @dtePayrollEndDate = dbo.mapGetBusinessDate (12,101)
SET  @dtePayrollBeginDate =DATEADD(DAY,-6,  @dtePayrollEndDate)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg






/*****************************************************************************************************************************
Create Temporary Table of Reporting Periods
*****************************************************************************************************************************/

SET  @varLogMsg = ' Create Temporary Table of Reporting Periods '

--SET @startDate = DATEADD(WK, -51, DATEADD(DAY, -6, dbo.mapGetBusinessDate(12,101)))
SET @startDate = DATEADD(WK, -50, DATEADD(DAY,-6,  @dtePayrollEndDate)  )

/*we have this already from above so going to remove this
SET @endDate = dbo.mapGetBusinessDate (12,101);
*/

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
    WHERE DATE < @dtePayrollEndDate   /*changed */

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
WHERE CP.mapJobID = @intJobID  AND CP.PaymentPeriodBeginDate <= @dtePayrollEndDate    AND CP.PaymentTypeCode NOT IN('RIS')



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
    NPPEndDate datetime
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
    NPPEndDate
)


SELECT  P.ClaimPaymentID,
        P.ClaimID,
        P.PaymentStartDate,
        P.PaymentEndDate,
        RP.PayPeriodBeginDate,
        RP.PayPeriodEndDate,
        RP.PaymentWeek,
        DATEDIFF
        (DAY,
  DBO.mapMaxDate(P.PaymentStartDate,RP.PayPeriodBeginDate),
        DBO.mapMinDate(P.PaymentEndDate,RP.PayPeriodEndDate)
      )+1,
        DBO.mapMaxDate(P.PaymentStartDate,RP.PayPeriodBeginDate),
        DBO.mapMinDate(P.PaymentEndDate,RP.PayPeriodEndDate),
        CASE WHEN CPD.BeginDate IS NOT NULL THEN DBO.mapMax3Date(P.PaymentStartDate,RP.PayPeriodBeginDate,CPD.BeginDate)END ,
        CASE WHEN CPD.BeginDate IS NOT NULL THEN DBO.mapMin3Date(P.PaymentEndDate,RP.PayPeriodEndDate,CPD.EndDate) END


FROM @TempTablePaymentInfo P INNER JOIN @TempTableReportingPeriodInfo RP
ON
(
  RP.PayPeriodBeginDate BETWEEN P.PaymentStartDate and P.PaymentEndDate
  OR
  RP.PayPeriodEndDate BETWEEN P.PaymentStartDate and P.PaymentEndDate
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
    ,CL.ClaimID                                                                     --Claim Number
    ,TD.EmployeeID                                                                  --EEID
    ,(RTRIM(ME.NameLast) +' '+ RTRIM(ME.NameFirst) +' '+ LEFT(ME.NameMiddle, 1))    --Claimant Name
    ,ME.SSN                                                                         --SSN
    ,M.OCICurrentStatus                                                             --Current Status
    ,IA.DivisionID                                                                  --Division #
    ,R8.ProcessLevelCode                                                            --Process Level
    ,R8.DepartmentCode                                                              --Dept #
    ,R8.SalaryClassIdentifier                                                       --Salary Y/N
    ,CONVERT(VARCHAR(20), CI.DisabilityBeginDate ,101)                              --Disability Date
    ,CONVERT(VARCHAR(20),DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)),101)                               --Benefit Begin Date
    ,CONVERT(VARCHAR(20), P.NPPStartDate ,101)                                       --Non-Payable Start Date
    ,CONVERT(VARCHAR(20), P.NPPEndDate,101)                                          --Non-Payable End Date
    ,CONVERT(VARCHAR(20), CI.PartTimeRTWDate ,101)                                  --Part Time RTW Date
    ,CONVERT(VARCHAR(20),P.ActualPaymentStartDate,101)
   ,CONVERT(VARCHAR(20),P.ActualPaymentEndDate,101)
    ,CONVERT(VARCHAR(20),CI.DisabilityCertifyEndDate  ,101)                         --Approved Through Date
    ,P.DaysPayable-

    ISNULL(DATEDIFF(DAY,P.NPPStartDate,P.NPPEndDate)+1,0)                           --DaysPayable
    ,R8.FTE                                                                         --FTE
    ,R8.PayRate                                                                     --Pay Rate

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
INNER JOIN  @TempTableReportingPeriodPaymentInfo P ON P.ClaimID = CL.ClaimID

LEFT JOIN dwMapRecord8 R8 ON R8.TaxpayerIdentifier = replace(ME.SSN,'-','')
AND R8.CustomerIdentifier = (SELECT SourceExternalID
                        FROM mapEmployers me
                        INNER JOIN mapJobs mj
                        ON me.mapEmployersID = mj.mapEmployersID
                        WHERE mj.mapJobsID = @intJobID)
LEFT JOIN DataIOTCSDemo TD ON TD.EmployeeTaxpayerID = replace(ME.SSN,'-','')
AND TD.CustomerNumber = (SELECT SourceExternalID
                        FROM mapEmployers me
                        INNER JOIN mapJobs mj
                        ON me.mapEmployersID = mj.mapEmployersID
                        WHERE mj.mapJobsID = @intJobID)

WHERE CL.mapJobID = @intJobID
--AND IA.DivisionID IN ('0501','0540','0565')--for Iowa report only
--AND IA.DivisionID NOT IN ('0501','0540','0565')--for All others report only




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
