CREATE PROCEDURE stage.sp_JobLogic_CRA_NGC_Integrated_STD_LTD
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
Purpose :	This Proc will run custom logic for the NGC Integrated 
			STD/LTD Report

Inputs  :	ClientID
			JobID
			SystemID
			JobRunLogID
			TestMode
			AuditMode
			TrackChanges

Returns :   None

Authors :	Jeremy Gannaway			11/14/2014

History	:

Notes	:	

DECLARE @intClientID int
DECLARE @intJobID int
DECLARE @intJobRunLogID int
DECLARE @intTestMode int
DECLARE @intAuditMode int
DECLARE @intTrackChanges int
DECLARE @intSystemID int

SET @intClientID = 20023
SET @intJobID = 3703
SET @intJobRunLogID = -1
SET @intTestMode = 1
SET @intAuditMode = 0
SET @intTrackChanges = 0
SEt @intSystemID = 0

exec sp_JobLogic_CRA_NGC_Integrated_STD_LTD	@intClientID,
											@intJobID,
											@intSystemID,
											@intJobRunLogID,
											@intTestMode,
											@intAuditMode,
											@intTrackChanges

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(255)
DECLARE @varSPName			varchar(50)

DECLARE @varStoredProc		varchar(200)
DECLARE @varLogMsg			varchar(500)
DECLARE @vcRegValue			varchar(255)

DECLARE @dtRunDate			datetime
DECLARE @dtReportBeginDate	datetime
DECLARE @dtReportEndDate	datetime

SET @varStoredProc = 'sp_JobLogic_CRA_NGC_Integrated_STD_LTD'

BEGIN TRY

/******************************************************************
  Get Run Date
*******************************************************************/
SET @varLogMsg = 'Get Run Date'

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'JobRunDate',
							@vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @dtRunDate = GETDATE()
END
ELSE
BEGIN
	SET @dtRunDate = CONVERT(datetime, @vcRegValue)
END

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtRunDate, 120)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Get Report Period Dates
*******************************************************************/
SET @varLogMsg = 'Get Report Period Dates'

SET @dtReportEndDate = CONVERT(DATETIME, CONVERT(DATE, @dtRunDate)) + '23:59:59.997'
SET @dtReportEndDate = DATEADD(DAY, -1, @dtReportEndDate)

EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'LastRunDate', @vcRegValue Output

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @dtReportBeginDate = DATEADD(DAY,-7, CONVERT(DATE, @dtRunDate))
END
ELSE
BEGIN
	SET @dtReportBeginDate = CONVERT(DATE, @vcRegValue)
END

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtReportBeginDate, 120) + ' - ' + CONVERT(VARCHAR, @dtReportEndDate, 120)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  STD Record Mapping
*******************************************************************/

SET @varLogMsg = 'STD Record Mapping'

INSERT INTO DataIOGenericBAS
	([mapJobID]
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
	,[Field21])
