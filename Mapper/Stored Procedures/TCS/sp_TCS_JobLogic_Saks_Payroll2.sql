CREATE PROCEDURE [STAGE].[sp_TCS_JobLogic_Saks_Payroll2] 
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
Purpose : This Proc will run job-specific logic for the Saks Payroll Report 
 
 
Returns :   None 
 
Authors : G Finn   01/02/2012 
 
History: 
 
Notes: 
 
Example: EXECUTE [sp_TCS_JobLogic_Saks_Payroll]   22040 ,1824  ,3  ,-1  ,0  ,0  ,1 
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
 
 SET  @intClientID  = 22040 
 SET  @intJobID    = 1824 
 SET  @intJobRunLogID  = -1 
 SET  @intTestMode   = 1 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
BEGIN TRY 
 
 Set @varSPName = 'sp_TCS_JobLogic_Saks_Payroll' 
 
 
 
/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Get Run Date' 
 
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
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
 Get Reporting Period Dates 
*******************************************************************/ 
 
SET @varLogMsg = 'Get Reporting Period Dates' 
 
SET @dteReportingPeriodStart =CONVERT(VARCHAR(10), 
 CASE 
 WHEN DATEPART(dw,@dteRunDate) >=6 THEN 
  DATEADD(day,1-DATEPART(dw,@dteRunDate),@dteRunDate) 
 ELSE 
  DATEADD(day,1-DATEPART(dw,@dteRunDate),@dteRunDate) 
 END ,101) 
 
 
 
SET @dteReportingPeriodEnd = DATEADD(DAY,6,@dteReportingPeriodStart) + '23:59:59.000' 
 
 
SET @varLogMsg = @varLogMsg +  ' ReportingPeriodStart=' +  CAST(@dteReportingPeriodStart AS VARCHAR) + ',ReportingPeriodEnd=' + CAST(@dteReportingPeriodEnd AS VARCHAR) 
 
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
 
 
 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
 
 
 
 
 /****************************************************************** 
  Get the BAS AND FML Records and Store in a CTE for improved performance 
*******************************************************************/ 
 
 
 
SET @varLogMsg = 'Determine the BAS Records'; 
 
 
 
WITH TierList 
(ClaimId, BeginDate,EndDate,AdviceToPayServiceBenefitPercent, PercentageDesc, BeginDateRank, EndDateRank) 
 
AS 
( 
SELECT 
 CPO.ClaimId, 
 CPO.BeginDate, 
 CPO.EndDate, 
 CPO.AdviceToPayServiceBenefitPercent, 
  DENSE_RANK() OVER (PARTITION BY CPO.ClaimId order by CPO.AdviceToPayServiceBenefitPercent DESC) AS PercentageDesc  , 
  ROW_NUMBER() OVER (PARTITION BY CPO.ClaimId,CPO.AdviceToPayServiceBenefitPercent order by CPO.AdviceToPayServiceBenefitPercent DESC, BeginDate ASC) AS BeginDateRank , 
  ROW_NUMBER() OVER (PARTITION BY CPO.ClaimId,CPO.AdviceToPayServiceBenefitPercent order by CPO.AdviceToPayServiceBenefitPercent DESC, EndDate DESC) AS EndDateRank 
FROM 
 ( 
  SELECT PYE.ClaimId,PYE.BeginDate,PYE.EndDate,ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 AS AdviceToPayServiceBenefitPercent 
  FROM DataIOComponentPayee PYE 
  LEFT JOIN DataIOSTDClaimCoverage STD ON STD.ClaimId = PYE.ClaimId AND STD.mapJobId=PYE.mapJobID 
  WHERE PYE.componentcode in ('Bb','Pbb','Rbb') and PYE.mapjobid=1824 
 UNION 
 SELECT PYE.ClaimId,PYE.BeginDate,PYE.EndDate,ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 AS AdviceToPayServiceBenefitPercent 
  FROM DataIOComponentPayeeHST PYE 
  LEFT JOIN DataIOSTDClaimCoverage STD ON STD.ClaimId = PYE.ClaimId AND STD.mapJobId=PYE.mapJobID 
  WHERE PYE.componentcode in ('Bb','Pbb','Rbb') and PYE.mapjobid=1824 
 )  AS CPO 
), BASList 
 ( 
  ClaimID , 
  SSN, 
  LastName, 
  FirstName, 
  Division, 
  DisabilityDate, 
  BenefitBeginDate, 
  ApprovedThroughDate, 
  PaymentBeginDate, 
  PaymentEndDate, 
  Tier1BeginDate, 
  Tier1EndDate, 
  Tier1BenefitPercentage, 
  Tier2BeginDate, 
  Tier2EndDate, 
  Tier2BenefitPercentage, 
  Tier3BeginDate, 
  Tier3EndDate, 
  Tier3BenefitPercentage, 
  CheckAmountforperiod 
 
 ) 
