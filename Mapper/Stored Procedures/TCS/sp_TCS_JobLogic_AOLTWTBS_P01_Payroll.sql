CREATE PROCEDURE [dbo].[sp_TCS_JobLogic_AOLTWTBS_P01_Payroll] 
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
Purpose : This Proc will run job-specific logic for the AOLTWTBS TBS P01    (Job Id 1467) 
          CTE'S (Common Table Expressions will be used to temporarily store the data required 
 
 
Returns :   None 
 
Authors : G Finn   01/12/2011 
 
History: 
 
Notes: 
 
Example: EXECUTE [sp_TCS_JobLogic_AOLTWTBS_P01_Payroll]   22023 ,1467  ,3  ,-1  ,0  ,0  ,1 
*******************************************************************/ 
 
DECLARE @intError    int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(500) 
 
 
DECLARE @vcRegValue VARCHAR(255) 
 
 
DECLARE @dteCurrentDate VARCHAR(10) 
 
DECLARE @dteRunDate    DATETIME 
 
 
/* 
 DECLARE @intClientID  int 
 DECLARE @intJobID   int 
 DECLARE @intJobRunLogID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intClientID  = 20023 
 SET  @intJobID    = 1467 
 SET  @intJobRunLogID  = -1 
 SET  @intTestMode   = 1 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
BEGIN TRY 
 
 Set @varSPName = 'sp_TCS_JobLogic_AOLTWTBS_P01_Payroll' 
 
 
 
/****************************************************************** 
     Set Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Set Cuurent Run Date' 
 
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
 
 
SET @dteCurrentDate = CONVERT(varchar(10), @dteRunDate, 10) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 
 
/****************************************************************** 
 Extract Relevant Records and store them in a CTE to improve performance 
*******************************************************************/ 
SET @varLogMsg = 'Detail Records -  Extract Relevant Records and store them in a CTE'; 
 
