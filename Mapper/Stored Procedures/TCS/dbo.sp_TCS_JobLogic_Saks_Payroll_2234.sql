CREATE PROCEDURE stage.sp_TCS_JobLogic_Saks_Payroll_2234 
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
Purpose : 
 This Proc will run job-specific logic for the Saks Payroll FML/STD Report (Job Id 1824) 
 
 
Returns :   None 
 
Authors : G Finn   01/02/2012 
 
History: 
 
Notes: 
 
Example: EXECUTE [sp_TCS_JobLogic_Saks_Payroll_2234]   22040 ,1824  ,3  ,-1  ,0  ,0  ,1 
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
 
 Set @varSPName = 'sp_TCS_JobLogic_Saks_Payroll_2234' 
 
 
 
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
  Get the STD/FML Records and Store in a CTE for improved performance 
*******************************************************************/ 
 
 
 
SET @varLogMsg = 'Determine the BAS Records'; 
 
 
 
WITH TierList 
( 
ClaimId, 
BeginDate, 
EndDate, 
AdviceToPayServiceBenefitPercent, 
PercentageDesc, 
BeginDateRank, 
EndDateRank 
) 
 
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
   SELECT 
  PYE.ClaimId,PYE.BeginDate,PYE.EndDate,ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 AS AdviceToPayServiceBenefitPercent 
   FROM 
  DataIOComponentPayee PYE 
   LEFT JOIN 
  DataIOSTDClaimCoverage STD ON STD.ClaimId = PYE.ClaimId AND STD.mapJobId=PYE.mapJobID 
   WHERE 
  PYE.componentcode in ('Bb','Pbb','Rbb') and PYE.mapjobid=@intJobID 
 
   UNION 
 
  SELECT 
  PYE.ClaimId,PYE.BeginDate,PYE.EndDate,ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 AS AdviceToPayServiceBenefitPercent 
   FROM 
  DataIOComponentPayeeHST PYE 
   LEFT JOIN 
  DataIOSTDClaimCoverage STD ON STD.ClaimId = PYE.ClaimId AND STD.mapJobId=PYE.mapJobID 
   WHERE 
  PYE.componentcode in ('Bb','Pbb','Rbb') and PYE.mapjobid=@intJobID 
  )  AS CPO 
), 
BASList 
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
  CheckAmountforperiod, 
  LastWorkDate,
  ClaimStatus,
  ClaimStatusReason
 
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
 CP.ClaimPaymentAmount,
 CI.LastWorkDate ,
 Case When CSM.EventCode = 'NT' And TypeCode = 'Erspnd' Then 'CL' When CSM.EventCode = 'NT' And TypeCode <> 'Erspnd' Then 'OP' Else CSM.EventCode End,
 Case When (CSM.EventCode = 'CL' And CSM.TypeCode = 'DENIAL' And CSM.ReasonCode = '181') Then 'Not Eligible - Non-Compensable' Else CSM.Description End
 
 
FROM 
 DataIOClaimantInfo CI 
 Left Outer Join DataIOClaim CL  ON CL.ClaimID= CI.ClaimID AND CL.mapJobID = @intJobID 
 Left Outer Join DataIOClaimStatus CS 
	On		CL.SubscriberID = CS.SubscriberID 
		and	CL.ClaimID = CS.ClaimID 
		and	CL.mapJobID = CS.mapJobID 
		and	CL.mapDirectionFlag = CS.mapDirectionFlag 
 INNER JOIN DataIOIndividualAgreement IA   ON IA.ClaimID= CI.ClaimID AND IA.mapJobID = @intJobID 
 INNER JOIN DataIOMember ME  ON CI.MemberId = ME.MemberId AND ME.mapJobID = @intJobID 
 INNER JOIN DataIOSTDClaimCoverage STDClaim ON IA.ClaimID= STDClaim.ClaimID AND STDClaim.mapJobID = @intJobID 
 LEFT JOIN  DataIOClaimPayment CP ON IA.ClaimID= CP.ClaimID AND CP.mapJobID = @intJobID 
 Inner Join carOCIClaimStatusMapping CSM
	On		CSM.Typecode = CS.ClaimStatusTypeCode
		And CSM.ReasonCode = CS.ClaimStatusReasonCode
 
