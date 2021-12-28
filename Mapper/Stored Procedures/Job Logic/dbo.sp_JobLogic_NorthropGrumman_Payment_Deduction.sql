Create Procedure stage.sp_JobLogic_NorthropGrumman_Payment_Deduction 
      ( 
       @intClientID    as int, 
       @intJobID      as int, 
       @intSystemID  as int, 
       @intJobRunLogID  as int, 
       @intTestMode    as int, 
       @intAuditMode    as int, 
       @intTrackChanges as int 
      ) 
 
As Begin 
 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for Northrop Grummans Custom Payment and Deduction file 
 
Inputs  : ClientID, JobID, TestMode, AuditMode, TrackChanges 
 
Returns : None 
 
Authors : Patrick Killalea 16/September/2014 
 
    Patrick Killalea 14/January/2015 
   Added code to handle files ran in the first month of the year 
 
    Patrick Killalea 06/February/2015 
   Added Logic to Store Total Amounts for the trailer 
 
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
 
Declare @vcRegValue   varchar(255) 
 
DECLARE @runDate DATETIME 
DECLARE @dtePayrollBeginDate DATETIME 
DECLARE @dtePayrollEndDate DATETIME 
 
 
 /* 
  Declare @intClientID  int 
  Declare @intJobID   int 
  Declare @intJobRunLogID  int 
  Declare @intTestMode  int 
  Declare @intAuditMode  int 
  Declare @intTrackChanges int 
  Declare  @intSystemID   int 
  Set  @intClientID  = 20033 
  Set  @intJobID    = 2274 
 Set  @intSystemID    = 1 
  Set  @intJobRunLogID  = -1 
  Set  @intTestMode   = 1 
  Set  @intAuditMode  = 0 
  Set  @intTrackChanges = 0 
 */ 
 
Set @varStoredProc = 'sp_JobLogic_NorthropGrumman_Payment_Deduction'; 
 
/****************************************************************** 
   Get JobRunLogID 
 *******************************************************************/ 
 Set  @varLogMsg = 'Get JobRunLogID' 
 
 Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue OUTPUT 
 
 Set  @intJobRunLogID = @vcRegValue 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Set Run Date' 
 
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
BEGIN 
      SET @runDate = GetDate() 
END 
ELSE 
BEGIN 
      SET @runDate = CONVERT(datetime, @vcRegValue) 
END 
 
--Added code to handle files ran in the first month of the year BEGIN 
 
SET @dtePayrollBeginDate = 
CASE WHEN MONTH(@runDate) = '1' 
  THEN DATEADD(YEAR,-1,DATEADD(DAY,-1,DATEADD(yy, DATEDIFF(yy,0,@runDate), 0)+ ' 23:59:59.990')) 
  ELSE DATEADD(DAY,-1,DATEADD(yy, DATEDIFF(yy,0,@runDate), 0)+ ' 23:59:59.990') 
END 
--Added code to handle files ran in the first month of the year END 
 
SET @dtePayrollEndDate = DATEADD(ms,-3,DATEADD(mm,DATEDIFF(mm,0,@runDate),0)) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
 Detail Insert 
*******************************************************************/ 
 
SET @varLogMsg = 'Detail Insert' 
 
INSERT INTO DataIOGenericBAS ( 
  mapJobID, 
  mapJobRunLogID, 
  mapDirectionFlag, 
  mapSystemID, 
  mapClientID, 
  mapRecordType, 
  mapActionCode, 
  mapErrorCode, 
  KeyField1, 
  KeyField2, 
  KeyField3, 
  Field1, 
  Field2, 
  Field3, 
  Field4, 
  Field5, 
  Field6, 
  Field7, 
  Field8, 
  Field9, 
  Field10, 
  Field11, 
  Field12, 
  Field13, 
  Field14, 
  Field15, 
  Field16, 
  Field17, 
  Field18, 
  Field19, 
  Field20, 
  Field21, 
  Field22, 
  Field23, 
  Field24, 
  Field25, 
  Field26, 
  Field27, 
  Field28) 
 
