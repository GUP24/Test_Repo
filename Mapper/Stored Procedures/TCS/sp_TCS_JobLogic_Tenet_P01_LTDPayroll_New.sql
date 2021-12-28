CREATE PROCEDURE [STAGE].[sp_TCS_JobLogic_Tenet_P01_LTDPayroll_New]
(
	@intClientID		as int,
	@intJobID			as int,
	@intSystemID		as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)

AS

/******************************************************************
Purpose : This Proc will run job-specific logic for the Tenet P01  Payroll File

Inputs  :	@intClientID
			@intJobID
			@intSystemID
			@intJobRunLogID
			@intTestMode
			@intAuditMode
			@intTrackChanges

Returns :   None

Authors :	G FINN 17-Jan-2011

History:	Jeremy Gannaway			10/07/2013
			-Replaced CTEs with Temp Tables to improve performance
Notes:

*******************************************************************/

DECLARE @varMessage VARCHAR(255)
DECLARE @varSPName VARCHAR(100)

DECLARE @varLogMsg  VARCHAR(500)

DECLARE @dteCurrentDate DATETIME
DECLARE @dtePayrollBeginDate DATETIME
DECLARE @dtePayrollEndDate DATETIME

/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intSystemID int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 22027
 SET  @intJobID    = 1472
 SET  @intSystemID  = 3
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 1
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

BEGIN TRY

SET DATEFORMAT MDY

SET @varSPName = 'sp_TCS_JobLogic_Tenet_P01_LTDPayroll_New'

/******************************************************************
  Get Prior Weekly Pay Period Dates -> Previous Friday - Thurday
*******************************************************************/

SET @varLogMsg = 'Get Prior Weekly Pay Period Dates'

SET @dtePayrollEndDate = dbo.mapGetBusinessDate(10,101)
SET @dtePayrollBeginDate = DATEADD(day,-6,@dtePayrollEndDate)
SET @dtePayrollEndDate = @dtePayrollEndDate + '23:59:59.000'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Detail Record Mapping
*******************************************************************/

SET @varLogMsg = 'Detail Record Mapping';

--Create temp tables to store data
SELECT DISTINCT
	LTD.ClaimID,
	REPLACE(MEM.SSN,'-','') as SSN,
	ISNULL(DATEADD(DAY,1,LTD.UserEliminationPeriodEndDate),DATEADD(DAY,1,LTD.PlanEliminationPeriodEndDate)) as BenefitBeginDate,
	CASE 
		WHEN (MAX(CP.PaymentPeriodEndDate) > @dtePayrollEndDate) OR MAX(CP.PaymentPeriodEndDate) IS NULL OR CS.ClaimStatusEventCode='OP' THEN '00000000' 
		ELSE REPLACE(CONVERT(varchar(10), MAX(CP.PaymentPeriodEndDate), 110),'-','') 
	END as BenefitEndDate,
	RTRIM(MEM.NameLast) + ', ' + RTRIM(MEM.NameFirst) + ' ' + RTRIM(MEM.NameMiddle) as EmployeeName
INTO #LTDClaims
FROM DataIOLTDClaimCoverage LTD
	INNER JOIN DataIOClaimStatus CS
		ON LTD.ClaimID = CS.ClaimID
		AND LTD.mapJobID = CS.mapJobID
	LEFT JOIN DataIOClaimPayment CP
		ON LTD.ClaimID = CP.ClaimID
		AND LTD.mapJobID = CP.mapJobID
	INNER JOIN DataIOMember MEM
		ON LTD.MemberID = MEM.MemberID 
		AND LTD.mapJobID = MEM.mapJobID
WHERE LTD.mapJobID = @intJobID 
	AND LTD.mapErrorCode IS NULL
	And CS.ClaimStatusEventCode='OP'
GROUP BY LTD.ClaimID,MEM.SSN, LTD.UserEliminationPeriodEndDate, LTD.PlanEliminationPeriodEndDate, MEM.NameLast, MEM.NameFirst, MEM.NameMiddle, CS.ClaimStatusEventCode, CS.ClaimStatusTypeCode

SELECT DISTINCT
	CPD.ClaimId,
	CPD.BeginDate,
	CPD.EndDate,
	ROW_NUMBER() OVER (PARTITION BY CPD.ClaimId order by CPD.BeginDate ASC) AS RowNumber,
	(SELECT COUNT(*) FROM DataIOClaimPaymentDetail WHERE ClaimID=CPD.ClaimID AND mapJobID = @intJobID AND  CPD.BeginDate <=@dtePayrollEndDate  ) as TotalNumberRows
