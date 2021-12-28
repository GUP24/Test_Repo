CREATE PROCEDURE stage.sp_TCS_JobLogic_VRS_L01
       (
        @intClientID	  	as int,
		@intJobID    		as int,
		@intSystemID		as int,
		@intJobRunLogID		as int,
		@intTestMode  		as int,
		@intAuditMode  		as int,
		@intTrackChanges	as int
       )


AS


/******************************************************************
Purpose :	Perform custom job logic for the VRS L01

Inputs  :

Returns :   None

Authors :	Jeremy Gannaway		06/16/2011

History:    Jeremy Gannaway		04/25/2013	QC# 126737
			-Removed code to filter Marked up in Error claims
			
			Jeremy Gannaway		02/21/2013	QC#	189634
			-Added code to map Field14 for Marked up in Error claims
			
			Jeremy Gannawayw	05/28/2014	QC# 192955
			-Added custom mapping for LTD Claim Status Reason

Notes:

*******************************************************************/

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID			int
	DECLARE @intSystemID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 20019
	SET		@intJobID 			= 1606
	SET		@intSystemID		= 3
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
	
	EXEC sp_TCS_JobLogic_VRS_L01	@intClientID,
									@intJobID,
									@intSystemID,
									@intJobRunLogID,
									@intTestMode,
									@intAuditMode,
									@intTrackChanges
*/


DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@vcRegValue			varchar(255)
DECLARE @intPayFrequency	int
DECLARE @dtPayStart			datetime
DECLARE @dtPayEnd			datetime
DECLARE @runDate			datetime
DECLARE @intArchiveLogID	int
DECLARE @varUploadType		varchar(10)
--RestoreArchiveFromLoadLogID

/******************************************************************
  Get RestoreArchiveFromLoadLogID
*******************************************************************/
SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'RestoreArchiveFromLoadLogID',
							@vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)
BEGIN
	SET @intArchiveLogID = -1
END
ELSE
BEGIN
	SET @intArchiveLogID = CONVERT(int, @vcRegValue)
END

SET @vcRegValue = NULL

SELECT @varUploadType = CASE
		WHEN (	SELECT COUNT(*)
				FROM ArchiveDataIOGenericBASHistory
				WHERE mapJobID = @intJobID
					AND mapArchiveBeginLogID <= @intArchiveLogID
					AND mapArchiveEndLogID >= @intArchiveLogID) > 0
		THEN '2' ELSE '1' END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Set Run Date
*******************************************************************/
SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue	@intClientID,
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

SET @vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Get Reporting Period Dates
*******************************************************************/
	
SET @varLogMsg = 'Get Reporting Period Dates'	

SET @vcRegValue = NULL

SET @dtPayStart = DATEADD(dd, -1, ((DATEADD(WEEK, DATEDIFF(WEEK, 0, @runDate) - 1,0))))	
SET @dtPayEnd = DATEADD(dd, 7, @dtPayStart)
SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Create DCP Records
*************************************************************************/

