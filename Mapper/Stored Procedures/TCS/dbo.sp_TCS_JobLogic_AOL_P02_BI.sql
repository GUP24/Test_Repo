CREATE PROCEDURE stage.sp_TCS_JobLogic_AOL_P02_BI 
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
Purpose : Perform custom job logic for the AOL P02 BI  (Job id 1632) 
 
Inputs  : 
 
Returns :   None 
 
Authors : G Finn 03/21/2012 
 
History:  05/29/2012 - Modified Daily Rate Calc 
		  07/20/2012- Modified 70% Start Date for Maternity Claims	 
 
Notes: 
 
*******************************************************************/ 
 
/* 
 DECLARE @intClientID  int 
 DECLARE @intJobID   int 
 DECLARE @intSystemID  int 
 DECLARE @intJobRunLogID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intClientID  = 22021 
 SET  @intJobID    =1632 
 SET  @intSystemID  = 3 
 SET  @intJobRunLogID  = 22 
 SET  @intTestMode   = 0 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 1 
 
 EXEC sp_TCS_JobLogic_AOL_P02_BI_NEW      @intClientID, 
         @intJobID, 
         @intSystemID, 
         @intJobRunLogID, 
         @intTestMode, 
         @intAuditMode, 
         @intTrackChanges 
*/ 
 
 
DECLARE @intError   int 
DECLARE @varMessage   varchar(2000) 
DECLARE @varSPName   varchar(100) 
DECLARE @varLogMsg   varchar(255) 
 
DECLARE @vcRegValue   varchar(255) 
 
DECLARE @dteCurrentRunDate   datetime 
DECLARE @dteReportingPeriodStart   datetime 
DECLARE @dteReportingPeriodEnd   datetime 
DECLARE @dtePayDate   datetime 
 
SET  @varSPName = 'sp_TCS_JobLogic_AOL_P02_BI_NEW' 
 
BEGIN TRY 
 
/****************************************************************** 
  Get JobRunLogID 
*******************************************************************/ 
 
 
 
SET @varLogMsg = 'Get JobRunLogID' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'CurrentJobRunLogID', 
       @vcRegValue OUTPUT 
 
SET  @intJobRunLogID = @vcRegValue 
SET  @vcRegValue = NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
/****************************************************************** 
 Get Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Get Run Date' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'JobRunDate', 
       @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
BEGIN 
 SET @dteCurrentRunDate = CONVERT(VARCHAR(10),GetDate() ,101) 
END 
ELSE 
BEGIN 
 SET @dteCurrentRunDate = CONVERT(datetime, @vcRegValue) 
END 
 
SET @vcRegValue = NULL 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
 
 
/****************************************************************** 
 Determine the reporting Period 
*******************************************************************/ 
SET @varLogMsg = 'Determine the Reporting Period ' 
 
 
 SELECT 
 @dteReportingPeriodEnd = PayPeriodEndDate,@dteReportingPeriodStart = PayPeriodBeginDate,@dtePayDate = PayDate 
 FROM 
 carAOLPayrollCalendar 
 WHERE 
 RunDate=@dteCurrentRunDate AND mapJobsFrequencyCodeID=4 
 
 
SET @varLogMsg =  @varLogMsg + ' :'  +  CAST(@dteReportingPeriodStart AS VARCHAR) + '-' +   CAST(@dteReportingPeriodEnd AS VARCHAR) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
/************************************************************************* 
  Create Detail Records 
 
  The First CTE  (ClaimsList) will store the list of ATP 220 AND 225 Claims and the current status 
  The Second CTE (ClaimInfo) will store more detailed information relating to the claims 
  The Third CTE (DaysInfo) will store the 100% and 70% Begin and End Dates 
  The Fourth CTE  (PaymentInfo) will store the number of 100% days and 70% days and associated rates for each claim 
  The Fifth CTE  (ClaimOffSets) will store the offsets to include in the payment amount 
*************************************************************************/ 
 
SET @varLogMsg = 'Create Detail Records - Claims With Payments' ; 
 
 
With ClaimsList 
( 
ClaimId, 
ATPCode, 
Maternity , 
OCICurrentStatus , 
OCIStatusReason, 
SSN, 
CompanyCode, 
LastName, 
FirstName, 
EEID, 
StateCode, 
LocationCode, 
DepartmentCode, 
JobCode, 
DailyRate, 
NewFlag, 
LastPaidThroughDate 
) 
 