WITH ComponentPayeeCTE 
( 
 MemberId, 
 SSN, 
 LastName, 
 FirstName, 
 PolicyId, 
 FISTDClaim, 
 ClaimId , 
 LTDClaimID, 
 STDClaimID, 
 ClaimStatusEventCode, 
 ClaimStatusTypeCode, 
 ClaimStatusReasonCode, 
 BenefitBeginDate, 
 ParttimeRTWDate, 
 FullTimeRTWDate, 
 PrimaryDiagnosisCode, 
 LastWorkDate, 
 ClaimReceiveDate, 
 STDClaim, 
 DisabilityBeginDate, 
 LastPaymentEndDate, 
 DisabilityCertifyEndDate, 
 ComponentCode, 
 BeginDate, 
 EndDate, 
 ComponentBeginRowDate, 
 AdviceToPayServiceBenefItPercent, 
 Amount, 
 OCICurrentStatus, 
 OCIStatusReason 
) 
AS 
( 
SELECT  DISTINCT 
 Mem.MemberId, 
 MEM.SSN, 
 MEM.NameLast, 
 MEM.NameFirst, 
 IA.PolicyId, 
 CASE WHEN (IA.PolicyId= '00567851') THEN 1 ELSE 0 END, 
 CL.ClaimID, 
 LTDClaim.ClaimId, 
 STDClaim.ClaimId, 
 CS.ClaimStatusEventCode, 
 CS.ClaimStatusTypeCode, 
 CS.ClaimStatusReasonCode, 
 ISNULL(DATEADD(DAY,1,LTDClaim.UserEliminationPeriodEndDate),LTDClaim.PlanEliminationPeriodEndDate), 
 CI.ParttimeRTWDate, 
 CI.FullTimeRTWDate, 
 CI.PrimaryDiagnosisCode, 
 CI.LastWorkDate, 
 CL.ClaimReceiveDate, 
 STDClaim.ClaimID, 
 CI.DisabilityBeginDate, 
 CL.LastPaymentEndDate, 
 CI.DisabilityCertifyEndDate, 
 COMP.ComponentCode, 
 COMP.BeginDate, 
 COMP.EndDate, 
 COMP.BeginRowDate, 
 COMP.AdviceToPayServiceBenefItPercent  , 
 COMP.ComponentAmount, 
 M.OCICurrentStatus, 
 M.OCIStatusReason 
 
FROM 
 DataIOClaim CL 
 INNER JOIN DataIOClaimantInfo CI    ON CL.ClaimID = CI.ClaimID  AND CI.mapJobID = @intJobID 
 INNER JOIN DataIOClaimStatus CS     ON CL.ClaimID = CS.ClaimID  AND CS.mapJobID = @intJobID   AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CL.ClaimID AND mapJobId =   CL.mapJobID) 

 
 INNER JOIN carOCIBASClaimStatusMapping M 
 ON M.BASEventCode = CS.ClaimStatusEventCode AND M.BASTypeCode = CS.ClaimStatusTypeCode AND M.BASReasonCode = CS.ClaimStatusReasonCode 
 LEFT JOIN DataIOLTDClaimCoverage LTDClaim    ON CL.ClaimID = LTDClaim.ClaimID  AND LTDClaim.mapJobID = @intJobID 
 LEFT JOIN DataIOSTDClaimCoverage STDClaim    ON CL.ClaimID = STDClaim.ClaimID    AND STDClaim.mapJobID = @intJobID 
 LEFT JOIN 
 (SELECT ClaimId,ComponentCode,BeginDate,EndDate,BeginRowDate,AdviceToPayServiceBenefItPercent,ComponentAmount FROM DataIOComponentPayee WHERE mapJobId=@intJobID AND ComponentCode in ('NPP','BB','RBB') 
 UNION 
 SELECT ClaimId,ComponentCode,BeginDate,EndDate,BeginRowDate,AdviceToPayServiceBenefItPercent,ComponentAmount FROM DataIOComponentPayeeHst WHERE mapJobId=@intJobID AND ComponentCode in ('NPP','BB','RBB') 
 ) COMP  ON CI.ClaimID = COMP.ClaimID   AND BeginDate <= CI.DisabilityCertifyEndDate 
 INNER JOIN DataIOIndividualAgreement IA   ON IA.ClaimID= CL.ClaimID 
 INNER JOIN DataIOMember Mem ON CL.MemberId = Mem.MemberId AND Mem.mapJobID = @intJobID 
 INNER JOIN carTBSPolicyDivisionMap Div ON IA.PolicyId = Div.PolicyNumber AND IA.DivisionID=DIV.Division 
WHERE 
 CL.mapJobID = @intJobID 
 ), 