SET	@varLogMsg = 'Create DCP Records'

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
)
SELECT DISTINCT  @intJobID							-- [mapJobID]
	,@intJobRunLogID								-- [mapJobRunLogID]
	,0												-- [mapDirectionFlag]
	,@intSystemID									-- [mapSystemID]
	,@intClientID									-- [mapClientID]
	,'DTL'											-- [mapRecordType]
	,NULL											-- [mapActionCode]
	,NULL											-- [mapErrorCode]
	
	,'DCP'											-- KeyField1
	,IA.ClaimantCustomerID							-- KeyField2
	,LTD.ClaimID									-- KeyField3
	,'DCP'											-- Record Type
	,NULL											-- VRS Customer ID
	,LTD.ClaimID									-- LTD Claim Number
	,M.OCICurrentStatus								-- Current LTD Claim Status
	,NULL											-- Current LTD Claim Status Date		
	,CASE											-- LTD Claim Status Reason
		WHEN M.BASEventCode = 'OP' AND M.BASTypeCode = 'RLREV' THEN 'Decision Pending'
		WHEN M.SIStatusReason = '' THEN M.OCIStatusReason
		ELSE M.SIStatusReason
	 END
	,NULL											-- LTD Benefit Begin Date
	,RTRIM(ME.NameFirst) + ' ' + RTRIM(ME.NameLast)	-- Disability Benefit Specialist
	,CONVERT(varchar, CI.DisabilityBeginDate, 101)	-- Disability Date
	,CONVERT(varchar, CI.LastWorkDate, 101)			-- Last Date Worked
	,NULL											-- STD Maximum Benefit Date
	,CONVERT(varchar, C.ClaimReceiveDate, 101)		-- LTD Claim Received Date
	,NULL											-- Most Recent LTD Claim Payment Date
	,CASE											-- LTD Claim Closed End Date
		WHEN M.OCIStatusReason = 'Marked Up In Error' THEN 'Marked Up In Error'
		WHEN M.OCICurrentStatus = 'Closed' THEN CONVERT(varchar, DATEADD(dd, -1, CS.ClaimStatusEffectiveDate), 101)
	 END
	,CI.OccupationRelatedCode						-- Work Related
	,CI.PrimaryDiagnosisCode						-- ICD9 Code
FROM DataIOIndividualAgreement IA
	INNER JOIN DataIOLTDClaimCoverage LTD
		ON IA.mapJobID = LTD.mapJobID
		AND IA.ClaimID = LTD.ClaimID
	INNER JOIN DataIOClaim C
		ON IA.mapJobID = C.mapJobID
		AND IA.ClaimID = C.ClaimID
	INNER JOIN DataIOClaimantInfo CI
		ON IA.mapJobID = CI.mapJobID
		AND IA.ClaimID = CI.ClaimID
	INNER JOIN DataIOClaimStatus CS
		ON IA.ClaimID = CS.ClaimID
		AND IA.mapJobID = CS.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode
	INNER JOIN DataIOMember ME
		ON C.UserID = ME.LoginUserName
		AND C.mapJobID = ME.mapJobID
		AND ME.LoginUserName IS NOT NULL
WHERE IA.mapJobID = @intjobID
	AND CI.DisabilityBeginDate < @dtPayEnd
	AND C.AdminAreaCode NOT IN ('LIF')
			
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Additional DCP Mapping - 0 - EmployeeID
*************************************************************************/

SET	@varLogMsg = 'Additional DCP Mapping - 0 - EmployeeID'

UPDATE D
SET Field2 = RTRIM(LTRIM(ME.MemberGUID))
FROM DataIOGenericBAS D
	INNER JOIN DataIOMember ME
		ON D.mapJobID = ME.mapJobID
		AND D.KeyField2 = ME.MemberID
		AND ME.LoginUserName IS NULL
WHERE D.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Additional DCP Mapping - 1 - Current LTD Claim Status Date
*************************************************************************/

SET	@varLogMsg = 'Additional DCP Mapping - 1 - Current LTD Claim Status Date'

UPDATE D
SET Field5 = CONVERT(VARCHAR(10), C.ClaimStatusEffectiveDate, 101)
FROM DataIOGenericBAS D
	INNER JOIN DataIOClaimStatus C
		ON D.KeyField3 = C.ClaimID
		AND D.mapJobID = C.mapJobID
WHERE D.mapJobID = @intJobID
	AND D.Field5 IS NULL
	AND D.Field4 IN ('Closed')
	AND D.Field1 = 'DCP'

UPDATE D
SET Field5 = CASE
	WHEN LTD.UserEliminationPeriodEndDate IS NULL THEN
		CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.PlanEliminationPeriodEndDate), 101)
	ELSE
		CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.UserEliminationPeriodEndDate), 101)
	END
FROM DataIOGenericBAS D
	INNER JOIN DataIOLTDClaimCoverage LTD
		ON D.KeyField3 = LTD.ClaimID
		AND D.mapJobID = LTD.mapJobID