AS 
( 
 SELECT 
 CI.ClaimID, 
 REPLACE(ME.SSN,'-','') , 
 ME.NameLast, 
 ME.NameFirst, 
 IA.DivisionID, 
 CI.DisabilityBeginDate, 
 ISNULL(DATEADD(DAY,1,STDClaim.UserEliminationPeriodEndDate),DATEADD(DAY,1,STDClaim.PlanEliminationPeriodEndDate)), 
 CI.DisabilityCertifyEndDate, 
 CP.PaymentPeriodBeginDate, 
 CP.PaymentPeriodEndDate, 
 (SELECT BeginDate from TierList WHERE ClaimId=CI.ClaimID AND PercentageDesc=1 AND BeginDateRank=1), 
 (SELECT EndDate from TierList WHERE ClaimId=CI.ClaimID AND PercentageDesc=1 AND EndDateRank=1), 
 (SELECT AdviceToPayServiceBenefitPercent from TierList WHERE ClaimId=CI.ClaimID AND PercentageDesc=1 AND BeginDateRank=1), 
 (SELECT BeginDate from TierList WHERE ClaimId=CI.ClaimID AND PercentageDesc=2 AND BeginDateRank=1), 
 (SELECT EndDate from TierList WHERE ClaimId=CI.ClaimID AND PercentageDesc=2 AND EndDateRank=1), 
 (SELECT AdviceToPayServiceBenefitPercent from TierList WHERE ClaimId=CI.ClaimID AND PercentageDesc=2 AND BeginDateRank=1), 
 (SELECT BeginDate from TierList WHERE ClaimId=CI.ClaimID AND PercentageDesc=3 AND BeginDateRank=1 ), 
 (SELECT EndDate from TierList WHERE ClaimId=CI.ClaimID AND PercentageDesc=3 AND EndDateRank=1), 
 (SELECT AdviceToPayServiceBenefitPercent from TierList WHERE ClaimId=CI.ClaimID AND PercentageDesc=3 AND BeginDateRank=1), 
 CP.ClaimPaymentAmount 
 
 
FROM 
 DataIOClaimantInfo CI 
 INNER JOIN DataIOIndividualAgreement IA   ON IA.ClaimID= CI.ClaimID AND IA.mapJobID = @intJobID 
 INNER JOIN DataIOMember ME  ON CI.MemberId = ME.MemberId AND ME.mapJobID = @intJobID 
 INNER JOIN DataIOSTDClaimCoverage STDClaim ON IA.ClaimID= STDClaim.ClaimID AND STDClaim.mapJobID = @intJobID 
 LEFT JOIN  DataIOClaimPayment CP ON IA.ClaimID= CP.ClaimID AND CP.mapJobID = @intJobID 
 
WHERE 
 CI.mapJobID = @intJobID 
 
), 
FMLAList 
 ( 
 EventID, 
 PeriodID, 
 SSN, 
 LastName, 
 FirstName, 
 Division, 
 LeaveReasonCode, 
 EventStartDate, 
 LeaveStartdate, 
 LeaveEndDate, 
 FullTimeRTWDate 
 
 ) 
