CREATE PROCEDURE stage.sp_TCS_JobLogic_HSHS_CustomReport 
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
Purpose : This Proc will run job-specific logic for the HSHS Custom STD/FML Report 
 
 
Returns :   None 
 
Authors : G Finn   09/14/2011 
 
History: 
 
Notes: 
 
Example: EXECUTE [sp_TCS_JobLogic_HSHS_CustomReport]   22035 ,1635  ,3  ,-1  ,0  ,0  ,1 
*******************************************************************/ 
 
DECLARE @intError    int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(500) 
 
 
DECLARE @vcRegValue VARCHAR(255) 
 
DECLARE @dteRunDate    DATETIME 
DECLARE @dteReportingPeriodStart    DATETIME 
DECLARE @dteReportingPeriodEnd DATETIME 
 
 
/* 
 DECLARE @intClientID  int 
 DECLARE @intJobID   int 
 DECLARE @intJobRunLogID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intClientID  = 22035 
 SET  @intJobID    = 1635 
 SET  @intJobRunLogID  = -1 
 SET  @intTestMode   = 1 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
BEGIN TRY 
 
 Set @varSPName = 'sp_TCS_JobLogic_HSHS_CustomReport' 
 
 
 
  /****************************************************************** 
  Set Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Get Run Date and determine reporting period' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'JobRunDate', 
       @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
BEGIN 
 SET @dteRunDate = GetDate() 
END 
ELSE 
BEGIN 
 SET @dteRunDate= CONVERT(datetime, @vcRegValue) 
END 
 
SET @vcRegValue = NULL 
 
 
SET @dteReportingPeriodEnd =DATEADD(DAY,-1,@dteRunDate) 
SET @dteReportingPeriodStart =DATEADD(DAY,-6,@dteReportingPeriodEnd) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
 
 
 /****************************************************************** 
  Add the Header Record 
*******************************************************************/ 
 
SET @varLogMsg = ' Add the Header Record ' 
 
INSERT INTO DataIOGenericFMLA 
 ( 
 [mapJobID], 
 [mapJobRunLogID], 
 [mapDirectionFlag], 
 [mapSystemID], 
 [mapClientID], 
 [mapRecordType], 
 [KeyField1], 
 [KeyField2], 
 [KeyField3], 
 [Field1], 
 [Field2], 
 [Field3], 
 [Field4] 
 
) 
 
 
 
( 
SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 '1', 
 @intClientID, 
 'H', 
 'H', 
 'H', 
 'H', 
 'H', 
 REPLACE(CONVERT(varchar(10), @dteRunDate , 110),'-',''), 
 REPLACE(CONVERT(varchar(10), @dteReportingPeriodStart , 110),'-',''), 
 REPLACE(CONVERT(varchar(10), @dteReportingPeriodEnd , 110),'-','') 
) 
 
 
 
 
 
/***************************************************************** 
  Add the BAS Records 
*******************************************************************/ 
 
SET @varLogMsg = 'Add the BAS Records ' 
 
INSERT INTO DataIOGenericFMLA 
 ( 
 [mapJobID], 
 [mapJobRunLogID], 
 [mapDirectionFlag], 
 [mapSystemID], 
 [mapClientID], 
 [mapRecordType], 
 [KeyField1], 
 [KeyField2], 
 [KeyField3], 
 [Field1], 
 [Field2], 
 [Field3], 
 [Field4], 
 [Field5], 
 [Field6], 
 [Field7], 
 [Field8], 
 [Field9], 
 [Field10], 
 [Field11], 
 [Field12], 
 [Field13], 
 [Field14], 
 [Field15], 
 [Field16], 
 [Field17], 
 [Field18], 
 [Field19], 
 [Field20], 
 [Field21], 
 [Field22], 
 [Field23], 
 [Field24], 
 [Field25], 
 [Field26], 
 [Field27], 
 [Field28], 
 [Field29], 
 [Field30], 
 [Field31] 
) 
 
