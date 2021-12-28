CREATE PROCEDURE stage.sp_TCS_JobLogic_TBS_P01_Payroll    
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
Purpose : This Proc will run job-specific logic for the TBS P01    
    
Inputs  :   ClientID    
   JobID    
   TestMode    
   AuditMode    
   TrackChanges    
      
Returns :   None    
    
Authors : G Finn   01/12/2011    
    
History:     
    
Notes:      
  
Example: EXECUTE [sp_TCS_JobLogic_TBS_P01_Payroll]   22023 ,1467  ,3  ,-1  ,0  ,0  ,1  
*******************************************************************/    
    
DECLARE @intError    int    
DECLARE @varMessage    varchar(255)    
DECLARE @varSPName    varchar(50)    
    
DECLARE @varStoredProc   varchar(200)    
DECLARE @varLogMsg    varchar(500)    
    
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
    
 Set @varSPName = '[sp_TCS_JobLogic_TBS_P01_Payroll]'  
  
  
  
    
/******************************************************************    
  Exclude Historic Data Items  
*******************************************************************/    
SET @varLogMsg = 'Exclude Historic Data Items - Component Payee';  
  
  
UPDATE DataIOComponentPayee  
  SET  mapErrorCode   = 70  
 FROM   
 DataIOComponentPayee COMP  
  INNER JOIN  
   (  
    SELECT   
     [mapRecordId],   
     Rank() OVER   
       (PARTITION BY [ClaimId]  
       ORDER BY BeginDate DESC) AS ActivityRank  
       FROM DataIOComponentPayee   
       WHERE mapJobID = @intJobID AND mapClientID = @intClientID AND mapDirectionFlag = 0 AND mapErrorCode IS NULL  
   ) AS Latest  
  ON Latest.mapRecordId = COMP.mapRecordId  
  WHERE Latest.ActivityRank>1  
  
  
  
  EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
  
  
  
  
  
/******************************************************************    
  Exclude Closed Claims  
*******************************************************************/    
SET @varLogMsg = ' Exclude Closed Claims';  
  
  
UPDATE DataIOClaim  
  SET  mapErrorCode   = 80  
FROM   
 DataIOClaim CL  
INNER JOIN   
 DataIOClaimStatus CS    
  ON CL.ClaimID = CS.ClaimID  AND CS.mapDirectionFlag=0 AND CS.mapJobID = @intJobID  
WHERE   
 CL.mapJobID = @intJobID AND CL.mapClientID = @intClientID AND CL.mapDirectionFlag = 0 AND CL.mapErrorCode IS NULL AND CS.ClaimStatusEventCode = 'CL'  
  
  
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
  
  
  
    
/******************************************************************    
  First Get the SSNs and the Scenarios    
*******************************************************************/    
SET @varLogMsg = 'Detail Records - Extract SSNs and Scenarios';         
  
  
  