SELECT DISTINCT 
	 @intJobID														-- [mapJobID]
	,@intJobRunLogID												-- [mapJobRunLogID]
	,0																-- [mapDirectionFlag]
	,@intSystemID													-- [mapSystemID]
	,@intClientID													-- [mapClientID]
	,'STD'															-- [mapRecordType]
	,NULL															-- [mapActionCode]
	,NULL															-- [mapErrorCode]

	,C.ClaimID														-- [KeyField1]
	,C.ClaimID														-- [KeyField2]
	,C.ClaimID														-- [KeyField3]
	,CASE															-- Claim Number
		WHEN LEN(C.SourceSystemClaimID) > 9 THEN SUBSTRING(C.SourceSystemClaimID, 2, LEN(C.SourceSystemClaimID) - 1)
		ELSE REPLACE(STR(C.SourceSystemClaimID, 9), ' ','0')
	 END
	,REPLACE(ME.SSN,'-','')											-- SSN
	,RTRIM(ME.NameLast)												-- Last Name
	,RTRIM(ME.NameFirst)											-- First Name
	,CONVERT(VARCHAR(10), CI.EmployeeHireDate, 101)					-- Date of Hire
	,IA.PolicyID													-- Policy Number
	,IA.DivisionID													-- Division
	,NULL															-- Division - Name
	,CONVERT(VARCHAR(10), CLI.LastWorkDate, 101)					-- Date Last Worked
	,CONVERT(VARCHAR(10), CLI.DisabilityBeginDate, 101)				-- Disability Date
	,CASE															-- Benefit Begin Date
		WHEN STD.UserEliminationPeriodEndDate IS NULL 
		THEN CONVERT(VARCHAR(10), DATEADD(d, 1, STD.PlanEliminationPeriodEndDate), 101)
		ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, STD.UserEliminationPeriodEndDate), 101)
	 END
	,CONVERT(VARCHAR(10), CLI.DisabilityCertifyEndDate, 101)		-- Approved Through Date
	,RTRIM(CCS.NameLast) + ', ' + RTRIM(CCS.NameFirst)				-- Disability Benefit Specialist
	,CASE															-- Maxiumum Duration Date
		WHEN STD.UserMaximumDurationDate IS NOT NULL 
		THEN CONVERT(VARCHAR(10), STD.UserMaximumDurationDate, 101)
		ELSE CONVERT(VARCHAR(10), STD.PlanMaximumDurationDate, 101)
	 END
	,CONVERT(VARCHAR(10), C.LastPaymentEndDate, 101)				-- Paid Through Date
	,NULL															-- Last Payment Date
	,CASE															-- Current Status Date
		WHEN M.OCICurrentStatus = 'Closed' THEN CONVERT(VARCHAR(10), CS.ClaimStatusEffectiveDate, 101)
		ELSE ISNULL(CASE															
				WHEN STD.UserEliminationPeriodEndDate IS NULL 
				THEN CONVERT(VARCHAR(10), DATEADD(d, 1, STD.PlanEliminationPeriodEndDate), 101)
				ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, STD.UserEliminationPeriodEndDate), 101)
			END, CONVERT(VARCHAR(10), C.ClaimReceiveDate, 101))
	 END
	,M.OCICurrentStatus												-- Status	
	,M.OCIStatusReason												-- Status Reason
	,CLI.OccupationRelatedCode										-- Work Related
	,CASE															-- Weekly Salary
		WHEN LEFT(STD.EarningsFrequencyModeCode, 1) = 'W' THEN STD.PlanEarningsAmount
		ELSE 0.00
	 END
FROM DataIOClaim C
	INNER JOIN DataIOIndividualAgreement IA
		ON C.ClaimID = IA.ClaimID
		AND C.mapJobID = IA.mapJobID
	INNER JOIN DataIOMember ME
		ON C.MemberID = ME.MemberID
		AND C.mapJobID = ME.mapJobID
	INNER JOIN DataIOClaimantInfo CLI
		ON C.ClaimID = CLI.ClaimID
		AND C.mapJobID = CLI.mapJobID
	INNER JOIN DataIOInsuredClaimInfo CI
		ON C.ClaimID = CI.ClaimID
		AND C.mapJobID = CI.mapJobID
	INNER JOIN DataIOSTDClaimCoverage STD
		ON C.ClaimID = STD.ClaimID
		AND C.mapJobID = STD.mapJobID
	INNER JOIN DataIOClaimStatus CS
		ON C.ClaimID = CS.ClaimID
		AND C.mapJobID = CS.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode
	LEFT JOIN DataIOMember CCS
		ON C.UserID = CCS.LoginUserName
		AND C.mapJobID = CCS.mapJobID
WHERE C.mapJobID = @intJobID
	AND C.AdminAreaCode IN ('STD','SIS')
	AND CCS.LoginUserName IS NOT NULL	

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  STD Record Mapping - Last Payment Date
*******************************************************************/

SET @varLogMsg = 'STD Record Mapping - Last Payment Date'

UPDATE D
SET Field16 = CONVERT(VARCHAR(10), mCP.maxTime, 101)
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 ClaimID
					,MAX(ClaimPaymentRecordCreateTimestamp) as maxTime
				FROM DataIOClaimPayment
				WHERE mapJobID = @intJobID
				GROUP BY ClaimID) as mCP
		ON mCP.ClaimID = D.KeyField1
WHERE D.mapJobID = @intJobID
	--AND D.mapRecordType = 'STD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  STD Record Mapping - Gross Benefit Amount
*******************************************************************/

SET @varLogMsg = 'STD Record Mapping - Gross Benefit Amount'