ScenarioCTE 
( 
 MemberID, 
 SSN , 
 ClaimId, 
 LastName, 
 FirstName, 
 BeginDate, 
 EndDate, 
 Code, 
 Reason, 
 PartialReturnPercentage, 
 OffSET, 
 Scenario 
) 
AS 
( 
           -------------------- SCENARIO 01 (STD 100%) ---------------------- 
SELECT DISTINCT 
 CTE.MemberId,CTE.SSN,CTE.ClaimId ,CTE.LastName,CTE.FirstName,CTE.BeginDate,NULL,'S100',NULL,'00','000000','01' 
FROM 
 ComponentPayeeCTE    CTE 
WHERE 
 ComponentCode='BB' 
 AND CTE.AdviceToPayServiceBenefItPercent ='100' 
 AND CTE.FISTDClaim=0 
 AND CTE.STDClaimID IS NOT NULL 
 AND EXISTS(SELECT mapRecordID FROM DataIOClaimStatus WHERE ClaimStatusTypeCode = 'Payinp' AND mapJobID = @intJobID AND ClaimID = CTE.ClaimID) 
 
UNION 
 
            ------------------- SCENARIO 02 (STD 80%) ---------------------- 
SELECT DISTINCT 
 CTE.MemberId,CTE.SSN,CTE.ClaimId ,CTE.LastName,CTE.FirstName,CTE.BeginDate,NULL,'S080',NULL,'00','000000','02' 
FROM 
 ComponentPayeeCTE    CTE 
WHERE 
 ComponentCode='BB' 
 AND CTE.AdviceToPayServiceBenefItPercent ='80' 
 AND CTE.FISTDClaim=0 
 AND CTE.STDClaimID IS NOT NULL 
 AND EXISTS(SELECT mapRecordID FROM DataIOClaimStatus WHERE ClaimStatusTypeCode = 'Payinp' AND mapJobID = @intJobID AND ClaimID = CTE.ClaimID ) 
 
UNION 
        ------------------- SCENARIO 03 (STD 60%)---------------------- 
SELECT DISTINCT 
 CTE.MemberId,CTE.SSN,CTE.ClaimId ,CTE.LastName,CTE.FirstName,CTE.BeginDate,NULL,'S060',NULL,'00','000000','03' 
FROM 
 ComponentPayeeCTE    CTE 
 
WHERE 
 ComponentCode='BB' 
 AND CTE.AdviceToPayServiceBenefItPercent ='60' 
 AND CTE.FISTDClaim=0 
 AND CTE.STDClaimID IS NOT NULL 
 AND EXISTS(SELECT mapRecordID FROM DataIOClaimStatus WHERE ClaimStatusTypeCode = 'Payinp' AND mapJobID = @intJobID AND ClaimID = CTE.ClaimID ) 
 
 
 UNION 
  ------------------- SCENARIO 04 (STD 26 WEEKS, GOES ON LTD)---------------------- 
 
 
SELECT DISTINCT 
 CTE1.MemberId,CTE1.SSN,CTE1.ClaimId, CTE1.LastName,CTE1.FirstName,CTE1.BenefitBeginDate,NULL,'LTDI',NULL,'00','000000','04' 
FROM 
 ComponentPayeeCTE CTE1 
WHERE 
 CTE1.ClaimStatusEventCode NOT IN ('CL','NL') 
 AND CTE1.ClaimStatusReasonCode<>'RLREV' 
 AND CTE1.LTDClaimID IS NOT NULL 
 AND EXISTS (SELECT LastPaymentEndDate FROM ComponentPayeeCTE WHERE STDClaimID IS NOT NULL AND SSN=CTE1.SSN AND CTE1.BenefitBeginDate >=LastPaymentEndDate ) 
 AND CTE1.BenefitBeginDate <= @dteCurrentDate 
 AND EXISTS (SELECT mapRecordId FROM DataIOClaimPayment WHERE ClaimId =  CTE1.LTDClaimId AND mapJobId = @intJobID) 
UNION 
 
           ------------------- SCENARIO 05 (LTD 11 MONNTHS FROM DISABILITY DATE) ---------------------- 
SELECT DISTINCT 
 MemberId,SSN,ClaimId, LastName,FirstName,CONVERT(VARCHAR(10),DATEADD(Day,365,DisabilityBeginDate),112),NULL,'LTDI',NULL,'00','000000','05' 
FROM 
 ComponentPayeeCTE 
WHERE 
 ( 
 ClaimStatusEventCode <> 'CL' 
 AND BenefitBeginDate BETWEEN LastPaymentEndDate AND @dteCurrentDate 
 AND DATEDIFF(day,@dteCurrentDate,DATEADD(Month,11,DisabilityBeginDate))>1 
 ) 
 AND LTDClaimID IS NOT NULL 
 
UNION 
 
         -------------------------------------- SCENARIO 06 (RECURRENT STD 100%)--------------------------------- 
SELECT DISTINCT 
 CTE1.MemberId,CTE1.SSN,CTE1.ClaimId, CTE1.LastName,CTE1.FirstName,DATEADD(DAY,1,CTE1.EndDate),NULL,'SR10',NULL,'00','000000','06' 
FROM 
 ComponentPayeeCTE CTE1 
INNER JOIN 
 ComponentPayeeCTE CTE2 
ON 
 CTE2.ComponentCode='BB' AND CTE2.AdviceToPayServiceBenefItPercent ='100' AND CTE2.FISTDClaim=0 AND CTE2.ClaimID=CTE1.ClaimID 
 AND (CTE1.BeginDate BETWEEN CTE2.BeginDate AND CTE2.EndDate OR CTE1.EndDate BETWEEN CTE2.BeginDate AND CTE2.EndDate ) 
WHERE 
 CTE1.ComponentCode='NPP' 
 AND CTE1.PrimaryDiagnosisCode NOT IN ('650','651','669.70','V22') 
 AND CTE1.FISTDClaim=0 
 AND CTE1.STDClaimID IS NOT NULL 
 AND EXISTS(SELECT mapRecordID FROM DataIOClaimStatus WHERE ClaimStatusTypeCode = 'Payinp' AND mapJobID = @intJobID AND ClaimID = CTE1.ClaimID ) 
 
UNION 
        ----------------------------------------- SCENARIO 07 (RECURRENT STD 80%)------------------------------- 
SELECT DISTINCT 
 CTE1.MemberId,CTE1.SSN,CTE1.ClaimId, CTE1.LastName,CTE1.FirstName,DATEADD(DAY,1,CTE1.EndDate),NULL,'SR80',NULL,'00','000000','07' 
FROM 
 ComponentPayeeCTE CTE1 
INNER JOIN 
 ComponentPayeeCTE CTE2 
ON 
 CTE2.ComponentCode='BB' AND CTE2.AdviceToPayServiceBenefItPercent ='80' AND CTE2.FISTDClaim=0 AND CTE2.ClaimID=CTE1.ClaimID 
  AND (CTE1.BeginDate BETWEEN CTE2.BeginDate AND CTE2.EndDate OR CTE1.EndDate BETWEEN CTE2.BeginDate AND CTE2.EndDate ) 
WHERE 
 CTE1.ComponentCode='NPP' 
 AND CTE1.PrimaryDiagnosisCode NOT IN ('650','651','669.70','V22') 
 AND CTE1.FISTDClaim=0 
 AND CTE1.STDClaimID IS NOT NULL 
  AND EXISTS(SELECT mapRecordID FROM DataIOClaimStatus WHERE ClaimStatusTypeCode = 'Payinp' AND mapJobID = @intJobID AND ClaimID = CTE1.ClaimID ) 
 
UNION 
         ------------------------------------- SCENARIO 08 (RECURRENT STD 60%)----------------------------------- 
SELECT DISTINCT 
 CTE1.MemberId,CTE1.SSN,CTE1.ClaimId, CTE1.LastName,CTE1.FirstName,DATEADD(DAY,1,CTE1.EndDate),NULL,'SR60',NULL,'00','000000','08' 
FROM 
 ComponentPayeeCTE CTE1 
INNER JOIN 
 ComponentPayeeCTE CTE2 ON CTE2.ComponentCode='BB' AND CTE2.AdviceToPayServiceBenefItPercent ='60' AND CTE2.FISTDClaim=0 AND CTE2.ClaimID=CTE1.ClaimID 
  AND (CTE1.BeginDate BETWEEN CTE2.BeginDate AND CTE2.EndDate OR CTE1.EndDate BETWEEN CTE2.BeginDate AND CTE2.EndDate ) 
WHERE 
 CTE1.ComponentCode='NPP' 
 AND CTE1.PrimaryDiagnosisCode NOT IN ('650','651','669.70','V22') 
 AND CTE1.FISTDClaim=0 
 AND CTE1.STDClaimID IS NOT NULL 
  AND EXISTS(SELECT mapRecordID FROM DataIOClaimStatus WHERE ClaimStatusTypeCode = 'Payinp' AND mapJobID = @intJobID AND ClaimID = CTE1.ClaimID ) 
 
 
UNION 
                      ------------------------------------- SCENARIO 09 (RTW From STD)----------------------------- 
SELECT DISTINCT 
 MemberId,SSN,ClaimId, LastName,FirstName,FullTimeRTWDate,NULL,'RSTD','RFD','00','000000','09' 
FROM 
 ComponentPayeeCTE 
WHERE 
 STDClaim IS NOT NULL 
 AND FISTDClaim=0 
 AND PrimaryDiagnosisCode NOT IN ('650','651','669.70','V22') 
 AND OCIStatusReason LIKE '%RTW%' 
 
UNION 
                      -------------------------------------- SCENARIO 10 (RTW FROM LTD)-------------------------------- 
SELECT DISTINCT 
 MemberId,SSN,ClaimId, LastName,FirstName,FullTimeRTWDate,NULL,'RLTD',NULL,'00','000000','10' 
FROM 
 ComponentPayeeCTE 
WHERE 
 FISTDClaim=0 
 AND LTDClaimID IS NOT NULL 
AND OCIStatusReason LIKE '%RTW%' 
 
UNION 
 
 
     ------------------- SCENARIO 11 (PARTIAL RETURN FROM STD, STD PAID 100%, % RTW SUPPLIED BY UNUM---------------------- 
SELECT DISTINCT 
 MemberId,SSN,ClaimId, LastName,FirstName,BeginDate,NULL,'PR10',NULL,'1000000','000000','11' 
FROM 
 ComponentPayeeCTE 
WHERE 
 ComponentCode='RBB' 
 AND DATEDIFF(day,BeginDate,DisabilityBeginDate) < 56 
 AND FISTDClaim=0 
 AND AdviceToPayServiceBenefItPercent ='100' 
 
UNION 
 
     ------------------- SCENARIO 12 (PARTIAL RETURN FROM STD, STD PAID 80%, % RTW SUPPLIED BY UNUM)----------------------- 
 
SELECT DISTINCT 
 MemberId,SSN,ClaimId, LastName,FirstName,BeginDate,NULL,'PR80',NULL,'0800000','000000','12' 
FROM 
 ComponentPayeeCTE 
WHERE 
 ComponentCode='RBB' 
 AND DATEDIFF(day,BeginDate,DisabilityBeginDate) < 84 AND FISTDClaim=0 
 AND AdviceToPayServiceBenefItPercent ='80' 
UNION 
 
    ------------------- SCENARIO 13(PARTIAL RETURN FROM STD, STD PAID 60%, % RTW SUPPLIED BY UNUM)----------------------- 
SELECT DISTINCT 
  MemberId,SSN,ClaimId, LastName,FirstName,BeginDate,NULL,'PR60',NULL,'0600000','000000','13' 
FROM 
 ComponentPayeeCTE 
WHERE 
 ComponentCode='RBB' 
 AND DATEDIFF(day,BeginDate,DisabilityBeginDate) < 182 
 AND FISTDClaim=0 
 AND AdviceToPayServiceBenefItPercent ='60' 
 
UNION 
 
 
      ------------------- SCENARIO 14 (STD 100% WITH OSSFET, OFFSET SUPPLIED BY UNUM)----------------------- 
SELECT DISTINCT 
 CTE.MemberId,CTE.SSN,CTE.ClaimId, CTE.LastName,CTE.FirstName,CTE.BeginDate,NULL,'SA10',NULL,'00',CTE2.Amount,'14' 
FROM 
 ComponentPayeeCTE CTE 
INNER JOIN 
 ComponentPayeeCTE CTE2 
ON 
 CTE2.FISTDClaim=1 AND DATEDIFF(day,CTE2.DisabilityBeginDate,CTE.DisabilityBeginDate)<=7 AND CTE.ClaimID=CTE2.ClaimID 
WHERE 
 CTE.ComponentCode='BB' 
 AND CTE.AdviceToPayServiceBenefItPercent ='100' 
 AND CTE.FISTDClaim=0 
 
UNION 
       ------------------- SCENARIO 15 (STD 80% WITH OSSFET, OFFSET SUPPLIED BY UNUM) ---------------------- 
SELECT DISTINCT 
 CTE.MemberId,CTE.SSN,CTE.ClaimId, CTE.LastName,CTE.FirstName,CTE.BeginDate,NULL,'SA80',NULL,'00',CTE2.Amount,'15' 
FROM 
 ComponentPayeeCTE CTE 
INNER JOIN 
 ComponentPayeeCTE CTE2 
ON 
 CTE2.FISTDClaim=1 AND DATEDIFF(day,CTE2.DisabilityBeginDate,CTE.DisabilityBeginDate)<=7 AND CTE.ClaimID=CTE2.ClaimID 
WHERE 
CTE.ComponentCode='BB' 
AND CTE.AdviceToPayServiceBenefItPercent ='80' 
AND CTE.FISTDClaim=0 
 
 
 
UNION 
       ------------------- SCENARIO 16 (STD 60% WITH OSSFET, OFFSET SUPPLIED BY UNUM)---------------------- 
SELECT DISTINCT 
 CTE.MemberId,CTE.SSN,CTE.ClaimId, CTE.LastName,CTE.FirstName,CTE.BeginDate,NULL,'SA60',NULL,'00',CTE2.Amount,'16' 
FROM 
 ComponentPayeeCTE CTE 
INNER JOIN 
 ComponentPayeeCTE CTE2 
ON 
 CTE2.FISTDClaim=1 AND DATEDIFF(day,CTE2.DisabilityBeginDate,CTE.DisabilityBeginDate)<=7 AND CTE.ClaimID=CTE2.ClaimID 
WHERE 
 CTE.ComponentCode='BB' 
 AND CTE.AdviceToPayServiceBenefItPercent ='60' 
 AND CTE.FISTDClaim=0 
 
UNION 
 
       ------------------- SCENARIO 17 (PENDING NOT APPROVED) ---------------------- 
SELECT DISTINCT 
 MemberId,SSN,ClaimId, LastName,FirstName,CASE ClaimStatusTypeCode WHEN 'DECPEN' THEN CONVERT(VARCHAR(10),DATEADD(day,1,DisabilityCertifyEndDate),112) ELSE CONVERT(VARCHAR(10),LastWorkDate,112) END   ,NULL,'PSTD',NULL,'00','000000','17' 

 
 
FROM 
 ComponentPayeeCTE 
WHERE 
 FISTDClaim=0 
AND PrimaryDiagnosisCode NOT IN ('650','651','669.70','V22') 
AND (ClaimStatusEventCode = 'NT' OR ClaimStatusTypeCode='RLREV' OR (ClaimStatusTypeCode='DECPEN' AND DisabilityCertifyEndDate < @dteCurrentDate AND LastWorkDate IS NOT NULL)) 
AND 
( 
(DATEADD(day,21,LastWorkDate) <@dteCurrentDate AND LastWorkDate >  ClaimReceiveDate) OR 
(DATEADD(day,21,ClaimReceiveDate) < @dteCurrentDate AND ClaimReceiveDate >=  LastWorkDate) 
) 
 
 
UNION 
         ------------------- SCENARIO 19 (PART TIME RTW FROM STD)---------------------- 
SELECT DISTINCT 
 MemberId,SSN,ClaimId, LastName,FirstName,PartTimeRTWDate,NULL,'PR60',NULL,'00','000000','19' 
FROM 
 ComponentPayeeCTE 
WHERE 
(ParttimeRTWDate IS NOT NULL) 
AND 
ClaimStatusEventCode <> 'CL' 
 
) 
 
 
 
 
 
 
INSERT INTO DataIOGeneric 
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
 [Field10] 
) 
 
