Create Procedure [STAGE].[sp_JobLogic_NYLife_STDFML_GAYE2] 
      ( 
       @intClientID    as int, 
       @intJobID      as int, 
       @intSystemID  as int, 
       @intJobRunLogID  as int, 
       @intTestMode    as int, 
       @intAuditMode    as int, 
       @intTrackChanges as int 
      ) 
 
As 
 
/****************************************************************** 
Purpose : 
This Procedure will run job specific logic for the New York Life STD/FML Feed 
 
Inputs : ClientID 
   JobID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns : None 
 
Authors : G Finn 23/Jan/2013 
 
History: 
 
 
Notes: 
 
*******************************************************************/ 
 
 
Declare @intError int 
Declare @varMessage varchar(255) 
Declare @varSPName varchar(50) 
 
Declare @varStoredProc varchar(200) 
Declare @varLogMsg  varchar(500) 
Declare @varDWGroupID varchar(20) 
Declare @key   varchar(30) 
Declare @DetailRecords int 
DECLARE @iRowCount INT 
 
 
DECLARE @vcRegValue VARCHAR(255) 
 
DECLARE @dteRunDate DATETIME 
DECLARE @dtePayrollEndDate DATETIME 
 
/* 
 DECLARE @intClientID  int 
 DECLARE @intJobID   int 
 DECLARE @intJobRunLogID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intClientID  = 22034 
 SET  @intJobID    = 2815 
 SET  @intJobRunLogID  = -1 
 SET  @intTestMode   = 0 
 SET  @intAuditMode = 0 
 SET  @intTrackChanges = 1 
*/ 
 
SET @varStoredProc = 'sp_JobLogic_NYLife_STDFML' 
 
SET DATEFORMAT MDY 
 
Begin Try 
 
 
/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Set Run Date' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'JobRunDate', 
       @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
BEGIN 
 SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101) 
END 
ELSE 
BEGIN 
 SET @dteRunDate = CONVERT(datetime, @vcRegValue) 
END 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 
 
 
 
/****************************************************************** 
  Insert data to @TierList 
*******************************************************************/ 
SET @varLogMsg = 'Insert data to @TierList' 
 
DECLARE @TierList TABLE 
( 
ClaimID INT, 
BeginDate DATETIME, 
EndDate DATETIME, 
AdviceToPayServiceBenefitPercent DECIMAL(12,2), 
PercentageDesc INT, 
BeginDateRank INT, 
EndDateRank INT 
) 
 
INSERT INTO @TierList 
 
SELECT 
 CPO.ClaimId,                                         CPO.BeginDate, 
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
  PYE.componentcode in ('Bb') and PYE.mapjobid=@intJobID 
 
   UNION 
 
  SELECT 
  PYE.ClaimId,PYE.BeginDate,PYE.EndDate,ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 AS AdviceToPayServiceBenefitPercent 
   FROM 
  DataIOComponentPayeeHST PYE 
   LEFT JOIN 
  DataIOSTDClaimCoverage STD ON STD.ClaimId = PYE.ClaimId AND STD.mapJobId=PYE.mapJobID 
   WHERE 
  PYE.componentcode in ('Bb') and PYE.mapjobid=@intJobID 
  )  AS CPO 
 
 
/****************************************************************** 
  Insert data to @STDClaims 
*******************************************************************/ 
SET @varLogMsg = 'Insert data to @STDClaims' 
 
DECLARE @STDClaims TABLE 
( 
MemberID VARCHAR(20), 
EmployeeID VARCHAR(20), 
FirstName VARCHAR (255), 
LastName VARCHAR (255), 
ClaimID VARCHAR(50), 
PayGroup VARCHAR(10), 
ElimEndDate DATETIME, 
BenefitBeginDate DATETIME, 
DisabilityBeginDate DATETIME, 
ClaimStatusEventCode VARCHAR(10), 
ClaimStatusTypeCode VARCHAR(10)  , 
ClaimStatusReasonCode VARCHAR(10) , 
MaternityClaim BIT, 
FMLEventID INT, 
IsApproved BIT, 
OCICurrentStatus VARCHAR(20) 
) 
 