( 
SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 [CL].[mapSystemID], 
 @intClientID, 
 'BAS', 
 CL.ClaimId, 
 ME.MemberID, 
 CL.ClaimId, 
 'D', 
 REPLACE(ME.[SSN],'-',''), 
 LTRIM(RTRIM(ICI.EmployeeID)), 
 RTRIM(ME.NameLast), 
 RTRIM(ME.NameFirst), 
 ISNULL(IA.DivisionID,'0000'), 
 'STD', 
 CL.ClaimID, 
 REPLACE(CONVERT(VARCHAR(10), CI.LastWorkDate  ,101) ,'/',''), 
 M.OCICurrentStatus, 
 M.OCIStatusReason, 
 CASE WHEN M.OCICurrentStatus='Closed' THEN REPLACE(CONVERT(VARCHAR(10), CS.ClaimStatusEffectiveDate  ,101) ,'/','') ELSE REPLACE(CONVERT(VARCHAR(10), CS.ExtractDate  ,101) ,'/','') END, 
 REPLACE(CONVERT(VARCHAR(10), CI.DisabilityBeginDate  ,101) ,'/',''), 
 REPLACE(CONVERT(VARCHAR(10), CI.DisabilityCertifyEndDate  ,101) ,'/',''), 
 ' ', 
 ' ', 
 ' ', 
 ' ', 
 ' ', 
 ' ', 
 ' ', 
 REPLACE(CONVERT(VARCHAR(10), CI.PartTimeRTWDate,  101) ,'/',''), 
 REPLACE(CONVERT(VARCHAR(10), CI.FullTimeRTWDate,  101) ,'/',''), 
 ' ', 
 ' ', 
 ' ', 
 ' ', 
 RTRIM(ME.[State]), 
 REPLACE(CONVERT(VARCHAR(10), CI.FirstHospitalizationBeginDate,  101) ,'/',''), 
 CASE WHEN CS.ClaimStatusReasonCode='Recur'  THEN 'Y' ELSE '' END, 
 ' ' 
 
 
FROM 
 DataIOClaim CL 
 INNER JOIN DataIOClaimantInfo CI    ON CL.ClaimID = CI.ClaimID AND CI.mapJobID = @intJobID 
 INNER JOIN DataIOClaimStatus CS     ON CL.ClaimID = CS.ClaimID  AND CS.mapJobID = @intJobID 
 INNER JOIN DataIOInsuredClaimInfo ICI     ON CL.ClaimID = ICI.ClaimID  AND ICI.mapJobID = @intJobID 
 INNER JOIN DataIOIndividualAgreement IA   ON IA.ClaimID= CL.ClaimID 
 INNER JOIN DataIOMember ME  ON CL.MemberId = ME.MemberId AND ME.mapJobID = @intJobID 
 LEFT JOIN carOCIBASClaimStatusMapping M 
 ON M.BASEventCode = CS.ClaimStatusEventCode 
 AND M.BASTypeCode = CS.ClaimStatusTypeCode 
 AND M.BASReasonCode = CS.ClaimStatusReasonCode 
WHERE 
 CL.mapJobID = @intJobID 
 
 
) 
 
 
 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 /****************************************************************** 
 Get the Action History Records for Closed Leaves 
*******************************************************************/ 
SET @varLogMsg = 'Get the Action History Records for Closed Leaves' 
 
DECLARE @ActionHistoryList TABLE 
( 
EventId INT, 
UpdateDate DATETIME 
) 
 
INSERT INTO @ActionHistoryList 
 
SELECT DISTINCT 
 EV.EventID,MAX(ACH.UpdateDate) 
FROM 
 DataIOFMLEvent EV 
INNER JOIN 
 DataIOFMLActionHistory ACH  ON ACH.EventID = EV.EventID AND ACH.LeaveActionId = 3 AND ACH.mapJobID = @intJobID 
WHERE 
 EV.mapJobID=@intJobID AND EV.OpenLeaveIndicatorCode='C' 
GROUP BY 
 EV.EventID 
 
 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
 
 
 
 
 
 
/****************************************************************** 
 Get the Protection Status for Leaves 
*******************************************************************/ 
SET @varLogMsg = 'Get the Protection Status for Leaves  ' 
 
DECLARE @ProtectionStatusList TABLE 
( 
EventId INT, 
PeriodId INT, 
StatusReason VARCHAR(100) 
) 
 
INSERT INTO @ProtectionStatusList 
 