UPDATE D
SET Field22 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CPD.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CPD.ComponentAmount * -1 
						ELSE CPD.ComponentAmount 
					 END) as Total 
				FROM DataIOClaimPaymentDetail CPD
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CPD.mapJobID
						AND CPS.ClaimID = CPD.ClaimID
						AND CPS.ClaimPaymentID = CPD.ClaimPaymentID
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode IN 
					(
						SELECT DISTINCT ComponentCode
						FROM basComponentRefTable
						WHERE mapJobID = @intJobID
							AND ComponentCategoryCode IN ('ADD','BEN')
					)
				GROUP BY CPD.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	--AND D.mapRecordType = 'STD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  STD Record Mapping - Deductions
*******************************************************************/

SET @varLogMsg = 'STD Record Mapping - Deductions'

UPDATE D
SET Field23 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CPD.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CPD.ComponentAmount * -1 
						ELSE CPD.ComponentAmount 
					 END) as Total 
				FROM DataIOClaimPaymentDetail CPD
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CPD.mapJobID
						AND CPS.ClaimID = CPD.ClaimID
						AND CPS.ClaimPaymentID = CPD.ClaimPaymentID
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode IN 
					(
						SELECT DISTINCT ComponentCode
						FROM basComponentRefTable
						WHERE mapJobID = @intJobID
							AND (ComponentTypeCode = 'DST' OR ComponentCategoryCode = 'RED')
					)
				GROUP BY CPD.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	--AND D.mapRecordType = 'STD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  STD Record Mapping - State Disability Offset
*******************************************************************/

SET @varLogMsg = 'STD Record Mapping - State Disability Offset'

UPDATE D
SET Field24 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CPD.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CPD.ComponentAmount * -1 
						ELSE CPD.ComponentAmount 
					 END) as Total 
				FROM DataIOClaimPaymentDetail CPD
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CPD.mapJobID
						AND CPS.ClaimID = CPD.ClaimID
						AND CPS.ClaimPaymentID = CPD.ClaimPaymentID
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode ='SD'
				GROUP BY CPD.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	--AND D.mapRecordType = 'STD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  STD Record Mapping - WC Offset
*******************************************************************/

SET @varLogMsg = 'STD Record Mapping - WC Offset'

UPDATE D
SET Field25 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CPD.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CPD.ComponentAmount * -1 
						ELSE CPD.ComponentAmount 
					 END) as Total 
				FROM DataIOClaimPaymentDetail CPD
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CPD.mapJobID
						AND CPS.ClaimID = CPD.ClaimID
						AND CPS.ClaimPaymentID = CPD.ClaimPaymentID
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode IN ('WCP','WCT')
				GROUP BY CPD.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	--AND D.mapRecordType = 'STD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  STD Record Mapping - Total Offsets
*******************************************************************/

SET @varLogMsg = 'STD Record Mapping - Total Offsets'

UPDATE D
SET Field26 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CPD.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CPD.ComponentAmount * -1 
						ELSE CPD.ComponentAmount 
					 END) as Total 
				FROM DataIOClaimPaymentDetail CPD
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CPD.mapJobID
						AND CPS.ClaimID = CPD.ClaimID
						AND CPS.ClaimPaymentID = CPD.ClaimPaymentID
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode IN 
					(
						SELECT DISTINCT ComponentCode
						FROM basComponentRefTable
						WHERE mapJobID = @intJobID
							AND ComponentCategoryCode = 'OFF'
					)
				GROUP BY CPD.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	--AND D.mapRecordType = 'STD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  STD Record Mapping - Claimant Check Amount
*******************************************************************/

SET @varLogMsg = 'STD Record Mapping - Claimant Check Amount'

UPDATE D
SET Field27 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CP.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CP.ClaimPaymentAmount * -1 
						ELSE CP.ClaimPaymentAmount 
					 END) as Total
				FROM DataIOClaimPayment CP
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CP.mapJobID
						AND CPS.ClaimID = CP.ClaimID
						AND CPS.ClaimPaymentID = CP.ClaimPaymentID
				WHERE CP.mapJobID = @intJobID
				GROUP BY CP.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  STD Record Mapping - Total Paid To Date
*******************************************************************/

SET @varLogMsg = 'STD Record Mapping - Total Paid To Date'