AS 
( 
SELECT DISTINCT 
 
 LVE.EventID, 
 LVE.PeriodID, 
 RTRIM(EM.TaxPayerID), 
 RTRIM(EM.LastName), 
 RTRIM(EM.FirstName), 
 REPLACE(STR(RG.ShortName,4),' ' ,'0'), 
 CASE 
 WHEN RSN.ShortDescription ='EXTENDED PERSONAL' THEN '01' 
 WHEN RSN.ShortDescription IN ('FAMILY MILITARY','MILITARY','MILITARY CAREGIVER') THEN '04' 
 WHEN RSN.ShortDescription IN 
  ('ADOPTION','BEREAVEMENT','BLOOD DONOR','CHILD HEALTH','CHILD NSHC','CIVIL UNION PARTNER', 
  'DOMESTIC PART-CORP','DOMESTIC PARTNER','DOMESTIC PART-STATE','EMERGENCY RESPONSE', 
  'FOSTER CARE','GRANDCHILD HEALTH','GRANDPARENT HEALTH','GRPARENT IN LAW HLTH', 
  'NEWBORN/PATERNITY','OTHER','PARENT HEALTH','PARENT IN LAW HEALTH','PROF APPT-CHILD', 
  'PROF APPT-PAR IN LAW','PROF APPT-PARENT','PROF APPT-SPOUSE','PUBLIC HEALTH', 
  'RELATIVE HEALTH','SCHOOL DISCIPLINE','SIBLING HEALTH','SPOUSE HEALTH','ST WELLNS - CHILD', 
  'ST WELLNS - ELDER','ST WELLNS - PARENT','ST WELLNS-PRT INLAW','WITNESS') THEN '07' 
 WHEN RSN.ShortDescription IN 
  ('BONE MARROW DONATION','DOMESTIC VIOLENCE','DRUGS/ALCOHOL PROG','EE HEALTH','JURY DUTY' 
  ,'MATERNITY','NEWBORN/MOTHER','PREGNANCY-RELATED','SABBATICAL','SCHOOL FUNCTION' 
  ,'VICTIM OF CRIME','VICTIM OF VIOLENCE') THEN '08' 
 END, 
 EV.BeginDate, 
 LVE.BeginDate, 
 CASE WHEN LVE.EndDate='3000-12-31' THEN NULL ELSE LVE.EndDate END , 
 CASE 
 WHEN (EV.RTWDate IS NOT NULL AND EV.RTWDateTypeCode  ='C' ) THEN EV.RTWDate 
 ELSE NULL 
 END 
 
FROM 
DataIOFMLEvent EV 
INNER JOIN 
(SELECT LVE.EventId,LVE.PeriodId,LVE.BeginDate,LVE.EndDate,ROW_NUMBER() OVER (PARTITION BY EV.EmployeePartyID order by LVE.BeginDate DESC) AS PeriodRank 
FROM DataIOFMLLeave LVE 
INNER JOIN DataIOFMLEvent EV  ON EV.EventID = LVE.EventId AND EV.mapJobID = @intJobID 
INNER JOIN DataIOFMLEmployee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = @intJobID 
WHERE LVE.mapJobid=@intJobID and LVE.CurrentStatus='Approved' 
) AS LVE on EV.EventID = LVE.EventID and LVE.PeriodRank=1 
INNER JOIN DataIOFMLEmployee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = @intJobID 
LEFT JOIN DataIOFMLRefReasonForLeave RSN  ON EV.ReasonForLeaveID = RSN.ID  AND RSN.mapJobID = @intJobID 
LEFT JOIN DataIOFMLPolicyHolderReportGroup RG ON RG.ReportGroupID = EM.ReportGroupID AND RG.mapJobID = @intJobID 
WHERE 
EV.mapJobID = @intJobID 
 
) 
 
 
 