SELECT EventID,PeriodId,StatusReason FROM 
 ( 
  SELECT DISTINCT 
  LPS.EventID AS EventID, 
  LPS.PeriodID AS PeriodID, 
  ISNULL(REF.[LeaveStatusReason],STRSN.ShortDescription) as StatusReason , 
  ROW_NUMBER() OVER (PARTITION BY LPS.EventID, LPS.PeriodID ORDER BY REF.[Priority]) AS Priority 
     FROM 
    DataIOFMLEvent EV 
 INNER JOIN DataIOFMLLeave LVE ON EV.EventID = LVE.EventID  AND EV.mapJobID = LVE.mapJobID 
 INNER JOIN DataIOFMLLeaveProtectionStatus LPS   ON LPS.EventId = LVE.EventId and LPS.PeriodID = LVE.PeriodID AND REPLACE(LPS.ProtectionStatusDescription,'-NON COUNT','') = LVE.CurrentStatus  AND LPS.mapJobID = LVE.mapJobID 
    INNER JOIN DataIOFMLEventProtectionEligibility ELIG   ON LPS.ProtectionTypeID =ELIG.ProtectionTypeID AND ELIG.mapJobID = @intJobID AND ELIG.EventId=LPS.EventID 
    INNER JOIN DataIOFMLRefProtectionStatusReason STRSN ON LPS.ProtectionStatusReasonID = STRSN.ID  AND STRSN.mapJobID = LPS.mapJobID 
    LEFT JOIN [FMLOCIRefLeaveStatusReason] REF ON  LVE.CurrentStatus= REF.[LeaveStatus] AND STRSN.ShortDescription= REF.[LeaveStatusReason] 
 
    WHERE 
  EV.mapJobID=@intJobID 
  ) AS LATEST 
  WHERE LATEST.Priority=1 
 
 
 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
/****************************************************************** 
  Add the FML Records 
*******************************************************************/ 
 
 
 SET @varLogMsg = 'Add the FML Records'; 
 
/* lsh 8/24/16 - QC #205224 - Replaced CTE with sub-select with 2 temporary tables for
better performance.
*/


create table #LeaveEventPeriodsForIntermittentAbsence
(
	EventID			int,
	PeriodID		int
)		 

insert into #LeaveEventPeriodsForIntermittentAbsence
select distinct EventID,
				PeriodID
from dbo.DataIOFMLLeaveIntermittentAbsence
where mapJobID = @intJobID
		 
create table #LeavePeriodList
(
	EventID			int,
	PeriodID		int
)		 

insert into #LeavePeriodList
SELECT LVE.EventID, 
		LVE.PeriodID 
FROM DataIOFMLLeave LVE 
WHERE LVE.mapJobID = @intJobID 
	AND LVE.CurrentStatus <>'Cancelled' 
	AND LVE.PeriodTypeCode IN ('RED','FULL') 

union

select LVE.EventID, 
		LVE.PeriodID 
FROM DataIOFMLLeave LVE 
	inner join #LeaveEventPeriodsForIntermittentAbsence IA
		on LVE.EventID = IA.EventID
			and LVE.PeriodID = IA.PeriodID 
WHERE LVE.mapJobID = @intJobID 
	AND LVE.CurrentStatus <>'Cancelled' 
	and LVE.PeriodTypeCode='INT' 
 
 
