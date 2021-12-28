CREATE PROCEDURE stage.sp_CustomTrackChange_Belcan_P01_Payroll_2013 
      ( 
       @intClientID    as int, 
       @intJobID      as int, 
       @intJobRunLogID  as int, 
       @intTestMode    as int, 
       @intAuditMode    as int, 
       @intTrackChanges as int 
      ) 
 
 
AS 
 
--EXEC DBA.STAGETODBO 
 
/****************************************************************** 
Purpose : 
Update Employers ActionCode to 1 if their coverage is termed 
Update first 3 chars of StatusCode to TRX if their coverage is termed 
Update Field6 TerminationDate from MemberCoverage Table instead of Archive 
Update dates where ElectionTypeCode has been changed 
Update Error out records where Field13 or Field16 or Field40 changes for specific PlanID's for AE File 
 
Returns : None 
 
Authors : Patrick Killalea 11/21/2012 
 
History:  Patrick Killalea 10/Jan/2014
			Commented out HSA change and put it into Job Logic SP Due to archiving issue 
 
 
Notes: 
This is the SP for Belcan P01 2013 
Modified from sp_CustomTrackChange_Belcan_P01_Payroll 
 
*******************************************************************/ 
 
 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(500) 
DECLARE @vcRegValue    varchar(255) 
DECLARE @varSPName  varchar(200) 
DECLARE @varMessage  varchar(200) 
DECLARE @iRowCount INT 
/* 
 DECLARE @intClientID  int 
 DECLARE @intJobID   int 
 DECLARE @intJobRunLogID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intClientID  = 7006 
 SET  @intJobID    = 1792 
 SET  @intJobRunLogID  = -1 
 SET  @intTestMode   = 0 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 1 
*/ 
 
 
BEGIN TRY 
SET @varStoredProc = 'sp_CustomTrackChange_Belcan_P01_Payroll_2013' 
 
IF (@intTrackChanges=1) 
BEGIN 
 
 
--Update fields 1 and 2, Termed StatusCode and ActionCode 
SET @varLogMsg = 'Update field1 with 1 and first 3 chars of StatusCode to TRX if their coverage is termed' 
 
UPDATE 
 DataIOGen 
 SET 
 Field1 = '1', 
 Field2 = REPLACE(Field2,'ACT','TRX') 
FROM DataIOGeneric DataIOGen 
WHERE 
   (DataIOGen.mapActionCode = 'T'  AND DataIOGen.mapJobID = @intJobID) 
   OR 
   (DataIOGen.mapActionCode = 'TC'  AND DataIOGen.mapJobID = @intJobID) 
 
 
SET @iRowCount = @@ROWCOUNT 
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
--Update field 2 for ACTO AE records 
SET @varLogMsg = 'Update field 2 for ACTO AE records ' 
 
UPDATE 
 DataIOGen 
 SET 
 Field2 = 'ACT' 
FROM DataIOGeneric DataIOGen 
WHERE 
Field2 = 'ACTO' 
AND mapjobid = @intJobID 
 
SET @iRowCount = @@ROWCOUNT 
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
--Update field 2 for TRXO AE records 
SET @varLogMsg = 'Update field 2 for TRXO AE records ' 
 
UPDATE 
 DataIOGen 
 SET 
 Field2 = 'TRX' 
FROM DataIOGeneric DataIOGen                                          WHERE 
Field2 = 'TRXO' 
AND mapjobid = @intJobID 
 
SET @iRowCount = @@ROWCOUNT 
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 
--Update Termed fields 
 
SET @varLogMsg = 'Update Termed fields 5 and 6' 
 