WITH ScenarioCTE(SSN ,MemberId ,ClaimId ,Scenario ) AS   
(  
  
SELECT DISTINCT   
 [Mem].[SSN],     
 [Mem].[MemberId],     
 [CL].[ClaimId],    
 CASE      
      WHEN (COMP.ComponentCode='BB' AND COMP.AdviceToPayServiceBenefItPercent IN (100,80,60)) THEN    
     CASE     
       WHEN COMP.AdviceToPayServiceBenefItPercent ='100' AND STDClaim2.mapRecordID IS NULL THEN '01'    
       WHEN COMP.AdviceToPayServiceBenefItPercent ='100' AND STDClaim2.mapRecordID IS NOT NULL THEN '14'    
       WHEN COMP.AdviceToPayServiceBenefItPercent ='80' AND STDClaim2.mapRecordID IS NULL THEN '02'    
       WHEN COMP.AdviceToPayServiceBenefItPercent ='80' AND STDClaim2.mapRecordID IS NOT NULL THEN '15'    
       WHEN COMP.AdviceToPayServiceBenefItPercent ='60' AND STDClaim2.mapRecordID IS NULL THEN '03'    
       WHEN COMP.AdviceToPayServiceBenefItPercent ='60' AND STDClaim2.mapRecordID IS NOT NULL THEN '16'    
     END    
    
      WHEN (CS.ClaimStatusEventCode NOT IN ('CL','NL') AND CS.ClaimStatusReasonCode<>'RLREV' AND LTDClaim.PlanEliminationPeriodEndDate BETWEEN CL.LastPaymentEndDate AND GetDate()) THEN '04'    
      WHEN COMP.ComponentCode='NPP' AND CI.PrimaryDiagnosisCode NOT IN ('650','651','669.70','V22')  THEN    
     CASE     
       WHEN COMP.AdviceToPayServiceBenefItPercent ='100' THEN '06'    
       WHEN COMP.AdviceToPayServiceBenefItPercent ='80' THEN '07'    
       WHEN COMP.AdviceToPayServiceBenefItPercent ='60' THEN '08'    
       ELSE '09'    
     END    
     WHEN (CI.FullTimeRTWDate IS NOT NULL) THEN '10'    
     WHEN COMP.ComponentCode='RBB' AND DATEDIFF(day,COMP.BeginDate,CI.DisabilityBeginDate) < 182 THEN     
      CASE     
       WHEN DATEDIFF(day,COMP.BeginDate,CI.DisabilityBeginDate) < 56 THEN '11'    
       WHEN DATEDIFF(day,COMP.BeginDate,CI.DisabilityBeginDate) < 84 THEN  '12'    
       WHEN DATEDIFF(day,COMP.BeginDate,CI.DisabilityBeginDate) < 182 THEN '13'    
      END    
             WHEN CI.PrimaryDiagnosisCode NOT IN ('650','651','669.70','V22')     
     AND     
     (CS.ClaimStatusEventCode <> 'NT'     
       OR CS.ClaimStatusTypeCode<>'RLREV'    
     OR (CS.ClaimStatusTypeCode<>'DECPEN' AND CI.DisabilityCertifyEndDate < GetDate() AND CI.LastWorkDate IS NOT NULL))     
     AND    
     (    
     (DATEADD(day,21,CI.LastWorkDate) < GetDate() AND CI.LastWorkDate >  CL.ClaimReceiveDate)  OR     
     (DATEADD(day,21,CL.ClaimReceiveDate) < GetDate() AND CL.ClaimReceiveDate >=  CI.LastWorkDate)    
    
    )THEN '17'    
    ELSE NULL  
         END     
      
FROM DataIOClaim CL    
 LEFT JOIN DataIOClaimantInfo CI      
  ON CL.ClaimID = CI.ClaimID     
  AND CI.mapDirectionFlag=0 AND CI.mapJobID = @intJobID  
 LEFT JOIN DataIOClaimStatus CS    
  ON CL.ClaimID = CS.ClaimID    
  AND CS.mapDirectionFlag=0 AND CS.mapJobID = @intJobID  
 LEFT JOIN DataIOComponentPayee COMP      
  ON CL.ClaimID = COMP.ClaimID    
  AND COMP.mapDirectionFlag=0 AND COMP.mapJobID = @intJobID    
 LEFT JOIN DataIOIndividualAgreement IA      
  ON CL.ClaimID = IA.ClaimID    
  AND IA.mapDirectionFlag=0  AND IA.mapJobID = @intJobID    
 LEFT JOIN DataIOIndividualAgreement IA2      
  ON CL.MemberID= IA.MemberID    
  AND IA2.mapDirectionFlag=0    
  AND IA2.PolicyID='00499684'   
  AND IA2.mapJobID = @intJobID     
 LEFT JOIN DataIOLTDClaimCoverage LTDClaim    
  ON CL.ClaimID = LTDClaim.ClaimID    
  AND LTDClaim.mapDirectionFlag=0  AND LTDClaim.mapJobID = @intJobID    
 LEFT JOIN DataIOSTDClaimCoverage STDClaim    
  ON CL.ClaimID = STDClaim.ClaimID    
  AND STDClaim.mapDirectionFlag=0  AND STDClaim.mapJobID = @intJobID    
 LEFT JOIN DataIOSTDClaimCoverage STDClaim2    
  ON IA2.ClaimID= STDClaim.ClaimID    
  AND STDClaim2.mapDirectionFlag=0  AND STDClaim2.mapJobID = @intJobID    
 LEFT JOIN DataIOMember Mem     
  ON CL.MemberId = Mem.MemberId    
  AND Mem.mapDirectionFlag=0 AND Mem.mapJobID = @intJobID  
WHERE    
CL.MapJobId=@intJobID  
AND    
CL.mapDirectionFlag=0    
AND    
CL.mapErrorCode IS NULL  AND COMP.mapErrorCode IS NULL  
AND IA.PolicyId <> '00499684'  
  
  
)  
  
  
INSERT INTO DataIOGeneric    
 ([mapJobID],     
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
 [Field11]    
)(SELECT DISTINCT     
 [CL].[mapJobID],     
 [CL].[mapJobRunLogID],     
 '0',     
 [CL].[mapSystemID],     
 [CL].[mapClientID],     
 'D',     
 ISNULL([Mem].[SSN],'999999'),     
 ISNULL([Mem].[MemberId],'999999'),     
 SC.ClaimId ,     
 [Mem].[SSN],     
 [Mem].[NameLast],     
 [Mem].[NameFirst],     
Field4= CASE     
  WHEN SC.Scenario IN ('01','02','03','11','12','13','14','15','16','09A') THEN  CONVERT(VARCHAR(10),COMP.BeginDate,112)  
  WHEN SC.Scenario  = '05' THEN  CONVERT(VARCHAR(10),CI.DisabilityBeginDate,112)  
  WHEN SC.Scenario  IN ('06','07','08') THEN CONVERT(VARCHAR(10),DATEADD(day,1,COMP.EndDate),112)  
  WHEN SC.Scenario  IN ('9B','10') THEN  CONVERT(VARCHAR(10),CI.FulltimeRTWDate,112)   
  WHEN SC.Scenario  = '19' THEN  CONVERT(VARCHAR(10),CI.ParttimeRTWDate,112)  
  WHEN SC.Scenario  = '17' THEN CASE CS.ClaimStatusTypeCode WHEN 'DECPEN' THEN  CONVERT(VARCHAR(10),DATEADD(day,1,CI.DisabilityCertifyEndDate),112) ELSE  CONVERT(VARCHAR(10),Cl.ClaimReceiveDate,112) END --need to finish    
  END    
,Field5 = CASE     
  WHEN SC.Scenario  BETWEEN '01' AND '04' OR  SC.Scenario  BETWEEN '06' AND '08' OR  SC.Scenario  BETWEEN '11' AND '16' OR SC.Scenario ='19' THEN CONVERT(VARCHAR(10),DATEADD(day,1,CI.DisabilityCertifyEndDate) ,112)  
  WHEN SC.Scenario ='05' THEN CONVERT(VARCHAR(10),CL.LastPaymentEndDate  ,112)  
  WHEN SC.Scenario ='09A' OR SC.Scenario ='09B' OR SC.Scenario ='10' THEN NULL    
  WHEN SC.Scenario ='17' THEN CASE CS.ClaimStatusTypeCode WHEN 'DECPEN' THEN CONVERT(VARCHAR(10),DATEADD(day,1,CI.DisabilityCertifyEndDate),112) ELSE CONVERT(VARCHAR(10),Cl.ClaimReceiveDate,112) END --need to finish    
  END    
,Field6 = CASE     
  WHEN SC.Scenario ='01' THEN 'S100'    
  WHEN SC.Scenario ='02' THEN 'S080'    
  WHEN SC.Scenario ='03' THEN 'S060'    
  WHEN SC.Scenario ='04' THEN 'LTDI'    
  WHEN SC.Scenario ='05' THEN 'LTDI'    
  WHEN SC.Scenario ='06' THEN 'SR10'    
  WHEN SC.Scenario ='07' THEN 'SR80'    
  WHEN SC.Scenario ='08' THEN 'SR60'    
  WHEN SC.Scenario ='09' THEN 'RSTD'    
  WHEN SC.Scenario ='10' THEN 'RLTD'    
  WHEN SC.Scenario ='11' THEN 'PR10'    
  WHEN SC.Scenario ='12' THEN 'PR80'    
  WHEN SC.Scenario ='13' THEN 'PR60'    
  WHEN SC.Scenario ='14' THEN 'SA10'    
  WHEN SC.Scenario ='15' THEN 'SA80'    
  WHEN SC.Scenario ='16' THEN 'SA60'    
  WHEN SC.Scenario ='17' THEN 'PSTD'    
  WHEN SC.Scenario ='18' THEN 'CDAT'    
  WHEN SC.Scenario ='19' THEN 'PR60'    
  END    
    
,Field7= CASE     
  WHEN SC.Scenario ='04' THEN 'LTO'    
  WHEN SC.Scenario ='05' THEN 'L12'    
  WHEN SC.Scenario ='09' THEN 'RFD'    
  WHEN SC.Scenario ='10' THEN 'RFL'    
  WHEN SC.Scenario ='18' THEN 'CDA'    
  ELSE    
   CASE WHEN CI.PrimaryDiagnosisCode IN  ('650','651','669.70','V22') THEN 'MAT' ELSE 'OMR' END    
  END    
,Field8= CASE     
  WHEN SC.Scenario  BETWEEN '01' AND '10' OR  SC.Scenario BETWEEN '14' AND '17' THEN '00'    
  WHEN SC.Scenario  BETWEEN '11' AND '13' THEN COMP.AdviceToPayServiceBenefItPercent    
  WHEN SC.Scenario ='19' THEN '40'    
  END    
,Field9 = CASE     
  WHEN SC.Scenario  BETWEEN '01' AND '13' OR SC.Scenario='17' OR SC.Scenario='19' THEN '000000'    
  WHEN SC.Scenario  IN ('14','15','16') THEN COMP.ComponentCode    
  END    
,Field10 = SC.Scenario    
,Field11 = SC.ClaimId    
    
FROM     
 ScenarioCTE SC    
 LEFT JOIN DataIOClaim CL ON CL.ClaimID = SC.ClaimId AND CL.mapDirectionFlag=0 AND CL.mapJobID = @intJobID AND CL.mapErrorCode IS NULL  
 LEFT JOIN DataIOClaimantInfo CI ON CL.ClaimID = CI.ClaimID AND CI.mapDirectionFlag=0  AND CI.mapJobID = @intJobID AND CI.mapErrorCode IS NULL  
 LEFT JOIN DataIOClaimStatus CS  ON CL.ClaimID = CS.ClaimID  AND CS.mapDirectionFlag=0   AND CS.mapJobID = @intJobID AND CS.mapErrorCode IS NULL  
 LEFT JOIN DataIOIndividualPlan IP  ON CL.ClaimID = IP.ClaimID  AND IP.mapDirectionFlag=0  AND IP.mapJobID = @intJobID AND IP.mapErrorCode IS NULL  
 LEFT JOIN DataIOComponentPayee COMP ON CL.ClaimID = COMP.ClaimID AND COMP.mapDirectionFlag=0  AND COMP.mapJobID = @intJobID AND COMP.mapErrorCode IS NULL  
 LEFT JOIN DataIOMember Mem ON CL.MemberId = Mem.MemberId AND Mem.mapDirectionFlag=0  AND MEM.mapJobID = @intJobID AND Mem.mapErrorCode IS NULL  
WHERE SC.Scenario IS NOT NULL    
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