INSERT INTO DataIOGenericFMLA 
( 
 [mapJobID], 
 [mapJobRunLogID], 
 [mapDirectionFlag], 
 [mapSystemID], 
 [mapClientID], 
 [mapRecordType], 
 [KeyField1], 
 [KeyField2], 
 [KeyField3], 
 [Field1], 
 [Field2], 
 [Field3], 
 [Field4], 
 [Field5], 
 [Field6], 
 [Field7], 
 [Field8], 
 [Field9], 
 [Field10], 
 [Field11], 
 [Field12], 
 [Field13], 
 [Field14], 
 [Field15], 
 [Field16], 
 [Field17], 
 [Field18], 
 [Field19], 
 [Field20], 
 [Field21], 
 [Field22], 
 [Field23], 
 [Field24], 
 [Field25], 
 [Field26], 
 [Field27], 
 [Field28], 
 [Field29], 
 [Field30], 
 [Field31] 
 
) 
 
 
SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 EV.[mapSystemID], 
 @intClientID, 
 'FML', 
 CAST(LVE.EventID AS VARCHAR) + '-' + CAST(LVE.PeriodID AS VARCHAR), 
 ISNULL(LVEIMI.IntermittentAbsenceId,'0'), 
 ISNULL (ADR.SecondaryJurisdictionCode,'0'), 
 'D', 
 RTRIM(EM.TaxPayerID), 
 RTRIM(EM.EmployeeID), 
 RTRIM(EM.LastName), 
 RTRIM(EM.FirstName), 
 REPLACE(STR(RG.ShortName,4),' ' ,'0'), 
 CASE (LVE.PeriodTypeCode) 
  WHEN 'INT' THEN 'FMLA-Intermittent' 
  WHEN 'RED' THEN 'FMLA-Reduced' 
  WHEN 'FULL' THEN 'FMLA-FT' 
 END, 
 ' ', 
 SUBSTRING(EV.LastWorkDate,6,2) + SUBSTRING(EV.LastWorkDate,9,2) +SUBSTRING(EV.LastWorkDate,1,4)  , 
 ' ', 
 ' ', 
 CASE EV.OpenLeaveIndicatorCode 
  WHEN 'O' THEN SUBSTRING(EV.RequestDate,6,2) + SUBSTRING(EV.RequestDate,9,2) +SUBSTRING(EV.RequestDate,1,4) 
  WHEN 'C' THEN REPLACE(CONVERT(varchar(10), ACH.UpdateDate , 110),'-','') 
 END , 
 ' ', 
 ' ', 
 
 RIGHT('0000000000' + CAST(LVE.EventID AS VARCHAR),10)   + '-' + CAST(LVE.PeriodID AS VARCHAR), 
 CASE EV.OpenLeaveIndicatorCode 
  WHEN 'O' THEN 'Open' 
  WHEN 'C' THEN 'Closed' 
 END , 
 LVE.CurrentStatus, 
 RSN.ShortDescription, 
 SUBSTRING(EV.BeginDate,6,2) + SUBSTRING(EV.BeginDate,9,2) +SUBSTRING(EV.BeginDate,1,4)  , 
 SUBSTRING(LVE.BeginDate,6,2) + SUBSTRING(LVE.BeginDate,9,2) +SUBSTRING(LVE.BeginDate,1,4)  , 
 CASE WHEN LVE.EndDate='3000-12-31' THEN NULL ELSE SUBSTRING(LVE.EndDate,6,2) + SUBSTRING(LVE.EndDate,9,2) +SUBSTRING(LVE.EndDate,1,4) END , 
 CASE 
  WHEN  LVE.PeriodTypeCode='RED' THEN SUBSTRING(LVE.BeginDate,6,2) + SUBSTRING(LVE.BeginDate,9,2) +SUBSTRING(LVE.BeginDate,1,4) 
 END , 
 SUBSTRING(EV.RTWDate,6,2) + SUBSTRING(EV.RTWDate,9,2) +SUBSTRING(EV.RTWDate,1,4)  , 
 CASE 
  WHEN (EV.RTWDate IS NULL) THEN NULL 
 ELSE 
  CASE EV.RTWDateTypeCode 
   WHEN 'P' THEN 'Projected' 
   WHEN 'V' THEN 'Verified' 
   WHEN 'C' THEN 'Confirmed' 
   ELSE EV.RTWDateTypeCode 
  END 
 END, 
 ISNULL(REPLACE(CONVERT(varchar(10), LVEIMI.BeginDate , 110),'-',''),' '),                                    ISNULL(CAST(LVEIMI.HoursAbsentQuantity AS VARCHAR),' ') , 
 CASE 
  WHEN  LVE.PeriodTypeCode='RED' THEN LVE.HoursPerWeekScheduledOffQuantity 
  ELSE '0.00' 
 END , 
 RTRIM(ADR.SecondaryJurisdictionCode) , 
 ' ', 
 ' ', 
 
 
 STUFF( 
  ( 
 SELECT DISTINCT 
  ( ',' + REPLACE(STList.StatusReason,'CERT ','CERTIFICATION ')) 
 FROM 
  @ProtectionStatusList STList 
 WHERE 
  STList.EventID = LVE.EventID AND STList.PeriodID  =LVE.PeriodID 
   FOR XML PATH('') 
   ) 
  ,1,1,'') 
 
 
 
FROM DataIOFMLEvent EV 
		INNER JOIN DataIOFMLLeave LVE 
			ON EV.EventID = LVE.EventID 
				AND LVE.mapJobID = @intJobID 
		LEFT JOIN DataIOFMLLeaveIntermittentAbsence LVEIMI 
			ON LVEIMI.EventID = LVE.EventID 
				AND LVEIMI.PeriodID  =LVE.PeriodID 
				AND LVEIMI.mapJobID = @intJobID 
				AND LVE.PeriodTypeCode='INT' 
		INNER JOIN DataIOFMLEmployee EM 
			ON EM.PartyID = EV.EmployeePartyID 
				AND EM.mapJobID = @intJobID 
		LEFT JOIN DataIOFMLEmployeeAddress ADR 
			ON ADR.PartyID = EV.EmployeePartyID 
				AND ADR.mapJobID = @intJobID 
				AND ADR.AddressType='Work Address' 
		LEFT JOIN DataIOFMLRefReasonForLeave RSN 
			ON EV.ReasonForLeaveID = RSN.ID 
				AND RSN.mapJobID = @intJobID 
		LEFT JOIN @ActionHistoryList ACH 
			ON LVE.EventID = ACH.EventID 
		INNER JOIN #LeavePeriodList LPList 
			ON LPList.EventID = LVE.EventID 
				AND LPList.PeriodID  =LVE.PeriodID 
		LEFT JOIN DataIOFMLPolicyHolderReportGroup RG 
			ON RG.ReportGroupID = EM.ReportGroupID 
				AND RG.mapJobID = @intJobID 