INSERT INTO @STDClaims 
SELECT DISTINCT 
 [ME].[MemberID], 
 [TCSInd].[EmployeeID] , 
 [ME].[NameFirst], 
 [ME].[NameLast], 
 [CL].[ClaimID], 
 [IA].PayGroupID, 
 ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)  , 
 DATEADD(DAY,1,ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)) , 
 CI.DisabilityBeginDate, 
 CS.ClaimStatusEventCode, 
 CS.ClaimStatusTypeCode, 
 CS.ClaimStatusReasonCode, 
 CASE 
 WHEN (CI.PrimaryDiagnosisCode  between '630' and '676' 
   OR CI.PrimaryDiagnosisCode IN ('V22','V23','V24','V25','V26','V27')) 
   THEN 1 ELSE 0 END 
 , 
 STDClaim.EventID, 
 CASE WHEN (CSAppr.mapRecordID IS NOT NULL) THEN 1 ELSE 0 END, 
 M.OCICurrentStatus 
 
FROM DataIOClaim CL 
INNER JOIN dataioclaimantinfo CI 
ON CL.ClaimID = CI.ClaimID 
AND CL.mapJobID = CI.mapJobID 
INNER JOIN DataIOIndividualAgreement IA 
ON CL.ClaimID = IA.ClaimID 
AND CL.mapJobID = IA.mapJobID 
INNER JOIN DataIOMember ME 
ON CL.MemberID = ME.MemberID 
AND CL.mapJobID = ME.mapJobID 
INNER JOIN DataIOClaimStatus CS 
ON CL.ClaimID = CS.ClaimID 
AND CL.mapJobID = CS.mapJobID 
AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CL.ClaimID AND mapJobId =   CL.mapJobID ) 
LEFT JOIN DataIOTCSDemo TCSInd 
   ON  REPLACE(ME.SSN,'-','') = TCSInd.EmployeeTaxPayerID 
   AND ME.mapJobID = TCSInd.mapJobID 
INNER JOIN carOCIBASClaimStatusMapping M 
  ON M.BASEventCode = CS.ClaimStatusEventCode 
  AND M.BASTypeCode = CS.ClaimStatusTypeCode 
  AND M.BASReasonCode = CS.ClaimStatusReasonCode 
 
LEFT JOIN DataIOFMLEventSTDClaim STDClaim ON  CL.mapJobId = STDClaim.mapJobId AND CL.ClaimId=STDClaim.ClaimId 
LEFT JOIN DataIOClaimStatus CSAppr ON CSAppr.ClaimStatusTypeCode = 'Payinp' AND CSAppr.mapJobID = @intJobID AND CSAppr.ClaimID = CL.ClaimID 
LEFT JOIN DataIOSTDClaimCoverage STD 
 ON STD.ClaimID = CL.ClaimID 
 AND STD.mapJobId = CL.mapJobId 
WHERE CL.mapJobID = @intJobID 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
/****************************************************************** 
  Insert data to @Components 
*******************************************************************/ 
SET @varLogMsg = 'Insert data to @Components' 
 
 
DECLARE @Components TABLE 
( 
ClaimID VARCHAR(20), 
ComponentCode VARCHAR(10), 
BeginDate DATETIME, 
AdvicetoPayServicePercent DECIMAL (7,0) 
) 
 
 
INSERT INTO @Components 
SELECT DISTINCT 
ClaimID, 
ComponentCode, 
BeginDate, 
CAST(AdvicetoPayServiceBenefitPercent AS DECIMAL (7,0)) 
FROM DataIOComponentPayee 
WHERE mapJobID = @intJobID 
AND ComponentCode in ('RBB','EP') 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
/****************************************************************** 
  Insert data to @FMLEvents 
*******************************************************************/ 
SET @varLogMsg = 'Insert data to @FMLEvents' 
 
 
 