WHERE D.mapJobID = @intJobID
	AND D.Field5 IS NULL
	AND D.Field4 IN ('Open')
	AND D.Field1 = 'DCP'

UPDATE D
SET Field5 = CONVERT(VARCHAR(10), C.RowCreateDate, 101)
FROM DataIOGenericBAS D
	INNER JOIN DataIOClaimStatus C
		ON D.KeyField3 = C.ClaimID
		AND D.mapJobID = C.mapJobID
WHERE D.mapJobID = @intJobID
	AND D.Field5 IS NULL
	AND D.Field1 = 'DCP'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Additional DCP Mapping - 2 - LTD Benefit Begin Date
*************************************************************************/

SET	@varLogMsg = 'Additional DCP Mapping - 2 - LTD Benefit Begin Date'

UPDATE D
SET Field7 = CASE
	WHEN LTD.UserEliminationPeriodEndDate IS NULL THEN
		CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.PlanEliminationPeriodEndDate), 101)
	ELSE
		CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.UserEliminationPeriodEndDate), 101)
	END
FROM DataIOGenericBAS D
	INNER JOIN DataIOLTDClaimCoverage LTD
		ON D.KeyField3 = LTD.ClaimID
		AND D.mapJobID = LTD.mapJobID
WHERE D.mapJobID = @intJobID	
	AND D.Field1 = 'DCP'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Additional DCP Mapping - 3 - STD Maximum Benefit Date
*************************************************************************/

SET	@varLogMsg = 'Additional DCP Mapping - 3 - STD Maximum Benefit Date'

UPDATE D
SET Field11 = CONVERT(VARCHAR(10), S.DisabilityCertifyEndDate, 101)
FROM DataIOGenericBAS D
	INNER JOIN (SELECT LTD.ClaimID, LTD.ClaimantCustomerID, CI.DisabilityBeginDate
				FROM DataIOLTDClaimCoverage LTD
					INNER JOIN DataIOClaimantInfo CI
						ON LTD.mapJobID = CI.mapJobID
						AND LTD.ClaimID = CI.ClaimID
				WHERE LTD.mapJobID = @intJobID) L
		ON D.KeyField3 = L.ClaimID
		AND D.Field4 = 'Open'
	INNER JOIN (SELECT STD.ClaimID, STD.ClaimantCustomerID, CI.DisabilityBeginDate, CI.DisabilityCertifyEndDate
				FROM DataIOSTDClaimCoverage STD
					INNER JOIN DataIOClaimantInfo CI
						ON STD.mapJobID = CI.mapJobID
						AND STD.ClaimID = CI.ClaimID
				WHERE STD.mapJobID = @intJobID
					AND CI.DisabilityCertifyEndDate IS NOT NULL) S
		ON L.ClaimantCustomerID = S.ClaimantCustomerID
		AND L.DisabilityBeginDate = S.DisabilityBeginDate
WHERE D.mapJobID = @intJobID
	AND D.Field1 = 'DCP'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Additional DCP Mapping - 4 - Most Recent LTD Claim Payment Date
*************************************************************************/

SET	@varLogMsg = 'Additional DCP Mapping - 4 - Most Recent LTD Claim Payment Date'

UPDATE D
SET D.Field13 = CONVERT(VARCHAR(10), CP.Mx, 101)
FROM DataIOGenericBAS D
	INNER JOIN (SELECT ClaimID, MAX(ClaimPaymentRecordCreateTimestamp) as Mx
				FROM DataIOClaimPayment
				WHERE mapJobID = @intJobID
				GROUP BY ClaimID) CP
		ON D.KeyField3 = CP.ClaimID
WHERE D.mapJobID = @intJobID
	AND D.Field1 = 'DCP'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Additional DCP Mapping - 5 - SSDI Award Date
*************************************************************************/

SET	@varLogMsg = 'Additional DCP Mapping - 5 - SSDI Award Date'