INTO #NonPayablePeriods
FROM DataIOClaimPaymentDetail CPD
	INNER JOIN #LTDClaims LTD 
		ON LTD.ClaimId = CPD.ClaimID
WHERE CPD.mapJobID = @intJobID 
	AND CPD.BeginDate <=@dtePayrollEndDate

--Insert the Data into the DATAIOGeneric Table
INSERT INTO  DataIOGeneric
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 KeyField2,
 KeyField3,
 Field1,
 Field3,
 Field4,
 Field5
)
SELECT DISTINCT
 @intJobID,					-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 @intSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 LTD.SSN,					-- KeyField1
 LTD.ClaimId,				-- KeyField2
 LTD.BenefitBeginDate,		-- KeyField3
 LTD.SSN,					-- Field1
 LTD.EmployeeName,			-- Field3
 REPLACE(CONVERT(varchar(10), LTD.BenefitBeginDate, 110),'-',''),	-- Field4
 LTD.BenefitEndDate			-- Field5
FROM
 #LTDClaims LTD
WHERE
 NOT Exists (SELECT TOP 1 * FROM #NonPayablePeriods NPP WHERE  NPP.ClaimID = LTD.ClaimID)

UNION

SELECT DISTINCT
 @intJobID,					-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 @intSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 LTD.SSN,					-- KeyField1
 LTD.ClaimID,				-- KeyField2
 LTD.BenefitBeginDate,		-- KeyField3
 LTD.SSN,					-- Field1
 LTD.EmployeeName,			-- Field3
 REPLACE(CONVERT(varchar(10), LTD.BenefitBeginDate, 110),'-',''),			-- Field4
 REPLACE(CONVERT(varchar(10), DATEADD(day,-1,NPP.BeginDate), 110),'-','')	-- Field5

FROM
 #NonPayablePeriods NPP
INNER JOIN
 #LTDClaims LTD
ON
 LTD.ClaimId = NPP.ClaimID
WHERE
 NPP.RowNumber=1

UNION

SELECT DISTINCT
 @intJobID,					-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 @intSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 LTD.SSN,					-- KeyField1
 LTD.ClaimID,				-- KeyField2
 DATEADD(day,1,NPP.EndDate),-- KeyField3
 LTD.SSN,					-- Field1
 LTD.EmployeeName,			-- Field3
 REPLACE(CONVERT(varchar(10), DATEADD(day,1,NPP.EndDate), 110),'-',''),		-- Field4
 LTD.BenefitEndDate			-- Field5


FROM
 #NonPayablePeriods NPP
INNER JOIN
 #LTDClaims LTD
ON
 LTD.ClaimId = NPP.ClaimID
WHERE
 NPP.RowNumber=NPP.TotalNumberRows  AND DATEADD(day,1,NPP.EndDate) <=@dtePayrollEndDate

UNION

SELECT DISTINCT
 @intJobID,					-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 @intSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 LTD.SSN,					-- KeyField1
 LTD.ClaimID,				-- KeyField2
(SELECT  DATEADD(day,1,EndDate) FROM #NonPayablePeriods WHERE RowNumber = NPP.RowNumber-1 AND ClaimID = NPP.ClaimID),	-- KeyField3
 LTD.SSN,					-- Field1
 LTD.EmployeeName,			-- Field3
 (SELECT  REPLACE(CONVERT(varchar(10), DATEADD(day,1,EndDate), 110),'-','') FROM #NonPayablePeriods WHERE RowNumber = NPP.RowNumber-1 AND ClaimID = NPP.ClaimID),	-- Field4
 REPLACE(CONVERT(varchar(10), DATEADD(day,-1,NPP.BeginDate), 110),'-','')	-- Field4

FROM
 #NonPayablePeriods NPP
INNER JOIN
 #LTDClaims LTD
ON
 LTD.ClaimId = NPP.ClaimID
WHERE
 NPP.RowNumber <>1  AND DATEADD(day,1,(SELECT  DATEADD(day,1,EndDate) FROM #NonPayablePeriods WHERE RowNumber = NPP.RowNumber-1 AND ClaimID = NPP.ClaimID)) <=@dtePayrollEndDate

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

DROP TABLE #LTDClaims
DROP TABLE #NonPayablePeriods

END TRY

BEGIN CATCH

   --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   /*************************************************************************
    Log Error and Conclude Job Logging to mapDataProcessorMonitor
   *************************************************************************/
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

   RAISERROR(@varMessage, 16, 1)

END CATCH

go
dba.stagetodbo
go