DECLARE @FMLEvents TABLE 
( 
 
EmployeeID VARCHAR(20), 
LastName VARCHAR (255), 
FirstName VARCHAR (255), 
EventID INT, 
EventStartDate DATE, 
EventStatus VARCHAR(10), 
ConfirmedRTWDate DATE, 
RTWDate DATE, 
ReasonForLeaveID INT, 
ReasonForLeaveDescription VARCHAR(100)  , 
STDClaimID INT 
) 
 
INSERT INTO @FMLEvents 
SELECT  DISTINCT 
TCSInd.EmployeeID, 
EM.[LastName], 
EM.[FirstName], 
LV.EventID, 
EV.BeginDate, 
EV.OpenLeaveIndicatorCode, 
CASE WHEN EV.RTWDateTypeCode='C' THEN EV.RTWDate END, 
EV.RTWDate, 
REAS.ID, 
REAS.ShortDescription  , 
CL.ClaimID 
FROM 
DataIOFMLLeave LV 
INNER JOIN 
DataIOFMLEvent EV 
ON LV.EventID = EV.EventID AND   LV.mapJobID = EV.mapJobID 
INNER JOIN DataIOFMLRefReasonForLeave REAS ON EV.ReasonForLeaveID = REAS.ID AND EV.mapJobID = REAS.mapJobID 
INNER JOIN DataIOFMLEmployee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = @intJobID 
LEFT JOIN DataIOTCSDemo TCSInd 
ON  REPLACE(EM.TaxPayerID,'-','') = TCSInd.EmployeeTaxPayerID AND TCSInd.mapJobID=@intJobID 
LEFT JOIN @STDClaims CL ON EV.EventID = CL.FMLEventID 
WHERE 
LV.mapJobID=@intJobID 
AND 
LV.PeriodTypeCode='FULL' 
AND 
LV.CurrentStatus='Approved' 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
/****************************************************************** 
  Insert data to @Actions 
*******************************************************************/ 
SET @varLogMsg = 'Insert data to @Actions' 
 
DECLARE @Actions TABLE 
( 
ClaimOrEventID  int, 
ActionType CHAR(2), 
ReasonForAction VARCHAR(50), 
BeginDate DATETIME, 
EmployeeID VARCHAR(20), 
FirstName VARCHAR(30) , 
LastName VARCHAR(30) 
) 
 
 
INSERT INTO @Actions 
( 
ClaimOrEventID, 
ActionType, 
ReasonForAction, 
BeginDate, 
EmployeeID, 
FirstName, 
LastName 
) 
 
 
/****************************************************************** 
 CLAIMS -  Elimination Period Records   < 2013 
*******************************************************************/ 
 