UPDATE D
SET Field28 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CP.ClaimID
					,SUM(CP.ClaimPaymentAmount) as Total
				FROM basClaimPayment CP
				WHERE CP.mapJobID = @intJobID
				GROUP BY CP.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  STD Record Mapping - Partial Indicator
*******************************************************************/

SET @varLogMsg = 'STD Record Mapping - Partial Indicator'

UPDATE D
SET Field29 = 'Y'
FROM DataIOGenericBAS D
	INNER JOIN (SELECT DISTINCT CPD.ClaimID
				FROM basClaimPaymentDetail CPD
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode IN ('PBB','RBB','RHBBB')) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  LTD Record Mapping
*******************************************************************/

SET @varLogMsg = 'LTD Record Mapping'

INSERT INTO DataIOGenericBAS
	([mapJobID]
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
	,[Field20])
SELECT DISTINCT 
	 @intJobID														-- [mapJobID]
	,@intJobRunLogID												-- [mapJobRunLogID]
	,0																-- [mapDirectionFlag]
	,@intSystemID													-- [mapSystemID]
	,@intClientID													-- [mapClientID]
	,'LTD'															-- [mapRecordType]
	,NULL															-- [mapActionCode]
	,NULL															-- [mapErrorCode]

	,C.ClaimID														-- [KeyField1]
	,C.ClaimID														-- [KeyField2]
	,C.ClaimID														-- [KeyField3]
	,CASE															-- Claim Number
		WHEN IA.PolicyID IN ('00517057','00518531','00587460','00587462','00587755','00588225') THEN
		CASE
			WHEN LEN(C.SourceSystemClaimID) > 9 THEN SUBSTRING(C.SourceSystemClaimID, 2, LEN(C.SourceSystemClaimID) - 1)
			ELSE REPLACE(STR(C.SourceSystemClaimID, 9), ' ','0')
		END
		ELSE C.SourceSystemClaimID
	 END
	,REPLACE(ME.SSN,'-','')											-- SSN
	,RTRIM(ME.NameLast)												-- Last Name
	,RTRIM(ME.NameFirst)											-- First Name
	,CONVERT(VARCHAR(10), CI.EmployeeHireDate, 101)					-- Date of Hire
	,IA.PolicyID													-- Policy Number
	,IA.DivisionID													-- Division
	,NULL															-- Division - Name
	,CONVERT(VARCHAR(10), CLI.LastWorkDate, 101)					-- Date Last Worked
	,CONVERT(VARCHAR(10), CLI.DisabilityBeginDate, 101)				-- Disability Date
	,CASE															-- Benefit Begin Date
		WHEN LTD.UserEliminationPeriodEndDate IS NULL 
		THEN CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.PlanEliminationPeriodEndDate), 101)
		ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.UserEliminationPeriodEndDate), 101)
	 END
	,RTRIM(CCS.NameLast) + ', ' + RTRIM(CCS.NameFirst)				-- Disability Benefit Specialist
	,CASE															-- Maxiumum Duration Date
		WHEN LTD.UserMaximumDurationDate IS NOT NULL 
		THEN CONVERT(VARCHAR(10), LTD.UserMaximumDurationDate, 101)
		ELSE CONVERT(VARCHAR(10), LTD.PlanMaximumDurationDate, 101)
	 END
	,CONVERT(VARCHAR(10), C.LastPaymentEndDate, 101)				-- Paid Through Date
	,CONVERT(VARCHAR(10), ME.DeathDate, 101)						-- Date of Death
	,CASE															-- Current Status Date
		WHEN M.OCICurrentStatus = 'Closed' THEN CONVERT(VARCHAR(10), CS.ClaimStatusEffectiveDate, 101)
		ELSE ISNULL(CASE															
				WHEN LTD.UserEliminationPeriodEndDate IS NULL 
				THEN CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.PlanEliminationPeriodEndDate), 101)
				ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.UserEliminationPeriodEndDate), 101)
			END, CONVERT(VARCHAR(10), C.ClaimReceiveDate, 101))
	 END
	,M.OCICurrentStatus												-- Status	
	,M.OCIStatusReason												-- Status Reason
	,CLI.OccupationRelatedCode										-- Work Related
	,CASE															-- Monthly Salary
		WHEN LEFT(LTD.EarningsFrequencyModeCode, 1) = 'M' THEN LTD.PlanEarningsAmount
		WHEN LEFT(LTD.EarningsFrequencyModeCode, 1) = 'W' THEN LTD.PlanEarningsAmount * 52.0
		WHEN LEFT(LTD.EarningsFrequencyModeCode, 1) = 'B' THEN LTD.PlanEarningsAmount * 26.0
		WHEN LEFT(LTD.EarningsFrequencyModeCode, 1) = 'H' THEN LTD.PlanEarningsAmount * 2080.0
		WHEN LEFT(LTD.EarningsFrequencyModeCode, 1) IN ('A','S') THEN LTD.PlanEarningsAmount / 12.0
		ELSE 0.00
	 END