/***************************************************************** 
  Add the BAS/FML Records 
*******************************************************************/ 
 
 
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
 [Field25] 
 
) 
 
( 
SELECT DISTINCT 
@intJobID, 
@intJobRunLogID, 
'0', 
@intSystemID, 
@intClientID, 
'BAS', 
BAS.ClaimId, 
BAS.SSN,
BAS.SSN, 
--ISNULL(FML.EventID,0), 
--ISNULL(FML.PeriodID,0), 
'D', 
BAS.SSN , 
BAS.LastName, 
BAS.FirstName, 
BAS.Division, 
REPLACE(CONVERT(VARCHAR(10), BAS.DisabilityDate,101) ,'/',''), 
REPLACE(CONVERT(VARCHAR(10), BAS.BenefitBeginDate,101) ,'/',''), 
REPLACE(CONVERT(VARCHAR(10), BAS.ApprovedThroughDate,101) ,'/',''), 
REPLACE(CONVERT(VARCHAR(10), 
CASE 
 WHEN DATENAME(dw, BAS.PaymentBeginDate) = 'Sunday' THEN DATEADD(DAY,1,BAS.PaymentBeginDate) 
 WHEN DATENAME(dw, BAS.PaymentBeginDate) = 'Saturday' THEN DATEADD(DAY,2,BAS.PaymentBeginDate) 
 ELSE BAS.PaymentBeginDate 
END,101) ,'/',''), 
REPLACE(CONVERT(VARCHAR(10), 
CASE 
 WHEN DATENAME(dw, BAS.PaymentEndDate) = 'Sunday' THEN DATEADD(DAY,-2,BAS.PaymentEndDate) 
 WHEN DATENAME(dw, BAS.PaymentEndDate) = 'Saturday' THEN DATEADD(DAY,-1,BAS.PaymentEndDate) 
 ELSE BAS.PaymentEndDate 
END,101) ,'/',''), 
REPLACE(CONVERT(VARCHAR(10), BAS.Tier1BeginDate,101) ,'/',''), 
REPLACE(CONVERT(VARCHAR(10), BAS.Tier1EndDate,101) ,'/',''), 
LEFT(REPLACE(CAST(BAS.Tier1BenefitPercentage AS VARCHAR),'.','') + '0000000',7) , 
REPLACE(CONVERT(VARCHAR(10), BAS.Tier2BeginDate,101) ,'/',''), 
REPLACE(CONVERT(VARCHAR(10), BAS.Tier2EndDate,101) ,'/',''), 
LEFT(REPLACE(CAST(BAS.Tier2BenefitPercentage AS VARCHAR),'.','') + '0000000',7) , 
CASE WHEN BAS.Tier3BeginDate > BAS.Tier2EndDate THEN REPLACE(CONVERT(VARCHAR(10), BAS.Tier3BeginDate,101) ,'/','') ELSE '' END, 
CASE WHEN BAS.Tier3BeginDate > BAS.Tier2EndDate THEN REPLACE(CONVERT(VARCHAR(10), BAS.Tier3EndDate,101) ,'/','') ELSE '' END, 
CASE WHEN BAS.Tier3BeginDate > BAS.Tier2EndDate THEN LEFT(REPLACE(CAST(BAS.Tier3BenefitPercentage AS VARCHAR),'.','') + '0000000',7) ELSE '' END , 
RIGHT('00000000000' + CAST(BAS.CheckAmountForPeriod AS VARCHAR),11), 
 CASE 
 WHEN FML.EventID IS NULL THEN '06' 
 WHEN FML.EventID IS NOT NULL AND BAS.PaymentEndDate <= @dteReportingPeriodEnd AND BAS.ApprovedThroughDate <= @dteReportingPeriodEnd AND (FML.LeaveStartDate > BAS.ApprovedThroughDate)  THEN FML.LeaveReasonCode 
 WHEN FML.EventID IS NOT NULL THEN '08' 
 
 
END, 
CASE 
 WHEN FML.EventID IS NOT NULL AND BAS.PaymentEndDate <= @dteReportingPeriodEnd AND BAS.ApprovedThroughDate <= @dteReportingPeriodEnd AND (FML.LeaveStartDate > BAS.ApprovedThroughDate) 
 THEN  SUBSTRING(FML.EventStartDate ,6,2) + SUBSTRING(FML.EventStartDate ,9,2) +SUBSTRING(FML.EventStartDate ,1,4) 
ELSE '' 
END, 
CASE 
WHEN FML.EventID IS NOT NULL AND BAS.PaymentEndDate <= @dteReportingPeriodEnd AND BAS.ApprovedThroughDate <= @dteReportingPeriodEnd  AND (FML.LeaveStartDate > BAS.ApprovedThroughDate ) 
THEN SUBSTRING(FML.LeaveStartDate ,6,2) + SUBSTRING(FML.LeaveStartDate ,9,2) +SUBSTRING(FML.LeaveStartDate ,1,4) 
ELSE '' 
END, 
CASE 
WHEN FML.EventID IS NOT NULL AND BAS.PaymentEndDate <= @dteReportingPeriodEnd AND BAS.ApprovedThroughDate <= @dteReportingPeriodEnd  AND (FML.LeaveStartDate > BAS.ApprovedThroughDate ) 
THEN  SUBSTRING(FML.LeaveEndDate ,6,2) + SUBSTRING(FML.LeaveEndDate ,9,2) +SUBSTRING(FML.LeaveEndDate ,1,4) 
ELSE '' 
END, 
CASE WHEN FullTimeRTWDate >BAS.ApprovedThroughDate THEN ISNULL(SUBSTRING(FML.FullTimeRTWDate ,6,2) + SUBSTRING(FML.FullTimeRTWDate ,9,2) +SUBSTRING(FML.FullTimeRTWDate ,1,4),'') END 
 
 
FROM 
BASList BAS 
LEFT JOIN  FMLAList FML ON   BAS.SSN = FML.SSN 
--AND  (FML.LeaveStartDate > BAS.ApprovedThroughDate OR (LeaveStartDate <=@dteReportingPeriodEnd AND LeaveEndDate >=@dteReportingPeriodStart  )  ) 
-- DATENAME(dw, PaymentEndDate) NOT IN ('Sunday','Saturday','Friday') 
 
 
UNION 
 
SELECT  DISTINCT 
@intJobID, 
@intJobRunLogID, 
'0', 
@intSystemID, 
@intClientID, 
'FML', 
SSN, 
SSN, 
SSN, 
'D', 
SSN , 
LastName, 
FirstName, 
Division, 
'', 
'', 
'', 
'', 
'', 
'', 
'', 
'', 
'', 
'', 
'', 
'', 
'', 
'', 
'', 
LeaveReasonCode, 
SUBSTRING(EventStartDate ,6,2) + SUBSTRING(EventStartDate ,9,2) +SUBSTRING(EventStartDate ,1,4) , 
SUBSTRING(LeaveStartDate ,6,2) + SUBSTRING(LeaveStartDate ,9,2) +SUBSTRING(LeaveStartDate ,1,4) , 
SUBSTRING(LeaveEndDate ,6,2) + SUBSTRING(LeaveEndDate ,9,2) +SUBSTRING(LeaveEndDate ,1,4) , 
ISNULL(SUBSTRING(FullTimeRTWDate ,6,2) + SUBSTRING(FullTimeRTWDate ,9,2) +SUBSTRING(FullTimeRTWDate ,1,4),'') 
 
FROM FMLAList 
WHERE             LeaveStartDate <=@dteReportingPeriodEnd AND LeaveEndDate >=@dteReportingPeriodStart 
AND 
SSN NOT IN (SELECT ISNULL(SSN,0) FROM BASLIST BAS) 
 
) 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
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