AS 
( 
--Claims With Payments 
SELECT DISTINCT 
 CI.ClaimID, 
 '225', 
 CASE WHEN LEFT(CI.PrimaryDiagnosisCode,3) BETWEEN '630' AND '676'  THEN 'Y' ELSE 'N' END, 
 CSM.OCICurrentStatus, 
 CSM.OCIStatusReason, 
 r8.TaxpayerIdentifier , 
 r8.CompanyCode, 
 M.NameLast, 
 M.NameFirst, 
 r8.EmployeeIdentifier , 
 r8.StateCode, 
 r8.LocationCode, 
 r8.DepartmentCode, 
 r8.JobCode, 
 CASE 
   WHEN r8.PayFrequencyCode='H' then 
    r8.WageRate*(r8.WorkedHoursQuantity/5) 
   WHEN r8.PayFrequencyCode='B' then 
    r8.WageRate/10 
 END , 
 CASE 
  WHEN EXISTS (SELECT TOP 1 * FROM ArchiveDataIOGenericBASHistory HST WHERE HST.mapJobId=@intJobID AND HST.KeyField1=CAST(STD.ClaimID AS VARCHAR) AND CAST(Field32 AS DATETIME) <@dteReportingPeriodEnd) 
  THEN NULL 
  ELSE 'Y' 
 END, 
 (SELECT MAX(CAST(Field31 AS DATETIME)) FROM ArchiveDataIOGenericBASHistory HST WHERE HST.mapJobId=@intJobID AND HST.KeyField1=CAST(STD.ClaimID AS VARCHAR) AND CAST(Field32 AS DATETIME) <@dteReportingPeriodEnd ) 

 
 
 
FROM DataIOClaimantInfo CI 
INNER JOIN DataIOClaimStatus CS 
ON  CS.ClaimID = CI.ClaimID 
AND CS.mapJobID = CI.mapJobID 
AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CS.ClaimID AND mapJobId =   CS.mapJobID) 
INNER JOIN carOCIBASClaimStatusMapping CSM 
ON CSM.BASEventCode = CS.ClaimStatusEventCode 
AND CSM.BASTypeCode = CS.ClaimStatusTypeCode 
AND CSM.BASReasonCode = CS.ClaimStatusReasonCode 
INNER JOIN DataIOSTDClaimCoverage STD 
  ON  STD.ClaimID = CI.ClaimID 
  AND STD.mapJobID = CI.mapJobID 
INNER JOIN DataIOMember M 
  ON M.SubscriberID = STD.ClaimantCustomerID 
  AND M.mapJobID = STD.mapJobID 
INNER JOIN dwMapRecord8 r8 
  ON r8.TaxpayerIdentifier = M.SSN 
  AND r8.mapJobID = M.mapJobID 
   AND (r8.PayFrequencyCode in ('B','H') OR r8.CompanyCode='FON') 
 
WHERE 
 CI.mapJobID = @intJobID 
 AND DATEADD(DAY,7,CI.DisabilityBeginDate) <=@dteReportingPeriodEnd 
 AND 
 ( 
 (CSM.OCICurrentStatus='Open' AND CSM.BASTypeCode='PAYINP'  ) 
 OR 
 (EXISTS (SELECT TOP 1 ClaimPaymentID FROM DataIOClaimPayment WHERE ClaimId=CI.ClaimId AND mapJobId = @intJoBID)) 
 ) 
 
 
UNION 
 
 
--Elimination Period (EP) 
SELECT DISTINCT 
 STD.ClaimID, 
 '220', 
 'N'  , 
 CSM.OCICurrentStatus, 
 CSM.OCIStatusReason, 
 r8.TaxpayerIdentifier , 
 r8.CompanyCode, 
 M.NameLast, 
 M.NameFirst, 
 r8.EmployeeIdentifier , 
 r8.StateCode, 
 r8.LocationCode, 
 r8.DepartmentCode, 
 r8.JobCode, 