FROM DataIOClaim C
	INNER JOIN DataIOIndividualAgreement IA
		ON C.ClaimID = IA.ClaimID
		AND C.mapJobID = IA.mapJobID
	INNER JOIN DataIOMember ME
		ON C.MemberID = ME.MemberID
		AND C.mapJobID = ME.mapJobID
	INNER JOIN DataIOClaimantInfo CLI
		ON C.ClaimID = CLI.ClaimID
		AND C.mapJobID = CLI.mapJobID
	INNER JOIN DataIOInsuredClaimInfo CI
		ON C.ClaimID = CI.ClaimID
		AND C.mapJobID = CI.mapJobID
	INNER JOIN DataIOLTDClaimCoverage LTD
		ON C.ClaimID = LTD.ClaimID
		AND C.mapJobID = LTD.mapJobID
	INNER JOIN DataIOClaimStatus CS
		ON C.ClaimID = CS.ClaimID
		AND C.mapJobID = CS.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode
	LEFT JOIN DataIOMember CCS
		ON C.UserID = CCS.LoginUserName
		AND C.mapJobID = CCS.mapJobID
WHERE C.mapJobID = @intJobID
	AND CCS.LoginUserName IS NOT NULL
	AND C.AdminAreaCode IN ('LTD','SIL')

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  LTD Record Mapping - Basic Benefit Amount
*******************************************************************/

SET @varLogMsg = 'LTD Record Mapping - Basic Benefit Amount'

UPDATE D
SET Field21 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CPD.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CPD.ComponentAmount * -1 
						ELSE CPD.ComponentAmount 
					 END) as Total 
				FROM DataIOClaimPaymentDetail CPD
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CPD.mapJobID
						AND CPS.ClaimID = CPD.ClaimID
						AND CPS.ClaimPaymentID = CPD.ClaimPaymentID
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode IN 
					(
						SELECT DISTINCT ComponentCode
						FROM basComponentRefTable
						WHERE mapJobID = @intJobID
							AND ComponentCategoryCode IN ('ADD','BEN')
					)
				GROUP BY CPD.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'LTD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  LTD Record Mapping - Deductions
*******************************************************************/

SET @varLogMsg = 'LTD Record Mapping - Deductions'

UPDATE D
SET Field22 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CPD.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CPD.ComponentAmount * -1 
						ELSE CPD.ComponentAmount 
					 END) as Total 
				FROM DataIOClaimPaymentDetail CPD
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CPD.mapJobID
						AND CPS.ClaimID = CPD.ClaimID
						AND CPS.ClaimPaymentID = CPD.ClaimPaymentID
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode IN 
					(
						SELECT DISTINCT ComponentCode
						FROM basComponentRefTable
						WHERE mapJobID = @intJobID
							AND (ComponentTypeCode = 'DST' OR ComponentCategoryCode = 'RED')
					)
				GROUP BY CPD.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'LTD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  LTD Record Mapping - SS Offset
*******************************************************************/

SET @varLogMsg = 'LTD Record Mapping - SS Offset'

UPDATE D
SET Field23 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CPD.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CPD.ComponentAmount * -1 
						ELSE CPD.ComponentAmount 
					 END) as Total 
				FROM DataIOClaimPaymentDetail CPD
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CPD.mapJobID
						AND CPS.ClaimID = CPD.ClaimID
						AND CPS.ClaimPaymentID = CPD.ClaimPaymentID
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode IN ('FSS','PSS','ETSS','SSR')
				GROUP BY CPD.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'LTD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  LTD Record Mapping - WC Offset
*******************************************************************/

SET @varLogMsg = 'LTD Record Mapping - WC Offset'