UPDATE 
  DataIOGen 
  SET 
   Field5 = 
   CASE 
    WHEN SCM.ElectionTypeCode IN (3,31,41,91,66) THEN CONVERT(VARCHAR(20),[dbo].[mapMaxDate](ME.HireDate,ME.RehireDate),112) 
    WHEN SCM.ElectionTypeCode IN (6,11,62,130) THEN CONVERT(VARCHAR(20),[dbo].[mapMaxDate](ME.ClassEffectiveDate,MC.CoverageEndDate),112) 
    WHEN SCM.ElectionTypeCode IN (15,16,64) THEN CONVERT(VARCHAR(20),ME.DeathDate,112) 
    WHEN SCM.ElectionTypeCode = 26 THEN CONVERT(VARCHAR(20),ME.ClassEffectiveDate,112) 
    WHEN SCM.ElectionTypeCode = 1 THEN CONVERT(VARCHAR(20),MC.CoverageBeginDate,112) 
    ELSE CONVERT(VARCHAR(20),[dbo].[mapMaxDate](MC.CoverageBeginDate,MC.CoverageChangeDate),112) 
   END, 
   Field6 = 
   CASE 
    WHEN SCM.ElectionTypeCode IN (3,31,41,91) THEN CONVERT(VARCHAR(20),DATEADD(DAY,-1,([dbo].[mapMaxDate](ME.HireDate,ME.RehireDate))),112) 
    WHEN MC.CoverageEndDate IS NULL THEN CONVERT(VARCHAR(20),DATEADD(dd, -1, [dbo].[mapMaxDate](MC.CoverageBeginDate,MC.CoverageChangeDate)),112) 
    WHEN (SCM.ElectionTypeCode = 1 AND MC.CoverageEndDate IS NULL) THEN CONVERT(VARCHAR(20),DATEADD(dd, -1,MC.CoverageBeginDate),112) 
    ELSE CONVERT(VARCHAR(20),MC.CoverageEndDate,112) 
   END 
 
  FROM                                     DataIOGeneric DataIOGen 
 INNER JOIN 
 dbo.DataIOMemberCoverage MC 
  ON DataIOGen.mapJobId = MC.mapJobId 
  AND DataIOGen.KeyField1 = MC.MemberID 
  AND DataIOGen.KeyField2 = MC.PlanId 
  AND MC.mapErrorCode IS NULL 
  INNER JOIN dbo.DataIOMember ME 
  ON ME.MemberID = MC.MemberID 
  AND ME.MapJobID = MC.MapJobID 
  LEFT JOIN CARBelcanP01_StatusCodeMapping SCM 
  ON MC.ElectionTypeCode = SCM.ElectionTypeCode 
 
  WHERE 
   (DataIOGen.mapActionCode = 'T'  AND DataIOGen.mapJobID = @intJobID) 
   OR 
   (DataIOGen.mapActionCode = 'TC'  AND DataIOGen.mapJobID = @intJobID) 
 
SET @iRowCount = @@ROWCOUNT 
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
--Update Dates Where ElectionTypeCode Differs 
SET @varLogMsg = 'Update dates where ElectionTypeCode has been changed' 
 
UPDATE 
  DataIOGen 
  SET 
   Field33 = 
 
   ( 
CASE 
 WHEN SCM.ElectionTypeCode IN (3,31,41,91,66) 
 THEN CONVERT(VARCHAR(20),[dbo].[mapMaxDate](ME.HIREDATE,ME.REHIREDATE),112) 
 
 WHEN SCM.ElectionTypeCode IN (6,11,62,130) 
 THEN CONVERT(VARCHAR(20),[dbo].[mapMaxDate](ME.CLASSEFFECTIVEDATE,MC.COVERAGEENDDATE),112) 
 WHEN SCM.ElectionTypeCode = 26 
 THEN CONVERT(VARCHAR(20),ME.CLASSEFFECTIVEDATE,112) 
 WHEN SCM.ElectionTypeCode IN (15,16,64) 
 THEN CONVERT(VARCHAR(20),ME.DEATHDATE,112) 
 WHEN SCM.ElectionTypeCode = 1 
 THEN CONVERT(VARCHAR(20),MC.CoverageBeginDate,112) 
 ELSE CONVERT(VARCHAR(20),[dbo].[mapMaxDate](MC.COVERAGEBEGINDATE,MC.COVERAGECHANGEDATE),112) 
 
END) 
 
FROM 
   DataIOGeneric DataIOGen 
INNER JOIN 
      dbo.DataIOMemberCoverage MC 
ON DataIOGen.mapJobId = MC.mapJobId AND DataIOGen.KeyField1 = MC.MemberID AND DataIOGen.KeyField2 = MC.PlanId AND MC.mapErrorCode IS NULL 
INNER JOIN dbo.DataIOMember ME 
ON ME.MemberID = MC.MemberID AND ME.MapJobID = MC.MapJobID 
INNER JOIN CARBelcanP01_StatusCodeMapping SCM 
 ON MC.ElectionTypeCode = SCM.ElectionTypeCode 
 