CASE 
   WHEN r8.PayFrequencyCode='H' then 
    r8.WageRate*(r8.WorkedHoursQuantity/5) 
   WHEN r8.PayFrequencyCode='B' then 
    r8.WageRate/10 
 END , 
 CASE 
  WHEN EXISTS (SELECT TOP 1 * FROM ArchiveDataIOGenericBASHistory HST WHERE HST.mapJobId=@intJobID AND HST.KeyField1=CAST(STD.ClaimID AS VARCHAR) AND CAST(Field32 AS DATETIME) <@dteReportingPeriodEnd) 
  THEN NULL 
  ELSE 'Y' 
 END, 
 (SELECT MAX(CAST(Field31 AS DATETIME)) FROM ArchiveDataIOGenericBASHistory HST WHERE HST.mapJobId=@intJobID AND HST.KeyField1=CAST(STD.ClaimID AS VARCHAR) AND CAST(Field32 AS DATETIME) <@dteReportingPeriodEnd ) 
 
 
 
 
FROM 
 DataIOSTDClaimCoverage STD 
INNER JOIN DataIOClaimantInfo CI 
 ON  STD.ClaimID = CI.ClaimID 
 AND STD.mapJobID = CI.mapJobID 
 INNER JOIN DataIOClaimStatus CS 
 ON  CS.ClaimID = CI.ClaimID 
 AND CS.mapJobID = CI.mapJobID 
 AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CS.ClaimID AND mapJobId =   CS.mapJobID) 
INNER JOIN carOCIBASClaimStatusMapping CSM 
  ON CSM.BASEventCode = CS.ClaimStatusEventCode 
  AND CSM.BASTypeCode = CS.ClaimStatusTypeCode 
  AND CSM.BASReasonCode = CS.ClaimStatusReasonCode 
  INNER JOIN DataIOMember M 
  ON M.SubscriberID = STD.ClaimantCustomerID 
  AND M.mapJobID = STD.mapJobID 
INNER JOIN dwMapRecord8 r8 
  ON r8.TaxpayerIdentifier = M.SSN 
  AND r8.mapJobID = M.mapJobID 
   AND (r8.PayFrequencyCode in ('B','H') OR r8.CompanyCode='FON') 
   WHERE 
 STD.mapJobID=@intJobID 
 AND 
 DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)) IS NOT NULL 
 AND 
 STD.PlanEliminationQuantity>0 
 AND 
 LEFT(CI.PrimaryDiagnosisCode,3) NOT BETWEEN '630' AND '676' 
 
 
 
),ClaimInfo 
( 
ClaimId, 
PaymentStartDate, 
PaymentEndDate, 
BenefitBeginDate, 
DisabilityStartDate , 
DisabilityEndDate, 
MaternityDeliveryDate, 
Maternity100PercentEndDate, 
ClaimApprovedDate, 
LocationName  , 
EligibilityGroupLabelCode  , 
OldDepartment  , 
DailyMinimumPlanBenAmount 
 
) 
AS 
( 
SELECT DISTINCT 
  CL.ClaimID 
 ,dbo.mapMindate(@dteReportingPeriodStart,DATEADD(DAY,1,CL.LastPaidThroughDate)) 
 ,dbo.mapMinDate(CI.DisabilityCertifyEndDate, @dteReportingPeriodEnd) 
 ,DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)) 
 ,CI.DisabilityBeginDate 
 ,CI.DisabilityCertifyEndDate 
 ,CI.ActualMaternityDeliveryDate 
 ,CASE WHEN CL.Maternity='Y' THEN 
  CASE 
   WHEN CI.ActualMaternityDeliveryDate IS NULL THEN  DATEADD(DAY,55,DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate))) 
   WHEN LEFT(CI.PrimaryDiagnosisCode,3) ='650' AND CI.SecondaryDiagnosisCode ='669.70'  THEN DATEADD(WEEK,8,CI.ActualMaternityDeliveryDate) 
   WHEN LEFT(CI.PrimaryDiagnosisCode,3) ='650' AND CI.SecondaryDiagnosisCode <> '669.70'  THEN DATEADD(WEEK,6,CI.ActualMaternityDeliveryDate) 
   ELSE NULL 
   END 
  ELSE NULL 
  END 
 ,( 
  SELECT 
  MIN(BeginRowDate) 
  FROM 
  DataIOClaimStatus 
  WHERE 
  ClaimId=STD.ClaimID AND mapJobId = STD.mapJobID AND ClaimStatusEventCode='OP' AND ClaimStatusTypeCode='PAYINP' 
 ) 
 ,LocMap.LocationName 
 ,IP.EligibilityGroupLabelCode 
 ,DivMap.OldDepartment 
 ,ISNULL(STD.PlanMinimumBenefitAmount,0)/5 