UPDATE D
SET Field24 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CPD.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CPD.ComponentAmount * -1 
						ELSE CPD.ComponentAmount 
					 END) as Total 
				FROM DataIOClaimPaymentDetail CPD
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CPD.mapJobID
						AND CPS.ClaimID = CPD.ClaimID
						AND CPS.ClaimPaymentID = CPD.ClaimPaymentID
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode IN ('WCP','WCT')
				GROUP BY CPD.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'LTD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  LTD Record Mapping - Total Offsets
*******************************************************************/

SET @varLogMsg = 'LTD Record Mapping - Total Offsets'

UPDATE D
SET Field25 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CPD.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CPD.ComponentAmount * -1 
						ELSE CPD.ComponentAmount 
					 END) as Total 
				FROM DataIOClaimPaymentDetail CPD
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CPD.mapJobID
						AND CPS.ClaimID = CPD.ClaimID
						AND CPS.ClaimPaymentID = CPD.ClaimPaymentID
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode IN 
					(
						SELECT DISTINCT ComponentCode
						FROM basComponentRefTable
						WHERE mapJobID = @intJobID
							AND ComponentCategoryCode = 'OFF'
					)
				GROUP BY CPD.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'LTD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  LTD Record Mapping - Claimant Check Amount
*******************************************************************/

SET @varLogMsg = 'LTD Record Mapping - Claimant Check Amount'

UPDATE D
SET Field26 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CP.ClaimID
					,SUM(CASE 
						WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN CP.ClaimPaymentAmount * -1 
						ELSE CP.ClaimPaymentAmount 
					 END) as Total
				FROM DataIOClaimPayment CP
					INNER JOIN DataIOClaimPaymentStatus CPS
						ON CPS.mapJobID = CP.mapJobID
						AND CPS.ClaimID = CP.ClaimID
						AND CPS.ClaimPaymentID = CP.ClaimPaymentID
				WHERE CP.mapJobID = @intJobID
				GROUP BY CP.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID	
	AND D.mapRecordType = 'LTD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  LTD Record Mapping - Total Paid To Date
*******************************************************************/

SET @varLogMsg = 'LTD Record Mapping - Total Paid To Date'

UPDATE D
SET Field27 = CONVERT(varchar, ISNULL(P.Total, 0))
FROM DataIOGenericBAS D
	INNER JOIN (SELECT 
					 CP.ClaimID
					,SUM(CP.ClaimPaymentAmount) as Total
				FROM basClaimPayment CP
				WHERE CP.mapJobID = @intJobID
				GROUP BY CP.ClaimID) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'LTD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  LTD Record Mapping - Partial Indicator
*******************************************************************/

SET @varLogMsg = 'LTD Record Mapping - Partial Indicator'

UPDATE D
SET Field28 = 'Y'
FROM DataIOGenericBAS D
	INNER JOIN (SELECT DISTINCT CPD.ClaimID
				FROM basClaimPaymentDetail CPD
				WHERE CPD.mapJobID = @intJobID
					AND CPD.ComponentCode IN ('PBB','RBB','RHBBB')) P
		ON D.KeyField1 = P.ClaimID
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'LTD'

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Common Record Mapping - Division Name
*******************************************************************/

SET @varLogMsg = 'Common Record Mapping - Division Name'

UPDATE D
SET Field8 = RTRIM(PD.FirstDivisionName) + ' ' + RTRIM(PD.SecondDivisionName)
FROM DataIOGenericBAS D
	INNER JOIN DataIOPolicyDivision PD
		ON D.Field6 = PD.PolicyID
		AND D.Field7 = PD.DivisionID
		AND D.mapJobID = PD.mapJobID
WHERE D.mapJobID = @intJobID

SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Update LastRunDate RegKey
*******************************************************************/
IF (@intTestMode = 0)
BEGIN
	SET @varLogMsg = 'Update LastRunDate RegKey'

	SET @vcRegValue = CONVERT(VARCHAR, CONVERT(DATE, DATEADD(DAY, 1, @dtReportEndDate)))
	EXEC sp_update_Job_Registry_Value @intJobID, 'LastRunDate', @vcRegValue

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
END

RETURN

END TRY
BEGIN CATCH
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ERROR_MESSAGE()

	/*************************************************************************
	 Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	RAISERROR(@varMessage, 16, 1)
END CATCH;