( 
 
SELECT DISTINCT 
 [CL].[ClaimID], 
 CASE WHEN CL.PayGroup='001' THEN 'ZG' ELSE 'ZI' END, 
 CASE WHEN CL.PayGroup='001' THEN '01' ELSE '10' END, 
 DATEADD(DAY,-6,CL.ElimEndDate), 
 CL.EmployeeID, 
 CL.FirstName, 
 CL.LastName 
FROM @STDClaims CL 
WHERE CL.DisabilityBeginDate < '01/01/2013' 
 
 
/****************************************************************** 
 CLAIMS -  Elimination Period Records   >= 2013 
*******************************************************************/ 
 
UNION 
 
SELECT DISTINCT 
 [CL].[ClaimID], 
 CASE WHEN CL.PayGroup='001' THEN 'ZG' ELSE 'ZI' END, 
 CASE WHEN CL.PayGroup='001' THEN '05' ELSE '10' END, 
 DATEADD(DAY,-6,CL.ElimEndDate), 
 CL.EmployeeID, 
 CL.FirstName, 
 CL.LastName 
FROM @STDClaims CL 
WHERE CL.DisabilityBeginDate >= '01/01/2013' 
 
 
 
 
 
 
/****************************************************************** 
  CLAIMS - Open Not Approved Paid Claim Actions 
*******************************************************************/ 
UNION 
 
SELECT DISTINCT 
 CL.ClaimID, 
 'ZI', 
 '09', 
 CL.BenefitBeginDate, 
 CL.EmployeeID, 
 CL.FirstName, 
 CL.LastName 
FROM @STDClaims CL 
WHERE 
CL.OCICurrentStatus='Open' AND 
CL.IsApproved=0  AND 
CL.PayGroup='001' AND 
CL.MaternityClaim=0 
 
 
UNION 
 
/****************************************************************** 
   CLAIMS - Closed Claims with no FML RTW Date 
*******************************************************************/ 
 
 
SELECT DISTINCT 
  CL.ClaimID, 
 'ZI', 
 '09', 
 CL.BenefitBeginDate, 
 CL.EmployeeID, 
 CL.FirstName, 
 CL.LastName 
FROM @STDClaims CL 
LEFT JOIN  @FMLEvents FML ON CL.FMLEventID=FML.EventID 
WHERE 
CL.OCICurrentStatus='Closed' AND 
FML.ConfirmedRTWDate IS NULL AND 
CL.MaternityClaim=0 
 
 
 
 
 
/*********************************************************************************** 
CLAIMS - Open Approved Claims < 2013 
************************************************************************************/ 
 
UNION 
 
SELECT DISTINCT 
 [CL].[ClaimID], 
 'ZG', 
 CASE 
 WHEN (CL.FMLEventID IS NOT NULL AND CL.MaternityClaim = 0) THEN '01' 
 WHEN CL.MaternityClaim = 1 THEN '02' 
 WHEN (CL.FMLEventID IS NULL AND CL.MaternityClaim = 0) THEN '03' 
 END , 
 CL.BenefitBeginDate, 
 CL.EmployeeID, 
 CL.FirstName, 
 CL.LastName 
FROM @STDClaims CL 
WHERE 
--CL.ClaimStatusEventCode='Op' AND 
CL.DisabilityBeginDate < '01/01/2013' AND 
CL.IsApproved=1 
 
 
 
/*********************************************************************************** 
CLAIMS - Open Approved Claims >= 2013 
************************************************************************************/ 
UNION 
 
SELECT DISTINCT 
 [CL].[ClaimID], 
 'ZG', 
 CASE 
 WHEN (CL.FMLEventID IS NOT NULL AND CL.MaternityClaim = 0) THEN '06' 
 WHEN CL.MaternityClaim = 1 THEN '07' 
 WHEN (CL.FMLEventID IS NULL AND CL.MaternityClaim = 0) THEN '08' 
 END , 
 CMP.BeginDate, 
 CL.EmployeeID , 
 CL.FirstName, 
 CL.LastName 
FROM @STDClaims CL INNER JOIN @TierList CMP ON CL.ClaimID = CMP.ClaimID 
WHERE 
--CL.ClaimStatusEventCode='Op' AND 
CL.DisabilityBeginDate > '12/31/2012' AND 
CMP.AdviceToPayServiceBenefitPercent = '1.00' AND 
CL.IsApproved=1 
 
 
/*********************************************************************************** 
CLAIMS - Open Approved Claims >= 2013 
************************************************************************************/ 
UNION 
 
SELECT DISTINCT 
 [CL].[ClaimID], 
 'ZG', 
 CASE 
 WHEN (CL.FMLEventID IS NOT NULL AND CL.MaternityClaim = 0) THEN '09' 
 WHEN CL.MaternityClaim = 1 THEN '10' 
 WHEN (CL.FMLEventID IS NULL AND CL.MaternityClaim = 0) THEN '11' 
 END , 
 CMP.BeginDate, 
 CL.EmployeeID , 
 CL.FirstName, 
 CL.LastName 
FROM @STDClaims CL INNER JOIN @TierList CMP ON CL.ClaimID = CMP.ClaimID 
WHERE 
--CL.ClaimStatusEventCode='Op' AND 
CL.DisabilityBeginDate > '12/31/2012' AND 
CMP.AdviceToPayServiceBenefitPercent = '0.75' AND 
CL.IsApproved=1 
 
 
/*********************************************************************************** 
FML - Open FML Actions which are Paid For a period of time 
************************************************************************************/ 
UNION 
 
SELECT DISTINCT 
 FML.EventID, 
 'ZG', 
 CASE WHEN (FML.EventStartDate <'01/01/2013') THEN '01' ELSE  RSN.ZGCode END, 
 NULL, 
 FML.EmployeeID , 
 FML.FirstName, 
 FML.LastName 
FROM @FMLEvents FML 
INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description  AND RSN.ZGCode IS NOT NULL 
 
 
 
/****************************************************************** 
FML - FML Only Actions (i.e. no Claims and Unpaid) 
*******************************************************************/ 
 
UNION 
 
SELECT DISTINCT 
 FML.EventID, 
 'ZI', 
 RSN.ZICode, 
 CASE
 WHEN (FML.ReasonForLeaveDescription='NEWBORN/PATERNITY') THEN DATEADD(WEEK,1,FML.EventStartDate)
 WHEN (FML.ReasonForLeaveDescription='ADOPTION') THEN DATEADD(WEEK,4,FML.EventStartDate)
 WHEN (FML.ReasonForLeaveDescription='Corp Leave - Surggot') THEN DATEADD(WEEK,4,FML.EventStartDate)
 ELSE FML.EventStartDate
 END, 
 FML.EmployeeID, 
 FML.FirstName, 
 FML.LastName 
 
FROM @FMLEvents FML 
 
INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description 
WHERE 
FML.EventStartDate <= DATEADD(DAY,-5,GETDATE()) 
AND FML.STDClaimID IS NULL 
 
 
 
 
/****************************************************************** 
FML - Closed FML Only Actions (i.e. no Claims and Unpaid) 
*******************************************************************/ 
 
 
UNION 
 
SELECT DISTINCT 
 FML.EventID, 
 'ZJ', 
 RSN.ZJCode, 
 FML.ConfirmedRTWDate, 
 FML.EmployeeID , 
 FML.FirstName, 
 FML.LastName 
 
FROM @FMLEvents   FML 
INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description 
WHERE 
FML.ConfirmedRTWDate IS NOT NULL 
AND FML.STDClaimID IS NULL 
) 
 
 
 
 
/****************************************************************** 
CLAIMS - Closed and where the last action was ZI 
*******************************************************************/ 
 
 
 