FROM 
 ClaimsList CL 
 INNER JOIN DataIOClaimantInfo CI 
 ON  CL.ClaimID = CI.ClaimID 
 AND CI.mapJobID = @intJobID 
 INNER JOIN DataIOSTDClaimCoverage STD 
  ON  STD.ClaimID = CI.ClaimID 
  AND STD.mapJobID = CI.mapJobID 
 INNER JOIN DataIOIndividualPlan IP 
 ON STD.ClaimID = IP.ClaimID 
 AND STD.mapJobID = IP.mapJobID 
 LEFT JOIN carAOLP02LocationMap LocMap 
  ON CL.LocationCode = LocMap.LocationCode 
  LEFT JOIN [carAOLP02DivisionMap] DivMap 
   ON CL.DepartmentCode = DivMap.AOLDepartment 
 
 ),DaysInfo 
( 
 ClaimId, 
 ATPCode, 
 StartDate100, 
 EndDate100, 
 StartDate70, 
 EndDate70 
) 
AS 
( 
SELECT DISTINCT 
 CLI.ClaimID, 
 CL.ATPCode, 
  ---------------------------100% Days Start----------------------------------- 
 
 --Elimination Period. If the claim is new Start with The DisabilityStartDate 
 CASE WHEN CL.ATPCode=220 THEN 
  CASE WHEN CL.NewFlag='Y' THEN CLI.DisabilityStartDate ELSE dbo.mapMaxDate(CLI.DisabilityStartDate, CLI.PaymentStartDate) END 
 ELSE 
  CASE 
  WHEN CL.CompanyCode='ACI' THEN NULL  --When ACI Then Zero 100% Days 
  ELSE 
   CASE WHEN CL.NewFlag='Y' THEN CLI.BenefitBeginDate     --If the claim is new Start with The Benefit Start Date 
   ELSE dbo.mapMaxDate(CLI.BenefitBeginDate, CLI.PaymentStartDate) END 
  END 
 END, 
 ---------------------------100% Days End----------------------------------- 
 
 --Elimination Period. If the claim is new Start with The DisabilityStartDate 
 CASE WHEN CL.ATPCode=220 THEN 
  dbo.mapMindate(DATEADD(DAY,-1,CLI.BenefitBeginDate), CLI.PaymentEndDate) 
 ELSE   --STD 
  CASE 
  WHEN CL.CompanyCode='ACI' THEN NULL  --When ACI Then Zero 100% Days 
  ELSE 
  dbo.mapMindate(CLI.PaymentEndDate ,DBO.mapMaxDate(DATEADD(DAY,34,CLI.BenefitBeginDate),CLI.Maternity100PercentEndDate )) 
  END 
 END, 
 
 ---------------------------70% Days Start ----------------------------------- 
 
 CASE WHEN CL.ATPCode =220 THEN NULL    --When EP  Then Zero 70% Days 
 ELSE 
  CASE WHEN CL.CompanyCode='ACI' THEN 
   CASE WHEN CL.NewFlag='Y' THEN CLI.BenefitBeginDate  ELSE 
   dbo.mapMaxDate(CLI.BenefitBeginDate, CLI.PaymentStartDate) 
   END 
  ELSE 
        CASE WHEN CL.NewFlag='Y' THEN  dbo.mapMaxDate(DATEADD(DAY,1,CLI.Maternity100PercentEndDate),DATEADD(DAY,35,CLI.BenefitBeginDate)) 
     ELSE 
    dbo.mapMax3Date(DATEADD(DAY,1,CLI.Maternity100PercentEndDate),DATEADD(DAY,35,CLI.BenefitBeginDate),  CLI.PaymentStartDate) 
    END 
  END 
 END, 
  ---------------------------70% Days End ----------------------------------- 
 
 CASE WHEN CL.ATPCode =220 THEN NULL    --When EP  Then Zero 70% Days 
 ELSE 
 CLI.PaymentEndDate 
 END 
 
 
FROM 
 ClaimInfo CLI 
 INNER JOIN ClaimsList CL ON CL.ClaimId=CLI.ClaimId 
WHERE 
 CL.ATPCode=225 
 OR 
 ( 
  CL.ATPCode=220 
  AND 
  (CL.NewFlag=NULL OR (CL.NewFlag='Y' AND CL.OCIStatusReason NOT LIKE '%Withdrawn%')) 
 ) 
) ,PaymentInfo 
( 
 ClaimId, 
 ATPCode, 
 DayType, 
 NumberDays, 
 Rate 
) 
AS 
( 
SELECT DISTINCT 
 CL.ClaimID, 
 CL.ATPCode, 
 '100', 
 dbo.[mapGetBusinessDaysCount] (DInf.StartDate100,DInf.EndDate100), 
 (CL.DailyRate* dbo.[mapGetBusinessDaysCount] (DInf.StartDate100,DInf.EndDate100)) 
FROM 
 ClaimsList CL 
 INNER JOIN DaysInfo DInf ON CL.ClaimId=DInf.ClaimId AND CL.ATPCode=DInf.ATPCode 
 
UNION 
 
SELECT DISTINCT 
 CL.ClaimID, 
 CL.ATPCode, 
 '70', 
 dbo.[mapGetBusinessDaysCount] (DInf.StartDate70,DInf.EndDate70), 
(CL.DailyRate* dbo.[mapGetBusinessDaysCount] (DInf.StartDate70,DInf.EndDate70)) *.70 
FROM 
 ClaimsList CL 
 INNER JOIN DaysInfo DInf ON CL.ClaimId=DInf.ClaimId AND CL.ATPCode=DInf.ATPCode 
 
 ) 