UPDATE D
SET D.Field23 = CONVERT(VARCHAR(10), CPD.Mn, 101)
FROM DataIOGenericBAS D
	INNER JOIN (SELECT ClaimID, MIN(BeginDate) as Mn
				FROM DataIOClaimPaymentDetail
				WHERE mapJobID = @intJobID
					AND ComponentCode IN ('PSS','ETSS','FSS')
				GROUP BY ClaimID) CPD
		ON D.KeyField3 = CPD.ClaimID
WHERE D.mapJobID = @intJobID
	AND D.Field1 = 'DCP'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Additional DCP Mapping - 6 - LTD Claim Closed End Date (for MUERR)
*************************************************************************/

SET	@varLogMsg = 'Additional DCP Mapping - 6 - LTD Claim Closed End Date (for MUERR)'

UPDATE D
SET Field14 = CASE
	WHEN LTD.UserEliminationPeriodEndDate IS NULL THEN
		CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.PlanEliminationPeriodEndDate), 101)
	ELSE
		CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.UserEliminationPeriodEndDate), 101)
	END
FROM DataIOGenericBAS D
	INNER JOIN DataIOLTDClaimCoverage LTD
		ON D.KeyField3 = LTD.ClaimID
		AND D.mapJobID = LTD.mapJobID
WHERE D.mapJobID = @intJobID	
	AND D.Field1 = 'DCP'
	AND D.Field14 = 'Marked Up In Error'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Create DOP Records
*************************************************************************/

SET	@varLogMsg = 'Create DOP Records'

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
	,[Field17]
	,[Field18]
	,[Field19]
	,[Field20]
	,[Field21]
	,[Field22]
	,[Field23]
)
SELECT DISTINCT  @intJobID							-- [mapJobID]
	,@intJobRunLogID								-- [mapJobRunLogID]
	,0												-- [mapDirectionFlag]
	,@intSystemID									-- [mapSystemID]
	,@intClientID									-- [mapClientID]
	,'DTL'											-- [mapRecordType]
	,NULL											-- [mapActionCode]
	,NULL											-- [mapErrorCode]
	
	,CONVERT(varchar, O.OverpaymentRecordCreateTimestamp, 121)	-- KeyField1
	,O.OverpaymentReasonCode									-- KeyField2
	,O.ClaimID													-- KeyField3
	,'DOP'														-- Record Type
	,DG.Field2													-- VRS Customer ID
	,O.ClaimID													-- LTD Claim Number
	,O.OverpaymentReasonCode									-- Overpayment Type
	,NULL														-- Cumulative Current  Overpayment
	,NULL														-- Current Net Overpayment Balance
	,NULL														-- Monthly Recovery Payment Amount - Offset
	,NULL														-- Monthly Recovery Payment  - Check
	,NULL														-- Date of First Monthly Recovery Payment
	,NULL														-- SSDI award date										
FROM DataIOGenericBAS DG
		INNER JOIN
			(SELECT	OV.ClaimID,
				OV.OverpaymentReasonCode,
				MAX(OV.OverpaymentRecordCreateTimestamp) as OverpaymentRecordCreateTimestamp
			FROM DataIOOverpayment OV				
			WHERE OV.mapJobID = @intJobID
			GROUP BY ClaimID, OverpaymentReasonCode) O
		ON DG.KeyField3 = O.ClaimID	
WHERE DG.mapJobID = @intJobID
	AND DG.Field1 = 'DCP'
			
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Additional DOP Mapping - 1 - Overpayment Amounts
*************************************************************************/

SET	@varLogMsg = 'Additional DOP Mapping - 1 - Overpayment Amounts'

UPDATE D
SET Field18 = O.OverpaymentTotalAmount,
	Field19 = O.OverpaymentCurrentBalanceAmount
FROM DataIOGenericBAS D
	INNER JOIN DataIOOverpayment O
		ON D.KeyField3 = O.ClaimID
		AND D.KeyField2 = O.OverpaymentReasonCode
		AND D.KeyField1 = O.OverpaymentRecordCreateTimestamp
		AND D.mapJobID = O.mapJobID