WHERE 
 CI.mapJobID = @intJobID 
 
), 
FMLAList 
( 
 EventID, 
 ClaimId,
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
 IsNull (STDClaim.ClaimId,LVE.EventID),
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
 LEFT JOIN DataIOFMLEventSTDClaim STDClaim ON STDClaim.mapjobid=@intJobID AND STDClaim.EventId = EV.EventId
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
 [Field25], 
 [Field26],
 [Field27],
 [Field28],
 [Field29],
 [Field30],
 [Field31],
 [Field32],
 [Field33],
 [Field34],
 [Field35],
 [Field36],
 [Field37],
 [Field38],
 [Field39],
 [Field40],
 [Field41],
 [Field42],
 [Field43],
 [Field44],
 [Field45],
 [Field46],
 [Field47],
 [Field48],
 [Field49]
 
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
CASE WHEN FullTimeRTWDate >BAS.ApprovedThroughDate THEN ISNULL(SUBSTRING(FML.FullTimeRTWDate ,6,2) + SUBSTRING(FML.FullTimeRTWDate ,9,2) +SUBSTRING(FML.FullTimeRTWDate ,1,4),'') END,
'N',						--Workers Comp Indicator
dbo.mapGetWorkDaysDiff (BAS.Tier1BeginDate,BAS.Tier1EndDate),		--# of Paid Work Days Paid in Tier 1
dbo.mapGetWorkDaysDiff (BAS.Tier2BeginDate,BAS.Tier2EndDate),		--# of Paid Work Days Paid in Tier 2
CASE WHEN BAS.Tier3BeginDate > BAS.Tier2EndDate THEN
	dbo.mapGetWorkDaysDiff (BAS.Tier3BeginDate,BAS.Tier3EndDate)
Else Null End,				--# of Paid Work Days Paid in Tier 3
Null,						--Sal Cont Start Date
Null,						--Sal Cont End Date
Null,						--Sal Cont # of Work Days 
Null,						--Non Payment Period Start Date
Null,						--Non Payment Period End Date
Null,						--Non Payment Period Start Date
Null,						--Non Payment Period End Date
Null,						--Non Payment Period Start Date
Null,						--Non Payment Period End Date
Null,						--Total Non Payment Period # of work days 
REPLACE(CONVERT(VARCHAR(10), BAS.LastWorkDate,101),'/',''),						--Last Day Worked
BAS.ClaimStatus,			--Current Claims Status
BAS.ClaimStatusReason,		--Claim Status Reason
Null,						--Gross Benefit for Period Amount
Null,						--Works Comp Offset Amount
Null,						--State Disability Offset Amount
Null,						--State Disability Offset State Indictor
Null,						--Earnings Offset Amount
Null,						--All Other Offsets (total amount)
Null						--1st Time Approved Leave or Claim is on the feed.
 
 
FROM 
BASList BAS 
LEFT JOIN  FMLAList FML ON   BAS.SSN = FML.SSN 
 
 
UNION 
 
SELECT  DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 @intSystemID, 
 @intClientID, 
 'FML', 
 ClaimId, 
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
 ISNULL(SUBSTRING(FullTimeRTWDate ,6,2) + SUBSTRING(FullTimeRTWDate ,9,2) +SUBSTRING(FullTimeRTWDate ,1,4),''), 
 Null,						--Workers Comp Indicator
 Null,						--# of Paid Work Days Paid in Tier 1
 Null,						--# of Paid Work Days Paid in Tier 2
 Null,						--# of Paid Work Days Paid in Tier 3
 Null,						--Sal Cont Start Date
 Null,						--Sal Cont End Date
 Null,						--Sal Cont # of Work Days 
 Null,						--Non Payment Period Start Date
 Null,						--Non Payment Period End Date
 Null,						--Non Payment Period Start Date
 Null,						--Non Payment Period End Date
 Null,						--Non Payment Period Start Date
 Null,						--Non Payment Period End Date
 Null,						--Total Non Payment Period # of work days 
 Null,						--Last Day Worked
 Null,						--Current Claims Status
 Null,						--Claim Status Reason
 Null,						--Gross Benefit for Period Amount
 Null,						--Works Comp Offset Amount
 Null,						--State Disability Offset Amount
 Null,						--State Disability Offset State Indictor
 Null,						--Earnings Offset Amount
 Null,						--All Other Offsets (total amount)
 Null						--1st Time Approved Leave or Claim is on the feed. 
FROM 
 FMLAList 
WHERE 
 LeaveStartDate <=@dteReportingPeriodEnd AND LeaveEndDate >=@dteReportingPeriodStart 
 AND 
 SSN NOT IN (SELECT ISNULL(SSN,0) FROM BASLIST BAS) 
 
) 
 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

/****************************************************************** 
 Gross Benefit Amount 
*******************************************************************/ 
 
SET @varLogMsg = 'Gross Benefit Amount' 
 
SELECT CPD.ClaimID, CPD.ClaimPaymentID, SUM(CPD.ComponentAmount) as Total INTO #PayTmp2    FROM DataIOGenericFMLA D 
 INNER JOIN DataIOClaimPaymentDetail CPD 
  ON D.KeyField1 = CPD.ClaimID 
  AND D.mapJobID = CPD.mapJobID 