,ClaimOffSets 
( 
 ClaimId, 
 OffSet 
) 
AS 
( 
SELECT 
 PYE.ClaimID, 
 SUM 
 ( 
 ABS(PYE.ComponentAmount)/5 
 *dbo.[mapGetBusinessDaysCount] 
 ( 
 dbo.mapMax3Date(PYE.BeginDate, CLI.BenefitBeginDate, CASE WHEN CL.NewFlag='Y' THEN CLI.BenefitBeginDate ELSE CLI.PaymentStartDate END) , 
 dbo.mapMinDate(PYE.EndDate,CLI.PaymentEndDate) 
 ) 
 ) 
FROM 
 DataIOComponentPayee PYE 
 INNER JOIN ClaimInfo CLI ON PYE.ClaimId=CLI.ClaimID 
 INNER JOIN ClaimsList CL ON CL.ClaimId=CLI.ClaimID AND CL.ATPCode = 225 
 WHERE 
 PYE.mapJobID=@intJobID AND PYE.ComponentCode IN ('ESTSD','ESTWC','WCT','PER','SD') 
 AND 
 dbo.[mapGetBusinessDaysCount] 
 ( 
 dbo.mapMax3Date(PYE.BeginDate, CLI.BenefitBeginDate, CASE WHEN CL.NewFlag='Y' THEN CLI.BenefitBeginDate else CLI.PaymentStartDate END) , 
 dbo.mapMinDate(PYE.EndDate,CLI.PaymentEndDate ) 
) >0 
GROUP BY 
 PYE.ClaimID 
) 
 
 
 
 
 
 
INSERT INTO 
 DataIOGenericBAS 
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
 
 ) 