WHERE D.mapJobID = @intJobID
	AND D.Field1 = 'DOP'	

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Create Temp Table With Overpayment Receipt Info
*************************************************************************/

SET	@varLogMsg = 'Create Temp Table With Overpayment Receipt Info'

SELECT	OV.ClaimID,
		OV.OverpaymentReasonCode,
		OVR.OverpaymentRecordCreateTimestamp,
		OVR.OverpaymentReceiptTypeCode,
		MAX(OVR.ReceiptRecordCreateTimeStamp) as mxDt
INTO #tmpOVRcts		
FROM DataIOGenericBAS D
	INNER JOIN DataIOOverpayment OV
		ON D.KeyField3 = OV.ClaimID
		AND D.KeyField2 = OV.OverpaymentReasonCode
		AND D.KeyField1 = OV.OverpaymentRecordCreateTimestamp
		AND D.mapJobID = OV.mapJobID
	INNER JOIN DataIOOverpaymentReceipt OVR
		ON OV.ClaimID = OVR.ClaimID
		AND OV.OverpaymentRecordCreateTimestamp = OVR.OverpaymentRecordCreateTimestamp
		AND OV.mapJobID = OVR.mapJobID
WHERE D.Field1 = 'DOP'
	AND D.mapJobID = @intJobID
GROUP BY OV.ClaimID,
		 OV.OverpaymentReasonCode,
		 OVR.OverpaymentRecordCreateTimestamp,
		 OVR.OverpaymentReceiptTypeCode
		
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Additional DOP Mapping - 2 - Monthly Recovery Payment - Offset
*************************************************************************/

SET	@varLogMsg = 'Additional DOP Mapping - 2 - Monthly Recovery Payment - Offset'

UPDATE D
SET D.Field20 = CONVERT(varchar(10), OVR.OverpaymentReceiptAmount, 101)
FROM DataIOGenericBAS D
	INNER JOIN #tmpOVRcts t
		ON D.KeyField1 = t.OverpaymentRecordCreateTimestamp
		AND D.KeyField2 = t.OverpaymentReasonCode
		AND D.KeyField3 = t.ClaimID
	INNER JOIN DataIOOverpaymentReceipt OVR
		ON OVR.ClaimID = t.ClaimID
		AND OVR.OverpaymentRecordCreateTimestamp = t.OverpaymentRecordCreateTimestamp
		AND OVR.OverpaymentReceiptTypeCode = t.OverpaymentReceiptTypeCode
		AND OVR.ReceiptRecordCreateTimeStamp = t.mxDt
WHERE D.Field1 = 'DOP'
	AND D.mapJobID = @intJobID
	AND OVR.OverpaymentReceiptTypeCode = 'OVRRVR'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Additional DOP Mapping - 3 - Monthly Recovery Payment - Check
*************************************************************************/

SET	@varLogMsg = 'Additional DOP Mapping - 3 - Monthly Recovery Payment - Check'
	
UPDATE D
SET D.Field21 = CONVERT(varchar(10), OVR.OverpaymentReceiptAmount, 101)
FROM DataIOGenericBAS D
	INNER JOIN #tmpOVRcts t
		ON D.KeyField1 = t.OverpaymentRecordCreateTimestamp
		AND D.KeyField2 = t.OverpaymentReasonCode
		AND D.KeyField3 = t.ClaimID
	INNER JOIN DataIOOverpaymentReceipt OVR
		ON OVR.ClaimID = t.ClaimID
		AND OVR.OverpaymentRecordCreateTimestamp = t.OverpaymentRecordCreateTimestamp
		AND OVR.OverpaymentReceiptTypeCode = t.OverpaymentReceiptTypeCode
		AND OVR.ReceiptRecordCreateTimeStamp = t.mxDt
WHERE D.Field1 = 'DOP'
	AND D.mapJobID = @intJobID
	AND OVR.OverpaymentReceiptTypeCode = 'REFUND'