WHERE 
   (DataIOGen.mapActionCode = 'T' 
   OR 
   DataIOGen.mapActionCode = 'TC'   ) 
AND DataIOGen.mapJobID = @intJobID 
AND MC.mapErrorCode IS NULL 
 
SET @iRowCount = @@ROWCOUNT 
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
--/*---------------------------------------------------------------- 
--Update HSA because no TierID on Coverage Table 
------------------------------------------------------------------*/ 
--SET @varLogMsg = 'Update HSA because no TierID on Coverage Table' 
 
--UPDATE DI 
--SET DI.Field7 = HSA.PlanName, 
--DI.Field11 = CASE 
-- WHEN HSA.TierID = 1 
-- THEN '01' 
-- WHEN HSA.TierID IN (2,3,8) 
-- THEN '05' 
--END, 
--DI.Field12 = HSA.EmployeeDeduction, 
--DI.Field14 = HSA.EmployerBenefit, 
--DI.Field40 = HSA.TierID, 
--DI.Field41 = HSA.ClassCode 
 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric MED 
-- ON MED.KeyField2 = '84383' 
-- AND DI.KeyField1 = MED.KeyField1 
--INNER JOIN CARBelcanP01_Plans_2013 HSA 
-- ON (ISNULL(HSA.TierID,0)  = ISNULL(MED.Field40,0) or MED.Field40 IS NULL) 
-- AND HSA.ClassCode = MED.Field41 
-- AND HSA.PlanID = '84384' 
 
--WHERE DI.KeyField2 = '84384' AND DI.mapJobID = @intJobID 
 
--SET @iRowCount = @@ROWCOUNT 
--SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
--Error out employees who are Termed so they don't appear on the change file 
SET @varLogMsg = 'Error out employees who are Termed so they dont appear on the change file' 
 
UPDATE 
  DataIOGen 
  SET 
   DataIOGen.mapErrorCode = 1 
 
FROM 
   DataIOGeneric DataIOGen 
INNER JOIN 
      dbo.DataIOMember ME 
ON DataIOGen.mapJobId = ME.mapJobId AND DataIOGen.KeyField1 = ME.MemberID 
 
 
WHERE 
DataIOGen.mapActionCode = 'T' 
AND DataIOGen.mapJobID = @intJobID 
AND ME.EmploymentStatusCode != 1 
 
SET @iRowCount = @@ROWCOUNT 
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
--Error out records where Field13 or Field16 changes for specific PlanID's 
 
INSERT INTO  [dbo].[CARBelcanValidChangeRecordIds](CmapRecordID ,TCmapRecordID ) 
 
SELECT DISTINCT DataIOGen.mapRecordID , DataIOGen2.mapRecordID 
FROM DataIOGeneric DataIOGen 
INNER JOIN 
      DataIOGeneric DataIOGen2 
      ON 
      DataIOGen.KeyField1 = DataIOGen2.KeyField1 
      AND DataIOGen.KeyField2 = DataIOGen2.KeyField2 
      AND DataIOGen.KeyField3 = DataIOGen2.KeyField3 
      AND DataIOGen.MapJobID = DataIOGen2.MapJobID 
      AND DataIOGen2.mapActionCode = 'TC' 
 
WHERE DataIOGen.mapActionCode='C' 
AND DataIOGen.MapJobID=@intJobID 
AND( 
(ISNULL(DataIOGen.Field16,'') <> ISNULL(DataIOGen2.Field16,'') AND DataIOGen.KeyField2 IN (84620, 84622, 84623, 84624, 84642, 84643, 84626, 84627, 84629, 84630, 84645, 84646, 84644, 64976, 64990)) 
OR 
(ISNULL(DataIOGen.Field13,'') <> ISNULL(DataIOGen2.Field13,'') AND DataIOGen.KeyField2 IN (84646)) 
OR 
(ISNULL(DataIOGen.Field40,'') <> ISNULL(DataIOGen2.Field40,'')) 
) 
 
 
 
 
--/*---------------------------------------------------------------- 
--AE 2013 Changes and Updates 
------------------------------------------------------------------*/ 
 
 
--/*---------------------------------------------------------------- 
--Remove Division 00007 
------------------------------------------------------------------*/ 
--UPDATE DI 
--SET DI.mapErrorCode =198 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOMember ME 
--ON DI.Keyfield1 = ME.memberid 
--AND DI.mapJobID = ME.mapJobID 
--AND ME.DivisionCode = '00007' 
--WHERE DI.mapJobID = 2699 
--and DI.mapErrorCode IS NULL 
--AND DI.mapRecordType='Detail' 
 