SELECT DISTINCT 
  @intJobID      -- [mapJobID] 
 ,@intJobRunLogID    -- [mapJobRunLogID] 
 ,0        -- [mapDirectionFlag] 
 ,@intSystemID -- [mapSystemID] 
 ,@intClientID     -- [mapClientID] 
 ,'D'       -- [mapRecordType] 
 ,NULL       -- [mapActionCode] 
 ,NULL       -- [mapErrorCode] 
 ,CLI.ClaimID      -- ClaimID 
 ,CL.SSN   -- SSN 
 ,CL.ATPCode          -- ATP Code 
 ,CASE       -- Company 
  WHEN RTRIM(CL.CompanyCode) = 'NET' THEN 'AOL-NSCP' 
  WHEN RTRIM(CL.CompanyCode) = 'CSI' THEN 'AOL-CIS' 
  WHEN RTRIM(CL.CompanyCode) = 'WHE' THEN 'AOL-WHEN' 
  ELSE 'AOL-' + RTRIM(CL.CompanyCode) 
  END 
 ,CL.SSN 
 ,CL.LastName 
 ,CL.FirstName 
 ,CL.EEID   -- EEID 
 ,CL.ATPCode 
 ,'$' 
 ,CAST(DBO.[mapMaxDecimalValue]( 
 (SELECT SUM(Rate) FROM PaymentInfo WHERE ATPCode=CL.ATPCode AND ClaimId=CL.ClaimId AND NumberDays>0 AND Rate IS NOT NULL) - ISNULL(OS.OffSet,0) , 
  CLI.DailyMinimumPlanBenAmount*(SELECT SUM(NumberDays) FROM PaymentInfo WHERE ATPCode=CL.ATPCode AND ClaimId=CL.ClaimId AND NumberDays>0 AND Rate IS NOT NULL)) AS DECIMAL(12,2)) 
 ,ISNULL(CAST(OS.OffSet AS DECIMAL (12,2)),0)       -- OffSets 
 ,'E'          -- Earnings code 
 ,(SELECT SUM(NumberDays) FROM PaymentInfo WHERE ATPCode=CL.ATPCode AND ClaimId=CL.ClaimId AND NumberDays>0)    -- Lost Work Days 
 ,CONVERT(VARCHAR(10),CLI.DisabilityStartDate ,101) -- Disability Start Date 
 ,CONVERT(VARCHAR(10),CLI.BenefitBeginDate ,101) --BenefitStartDate 
 ,CONVERT(VARCHAR(10),CLI.DisabilityEndDate ,101)  -- Disability End Date 
 ,CL.StateCode 
 ,CONVERT(VARCHAR(10),CL.LastPaidThroughDate ,101) 
 ,CONVERT(VARCHAR(10),CLI.ClaimApprovedDate ,101) 
 ,CAST(CL.DailyRate AS DECIMAL (12,2)) 
 ,'UNM' 
 ,CL.OCICurrentStatus 
 ,CL.OCIStatusReason 
 ,CL.Maternity 
 ,CL.NewFlag 
 ,CL.LocationCode 
 ,CLI.LocationName 
 ,CLI.EligibilityGroupLabelCode 
 ,CL.DepartmentCode 
 ,CLI.OldDepartment 
 ,CL.JobCode 
 ,'' 
 ,dbo.mapMinDate(CLI.DisabilityEndDate, @dteReportingPeriodEnd) 
 ,@dteReportingPeriodEnd 
 
FROM 
 ClaimsList CL 
 INNER JOIN ClaimInfo CLI ON CLI.ClaimId=CL.ClaimId 
 INNER JOIN PaymentInfo PAY ON CL.ClaimId=PAY.ClaimId AND CL.ATPCode=PAY.ATPCode AND PAY.NumberDays>0   AND PAY.Rate IS NOT NULL 
 LEFT JOIN ClaimOffSets OS ON CL.ClaimId=OS.ClaimID    AND CL.ATPCode='225' 
 
 
/****************************************************************** 
 Update the File Name 
*******************************************************************/ 
SET @varLogMsg = 'Update the File Name based on the Payroll Pay Date' 
 
UPDATE 
 mapFileCreator 
SET 
 [FILENAME] = REPLACE(CONVERT(VARCHAR(10),@dtePayDate ,1),'/','') 
WHERE 
 mapJobsID=@intJobID 
 
 
SET @varLogMsg =  @varLogMsg 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
 Update the EMail Body for both the prelim files and the final files 
*******************************************************************/ 
 
UPDATE mapJobsEmailBody 
SET Content = 
'<CRLF><CRLF>' + 
'<CRLF>Hello All,<CRLF><CRLF>Attached is the AOL ATP BI Weekly Preliminary report  for Pay Date  ' + CONVERT(VARCHAR(10),@dtePayDate,101) + '.' + 
'<CRLF><CRLF>Please make any adjustments and copy the file to the following location: \\PRDFTP10\Internal\Mapper\AOL\BI\<CRLF><CRLF>  ' + 
'<CRLF><CRLF>Please Email us at ediba@Unum.com if you have any questions.<CRLF><CRLF>Thank You, <CRLF><CRLF>UNUM EDI Centre Of Excellence' 
 
WHERE 
emailBodyID=21 
 
 
 
 
UPDATE mapJobsEmailBody 
SET Content = 
'<CRLF><CRLF>' + 
'<CRLF>Hello All,<CRLF><CRLF>Attached are the two files for PayCheck date ' + CONVERT(VARCHAR(10),@dtePayDate,101) + '.' + 
 
'<CRLF><CRLF>Please Email us at ediba@Unum.com if you have any questions.<CRLF><CRLF>Thank You, <CRLF><CRLF>UNUM EDI Centre Of Excellence' 
 
WHERE 
emailBodyID=22 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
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