DROP TABLE #tmpOVRcts

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Additional DOP Mapping - 4 - First Monthly Recovery Payment Date
*************************************************************************/

SET	@varLogMsg = 'Additional DOP Mapping - 4 - First Monthly Recovery Payment Date'

UPDATE D
SET Field22 = CONVERT(varchar(10), CPD.mxDt, 101)
FROM DataIOGenericBAS D
	INNER JOIN
		   (SELECT ClaimID, MIN(BeginDate) as mxDt
			FROM DataIOClaimPaymentDetail
			WHERE mapJobID = @intJobID
				AND ComponentCode = 'OVPR'
			GROUP BY ClaimID) CPD
		ON D.KeyField3 = CPD.ClaimID
WHERE D.mapJobID = @intJobID
	AND D.Field1 = 'DOP'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END


/*************************************************************************
  Exclude DOP records where the overpayment balance is 0 (on full files)
*************************************************************************/

SET	@varLogMsg = 'Exclude DOP records where the overpayment balance is 0 (on full files)'

IF(@varUploadType = '1')
BEGIN
	UPDATE D
	SET mapErrorCode = 99
	FROM DataIOGenericBAS D
	WHERE D.mapJobID = @intJobID
		AND D.Field1 = 'DOP'
		AND D.Field19 = '0.00'
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Create Header Record
*************************************************************************/

SET	@varLogMsg = 'Create Header Record'

DECLARE @Records int

SELECT @Records = COUNT(*) + 2
FROM DataIOGenericBAS
WHERE mapJobID = @intJobID
	AND mapRecordType = 'DTL'
	AND mapErrorCode IS NULL
	AND mapDirectionFlag = 0

DECLARE @Pkey varchar(30)
SELECT @Pkey = convert(varchar, getdate(), 121)

SELECT @Pkey = REPLACE(@Pkey, '-','')
SELECT @Pkey = REPLACE(@Pkey, ' ','')
SELECT @Pkey = REPLACE(@Pkey, ':','')
SELECT @Pkey = REPLACE(@Pkey, '.','')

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
	,[Field6])
SELECT   @intJobID			-- [mapJobID]
	,@intJobRunLogID		-- [mapJobRunLogID]
	,0						-- [mapDirectionFlag]
	,@intSystemID			-- [mapSystemID]
	,@intClientID			-- [mapClientID]
	,'HDR'					-- [mapRecordType]
	,NULL					-- [mapActionCode]
	,NULL					-- [mapErrorCode]
	
	,@Pkey																							-- [KeyField1]
	,@Pkey																							-- [KeyField2]
	,@Pkey																							-- [KeyField3]
	,'H'																							-- Record Type
	,replace(replace(convert(varchar(100), getdate(), 120), ' ','-'),':','-') + '_UNUM_IN_VSDP.txt'	-- FileName
	,CONVERT(varchar(10), GETDATE(), 101)															-- Date
	,'UNUM'																							-- Vendor ID
	,CONVERT(varchar, @Records)																		-- No of Records
	,@varUploadType																					-- Upload Type

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Create Footer Record
*************************************************************************/

SET	@varLogMsg = 'Create Footer Record'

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
	,[Field2])
SELECT   @intJobID				-- [mapJobID]
	,@intJobRunLogID			-- [mapJobRunLogID]
	,0							-- [mapDirectionFlag]
	,@intSystemID				-- [mapSystemID]
	,@intClientID				-- [mapClientID]
	,'FTR'						-- [mapRecordType]
	,NULL						-- [mapActionCode]
	,NULL						-- [mapErrorCode]
	
	,@Pkey						-- [KeyField1]
	,@Pkey						-- [KeyField2]
	,@Pkey						-- [KeyField3]
	,'F'						-- Record Type
	,CONVERT(varchar, @Records)	-- Total Record Count

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END


RETURN

ERRORHANDLER:
 	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage =
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN
	


go
dba.stagetodbo
go