INSERT INTO @Actions 
( 
ClaimOrEventID, 
ActionType, 
ReasonForAction, 
BeginDate, 
EmployeeID, 
FirstName, 
LastName 
) 
 
( 
 
 
SELECT DISTINCT 
 FML.STDClaimID, 
 'ZJ', 
 RSN.ZJCode, 
 FML.ConfirmedRTWDate, 
 FML.EmployeeID , 
 FML.FirstName, 
 FML.LastName 
 
FROM @STDClaims   CL 
INNER JOIN  @FMLEvents FML ON CL.FMLEventID=FML.EventID 
INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description 
INNER JOIN (SELECT ClaimOrEventID, ActionType,BeginDate, ROW_NUMBER() OVER (PARTITION BY ClaimOrEventID ORDER BY BeginDate DESC) AS "ActionOrder"  FROM @Actions) ACT ON ACT.ClaimOrEventID=CL.ClaimID 
WHERE 
FML.ConfirmedRTWDate IS NOT NULL AND 
CL.OCICurrentStatus='Closed'  AND 
ACT.ActionOrder=1 AND 
ACT.ActionType='ZI' AND 
CL.MaternityClaim=0 
 
 
 
/****************************************************************** 
CLAIMS - Closed and where the last action was ZG 
*******************************************************************/ 
 
UNION 
 
SELECT DISTINCT 
 [CL].[ClaimID], 
 'ZH', 
 '01', 
 FML.ConfirmedRTWDate , 
 CL.EmployeeID, 
 FML.FirstName, 
 FML.LastName 
 
FROM @STDClaims   CL 
INNER JOIN  @FMLEvents FML ON CL.FMLEventID=FML.EventID 
INNER JOIN (SELECT ClaimOrEventID, ActionType,BeginDate, ROW_NUMBER() OVER (PARTITION BY ClaimOrEventID ORDER BY BeginDate DESC) AS "ActionOrder"  FROM @Actions) ACT ON ACT.ClaimOrEventID=CL.ClaimID 
LEFT JOIN  @Components Comp ON CL.ClaimId=Comp.ClaimID AND Comp.ComponentCode='RBB' 
WHERE 
CL.OCICurrentStatus='Closed'  AND 
ACT.ActionOrder=1 AND 
ACT.ActionType='ZG' 
AND 
( 
CL.MaternityClaim=0 AND 
FML.ConfirmedRTWDate IS NOT NULL 
) 
OR 
( 
Comp.ClaimID IS NOT NULL  AND 
FML.EventID IS NOT NULL AND 
CL.MaternityClaim=0 AND 
FML.RTWDate IS NOT NULL 
) 
 
) 
 
 
 
 
/****************************************************************** 
FML - Closed FML Actions which are Paid For a period of time and now closed 
*******************************************************************/ 
UNION 
 