INNER JOIN DataIOClaimPayment CP
		On CP.ClaimID = CPD.ClaimID
			And CP.ClaimPaymentID = CPD.ClaimPaymentID
			And CP.mapJobID = CPD.mapJobId
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 AND CPD.ComponentCode IN ('BB','PBB','RBB','RHBBB') 
And CP.ClaimPaymentRecordCreateTimestamp BETWEEN @dteReportingPeriodStart AND @dteReportingPeriodEnd 
GROUP BY CPD.ClaimID, CPD.ClaimPaymentID 
 
UPDATE D 
SET Field43 = CONVERT(varchar, ISNULL(P.Total, 0)) 
FROM DataIOGenericFMLA D 
 INNER JOIN #PayTmp2 P 
  ON D.KeyField1 = P.ClaimID 
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 
DROP TABLE #PayTmp2 
 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
 Sal Cont Dates
*******************************************************************/ 
 
SET @varLogMsg = 'Sal Cont Dates' 

Select
 CPO.ClaimId, 
 CPO.BeginDate, 
 CPO.EndDate, 
 CPO.WorkDays 
Into #TmpSal
FROM 
 ( 
	Select Top 1 
		CPD.ClaimID,
		CPD.BeginDate,
		CPD.EndDate,
		dbo.mapGetWorkDaysDiff (CPD.BeginDate,CPD.EndDate) As WorkDays
	From DataIOClaimPaymentDetail CPD 
	Where CPD.mapJobID = @intJobId
		And CPD.ComponentCode = 'SLCNT'
	Order By CPD.BeginDate Desc
)  AS CPO 
 
UPDATE D 
SET Field30 = REPLACE(CONVERT(VARCHAR(10), Sal.BeginDate,101) ,'/',''),
    Field31 = REPLACE(CONVERT(VARCHAR(10), Sal.EndDate,101) ,'/',''),
    Field32 = Sal.WorkDays
FROM DataIOGenericFMLA D 
Inner JOIN #TmpSal Sal
  ON D.KeyField1 = Sal.ClaimID 
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 
DROP TABLE #TmpSal

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
 NPP Dates
*******************************************************************/ 
 
SET @varLogMsg = 'NPP Dates' 

Select
 CPO.ClaimId, 
 CPO.BeginDate, 
 CPO.EndDate, 
 CPO.WorkDays, 
 ROW_NUMBER() OVER (PARTITION BY CPO.ClaimId order by BeginDate Desc) AS BeginDateRank
Into #TmpNPP
FROM 
 ( 
	Select 
		CPD.ClaimID,
		CPD.BeginDate,
		CPD.EndDate,
		dbo.mapGetWorkDaysDiff (CPD.BeginDate,CPD.EndDate) As WorkDays
	From DataIOClaimPaymentDetail CPD 
	Where CPD.mapJobID = @intJobId
		And CPD.ComponentCode = 'NPP'
)  AS CPO 
 
UPDATE D 
SET Field33 = REPLACE(CONVERT(VARCHAR(10), NPP1.BeginDate,101) ,'/',''),
    Field34 = REPLACE(CONVERT(VARCHAR(10), NPP1.EndDate,101) ,'/',''),
    Field35 = REPLACE(CONVERT(VARCHAR(10), NPP2.BeginDate,101) ,'/',''),
    Field36 = REPLACE(CONVERT(VARCHAR(10), NPP2.EndDate,101) ,'/',''),
    Field37 = REPLACE(CONVERT(VARCHAR(10), NPP3.BeginDate,101) ,'/',''),
    Field38 = REPLACE(CONVERT(VARCHAR(10), NPP3.EndDate,101) ,'/',''),
    Field39 = IsNull (NPP1.WorkDays,0) + IsNull (NPP2.WorkDays,0) + IsNull (NPP3.WorkDays,0)
FROM DataIOGenericFMLA D 
Inner JOIN #TmpNPP NPP1
  ON D.KeyField1 = NPP1.ClaimID 
  and NPP1.BeginDateRank = 1
LEFT OUTER JOIN #TmpNPP NPP2
  ON D.KeyField1 = NPP2.ClaimID 
  and NPP2.BeginDateRank = 2
LEFT OUTER JOIN #TmpNPP NPP3
  ON D.KeyField1 = NPP3.ClaimID 
  and NPP3.BeginDateRank = 3
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 
DROP TABLE #TmpNPP

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
  Workers Comp Offsets 
*******************************************************************/ 
 
SET @varLogMsg = 'Workers Comp Offsets'
 