WHERE EV.mapJobID = @intJobID 
 
 
 
--WITH LeavePeriodList 
--( 
-- EventID,     PeriodId 
--) 
--AS 
--( 
-- SELECT 
-- LVE.EventID, 
-- LVE.PeriodID 
-- FROM 
-- DataIOFMLLeave LVE 
-- WHERE 
-- LVE.mapJobID = @intJobID 
-- AND 
-- LVE.CurrentStatus <>'Cancelled' 
-- AND 
-- ( 
-- LVE.PeriodTypeCode IN ('RED','FULL') 
-- OR 
-- LVE.PeriodTypeCode='INT' AND EXISTS(SELECT TOP 1 * FROM DataIOFMLLeaveIntermittentAbsence LVEIMI WHERE LVEIMI.EventID = LVE.EventID AND LVEIMI.PeriodID  =LVE.PeriodID AND LVEIMI.mapJobID = @intJobID)) 
--) 
 
--INSERT INTO DataIOGenericFMLA 
--( 
-- [mapJobID], 
-- [mapJobRunLogID], 
-- [mapDirectionFlag], 
-- [mapSystemID], 
-- [mapClientID], 
-- [mapRecordType], 
-- [KeyField1], 
-- [KeyField2], 
-- [KeyField3], 
-- [Field1], 
-- [Field2], 
-- [Field3], 
-- [Field4], 
-- [Field5], 
-- [Field6], 
-- [Field7], 
-- [Field8], 
-- [Field9], 
-- [Field10], 
-- [Field11], 
-- [Field12], 
-- [Field13], 
-- [Field14], 
-- [Field15], 
-- [Field16], 
-- [Field17], 
-- [Field18], 
-- [Field19], 
-- [Field20], 
-- [Field21], 
-- [Field22], 
-- [Field23], 
-- [Field24], 
-- [Field25], 
-- [Field26], 
-- [Field27], 
-- [Field28], 
-- [Field29], 
-- [Field30], 
-- [Field31] 
 
--) 
 
 
--( 
--SELECT DISTINCT 
-- @intJobID, 
-- @intJobRunLogID, 
-- '0', 
-- EV.[mapSystemID], 
-- @intClientID, 
-- 'FML', 
-- CAST(LVE.EventID AS VARCHAR) + '-' + CAST(LVE.PeriodID AS VARCHAR), 
-- ISNULL(LVEIMI.IntermittentAbsenceId,'0'), 
-- ISNULL (ADR.SecondaryJurisdictionCode,'0'), 
-- 'D', 
-- RTRIM(EM.TaxPayerID), 
-- RTRIM(EM.EmployeeID), 
-- RTRIM(EM.LastName), 
-- RTRIM(EM.FirstName), 
-- REPLACE(STR(RG.ShortName,4),' ' ,'0'), 
-- CASE (LVE.PeriodTypeCode) 
--  WHEN 'INT' THEN 'FMLA-Intermittent' 
--  WHEN 'RED' THEN 'FMLA-Reduced' 
--  WHEN 'FULL' THEN 'FMLA-FT' 
-- END, 
-- ' ', 
-- SUBSTRING(EV.LastWorkDate,6,2) + SUBSTRING(EV.LastWorkDate,9,2) +SUBSTRING(EV.LastWorkDate,1,4)  , 
-- ' ', 
-- ' ', 
-- CASE EV.OpenLeaveIndicatorCode 
--  WHEN 'O' THEN SUBSTRING(EV.RequestDate,6,2) + SUBSTRING(EV.RequestDate,9,2) +SUBSTRING(EV.RequestDate,1,4) 
--  WHEN 'C' THEN REPLACE(CONVERT(varchar(10), ACH.UpdateDate , 110),'-','') 
-- END , 
-- ' ', 
-- ' ', 
 
-- RIGHT('0000000000' + CAST(LVE.EventID AS VARCHAR),10)   + '-' + CAST(LVE.PeriodID AS VARCHAR), 
-- CASE EV.OpenLeaveIndicatorCode 
--  WHEN 'O' THEN 'Open' 
--  WHEN 'C' THEN 'Closed' 
-- END , 
-- LVE.CurrentStatus, 
-- RSN.ShortDescription, 
-- SUBSTRING(EV.BeginDate,6,2) + SUBSTRING(EV.BeginDate,9,2) +SUBSTRING(EV.BeginDate,1,4)  , 
-- SUBSTRING(LVE.BeginDate,6,2) + SUBSTRING(LVE.BeginDate,9,2) +SUBSTRING(LVE.BeginDate,1,4)  , 
-- CASE WHEN LVE.EndDate='3000-12-31' THEN NULL ELSE SUBSTRING(LVE.EndDate,6,2) + SUBSTRING(LVE.EndDate,9,2) +SUBSTRING(LVE.EndDate,1,4) END , 
-- CASE 
--  WHEN  LVE.PeriodTypeCode='RED' THEN SUBSTRING(LVE.BeginDate,6,2) + SUBSTRING(LVE.BeginDate,9,2) +SUBSTRING(LVE.BeginDate,1,4) 
-- END , 
-- SUBSTRING(EV.RTWDate,6,2) + SUBSTRING(EV.RTWDate,9,2) +SUBSTRING(EV.RTWDate,1,4)  , 
-- CASE 
--  WHEN (EV.RTWDate IS NULL) THEN NULL 
-- ELSE 
--  CASE EV.RTWDateTypeCode 
--   WHEN 'P' THEN 'Projected' 
--   WHEN 'V' THEN 'Verified' 
--   WHEN 'C' THEN 'Confirmed' 
--   ELSE EV.RTWDateTypeCode 
--  END 
-- END, 
-- ISNULL(REPLACE(CONVERT(varchar(10), LVEIMI.BeginDate , 110),'-',''),' '),                                    ISNULL(CAST(LVEIMI.HoursAbsentQuantity AS VARCHAR),' ') , 
-- CASE 
--  WHEN  LVE.PeriodTypeCode='RED' THEN LVE.HoursPerWeekScheduledOffQuantity 
--  ELSE '0.00' 
-- END , 
-- RTRIM(ADR.SecondaryJurisdictionCode) , 
-- ' ', 
-- ' ', 
 
 
-- STUFF( 
--  ( 
-- SELECT DISTINCT 
--  ( ',' + REPLACE(STList.StatusReason,'CERT ','CERTIFICATION ')) 
-- FROM 
--  @ProtectionStatusList STList 
-- WHERE 
--  STList.EventID = LVE.EventID AND STList.PeriodID  =LVE.PeriodID 
--   FOR XML PATH('') 
--   ) 
--  ,1,1,'') 
 
 
 
--FROM 
--DataIOFMLEvent EV 
--INNER JOIN DataIOFMLLeave LVE    ON EV.EventID = LVE.EventID  AND LVE.mapJobID = @intJobID 
--LEFT JOIN DataIOFMLLeaveIntermittentAbsence LVEIMI     ON LVEIMI.EventID = LVE.EventID AND LVEIMI.PeriodID  =LVE.PeriodID AND LVEIMI.mapJobID = @intJobID AND LVE.PeriodTypeCode='INT' 
--INNER JOIN DataIOFMLEmployee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = @intJobID 
--LEFT JOIN DataIOFMLEmployeeAddress ADR  ON ADR.PartyID = EV.EmployeePartyID AND ADR.mapJobID = @intJobID  AND ADR.AddressType='Work Address' 
--LEFT JOIN DataIOFMLRefReasonForLeave RSN  ON EV.ReasonForLeaveID = RSN.ID  AND RSN.mapJobID = @intJobID 
--LEFT JOIN @ActionHistoryList ACH  ON LVE.EventID = ACH.EventID 
--INNER JOIN LeavePeriodList LPList ON LPList.EventID = LVE.EventID AND LPList.PeriodID  =LVE.PeriodID 
--LEFT JOIN DataIOFMLPolicyHolderReportGroup RG ON RG.ReportGroupID = EM.ReportGroupID AND RG.mapJobID = @intJobID 
--WHERE 
--EV.mapJobID = @intJobID 
 
 
--) 



EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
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
 
   END CATCH; 

go
dba.stagetodbo
go