SELECT DISTINCT 
 FML.EventID, 
 'ZH', 
 RSN.ZHCode, 
 FML.ConfirmedRTWDate, 
 FML.EmployeeID, 
 FML.FirstName, 
 FML.LastName 
 FROM @FMLEvents FML 
 INNER JOIN (SELECT ClaimOrEventID, ActionType,BeginDate, ROW_NUMBER() OVER (PARTITION BY ClaimOrEventID ORDER BY BeginDate DESC) AS "ActionOrder"  FROM @Actions) ACT ON ACT.ClaimOrEventID=FML.EventID 
 INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description  AND RSN.ZHCode IS NOT NULL 
WHERE 
ACT.ActionOrder=1 AND 
ACT.ActionType='ZG'  AND 
FML.ConfirmedRTWDate IS NOT NULL 

 
 
 
 
 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
  Header Insert 
*******************************************************************/ 
SET @varLogMsg = 'Create Header' 
 
INSERT INTO DataIOGenericFMLA 
([mapDataChangeDate], 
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
 
(SELECT 
GetDate() 
,@intJobID 
,@intJobRunLogID 
,'0' 
,@intSystemID 
,@intClientID 
,'H' 
,'H' --KEYFIELD1 
,'H' --KEYFIELD2 
,'H' --KEYFIELD3 
,'H' --FIELD1 
,REPLACE(CONVERT(VARCHAR(20),GETDATE(),101),'/','')  --FIELD2 
,'UNUM' --FIELD3 
,NULL --FIELD4 
 
) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
  Detail Insert 
*******************************************************************/ 
SET @varLogMsg = 'Detail Insert' 
 
INSERT INTO DataIOGenericFMLA 
([mapDataChangeDate], 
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
(SELECT DISTINCT 
GetDate() 
,@intJobID 
,@intJobRunLogID 
,'0' 
,@intSystemID 
,@intClientID 
,'D' 
,ACT.ClaimOrEventID --KEYFIELD1 
,ACT.ActionType --KEYFIELD2 
,ACT.ReasonForAction --KEYFIELD3 
,'D' --FIELD1 
,'000000000' --FIELD2 
,ACT.EmployeeID --FIELD3 
,ACT.LastName --FIELD4 
,ACT.FirstName --FIELD5 
,ACT.ActionType --FIELD6 
,RIGHT('00' + ACT.ReasonForAction,2) --FIELD7 
,REPLACE(CONVERT(VARCHAR(20),ACT.BeginDate,101),'/','') --FIELD8 
,'12319999' --FIELD9 
,ACT.BeginDate 
FROM @Actions ACT 
 
) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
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
 
 
End CATCH 

go
dba.stagetodbo
go