--/*---------------------------------------------------------------- 
--Core (HSA) 
------------------------------------------------------------------*/ 
----ERROR ACTO 
--UPDATE DI 
--SET DI.mapErrorCode = 197 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 AND DI.Field7 = DI2.Field7 AND isnull(DI.Field11,'') = isnull(DI2.Field11,'') AND DI.Field18 = DI2.Field18 
--AND DI.mapJobID = DI2.mapJobID 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI.mapErrorCode IS NULL 
--AND DI.mapRecordType='Detail' 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84384) 
 
----ERROR TRXO 
--UPDATE DI2 
--SET DI2.mapErrorCode = 197 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 AND DI.Field7 = DI2.Field7 AND isnull(DI.Field11,'') = isnull(DI2.Field11,'') AND DI.Field18 = DI2.Field18 
--AND DI.mapJobID = DI2.mapJobID 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI2.mapErrorCode IS NULL 
--AND DI.mapRecordType='Detail' 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84384) 
--/*---------------------------------------------------------------- 
--Core (Dental/Vision/Medical) 
------------------------------------------------------------------*/ 
----ERROR ACTO 
--UPDATE DI 
--SET DI.mapErrorCode = 199 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 AND DI.Field7 = DI2.Field7 AND DI.Field11 = DI2.Field11 
--AND DI.mapJobID = DI2.mapJobID 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI.mapErrorCode IS NULL 
--AND DI.mapRecordType='Detail' 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (64975,84325,84343,84383) 
 
----ERROR TRXO 
--UPDATE DI2 
--SET DI2.mapErrorCode = 199 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 AND DI.Field7 = DI2.Field7 AND DI.Field11 = DI2.Field11 
--AND DI.mapJobID = DI2.mapJobID 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI2.mapErrorCode IS NULL 
--AND DI.mapRecordType='Detail' 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (64975,84325,84343,84383) 
 
 
--/*---------------------------------------------------------------- 
--3YR_LVL_POS_ADD_GTL (Life) 
------------------------------------------------------------------*/ 
----ERROR ACTO 
--UPDATE DI 
--SET DI.mapErrorCode = 200 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 
--AND DI.mapJobID = DI2.mapJobID AND DI.Field16 = DI2.Field16 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI.mapErrorCode IS NULL 
--AND DI.mapRecordType='Detail' 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84620,84621,84622,84623,84624,84626,84627,84628,84629,84630) 
 
----ERROR TRXO 
--UPDATE DI2 
--SET DI2.mapErrorCode = 200 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 
--AND DI.mapJobID = DI2.mapJobID AND DI.Field16 = DI2.Field16 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI2.mapErrorCode IS NULL 
--AND DI.mapRecordType='Detail' 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84620,84621,84622,84623,84624,84626,84627,84628,84629,84630) 
 
--/*---------------------------------------------------------------- 
--STD_LTD 
------------------------------------------------------------------*/ 
----ERROR ACTO 
--UPDATE DI 
--SET DI.mapErrorCode = 201 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 
--AND DI.mapJobID = DI2.mapJobID AND DI.Field16 = DI2.Field16 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI.mapRecordType='Detail' 
--AND DI.mapErrorCode IS NULL 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84631,84632,84634,84636,84637,84638,84639) 
 
----ERROR TRXO 
--UPDATE DI2 
--SET DI2.mapErrorCode = 201 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 
--AND DI.mapJobID = DI2.mapJobID AND DI.Field16 = DI2.Field16 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI.mapRecordType='Detail' 
--AND DI2.mapErrorCode IS NULL 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84631,84632,84634,84636,84637,84638,84639) 
 