( 
SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 [CL].[mapSystemID], 
 @intClientID, 
 'D', 
 SC.ClaimId , 
 LEFT(SC.Scenario,2) , 
 SC.BeginDate, 
 Field1=REPLACE(SC.[SSN],'-',''), 
 Field2=UPPER(SC.[LastName]), 
 Field3=UPPER(SC.[FirstName]), 
 Field4= CONVERT(VARCHAR(10),SC.BeginDate ,112)     , 
 Field5 = 
 CASE 
  WHEN SC.Scenario  BETWEEN '01' AND '04' OR  SC.Scenario  BETWEEN '06' AND '08' OR  SC.Scenario  BETWEEN '11' AND '16' OR SC.Scenario ='19' THEN CONVERT(VARCHAR(10),CI.DisabilityCertifyEndDate ,112) 
  WHEN SC.Scenario ='05' THEN CONVERT(VARCHAR(10),CL.LastPaymentEndDate  ,112) 
  WHEN SC.Scenario  IN ('09A','09B','10') THEN NULL 
  WHEN SC.Scenario  IN ('17') THEN CONVERT(VARCHAR(10),SC.BeginDate ,112) 
 END, 
 Field6 = Code, 
 Field7= 
 CASE 
  WHEN SC.Scenario ='04' THEN 'LTO' 
  WHEN SC.Scenario ='05' THEN 'L12' 
  WHEN SC.Scenario ='09' THEN 'RFD' 
  WHEN SC.Scenario ='10' THEN 'RFL' 
  ELSE 
   CASE WHEN CI.PrimaryDiagnosisCode IN  ('650','651','669.70','V22') THEN 'MAT' ELSE 'OMR' END 
  END , 
 Field8=REPLACE(STR(SC.PartialReturnPercentage,6),' ','0'), 
 Field9 = REPLACE(STR(SC.OffSet,6),' ','0'), 
 Field10 = LEFT(SC.Scenario,2) 
 
 
FROM 
 ScenarioCTE SC 
 INNER JOIN DataIOClaim CL ON CL.ClaimID = SC.ClaimId  AND CL.mapJobID = @intJobID 
 INNER JOIN DataIOClaimantInfo CI ON CL.ClaimID = CI.ClaimID AND CI.mapJobID = @intJobID AND CI.mapErrorCode IS NULL 
WHERE 
 SC.Scenario NOT IN ('06','07','08')
 
UNION
 
SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 [CL].[mapSystemID], 
 @intClientID, 
 'D', 
 SC.ClaimId , 
 LEFT(SC.Scenario,2) , 
 SC.BeginDate, 
 Field1=REPLACE(SC.[SSN],'-',''), 
 Field2=UPPER(SC.[LastName]), 
 Field3=UPPER(SC.[FirstName]), 
 Field4= CONVERT(VARCHAR(10),SC.BeginDate ,112)     , 
 Field5 =CONVERT(VARCHAR(10),CI.DisabilityCertifyEndDate ,112) , 
 Field6 = Code, 
 Field7= CASE WHEN CI.PrimaryDiagnosisCode IN  ('650','651','669.70','V22') THEN 'MAT' ELSE 'OMR' END, 
 Field8=REPLACE(STR(SC.PartialReturnPercentage,6),' ','0'), 
 Field9 = REPLACE(STR(SC.OffSet,6),' ','0'), 
 Field10 = LEFT(SC.Scenario,2) 
 
 
FROM 
(
	SELECT 
	*,
	ROW_NUMBER() OVER (PARTITION BY ClaimId,BeginDate order by Scenario DESC ) AS 'ScenarioImportance'
	FROM 
		ScenarioCTE 
	WHERE 
		Scenario in ('06','07','08')
 ) SC 
 
INNER JOIN DataIOClaim CL ON CL.ClaimID = SC.ClaimId  AND CL.mapJobID = @intJobID 
INNER JOIN DataIOClaimantInfo CI ON CL.ClaimID = CI.ClaimID AND CI.mapJobID = @intJobID AND CI.mapErrorCode IS NULL 
WHERE 
	SC.ScenarioImportance=1 OR 
	(SC.ScenarioImportance>1 AND NOT EXISTS (SELECT * FROM ScenarioCTE WHERE ClaimId=SC.ClaimId AND Scenario=SC.Scenario AND BeginDate<>SC.BeginDate))

	 
 
 
) 
 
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