(SELECT DISTINCT 
@intJobID,    -- mapJobID 
@intJobRunLogID,   -- mapJobRunLogID 
'0',      -- mapDirectionFlag 
@intSystemID,    -- mapSystemID 
@intClientID,    -- mapClientID 
'PAYMENTS',     -- mapRecordType 
NULL,     -- mapActionCode 
NULL,     -- mapErrorCode 
 CPD.ClaimID, -- KeyField1 (ClaimID) 
 PS.ClaimPaymentID, -- KeyField2 (ClaimPaymentID) 
CASE 
 WHEN PS.ClaimPaymentStatusCode = 'Adv' THEN 'ADVISE' 
 WHEN PS.ClaimPaymentStatusCode IN ('Paid','Cash') THEN 'PAID' 
 WHEN PS.ClaimPaymentStatusCode IN ('Scom','Spnd') THEN 'STOP' 
 WHEN PS.ClaimPaymentStatusCode IN ('Rcom','Radv','Rpnd') THEN 'REVERSAL' 
 WHEN PS.ClaimPaymentStatusCode = 'Fcom' THEN 'REPAYMENT' 
 WHEN PS.ClaimPaymentStatusCode = 'Esch' THEN 'UNCLAIMED' 
 
END, -- KeyField3 (Payment Status) 
RTRIM(ME.NameLast)+', '+RTRIM(ME.NameFirst)+' '+RTRIM(ME.NameMiddle), -- Field1 (Claimant Name) 
REPLACE(ME.SSN,'-',''),   -- Field2 (SSN) 
CPD.ClaimID, -- Field3 (Claim Number) 
CASE WHEN CS.ClaimStatusEventCode = 'CL' THEN 'Closed' 
  WHEN CS.ClaimStatusEventCode = 'OP' THEN 'Open' 
  ELSE '?' 
END, -- Field4 (Current Status) 
IA.PolicyID, -- Field5 (Policy #) 
IA.DivisionID, -- Field6 (Division #) 
IA.PayGroupID, -- Field7 (Pay Group) 
R8.WBSCode, -- Field8 (WBS) 
R8.SectorCode, --Field9 (Sector Code) 
MAX(CONVERT(VARCHAR(20),PS.BatchCycleDate,101)), --Field10 (PaymentDate) 
CASE 
 WHEN CP.ClaimPaymentTransmissionMethodCode IN ('ADV','ATP') THEN 'Advise' 
WHEN CP.ClaimPaymentTransmissionMethodCode IN ('CHK','EOB','TDI') THEN 'Check' 
 WHEN CP.ClaimPaymentTransmissionMethodCode = 'EFT' THEN 'EFT' 
 WHEN CP.ClaimPaymentTransmissionMethodCode = 'ESH' THEN 'Unclaimed' 
 WHEN CP.ClaimPaymentTransmissionMethodCode = 'RFD' THEN 'Repayment' 
END, --Field11 (Payment Type) 
RIGHT('00000000'+CAST(CP.ClaimPaymentDisplayID AS VARCHAR(8)),8), --Field12 (Check / EFT#) TODO (4th to 11th characters) 
CASE 
 WHEN PS.ClaimPaymentStatusCode = 'Adv' THEN 'ADVISE' 
 WHEN PS.ClaimPaymentStatusCode IN ('Paid','Cash') THEN 'PAID' 
 WHEN PS.ClaimPaymentStatusCode IN ('Scom','Spnd') THEN 'STOP' 
 WHEN PS.ClaimPaymentStatusCode IN ('Rcom','Radv','Rpnd') THEN 'REVERSAL' 
 WHEN PS.ClaimPaymentStatusCode = 'Fcom' THEN 'REPAYMENT' 
 WHEN PS.ClaimPaymentStatusCode = 'Esch' THEN 'UNCLAIMED' 
END, --Field13 (Payment Status) 
MAX(CONVERT(VARCHAR(20),CP.PaymentPeriodBeginDate,101)), --Field14 (Payment Start Date) 
MAX(CONVERT(VARCHAR(20),CP.PaymentPeriodEndDate,101)), --Field15 (Payment End Date) 
 SUM(CASE   --GrossBenefits 
 WHEN --COMPRef.ComponentCode != 'Ovpr' AND --Probably not required PK 9/17 
    (COMPRef.BasicBenefitIndicatorCode = 'Y' 
  OR CPD.ComponentCode IN ('BB','PBB','RBB','STDSIB') 
  OR COMPRef.ComponentCategoryCode IN ('Add','Ben','Min') 
 ) 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- WorkersComp 
 WHEN COMPRef.ComponentCode IN ('WCT','WCP','ESTWC') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- StateDisability 
 WHEN COMPRef.ComponentCode IN ('SD','ERSD','ESTSD') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- AllOtherOffsets 
 WHEN (COMPRef.ComponentCategoryCode = ('OFF') OR COMPRef.ComponentCode IN ('PER','OVPR','MISC')) 
 AND COMPRef.ComponentCode NOT IN ('WCT','WCP','SD','ERSD','ESTWC','ESTSD') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- LocalWithholding 
 WHEN COMPRef.ComponentCode IN ('LIT') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
SUM(CASE   -- StateWithholding 
 WHEN COMPRef.ComponentCode IN ('SIT') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- FederalWithholding 
 WHEN COMPRef.ComponentCode IN ('FIT') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- SSTax 
 WHEN COMPRef.ComponentCode IN ('SSTX') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- MedicareTax 
 WHEN COMPRef.ComponentCode IN ('MDTX') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 MAX(CP.ClaimPaymentAmount), --Field25 (Payment Amount) 
 'Claimant', --Field26 (Payee) TODO 
 UPPER(LEFT(MAX(DATENAME(MONTH,PS.ExtractDate)),3)), --Field27 Payment Month 
 MAX(YEAR(PS.ExtractDate)) --Field28 Payment Year 
 
FROM DataIOClaimPaymentDetail CPD 
 INNER JOIN DataIOClaimPayment CP ON CP.ClaimID = CPD.ClaimID AND CP.mapJobID = CPD.mapJobID AND CP.ClaimPaymentID = CPD.ClaimPaymentID 
 INNER JOIN DataIOClaimPaymentStatus PS ON PS.ClaimID = CPD.ClaimID AND PS.mapJobID = CPD.mapJobID AND PS.ClaimPaymentID = CPD.ClaimPaymentID 
 --AND PS.ExtractDate BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate      PK 10/Nov 
 AND PS.BatchCycleDate BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate 
 INNER JOIN DataIOClaimStatus CS ON CPD.SubscriberID = CS.SubscriberID AND CPD.ClaimID = CS.ClaimID AND CPD.mapJobID = CS.mapJobID 
 INNER JOIN basComponentRefTable COMPRef ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID 
 INNER JOIN DataIOMember ME ON ME.MemberID = CP.SubscriberID AND ME.mapJobID = CP.mapJobID 
 INNER JOIN DataIOIndividualAgreement IA ON IA.ClaimID = CP.ClaimID AND IA.SubscriberID = CP.SubscriberID AND IA.mapJobID = CP.mapJobID 
 --INNER JOIN carOCIBASClaimStatusMapping CSM ON  CS.ClaimStatusEventCode  = CSM.BASEventCode AND CS.ClaimStatusTypeCode   = CSM.BASTypeCode 
 --AND CS.ClaimStatusReasonCode = CSM.BASReasonCode 
 LEFT JOIN dwMapRecord8 R8 ON R8.EmployeeIdentifier = replace(ME.SSN,'-','') AND R8.mapJobID = 1560 
 
WHERE CPD.mapJobID = @intJobID AND PS.ClaimPaymentStatusCode = 'PAID' --(Matching OCI) 
AND CP.ReissueCode != 'Y' 
--and PS.ClaimPaymentStatusCode NOT IN ('Scom','Spnd','Rcom','Radv','Rpnd','Fcom') 
 
GROUP BY  CPD.ClaimID, 
 PS.ClaimPaymentID, 
 PS.ClaimPaymentStatusCode, 
 CP.ClaimPaymentTransmissionMethodCode, 
 CP.ClaimPaymentDisplayID, 
 ME.NameFirst, 
 ME.NameLast, 
 ME.NameMiddle, 
 ME.SSN, 
 IA.PolicyID, 
 IA.DivisionID, 
 IA.PayGroupID, 
 CS.ClaimStatusEventCode, 
 --CSM.OCICurrentStatus, 
 R8.WBSCode, 
 R8.SectorCode 
 
UNION 
 
--STOPS / REVERSALS / REPAYMENTS 
 
SELECT DISTINCT 
@intJobID,    -- mapJobID 
@intJobRunLogID,   -- mapJobRunLogID 
'0',      -- mapDirectionFlag 
@intSystemID,    -- mapSystemID 
@intClientID,    -- mapClientID 
'STOPS',     -- mapRecordType 
NULL,     -- mapActionCode 
NULL,     -- mapErrorCode 
 CPD.ClaimID, -- KeyField1 (ClaimID) 
 PS.ClaimPaymentID, -- KeyField2 (ClaimPaymentID) 
CASE 
 WHEN PS.ClaimPaymentStatusCode = 'Adv' THEN 'ADVISE' 
 WHEN PS.ClaimPaymentStatusCode IN ('Paid','Cash') THEN 'PAID' 
 WHEN PS.ClaimPaymentStatusCode IN ('Scom','Spnd') THEN 'STOP' 
 WHEN PS.ClaimPaymentStatusCode IN ('Rcom','Radv','Rpnd') THEN 'REVERSAL' 
 WHEN PS.ClaimPaymentStatusCode = 'Fcom' THEN 'REPAYMENT' 
 WHEN PS.ClaimPaymentStatusCode = 'Esch' THEN 'UNCLAIMED' 
END, -- KeyField3 (Payment Status) 
RTRIM(ME.NameLast)+', '+RTRIM(ME.NameFirst)+' '+RTRIM(ME.NameMiddle), -- Field1 (Claimant Name) 
REPLACE(ME.SSN,'-',''),   -- Field2 (SSN) 
CPD.ClaimID, -- Field3 (Claim Number) 
CASE WHEN CS.ClaimStatusEventCode = 'CL' THEN 'Closed' 
  WHEN CS.ClaimStatusEventCode = 'OP' THEN 'Open' 
  ELSE '?' 
END, -- Field4 (Current Status) 
IA.PolicyID, -- Field5 (Policy #) 
IA.DivisionID, -- Field6 (Division #) 
IA.PayGroupID, -- Field7 (Pay Group) 
R8.WBSCode, -- Field8 (WBS) 
R8.SectorCode, --Field9 (Sector Code) 
MAX(CONVERT(VARCHAR(20),PS.BatchCycleDate,101)), --Field10 (PaymentDate) 
CASE 
 WHEN CP.ClaimPaymentTransmissionMethodCode IN ('ADV','ATP') THEN 'Advise' 
WHEN CP.ClaimPaymentTransmissionMethodCode IN ('CHK','EOB','TDI') THEN 'Check' 
 WHEN CP.ClaimPaymentTransmissionMethodCode = 'EFT' THEN 'EFT' 
 WHEN CP.ClaimPaymentTransmissionMethodCode = 'ESH' THEN 'Unclaimed' 
 WHEN CP.ClaimPaymentTransmissionMethodCode = 'RFD' THEN 'Repayment' 
END, --Field11 (Payment Type) 
RIGHT('00000000'+CAST(CP.ClaimPaymentDisplayID AS VARCHAR(8)),8), --Field12 (Check / EFT#) TODO (4th to 11th characters) 
CASE 
 WHEN PS.ClaimPaymentStatusCode = 'Adv' THEN 'ADVISE' 
 WHEN PS.ClaimPaymentStatusCode IN ('Paid','Cash') THEN 'PAID' 
 WHEN PS.ClaimPaymentStatusCode IN ('Scom','Spnd') THEN 'STOP' 
 WHEN PS.ClaimPaymentStatusCode IN ('Rcom','Radv','Rpnd') THEN 'REVERSAL' 
 WHEN PS.ClaimPaymentStatusCode = 'Fcom' THEN 'REPAYMENT' 
 WHEN PS.ClaimPaymentStatusCode = 'Esch' THEN 'UNCLAIMED' 
END, --Field13 (Payment Status) 
MAX(CONVERT(VARCHAR(20),CP.PaymentPeriodBeginDate,101)), --Field14 (Payment Start Date) 
MAX(CONVERT(VARCHAR(20),CP.PaymentPeriodEndDate,101)), --Field15 (Payment End Date) 
 SUM(CASE   --GrossBenefits 
 WHEN --COMPRef.ComponentCode != 'Ovpr' AND --Probably not required PK 9/17 
    (COMPRef.BasicBenefitIndicatorCode = 'Y' 
  OR CPD.ComponentCode IN ('BB','PBB','RBB','STDSIB') 
  OR COMPRef.ComponentCategoryCode IN ('Add','Ben','Min') 
 ) 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- WorkersComp 
 WHEN COMPRef.ComponentCode IN ('WCT','WCP','ESTWC') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- StateDisability 
 WHEN COMPRef.ComponentCode IN ('SD','ERSD','ESTSD') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- AllOtherOffsets 
 WHEN COMPRef.ComponentCategoryCode = ('OFF') 
 AND COMPRef.ComponentCode NOT IN ('WCT','WCP','SD','ERSD','ESTWC','ESTSD') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- LocalWithholding 
 WHEN COMPRef.ComponentCode IN ('LIT') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
SUM(CASE   -- StateWithholding 
 WHEN COMPRef.ComponentCode IN ('SIT') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- FederalWithholding 
 WHEN COMPRef.ComponentCode IN ('FIT') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- SSTax 
 WHEN COMPRef.ComponentCode IN ('SSTX') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 SUM(CASE   -- MedicareTax 
 WHEN COMPRef.ComponentCode IN ('MDTX') 
 THEN CPD.ComponentAmount 
 ELSE '0' 
 END), 
 MAX(CP.ClaimPaymentAmount), --Field25 (Payment Amount) 
 'Claimant', --Field26 (Payee) TODO 
 UPPER(LEFT(MAX(DATENAME(MONTH,PS.ExtractDate)),3)), --Field27 Payment Month 
 MAX(YEAR(PS.ExtractDate)) --Field28 Payment Year 
 
FROM DataIOClaimPaymentDetail CPD 
 INNER JOIN DataIOClaimPayment CP ON CP.ClaimID = CPD.ClaimID AND CP.mapJobID = CPD.mapJobID AND CP.ClaimPaymentID = CPD.ClaimPaymentID 
 INNER JOIN DataIOClaimPaymentStatus PS ON PS.ClaimID = CPD.ClaimID AND PS.mapJobID = CPD.mapJobID AND PS.ClaimPaymentID = CPD.ClaimPaymentID 
 --AND PS.ExtractDate BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate      PK 10/Nov 
 AND PS.BatchCycleDate BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate 
 INNER JOIN DataIOClaimStatus CS ON CPD.SubscriberID = CS.SubscriberID AND CPD.ClaimID = CS.ClaimID AND CPD.mapJobID = CS.mapJobID 
 INNER JOIN basComponentRefTable COMPRef ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID 
 INNER JOIN DataIOMember ME ON ME.MemberID = CP.SubscriberID AND ME.mapJobID = CP.mapJobID 
 INNER JOIN DataIOIndividualAgreement IA ON IA.ClaimID = CP.ClaimID AND IA.SubscriberID = CP.SubscriberID AND IA.mapJobID = CP.mapJobID 
 --INNER JOIN carOCIBASClaimStatusMapping CSM ON  CS.ClaimStatusEventCode  = CSM.BASEventCode AND CS.ClaimStatusTypeCode   = CSM.BASTypeCode 
 --AND CS.ClaimStatusReasonCode = CSM.BASReasonCode 
 LEFT JOIN dwMapRecord8 R8 ON R8.EmployeeIdentifier = replace(ME.SSN,'-','') AND R8.mapJobID = 1560 
 
WHERE CPD.mapJobID = @intJobID and PS.ClaimPaymentStatusCode IN ('Scom','Spnd','Rcom','Radv','Rpnd','Fcom') 
AND CP.ReissueCode != 'Y' 
 
GROUP BY  CPD.ClaimID, 
 PS.ClaimPaymentID, 
 PS.ClaimPaymentStatusCode, 
 CP.ClaimPaymentTransmissionMethodCode, 
 CP.ClaimPaymentDisplayID, 
 ME.NameFirst, 
 ME.NameLast, 
 ME.NameMiddle, 
 ME.SSN, 
IA.PolicyID, 
 IA.DivisionID, 
 IA.PayGroupID, 
 CS.ClaimStatusEventCode, 
 --CSM.OCICurrentStatus, 
 R8.WBSCode, 
 R8.SectorCode 
) 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
 Reverse Amounts for STOPS 
*******************************************************************/ 
SET @varLogMsg = 'Reverse Amounts for STOPS' 
 
UPDATE DataIOGenericBAS 
 
SET 
Field16 = CAST(Field16 AS DECIMAL(10,2)) * -1, 
Field17 = CAST(Field17 AS DECIMAL(10,2)) * -1, 
Field18 = CAST(Field18 AS DECIMAL(10,2)) * -1, 
Field19 = CAST(Field19 AS DECIMAL(10,2)) * -1, 
Field20 = CAST(Field20 AS DECIMAL(10,2)) * -1, 
Field21 = CAST(Field21 AS DECIMAL(10,2)) * -1, 
Field22 = CAST(Field22 AS DECIMAL(10,2)) * -1, 
Field23 = CAST(Field23 AS DECIMAL(10,2)) * -1, 
Field24 = CAST(Field24 AS DECIMAL(10,2)) * -1, 
Field25 = CAST(Field25 AS DECIMAL(10,2)) * -1 
 
WHERE mapJobID = @intJobID 
AND mapRecordType = 'STOPS' 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
 Store Total Amounts 
*******************************************************************/ 
SET @varLogMsg = 'Store Total Amounts' 
 
 
INSERT INTO DataIOGenericBAS ( 
  mapJobID, 
  mapJobRunLogID, 
  mapDirectionFlag, 
  mapSystemID, 
  mapClientID, 
  mapRecordType, 
  mapActionCode, 
  mapErrorCode, 
  KeyField1, 
  KeyField2, 
  KeyField3, 
  Field16, 
  Field17, 
  Field18, 
  Field19, 
  Field20, 
  Field21, 
  Field22, 
  Field23, 
  Field24, 
  Field25) 
 
SELECT DISTINCT 
@intJobID,    -- mapJobID 
@intJobRunLogID,   -- mapJobRunLogID 
'0',      -- mapDirectionFlag 
@intSystemID,    -- mapSystemID 
@intClientID,    -- mapClientID 
'PAYMENTS',     -- mapRecordType 
NULL,     -- mapActionCode 
NULL,     -- mapErrorCode 
'Payments', -- KeyField1 
'Trailer', -- KeyField2 
'Trailer', -- KeyField3 
SUM(CAST(Field16 AS DECIMAL(10,2))), 
SUM(CAST(Field17 AS DECIMAL(10,2))), 
SUM(CAST(Field18 AS DECIMAL(10,2))), 
SUM(CAST(Field19 AS DECIMAL(10,2))), 
SUM(CAST(Field20 AS DECIMAL(10,2))), 
SUM(CAST(Field21 AS DECIMAL(10,2))), 
SUM(CAST(Field22 AS DECIMAL(10,2))), 
SUM(CAST(Field23 AS DECIMAL(10,2))), 
SUM(CAST(Field24 AS DECIMAL(10,2))), 
SUM(CAST(Field25 AS DECIMAL(10,2))) 
 
FROM DataIOGenericBAS 
WHERE mapJobID = @intJobID 
AND mapRecordType = 'PAYMENTS' 
 
UNION 
 
SELECT DISTINCT 
@intJobID,    -- mapJobID 
@intJobRunLogID,   -- mapJobRunLogID 
'0',      -- mapDirectionFlag 
@intSystemID,    -- mapSystemID 
@intClientID,    -- mapClientID 
'STOPS',     -- mapRecordType 
NULL,     -- mapActionCode 
NULL,     -- mapErrorCode 
'STOPS', -- KeyField1 
'Trailer', -- KeyField2 
'Trailer', -- KeyField3 
SUM(CAST(Field16 AS DECIMAL(10,2))), 
SUM(CAST(Field17 AS DECIMAL(10,2))), 
SUM(CAST(Field18 AS DECIMAL(10,2))), 
SUM(CAST(Field19 AS DECIMAL(10,2))), 
SUM(CAST(Field20 AS DECIMAL(10,2))), 
SUM(CAST(Field21 AS DECIMAL(10,2))), 
SUM(CAST(Field22 AS DECIMAL(10,2))), 
SUM(CAST(Field23 AS DECIMAL(10,2))), 
SUM(CAST(Field24 AS DECIMAL(10,2))), 
SUM(CAST(Field25 AS DECIMAL(10,2))) 
 
FROM DataIOGenericBAS 
WHERE mapJobID = @intJobID 
AND mapRecordType = 'STOPS' 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
 Add 1000 comma seperator 
*******************************************************************/ 
 
SET @varLogMsg = 'Add 1000 comma seperator' 
 
UPDATE DataIOGenericBAS 
 
SET 
Field16 = CONVERT(VARCHAR,CONVERT(MONEY,Field16),1), 
Field17 = CONVERT(VARCHAR,CONVERT(MONEY,Field17),1), 
Field18 = CONVERT(VARCHAR,CONVERT(MONEY,Field18),1), 
Field19 = CONVERT(VARCHAR,CONVERT(MONEY,Field19),1), 
Field20 = CONVERT(VARCHAR,CONVERT(MONEY,Field20),1), 
Field21 = CONVERT(VARCHAR,CONVERT(MONEY,Field21),1), 
Field22 = CONVERT(VARCHAR,CONVERT(MONEY,Field22),1), 
Field23 = CONVERT(VARCHAR,CONVERT(MONEY,Field23),1), 
Field24 = CONVERT(VARCHAR,CONVERT(MONEY,Field24),1), 
Field25 = CONVERT(VARCHAR,CONVERT(MONEY,Field25),1) 
 
WHERE mapJobID = @intJobID 
AND mapRecordType IN ('PAYMENTS','STOPS') 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/****************************************************************** 
 Add Dollar Signs - Extra coding needed for negative amounts 
*******************************************************************/ 
 
SET @varLogMsg = 'Add Dollar Signs - Extra coding needed for negative amounts' 
 
UPDATE DataIOGenericBAS 
 
SET 
Field16 = CASE WHEN LEFT(Field16,1) = '-' THEN '-$' + RIGHT(Field16, LEN(Field16) - 1) 
   ELSE '$' + Field16 END, 
Field17 = CASE WHEN LEFT(Field17,1) = '-' THEN '-$' + RIGHT(Field17, LEN(Field17) - 1) 
   ELSE '$' + Field17 END, 
Field18 = CASE WHEN LEFT(Field18,1) = '-' THEN '-$' + RIGHT(Field18, LEN(Field18) - 1) 
   ELSE '$' + Field18 END, 
Field19 = CASE WHEN LEFT(Field19,1) = '-' THEN '-$' + RIGHT(Field19, LEN(Field19) - 1) 
   ELSE '$' + Field19 END, 
Field20 = CASE WHEN LEFT(Field20,1) = '-' THEN '-$' + RIGHT(Field20, LEN(Field20) - 1) 
   ELSE '$' + Field20 END, 
Field21 = CASE WHEN LEFT(Field21,1) = '-' THEN '-$' + RIGHT(Field21, LEN(Field21) - 1) 
   ELSE '$' + Field21 END, 
Field22 = CASE WHEN LEFT(Field22,1) = '-' THEN '-$' + RIGHT(Field22, LEN(Field22) - 1) 
   ELSE '$' + Field22 END, 
Field23 = CASE WHEN LEFT(Field23,1) = '-' THEN '-$' + RIGHT(Field23, LEN(Field23) - 1) 
   ELSE '$' + Field23 END, 
Field24 = CASE WHEN LEFT(Field24,1) = '-' THEN '-$' + RIGHT(Field24, LEN(Field24) - 1) 
   ELSE '$' + Field24 END, 
Field25 = CASE WHEN LEFT(Field25,1) = '-' THEN '-$' + RIGHT(Field25, LEN(Field25) - 1) 
   ELSE '$' + Field25 END 
 
WHERE mapJobID = @intJobID 
AND mapRecordType IN ('PAYMENTS','STOPS') 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/****************************************************************** 
 File Header Record 
*******************************************************************/ 
SET @varLogMsg = 'File Header Record' 
 
 
INSERT INTO DataIOGenericBAS ( 
  mapJobID, 
  mapJobRunLogID, 
  mapDirectionFlag, 
  mapSystemID, 
  mapClientID, 
  mapRecordType, 
  mapActionCode, 
  mapErrorCode, 
  KeyField1, 
  KeyField2, 
  KeyField3, 
  Field1) 
 
SELECT DISTINCT 
@intJobID,    -- mapJobID 
@intJobRunLogID,   -- mapJobRunLogID 
'0',      -- mapDirectionFlag 
@intSystemID,    -- mapSystemID 
@intClientID,    -- mapClientID 
'HEADER',     -- mapRecordType 
NULL,     -- mapActionCode 
NULL,     -- mapErrorCode 
'Payments', -- KeyField1 
'Header', -- KeyField2 
'1Header', -- KeyField3 
'NGC Custom Payments Report' --Field1 
 
UNION 
 
SELECT DISTINCT 
@intJobID,    -- mapJobID 
@intJobRunLogID,   -- mapJobRunLogID 
'0',      -- mapDirectionFlag 
@intSystemID,    -- mapSystemID 
@intClientID,    -- mapClientID 
'HEADER',     -- mapRecordType 
NULL,     -- mapActionCode 
NULL,     -- mapErrorCode 
'Payments', -- KeyField1 
'Header', -- KeyField2 
'2Header', -- KeyField3 
'Review Period: ' + CONVERT(VARCHAR(20),@dtePayrollBeginDate,101) + ' - ' + CONVERT(VARCHAR(20),@dtePayrollEndDate,101) --Field1 
 
UNION 
 
SELECT DISTINCT 
@intJobID,    -- mapJobID 
@intJobRunLogID,   -- mapJobRunLogID 
'0',      -- mapDirectionFlag 
@intSystemID,    -- mapSystemID 
@intClientID,    -- mapClientID 
'HEADER',     -- mapRecordType 
NULL,     -- mapActionCode 
NULL,     -- mapErrorCode 
'Payments', -- KeyField1 
'Header', -- KeyField2 
'3Header', -- KeyField3 
'Policy: ' + (SELECT SUBSTRING(( SELECT ', ' + CAST(basPolicyID as varchar) 
                   FROM mapJobBASPolicy where mapJobID = 3613 
                   FOR XML PATH('') 
                 ), 3, 200000)) --Field1 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 

/****************************************************************** 
 File Header Record 
*******************************************************************/ 
SET @varLogMsg = 'File Header Record' 
 
 
INSERT INTO DataIOGenericBAS ( 
  mapJobID, 
  mapJobRunLogID, 
  mapDirectionFlag, 
  mapSystemID, 
  mapClientID, 
  mapRecordType, 
  mapActionCode, 
  mapErrorCode, 
  KeyField1, 
  KeyField2, 
  KeyField3, 
  Field1, 
  Field2, 
  Field3, 
  Field4, 
  Field5, 
  Field6, 
  Field7, 
  Field8, 
  Field9, 
  Field10, 
  Field11, 
  Field12, 
  Field13, 
  Field14, 
  Field15, 
  Field16, 
  Field17, 
  Field18, 
  Field19, 
  Field20, 
  Field21, 
  Field22, 
  Field23, 
  Field24, 
  Field25, 
  Field26, 
  Field27, 
  Field28) 
 
SELECT DISTINCT 
@intJobID,    -- mapJobID 
@intJobRunLogID,   -- mapJobRunLogID 
'0',      -- mapDirectionFlag 
@intSystemID,    -- mapSystemID 
@intClientID,    -- mapClientID 
'PAYMENTS',     -- mapRecordType 
NULL,     -- mapActionCode 
NULL,     -- mapErrorCode 
'1', -- KeyField1 
'Header', -- KeyField2 
'1Header', -- KeyField3 
'Claimant Name'
,'SSN'
,'Claim Number'
,'Current Status'
,'Policy #'
,'Division #'
,'Pay Group'
,'WBS'
,'Sector Code'
,'Payment Date'
,'Payment Type'
,'Check / EFT#'
,'Payment Status'
,'Payment Start Date'
,'Payment End Date'
,'Gross Benefits'
,'Workers Comp'
,'State Disability'
,'All Other Offsets'
,'Local Withholding'
,'State Withholding'
,'Federal Withholding'
,'SS Tax'
,'Medicare Tax'
,'Payment Amount'
,'Payee'
,'Payment Month'
,'Payment Year' 
 
UNION

SELECT DISTINCT 
@intJobID,    -- mapJobID 
@intJobRunLogID,   -- mapJobRunLogID 
'0',      -- mapDirectionFlag 
@intSystemID,    -- mapSystemID 
@intClientID,    -- mapClientID 
'STOPS',     -- mapRecordType 
NULL,     -- mapActionCode 
NULL,     -- mapErrorCode 
'1', -- KeyField1 
'Header', -- KeyField2 
'1Header', -- KeyField3 
'Claimant Name'
,'SSN'
,'Claim Number'
,'Current Status'
,'Policy #'
,'Division #'
,'Pay Group'
,'WBS'
,'Sector Code'
,'Payment Date'
,'Payment Type'
,'Check / EFT#'
,'Payment Status'
,'Payment Start Date'
,'Payment End Date'
,'Gross Benefits'
,'Workers Comp'
,'State Disability'
,'All Other Offsets'
,'Local Withholding'
,'State Withholding'
,'Federal Withholding'
,'SS Tax'
,'Medicare Tax'
,'Payment Amount'
,'Payee'
,'Payment Month'
,'Payment Year' 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 Return 
 ErrorHandler: 
 --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 Select @varMessage = Case @intError 
       When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
       Else 'General Error at ' + Cast(@intError as varchar) 
      End 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'') 
 
 /************************************************************************* 
 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0 
 
 
 RaisError (@varMessage, 16, 1) 
 
 Return 
End 

go
dba.stagetodbo
go