--/*---------------------------------------------------------------- 
--VTL_ADD_EE_CH (Term Life) 
------------------------------------------------------------------*/ 
----ERROR ACTO 
--UPDATE DI 
--SET DI.mapErrorCode = 202 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 
--AND DI.mapJobID = DI2.mapJobID AND DI.Field16 = DI2.Field16 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI.mapRecordType='Detail' 
--AND DI.mapErrorCode IS NULL 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84641,84644,84642,84645) 
 
----ERROR TRXO 
--UPDATE DI2 
--SET DI2.mapErrorCode = 202 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 
--AND DI.mapJobID = DI2.mapJobID AND DI.Field16 = DI2.Field16 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI.mapRecordType='Detail' 
--AND DI2.mapErrorCode IS NULL 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84641,84644,84642,84645) 
 
--/*---------------------------------------------------------------- 
--3YR_ADD_GTL 
------------------------------------------------------------------*/ 
----ERROR ACTO 
--UPDATE DI 
--SET DI.mapErrorCode = 203 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 
--AND DI.mapJobID = DI2.mapJobID AND DI.Field16 = DI2.Field16 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI.mapRecordType='Detail' 
--AND DI.mapErrorCode IS NULL 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84619,84625) 
 
----ERROR TRXO 
--UPDATE DI2 
--SET DI2.mapErrorCode = 203 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 
--AND DI.mapJobID = DI2.mapJobID AND DI.Field16 = DI2.Field16 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI.mapRecordType='Detail' 
--AND DI2.mapErrorCode IS NULL 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84619,84625) 
 
--/*---------------------------------------------------------------- 
--Error Records who have a Field6 > 1/1/2014 
------------------------------------------------------------------*/ 
 
--UPDATE DataIOGeneric 
--SET mapErrorCode = 204 
--WHERE mapJobID = 2699 
--and mapActionCode IS NOT NULL 
--and mapErrorCode IS NULL 
--AND mapRecordType='Detail' 
--AND Field6 > '20140101' 
--AND KeyField2 IN (84619,84625) 
--/*---------------------------------------------------------------- 
--Error Spouse Records that havent changed 
------------------------------------------------------------------*/ 
----ERROR ACTO 
--UPDATE DI 
--SET DI.mapErrorCode = 205 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 
--AND DI.mapJobID = DI2.mapJobID AND DI.Field18 = DI2.Field18 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI.mapRecordType='Detail' 
--AND DI.mapErrorCode IS NULL 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84643,84646) 
 
----ERROR TRXO 
--UPDATE DI2 
--SET DI2.mapErrorCode = 205 
--FROM DataIOGeneric DI 
--INNER JOIN DataIOGeneric DI2 
--ON DI.KeyField1 = DI2.KeyField1 AND DI.KeyField2 = DI2.KeyField2 
--AND DI.mapJobID = DI2.mapJobID AND DI.Field18 = DI2.Field18 
--WHERE DI.mapJobID = 2699  AND DI.mapActionCode IS NOT NULL 
--AND DI.mapRecordType='Detail' 
--AND DI2.mapErrorCode IS NULL 
--AND DI.Field2 = 'ACTO' 
--AND DI2.Field2 = 'TRXO' 
--AND DI.Keyfield2 IN (84643,84646) 
--/*---------------------------------------------------------------- 
--Error ACTO Records whose Field16 is 0 
------------------------------------------------------------------*/ 
 
--UPDATE DataIOGeneric 
--SET mapErrorCode = 206 
--WHERE mapJobID = 2699  AND mapActionCode IS NOT NULL 
--AND mapRecordType='Detail' 
--AND mapErrorCode IS NULL 
--AND Field2 = 'ACTO' 
--AND Keyfield2 IN (84631,84632,84634,84636,84637,84638,84639,84641,84644,84642,84645,84643,84646) 
--AND Field16 = '0.00' 
 
 
 
 
END 
 
 
END TRY 
 
 BEGIN CATCH 
 
 
 
      --Get the SP Name 
   SELECT @varSPName = OBJECT_NAME(@@PROCID) 
 
   -- Store the Error Message in the var 
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar) 
 
   --This will Raise the Error with the SP Name :: Error Message Set Above 
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
   /************************************************************************* 
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/ 
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0 
 
 
   RAISERROR(@varMessage, 16, 1) 
 
 END CATCH; 

go
dba.stagetodbo
go