SELECT CPD.ClaimID, SUM(CPD.ComponentAmount) as Total INTO #TmpWCData
FROM DataIOGenericFMLA D 
 INNER JOIN DataIOClaimPaymentDetail CPD 
  ON D.KeyField1 = CPD.ClaimID 
  AND D.mapJobID = CPD.mapJobID 
 INNER JOIN basComponentRefTable CRef 
  ON CPD.ComponentCode = CRef.ComponentCode 
  AND D.mapJobID = CRef.mapJobID 
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 AND CRef.ComponentCategoryCode = 'OFF' 
 AND CPD.ComponentCode IN ('WCP','ERWCP','ERWCT','WCT')
GROUP BY CPD.ClaimID 
 
UPDATE D 
SET Field26 = 'Y',
	Field44 = CONVERT(varchar, ISNULL(t.Total, 0)) 
FROM DataIOGenericFMLA D 
 INNER JOIN #TmpWCData t 
  ON D.KeyField1 = t.ClaimID 
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 
DROP TABLE #TmpWCData
 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

/****************************************************************** 
  State Disability Offsets 
*******************************************************************/ 
 
SET @varLogMsg = 'State Disability Offsets'
 
SELECT CPD.ClaimID, SUM(CPD.ComponentAmount) as Total INTO #TmpSDData
FROM DataIOGenericFMLA D 
 INNER JOIN DataIOClaimPaymentDetail CPD 
  ON D.KeyField1 = CPD.ClaimID 
  AND D.mapJobID = CPD.mapJobID 
 INNER JOIN basComponentRefTable CRef 
  ON CPD.ComponentCode = CRef.ComponentCode 
  AND D.mapJobID = CRef.mapJobID 
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 AND CRef.ComponentCategoryCode = 'OFF' 
 AND CPD.ComponentCode IN ('SD','ERSD')
GROUP BY CPD.ClaimID 
 
UPDATE D 
SET Field45 = CONVERT(varchar, ISNULL(t.Total, 0)),
	Field46 = ME.State
FROM DataIOGenericFMLA D 
 INNER JOIN #TmpSDData t 
  ON D.KeyField1 = t.ClaimID 
 INNER JOIN DataIOClaim CL ON CL.ClaimId = D.KeyField1 AND CL.mapJobID = @intJobID 
 INNER JOIN DataIOMember ME  ON CL.MemberId = ME.MemberId AND ME.mapJobID = @intJobID 
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 
DROP TABLE #TmpSDData
 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 


/****************************************************************** 
  Earnings Offsets 
*******************************************************************/ 
 
SET @varLogMsg = 'Earnings Offsets'
 
SELECT CPD.ClaimID, SUM(CPD.ComponentAmount) as Total INTO #TmpEOData
FROM DataIOGenericFMLA D 
 INNER JOIN DataIOClaimPaymentDetail CPD 
  ON D.KeyField1 = CPD.ClaimID 
  AND D.mapJobID = CPD.mapJobID 
 INNER JOIN basComponentRefTable CRef 
  ON CPD.ComponentCode = CRef.ComponentCode 
  AND D.mapJobID = CRef.mapJobID 
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 AND CPD.ComponentCode IN ('PER')
GROUP BY CPD.ClaimID 
 
UPDATE D 
SET Field47 = CONVERT(varchar, ISNULL(t.Total, 0)) 
FROM DataIOGenericFMLA D 
 INNER JOIN #TmpEOData t 
  ON D.KeyField1 = t.ClaimID 
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 
DROP TABLE #TmpEOData
 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

/****************************************************************** 
Other Offsets 
*******************************************************************/ 
 
SET @varLogMsg = 'Other Offsets'
 
SELECT CPD.ClaimID, SUM(CPD.ComponentAmount) as Total INTO #TmpOData
FROM DataIOGenericFMLA D 
 INNER JOIN DataIOClaimPaymentDetail CPD 
  ON D.KeyField1 = CPD.ClaimID 
  AND D.mapJobID = CPD.mapJobID 
 INNER JOIN basComponentRefTable CRef 
  ON CPD.ComponentCode = CRef.ComponentCode 
  AND D.mapJobID = CRef.mapJobID 
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 AND CRef.ComponentCategoryCode = 'OFF' 
 AND CPD.ComponentCode NOT IN ('WCP','ERWCP','ERWCT','WCT','SD','ERSD','PER')
GROUP BY CPD.ClaimID 
 
UPDATE D 
SET Field48 = CONVERT(varchar, ISNULL(t.Total, 0))
FROM DataIOGenericFMLA D 
 INNER JOIN #TmpOData t 
  ON D.KeyField1 = t.ClaimID 
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'BAS' 
 
DROP TABLE #TmpOData

----------------------------------------------------------------------
UPDATE D 
SET D.mapRecordType = 'BAS'
FROM DataIOGenericFMLA D 
WHERE D.mapJobID = @intJobID 
 AND D.mapRecordType = 'FML' 
----------------------------------------------------------------------
 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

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
