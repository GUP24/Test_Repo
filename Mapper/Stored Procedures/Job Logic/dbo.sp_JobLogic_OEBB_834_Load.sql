CREATE PROCEDURE stage.sp_JobLogic_OEBB_834_Load 
        ( 
        @intEmployersID  as int, 
        @intJobsID    as int, 
        @intLogLoadID  as int, 
        @intTestMode  as int, 
        @intAuditMode  as int, 
        @intTrackChanges  as int 
        ) 
 
AS 
 
 
/************************************************************************* 
Purpose : This Proc performs Job specific logic for the OEBB 834 Load 
 
Inputs  :   EmployersID 
   JobID 
   LoadLogID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns :   None 
 
Authors : Jeremy Gannaway  09/09/2010 
 
History: 
 
  Gaye Fin   07/06/2011 Changed Loop Numbers  and Map field for Change report 
  Gaye Finn 10/05/2011 Merged Jeremys Changes. 
     -Mapping correction for 'Set PriDiv for changes to Division' 
 
 
Notes: 
 
Sample: 
 
DECLARE @intEmployersID  int 
DECLARE @intJobsID   int 
DECLARE @intLogLoadID  int 
DECLARE @intTestMode  int 
DECLARE @intAuditMode  int 
DECLARE @intTrackChanges int 
 
SET  @intEmployersID  = xx 
SET  @intJobsID    = xxx 
SET  @intLogLoadID   = -1 
SET  @intTestMode   = 1 
SET  @intAuditMode  = 0 
SET  @intTrackChanges = 0 
 
 
EXEC  sp_JobLogic_OEBB_834_Load    @intEmployersID, 
            @intJobsID, 
            @intLogLoadID, 
            @intTestMode, 
            @intAuditMode, 
            @intTrackChanges 
*************************************************************************/ 
 
DECLARE @intError    int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
DECLARE @varStoredProc   varchar(200) 
 
DECLARE @varTableName   varchar(100) 
DECLARE @intLoopID2100A   int 
DECLARE @intLoopID2100C   int 
DECLARE @intRecordCount   int 
DECLARE @intMinRecordID   int 
DECLARE @intDivClassErr   int 
SET NOCOUNT ON 
 
SET @varStoredProc = 'sp_JobLogic_OEBB_834_Load' 
SET @varTableName = 'DataOutOEBBeEnroll2' 
 
--EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'AETerminationDate',   @varAETerminationDate OUTPUT 
 
/************************************************************************* 
 Set MapLoopID for Loop 2100A 
*************************************************************************/ 
 
SET @intLoopID2100A = 108 
SET @intLoopID2100C = 110 
 
/************************************************************************* 
 Mark Term and Active Coverage Records 
*************************************************************************/ 
UPDATE HD 
SET AdditionalInformation = 'T' 
FROM DataIn834HD HD 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = HD.mapJobsID 
  AND DTP.mapEmployersID = HD.mapEmployersID 
  AND DTP.ParentRecordID = HD.RecordID 
WHERE HD.mapJobsID = @intJobsID 
 AND HD.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '349' 
 
UPDATE HD 
SET AdditionalInformation = 'A' 
FROM DataIn834HD HD 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = HD.mapJobsID 
  AND DTP.mapEmployersID = HD.mapEmployersID 
  AND DTP.ParentRecordID = HD.RecordID 
WHERE HD.mapJobsID = @intJobsID 
 AND HD.mapEmployersID = @intEmployersID 
 AND HD.AdditionalInformation IS NULL 
 
/************************************************************************* 
 Set Process Orders 
*************************************************************************/ 
UPDATE HD 
SET ProcessOrder = RecordID - ( 
     (SELECT MIN(RecordID) 
     FROM DataIn834HD HD2 
     WHERE 
        HD2.mapJobsID = @intJobsID
        AND HD2.ParentRecordID = HD.ParentRecordID) - 1) 
FROM DataIn834HD HD 
WHERE HD.mapJobsID = @intJobsID 
 AND HD.mapEmployersID = @intEmployersID 
 
/************************************************************************* 
 Clear Table 
*************************************************************************/ 
DELETE FROM DataOutOEBBeEnroll2 
WHERE mapJobsID = @intJobsID 
 AND mapEmployersID = @intEmployersID 
 
/************************************************************************* 
 Remove Soft Spaces from DataIn834 Tables 
*************************************************************************/ 
 
UPDATE REF 
SET REF.REF02_Reference_Ident = LTRIM(RTRIM(REPLACE(REF.REF02_Reference_Ident, CHAR(13), CHAR(32)))) 
FROM DataIn834REF REF 
WHERE REF.REF01_Reference_Ident_Qual = 'DX'   AND REF.mapJobsID = @intJobsID 
 AND REF.mapEmployersID = @intEmployersID 
 
UPDATE HD 
SET HD.HD04_Plan_Cvrg_Description = LTRIM(RTRIM(REPLACE(HD.HD04_Plan_Cvrg_Description, CHAR(13), CHAR(32)))) 
FROM DataIn834HD HD 
WHERE HD.mapJobsID = @intJobsID 
 AND HD.mapEmployersID = @intEmployersID 
 
UPDATE DTP 
SET DTP.DTP03_Date_Time_Period = LTRIM(RTRIM(REPLACE(DTP.DTP03_Date_Time_Period, CHAR(13), CHAR(32)))) 
FROM DataIn834DTP DTP 
WHERE DTP.mapJobsID = @intJobsID 
 AND DTP.mapEmployersID = @intEmployersID 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 5 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Remove Soft Spaces from DataIn834 Tables' 
 
/************************************************************************* 
 Add INS Records to DataOutOEBBeEnroll2 
*************************************************************************/ 
INSERT INTO DataOutOEBBeEnroll2 
( 
 mapJobsID, 
 mapEmployersID, 
 mapFileLoadLogID, 
 EmployeeID, 
 ParentRecordID, 
 Policy 
) 
SELECT 
 @intJobsID, 
 @intEmployersID, 
 @intLogLoadID, 
 INS.EmployeeID, 
 INS.RecordID, 
 '148198' 
FROM DataIn834GS GS 
 INNER JOIN DataIn834INS INS 
  ON GS.mapJobsID = INS.mapJobsID 
  AND GS.mapEmployersID = INS.mapEmployersID 
WHERE INS.mapJobsID = @intJobsID 
 AND INS.mapEmployersID = @intEmployersID 
ORDER BY INS.RecordID 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 10 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add INS Records to DataOutOEBBeEnroll2' 
 
/************************************************************************* 
 Mark Multiple Records for One Employee 
*************************************************************************/ 
UPDATE DO 
SET ActionFlag = 'C' 
FROM DataOutOEBBeEnroll2 DO 
 INNER JOIN 
 (SELECT COUNT(EmployeeID) as Cnt, EmployeeID 
  FROM DataOutOEBBeEnroll2 
  WHERE mapJobsID = @intJobsID 
  AND mapEmployersID = @intEmployersID 
  GROUP BY EmployeeID) as DO2 
 ON DO2.EmployeeID = DO.EmployeeID 
WHERE DO2.Cnt > 1 
 AND DO.mapJobsID = @intJobsID 
 AND DO.mapEmployersID = @intEmployersID 
 
/************************************************************************* 
 Add NM1 Records to DataOutOEBBeEnroll2 
*************************************************************************/ 
UPDATE OEBB 
SET MemberID = CASE 
  WHEN NM1.NM109_ID_Code IS NULL THEN '000000000' 
  ELSE NM1.NM109_ID_Code 
 END, 
 FirstName = NM1.NM104_Name_First, 
 MiddleName = NM1.NM105_Name_Middle, 
 LastName = NM1.NM103_Name_Last_Org_Name 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834NM1 NM1 
  ON NM1.ParentRecordID = OEBB.ParentRecordID 
  AND NM1.mapJobsID = OEBB.mapJobsID 
  AND NM1.mapEmployersID = OEBB.mapEmployersID 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND NM1.NM101_Entity_ID_Code = 'IL' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 20 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add NM1 Records to DataOutOEBBeEnroll2' 
 
/************************************************************************* 
 Add DMG Records to DataOutOEBBeEnroll2 
*************************************************************************/ 
UPDATE OEBB 
SET Gender = DMG.DMG03_Gender_Code, 
 DateOfBirth = Convert(varchar(10), Convert(datetime, DMG.DMG02_Date_Time_Period),121) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834DMG DMG 
  ON DMG.ParentRecordID = OEBB.ParentRecordID 
  AND DMG.mapJobsID = OEBB.mapJobsID 
  AND DMG.mapEmployersID = OEBB.mapEmployersID 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 30 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add DMG Records to DataOutOEBBeEnroll2' 
 
/************************************************************************* 
 Add REF Records to DataOutOEBBeEnroll2 
*************************************************************************/ 
UPDATE OEBB 
SET MemberLocation = LEFT(REF.REF02_Reference_Ident, 4) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834REF REF 
  ON REF.mapJobsID = OEBB.mapJobsID 
  AND REF.mapEmployersID = OEBB.mapEmployersID 
  AND REF.ParentRecordID = OEBB.ParentRecordID 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND REF.REF01_Reference_Ident_Qual = 'DX' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 40 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add REF Records to DataOutOEBBeEnroll2' 
 
/************************************************************************* 
 Add Residential Addresses to DataOutOEBBeEnroll2 
*************************************************************************/ 
UPDATE OEBB 
SET Address1 = N3.N301_Address_Information, 
 Address2 = N3.N302_Address_Information, 
 City = N4.N401_City_Name, 
 State = N4.N402_State_Or_Prov_Code, 
 PostalCode = N4.N403_Postal_Code 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834N3 N3 
  ON N3.ParentRecordID = OEBB.ParentRecordID 
  AND N3.mapJobsID = OEBB.mapJobsID 
  AND N3.mapEmployersID = OEBB.mapEmployersID 
 INNER JOIN DataIn834N4 N4 
  ON N4.ParentRecordID = OEBB.ParentRecordID 
  AND N4.mapJobsID = OEBB.mapJobsID 
  AND N4.mapEmployersID = OEBB.mapEmployersID 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND N3.mapLoopID = @intLoopID2100A 
 AND N4.mapLoopID = @intLoopID2100A 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 50 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add Residential Addresses to DataOutOEBBeEnroll2' 
 
/************************************************************************* 
 Add Mailing Addresses to DataOutOEBBeEnroll2 
*************************************************************************/ 
UPDATE OEBB 
SET Address1 = N3.N301_Address_Information, 
 Address2 = N3.N302_Address_Information, 
 City = N4.N401_City_Name, 
 State = N4.N402_State_Or_Prov_Code, 
 PostalCode = N4.N403_Postal_Code 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834N3 N3 
  ON N3.ParentRecordID = OEBB.ParentRecordID 
  AND N3.mapJobsID = OEBB.mapJobsID 
  AND N3.mapEmployersID = OEBB.mapEmployersID 
 INNER JOIN DataIn834N4 N4 
  ON N4.ParentRecordID = OEBB.ParentRecordID 
  AND N4.mapJobsID = OEBB.mapJobsID 
  AND N4.mapEmployersID = OEBB.mapEmployersID 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND N3.mapLoopID = @intLoopID2100C 
 AND N4.mapLoopID = @intLoopID2100C 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 60 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add Mailing Addresses to DataOutOEBBeEnroll2' 
 
/************************************************************************* 
 Add Date Of Hire to DataOutOEBBeEnroll2 
*************************************************************************/ 
UPDATE OEBB 
SET DateOfHire = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = OEBB.mapJobsID 
  AND DTP.mapEmployersID = OEBB.mapEmployersID 
  AND DTP.ParentRecordID = OEBB.ParentRecordID 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '336' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 70 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add Date Of Hire to DataOutOEBBeEnroll2' 
 
/************************************************************************* 
 Add Termination Date to DataOutOEBBeEnroll2 
*************************************************************************/ 
UPDATE OEBB 
SET TerminationDate = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121), 
 TerminationReason = 'TE' 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = OEBB.mapJobsID 
  AND DTP.mapEmployersID = OEBB.mapEmployersID 
  AND DTP.ParentRecordID = OEBB.ParentRecordID 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '337' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 80 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add Termination Date to DataOutOEBBeEnroll2' 
 
/************************************************************************* 
 Division and Class Mapping - 1 
*************************************************************************/ 
UPDATE OEBB 
SET Division = DCM.Division, 
 Class = DCM.Class 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834REF REF 
  ON REF.mapJobsID = OEBB.mapJobsID 
  AND REF.mapEmployersID = OEBB.mapEmployersID 
  AND REF.ParentRecordID = OEBB.ParentRecordID 
 INNER JOIN DataIn834HD HD 
  ON HD.mapJobsID = OEBB.mapJobsID 
  AND HD.mapEmployersID = OEBB.mapEmployersID 
  AND HD.ParentRecordID = OEBB.ParentRecordID 
 INNER JOIN carOEBBDivAndClassMap DCM 
  ON DCM.AgencyNumber = LEFT(REF.REF02_Reference_Ident, 4) 
  AND DCM.EmploymentType = RIGHT(REF.REF02_Reference_Ident, 2) 
  AND DCM.MemberType = SUBSTRING(REF.REF02_Reference_Ident, 5, 2) 
  AND DCM.PlanCode = HD.HD04_Plan_Cvrg_Description 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND REF.REF01_Reference_Ident_Qual = 'DX' 
 AND HD.ProcessOrder = 1 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 90 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Division and Class Mapping' 
 
/************************************************************************* 
 Check for Invalid Division and Class Mapping 
*************************************************************************/ 
SET @intDivClassErr = 0 
 
SELECT @intDivClassErr = COUNT(*) 
FROM DataOutOEBBeEnroll2 OEBB 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND (OEBB.Division IS NULL OR OEBB.Class IS NULL) 
 
IF(@intDivClassErr > 0) 
 BEGIN 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Job HALTED - Invalid Class and/or Division Mapping', 0, 0 
  RAISERROR('Job HALTED - Invalid Class and/or Division Mapping', 16, 1) 
  RETURN 
 END 
 
/************************************************************************* 
 Add Terminated Employee Voluntary Coverage 
*************************************************************************/ 
--PlanCode, BenefitSelectionAmount, BenefitID, BenefitTermDate 
UPDATE OEBB 
SET eevPlanCodeTerm = PCM.PlanCode, 
 eevBenefitSelectionAmountTerm = PCM.Amount, 
 eevBenefitIDTerm = 'TE', 
 eevBenefitTerminationDateTerm = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834HD HD 
  ON HD.mapJobsID = OEBB.mapJobsID 
  AND HD.mapEmployersID = OEBB.mapEmployersID 
  AND HD.ParentRecordID = OEBB.ParentRecordID 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = OEBB.mapJobsID 
  AND DTP.mapEmployersID = OEBB.mapEmployersID 
  AND DTP.ParentRecordID = HD.RecordID 
 INNER JOIN DataIn834REF REF 
  ON REF.mapJobsID = OEBB.mapJobsID 
  AND REF.mapEmployersID = OEBB.mapEmployersID 
  AND REF.ParentRecordID = HD.RecordID 
 INNER JOIN carOEBBPlanCodeMap PCM 
  ON LEFT(PCM.TierCode, 2) = LEFT(REF.REF02_Reference_Ident, 2) 
  AND LEFT(PCM.Amount, 1) = SUBSTRING(REF.REF02_Reference_Ident, 3, 1) 
  AND PCM.Duration = SUBSTRING(REF.REF02_Reference_Ident, 4, 1) 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '349' 
 AND HD.HD04_Plan_Cvrg_Description = 'LTCEPV' 
 AND HD.AdditionalInformation = 'T' 
 
--BenefitEffectiveDate 
UPDATE OEBB 
SET eevBenefitEffectiveDateTerm = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834HD HD 
  ON HD.mapJobsID = OEBB.mapJobsID 
  AND HD.mapEmployersID = OEBB.mapEmployersID 
  AND HD.ParentRecordID = OEBB.ParentRecordID 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = OEBB.mapJobsID 
  AND DTP.mapEmployersID = OEBB.mapEmployersID 
  AND DTP.ParentRecordID = HD.RecordID 
 INNER JOIN DataIn834REF REF 
  ON REF.mapJobsID = OEBB.mapJobsID 
  AND REF.mapEmployersID = OEBB.mapEmployersID 
  AND REF.ParentRecordID = HD.RecordID 
 INNER JOIN carOEBBPlanCodeMap PCM 
  ON LEFT(PCM.TierCode, 2) = LEFT(REF.REF02_Reference_Ident, 2) 
  AND LEFT(PCM.Amount, 1) = SUBSTRING(REF.REF02_Reference_Ident, 3, 1) 
  AND PCM.Duration = SUBSTRING(REF.REF02_Reference_Ident, 4, 1) 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '348' 
 AND HD.HD04_Plan_Cvrg_Description = 'LTCEPV' 
 AND HD.AdditionalInformation = 'T' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 100 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add Terminated Employee Voluntary Coverage' 
 
/************************************************************************* 
 Add Active Employee Voluntary Coverage 
*************************************************************************/ 
--PlanCode, BenefitSelectionAmount, BenefitID, BenefitEffectiveDate 
UPDATE OEBB 
SET eevPlanCodeActive = PCM.PlanCode, 
 eevBenefitSelectionAmountActive = PCM.Amount, 
 eevBenefitIDActive = 'TE', 
 eevBenefitEffectiveDateActive = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834HD HD 
  ON HD.mapJobsID = OEBB.mapJobsID 
  AND HD.mapEmployersID = OEBB.mapEmployersID 
  AND HD.ParentRecordID = OEBB.ParentRecordID 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = OEBB.mapJobsID 
  AND DTP.mapEmployersID = OEBB.mapEmployersID 
  AND DTP.ParentRecordID = HD.RecordID 
 INNER JOIN DataIn834REF REF 
  ON REF.mapJobsID = OEBB.mapJobsID 
  AND REF.mapEmployersID = OEBB.mapEmployersID 
  AND REF.ParentRecordID = HD.RecordID 
 INNER JOIN carOEBBPlanCodeMap PCM 
  ON LEFT(PCM.TierCode, 2) = LEFT(REF.REF02_Reference_Ident, 2) 
  AND LEFT(PCM.Amount, 1) = SUBSTRING(REF.REF02_Reference_Ident, 3, 1) 
  AND PCM.Duration = SUBSTRING(REF.REF02_Reference_Ident, 4, 1) 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '348' 
 AND HD.HD04_Plan_Cvrg_Description = 'LTCEPV' 
 AND HD.AdditionalInformation = 'A' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 110 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add Active Employee Voluntary Coverage' 
 
/************************************************************************* 
 Add Terminated Employee Mandatory Coverage 
*************************************************************************/ 
--PlanCode, BenefitSelectionAmount, BenefitID, BenefitTermDate 
UPDATE OEBB 
SET eemPlanCodeTerm = PCM.PlanCode, 
 eemBenefitSelectionAmountTerm = PCM.Amount, 
 eemBenefitIDTerm = 'TE', 
 eemBenefitTerminationDateTerm = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834HD HD 
  ON HD.mapJobsID = OEBB.mapJobsID 
  AND HD.mapEmployersID = OEBB.mapEmployersID 
  AND HD.ParentRecordID = OEBB.ParentRecordID 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = OEBB.mapJobsID 
  AND DTP.mapEmployersID = OEBB.mapEmployersID 
  AND DTP.ParentRecordID = HD.RecordID 
 INNER JOIN DataIn834REF REF 
  ON REF.mapJobsID = OEBB.mapJobsID 
  AND REF.mapEmployersID = OEBB.mapEmployersID 
  AND REF.ParentRecordID = HD.RecordID 
 INNER JOIN carOEBBPlanCodeMap PCM 
  ON LEFT(PCM.TierCode, 2) = LEFT(REF.REF02_Reference_Ident, 2) 
  AND LEFT(PCM.Amount, 1) = SUBSTRING(REF.REF02_Reference_Ident, 3, 1) 
  AND PCM.Duration = SUBSTRING(REF.REF02_Reference_Ident, 4, 1) 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '349' 
 AND HD.HD04_Plan_Cvrg_Description = 'LTCEPM' 
 AND HD.AdditionalInformation = 'T' 
 
--BenefitEffectiveDate 
UPDATE OEBB 
SET eemBenefitEffectiveDateTerm = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834HD HD 
  ON HD.mapJobsID = OEBB.mapJobsID 
  AND HD.mapEmployersID = OEBB.mapEmployersID 
  AND HD.ParentRecordID = OEBB.ParentRecordID 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = OEBB.mapJobsID 
  AND DTP.mapEmployersID = OEBB.mapEmployersID 
  AND DTP.ParentRecordID = HD.RecordID 
 INNER JOIN DataIn834REF REF 
  ON REF.mapJobsID = OEBB.mapJobsID 
  AND REF.mapEmployersID = OEBB.mapEmployersID 
  AND REF.ParentRecordID = HD.RecordID 
 INNER JOIN carOEBBPlanCodeMap PCM 
  ON LEFT(PCM.TierCode, 2) = LEFT(REF.REF02_Reference_Ident, 2) 
  AND LEFT(PCM.Amount, 1) = SUBSTRING(REF.REF02_Reference_Ident, 3, 1) 
  AND PCM.Duration = SUBSTRING(REF.REF02_Reference_Ident, 4, 1) 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '348' 
 AND HD.HD04_Plan_Cvrg_Description = 'LTCEPM' 
 AND HD.AdditionalInformation = 'T' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 120 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add Terminated Employee Mandatory Coverage' 
 
/************************************************************************* 
 Add Active Employee Mandatory Coverage 
*************************************************************************/ 
--PlanCode, BenefitSelectionAmount, BenefitID, BenefitEffectiveDate 
UPDATE OEBB 
SET eemPlanCodeActive = PCM.PlanCode, 
 eemBenefitSelectionAmountActive = PCM.Amount, 
 eemBenefitIDActive = 'TE', 
 eemBenefitEffectiveDateActive = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834HD HD 
  ON HD.mapJobsID = OEBB.mapJobsID 
  AND HD.mapEmployersID = OEBB.mapEmployersID 
  AND HD.ParentRecordID = OEBB.ParentRecordID 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = OEBB.mapJobsID 
  AND DTP.mapEmployersID = OEBB.mapEmployersID 
  AND DTP.ParentRecordID = HD.RecordID 
 INNER JOIN DataIn834REF REF 
  ON REF.mapJobsID = OEBB.mapJobsID 
  AND REF.mapEmployersID = OEBB.mapEmployersID 
  AND REF.ParentRecordID = HD.RecordID 
 INNER JOIN carOEBBPlanCodeMap PCM 
  ON LEFT(PCM.TierCode, 2) = LEFT(REF.REF02_Reference_Ident, 2) 
  AND LEFT(PCM.Amount, 1) = SUBSTRING(REF.REF02_Reference_Ident, 3, 1) 
  AND PCM.Duration = SUBSTRING(REF.REF02_Reference_Ident, 4, 1) 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '348' 
 AND HD.HD04_Plan_Cvrg_Description = 'LTCEPM' 
 AND HD.AdditionalInformation = 'A' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 130 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add Active Employee Mandatory Coverage' 
 
/************************************************************************* 
 Add Terminated Spouse Coverage 
*************************************************************************/ 
--PlanCode, BenefitSelectionAmount, BenefitID, BenefitTermDate 
UPDATE OEBB 
SET spousePlanCodeTerm = PCM.PlanCode, 
 spouseBenefitSelectionAmountTerm = PCM.Amount, 
 spouseBenefitIDTerm = 'TS', 
 spouseBenefitTerminationDateTerm = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834HD HD 
  ON HD.mapJobsID = OEBB.mapJobsID 
  AND HD.mapEmployersID = OEBB.mapEmployersID 
  AND HD.ParentRecordID = OEBB.ParentRecordID 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = OEBB.mapJobsID 
  AND DTP.mapEmployersID = OEBB.mapEmployersID 
  AND DTP.ParentRecordID = HD.RecordID 
 INNER JOIN DataIn834REF REF 
  ON REF.mapJobsID = OEBB.mapJobsID 
  AND REF.mapEmployersID = OEBB.mapEmployersID 
  AND REF.ParentRecordID = HD.RecordID 
 INNER JOIN carOEBBPlanCodeMap PCM 
  ON LEFT(PCM.TierCode, 2) = LEFT(REF.REF02_Reference_Ident, 2) 
  AND LEFT(PCM.Amount, 1) = SUBSTRING(REF.REF02_Reference_Ident, 3, 1) 
  AND PCM.Duration = SUBSTRING(REF.REF02_Reference_Ident, 4, 1) 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '349' 
 AND HD.HD04_Plan_Cvrg_Description = 'LTCSPV' 
 AND HD.AdditionalInformation = 'T' 
 
--BenefitEffectiveDate 
UPDATE OEBB 
SET spouseBenefitEffectiveDateTerm = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834HD HD 
  ON HD.mapJobsID = OEBB.mapJobsID 
  AND HD.mapEmployersID = OEBB.mapEmployersID 
  AND HD.ParentRecordID = OEBB.ParentRecordID 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = OEBB.mapJobsID 
  AND DTP.mapEmployersID = OEBB.mapEmployersID 
  AND DTP.ParentRecordID = HD.RecordID 
 INNER JOIN DataIn834REF REF 
  ON REF.mapJobsID = OEBB.mapJobsID 
  AND REF.mapEmployersID = OEBB.mapEmployersID 
  AND REF.ParentRecordID = HD.RecordID 
 INNER JOIN carOEBBPlanCodeMap PCM 
  ON LEFT(PCM.TierCode, 2) = LEFT(REF.REF02_Reference_Ident, 2) 
  AND LEFT(PCM.Amount, 1) = SUBSTRING(REF.REF02_Reference_Ident, 3, 1) 
  AND PCM.Duration = SUBSTRING(REF.REF02_Reference_Ident, 4, 1) 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '348' 
 AND HD.HD04_Plan_Cvrg_Description = 'LTCSPV' 
 AND HD.AdditionalInformation = 'T' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 140 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add Terminated Spouse Coverage' 
 
/************************************************************************* 
 Add Active Employee Mandatory Coverage 
*************************************************************************/ 
--PlanCode, BenefitSelectionAmount, BenefitID, BenefitEffectiveDate 
UPDATE OEBB 
SET spousePlanCodeActive = PCM.PlanCode, 
 spouseBenefitSelectionAmountActive = PCM.Amount, 
 spouseBenefitIDActive = 'TS', 
 spouseBenefitEffectiveDateActive = Convert(varchar(10), Convert(datetime, DTP.DTP03_Date_Time_Period),121) 
FROM DataOutOEBBeEnroll2 OEBB 
 INNER JOIN DataIn834HD HD 
  ON HD.mapJobsID = OEBB.mapJobsID 
  AND HD.mapEmployersID = OEBB.mapEmployersID 
  AND HD.ParentRecordID = OEBB.ParentRecordID 
 INNER JOIN DataIn834DTP DTP 
  ON DTP.mapJobsID = OEBB.mapJobsID 
  AND DTP.mapEmployersID = OEBB.mapEmployersID 
  AND DTP.ParentRecordID = HD.RecordID 
 INNER JOIN DataIn834REF REF 
  ON REF.mapJobsID = OEBB.mapJobsID 
  AND REF.mapEmployersID = OEBB.mapEmployersID 
  AND REF.ParentRecordID = HD.RecordID 
 INNER JOIN carOEBBPlanCodeMap PCM 
  ON LEFT(PCM.TierCode, 2) = LEFT(REF.REF02_Reference_Ident, 2) 
  AND LEFT(PCM.Amount, 1) = SUBSTRING(REF.REF02_Reference_Ident, 3, 1) 
  AND PCM.Duration = SUBSTRING(REF.REF02_Reference_Ident, 4, 1) 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND DTP.DTP01_Date_Time_Qualifier = '348' 
 AND HD.HD04_Plan_Cvrg_Description = 'LTCSPV' 
 AND HD.AdditionalInformation = 'A' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 150 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add Active Spouse Coverage' 
 
/************************************************************************* 
 Remove Soft Spaces 
*************************************************************************/ 
 
UPDATE OEBB 
SET Policy = REPLACE(Policy , CHAR(13), CHAR(32)), 
 Division = REPLACE(Division , CHAR(13), CHAR(32)), 
 MemberID = REPLACE(MemberID , CHAR(13), CHAR(32)), 
 Address1 = REPLACE(Address1 , CHAR(13), CHAR(32)), 
 Address2 = REPLACE(Address2 , CHAR(13), CHAR(32)), 
 City = REPLACE(City , CHAR(13), CHAR(32)), 
 State = REPLACE(State , CHAR(13), CHAR(32)), 
 Country = REPLACE(Country , CHAR(13), CHAR(32)), 
 PostalCode = REPLACE(PostalCode , CHAR(13), CHAR(32)), 
 DateOfHire = REPLACE(DateOfHire , CHAR(13), CHAR(32)), 
 TerminationDate = REPLACE(TerminationDate , CHAR(13), CHAR(32)), 
 TerminationReason = REPLACE(TerminationReason , CHAR(13), CHAR(32)), 
 MemberLocation = REPLACE(MemberLocation , CHAR(13), CHAR(32)), 
 NewMemberID = REPLACE(NewMemberID , CHAR(13), CHAR(32)), 
 FirstName = REPLACE(FirstName , CHAR(13), CHAR(32)), 
 MiddleName = REPLACE(MiddleName , CHAR(13), CHAR(32)), 
 LastName = REPLACE(LastName , CHAR(13), CHAR(32)), 
 Suffix = REPLACE(Suffix , CHAR(13), CHAR(32)), 
 Gender = REPLACE(Gender , CHAR(13), CHAR(32)), 
 DateOfBirth = REPLACE(DateOfBirth , CHAR(13), CHAR(32)), 
 Class = REPLACE(Class , CHAR(13), CHAR(32)), 
 SignatureDate = REPLACE(SignatureDate , CHAR(13), CHAR(32)), 
 EffectiveDate = REPLACE(EffectiveDate , CHAR(13), CHAR(32)), 
 AddType = REPLACE(AddType , CHAR(13), CHAR(32)), 
 eevBenefitIDTerm = REPLACE(eevBenefitIDTerm , CHAR(13), CHAR(32)), 
 eevPlanCodeTerm = REPLACE(eevPlanCodeTerm , CHAR(13), CHAR(32)), 
 eevBenefitEffectiveDateTerm = REPLACE(eevBenefitEffectiveDateTerm , CHAR(13), CHAR(32)), 
 eevBenefitTerminationDateTerm = REPLACE(eevBenefitTerminationDateTerm , CHAR(13), CHAR(32)), 
 eevBenefitSelectionAmountTerm = REPLACE(eevBenefitSelectionAmountTerm , CHAR(13), CHAR(32)), 
 eevBenefitSelectionTerm = REPLACE(eevBenefitSelectionTerm , CHAR(13), CHAR(32)), 
 eevBenefitIDActive = REPLACE(eevBenefitIDActive , CHAR(13), CHAR(32)), 
 eevPlanCodeActive = REPLACE(eevPlanCodeActive , CHAR(13), CHAR(32)), 
 eevBenefitEffectiveDateActive = REPLACE(eevBenefitEffectiveDateActive , CHAR(13), CHAR(32)), 
 eevBenefitTerminationDateActive = REPLACE(eevBenefitTerminationDateActive , CHAR(13), CHAR(32)), 
 eevBenefitSelectionAmountActive = REPLACE(eevBenefitSelectionAmountActive , CHAR(13), CHAR(32)), 
 eevBenefitSelectionActive = REPLACE(eevBenefitSelectionActive , CHAR(13), CHAR(32)), 
 eemBenefitIDTerm = REPLACE(eemBenefitIDTerm , CHAR(13), CHAR(32)), 
 eemPlanCodeTerm = REPLACE(eemPlanCodeTerm , CHAR(13), CHAR(32)), 
 eemBenefitEffectiveDateTerm = REPLACE(eemBenefitEffectiveDateTerm , CHAR(13), CHAR(32)), 
 eemBenefitTerminationDateTerm = REPLACE(eemBenefitTerminationDateTerm , CHAR(13), CHAR(32)), 
 eemBenefitSelectionAmountTerm = REPLACE(eemBenefitSelectionAmountTerm , CHAR(13), CHAR(32)), 
 eemBenefitSelectionTerm = REPLACE(eemBenefitSelectionTerm , CHAR(13), CHAR(32)), 
 eemBenefitIDActive = REPLACE(eemBenefitIDActive , CHAR(13), CHAR(32)), 
 eemPlanCodeActive = REPLACE(eemPlanCodeActive , CHAR(13), CHAR(32)), 
 eemBenefitEffectiveDateActive = REPLACE(eemBenefitEffectiveDateActive , CHAR(13), CHAR(32)), 
 eemBenefitTerminationDateActive = REPLACE(eemBenefitTerminationDateActive , CHAR(13), CHAR(32)), 
 eemBenefitSelectionAmountActive = REPLACE(eemBenefitSelectionAmountActive , CHAR(13), CHAR(32)), 
 eemBenefitSelectionActive = REPLACE(eemBenefitSelectionActive , CHAR(13), CHAR(32)), 
 spouseBenefitIDTerm = REPLACE(spouseBenefitIDTerm , CHAR(13), CHAR(32)), 
 spousePlanCodeTerm = REPLACE(spousePlanCodeTerm , CHAR(13), CHAR(32)), 
 spouseBenefitEffectiveDateTerm = REPLACE(spouseBenefitEffectiveDateTerm , CHAR(13), CHAR(32)), 
 spouseBenefitTerminationDateTerm = REPLACE(spouseBenefitTerminationDateTerm , CHAR(13), CHAR(32)), 
 spouseBenefitSelectionAmountTerm = REPLACE(spouseBenefitSelectionAmountTerm , CHAR(13), CHAR(32)), 
 spouseBenefitSelectionTerm = REPLACE(spouseBenefitSelectionTerm , CHAR(13), CHAR(32)), 
 spouseBenefitIDActive = REPLACE(spouseBenefitIDActive , CHAR(13), CHAR(32)), 
 spousePlanCodeActive = REPLACE(spousePlanCodeActive , CHAR(13), CHAR(32)), 
 spouseBenefitEffectiveDateActive = REPLACE(spouseBenefitEffectiveDateActive , CHAR(13), CHAR(32)), 
 spouseBenefitTerminationDateActive = REPLACE(spouseBenefitTerminationDateActive , CHAR(13), CHAR(32)), 
 spouseBenefitSelectionAmountActive = REPLACE(spouseBenefitSelectionAmountActive , CHAR(13), CHAR(32)), 
 spouseBenefitSelectionActive= REPLACE(spouseBenefitSelectionActive, CHAR(13), CHAR(32)) 
FROM DataOutOEBBeEnroll2 OEBB 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 
/************************************************************************* 
 Add-Back terms to the DO table if the term columns are NULL and the 
 archive contains a term record 
*************************************************************************/ 
 
--employee voluntary term 
UPDATE DO 
SET DO.AdditionalInformation = CASE 
  WHEN DO.AdditionalInformation IS NULL THEN '1' 
  ELSE DO.AdditionalInformation + '1' 
 END, 
 DO.eevBenefitIDTerm = ADO.eevBenefitIDTerm, 
 DO.eevPlanCodeTerm = ADO.eevPlanCodeTerm, 
 DO.eevBenefitEffectiveDateTerm = ADO.eevBenefitEffectiveDateTerm, 
 DO.eevBenefitTerminationDateTerm = ADO.eevBenefitTerminationDateTerm, 
 DO.eevBenefitSelectionAmountTerm = ADO.eevBenefitSelectionAmountTerm 
FROM DataOutOEBBeEnroll2 DO 
 INNER JOIN ArchiveDataOutOEBBeEnroll2 ADO 
  ON ADO.EmployeeID = DO.EmployeeID 
  AND ADO.mapJobsID = DO.mapJobsID 
  AND ADO.mapEmployersID = DO.mapEmployersID 
WHERE DO.mapJobsID = @intJobsID 
 AND DO.mapEmployersID = @intEmployersID 
 AND DO.ActionFlag IS NULL 
 AND (DO.eevBenefitIDTerm IS NULL 
  AND DO.eevPlanCodeTerm IS NULL 
  AND DO.eevBenefitEffectiveDateTerm IS NULL 
  AND DO.eevBenefitTerminationDateTerm IS NULL 
  AND DO.eevBenefitSelectionAmountTerm IS NULL) 
 AND (ADO.eevBenefitIDTerm IS NOT NULL 
  AND ADO.eevPlanCodeTerm IS NOT NULL 
  AND ADO.eevBenefitEffectiveDateTerm IS NOT NULL 
  AND ADO.eevBenefitTerminationDateTerm IS NOT NULL 
  AND ADO.eevBenefitSelectionAmountTerm IS NOT NULL) 
 AND (ADO.ActionFlag <> 'M' 
   OR ADO.ActionFlag IS NULL) 
 
--employee mandatory term 
UPDATE DO 
SET DO.AdditionalInformation = CASE 
  WHEN DO.AdditionalInformation IS NULL THEN '2' 
  ELSE DO.AdditionalInformation + '2' 
 END, 
 DO.eemBenefitIDTerm = ADO.eemBenefitIDTerm, 
 DO.eemPlanCodeTerm = ADO.eemPlanCodeTerm, 
 DO.eemBenefitEffectiveDateTerm = ADO.eemBenefitEffectiveDateTerm, 
 DO.eemBenefitTerminationDateTerm = ADO.eemBenefitTerminationDateTerm, 
 DO.eemBenefitSelectionAmountTerm = ADO.eemBenefitSelectionAmountTerm 
FROM DataOutOEBBeEnroll2 DO 
 INNER JOIN ArchiveDataOutOEBBeEnroll2 ADO 
  ON DO.EmployeeID = ADO.EmployeeID 
  AND ADO.mapJobsID = DO.mapJobsID 
  AND ADO.mapEmployersID = DO.mapEmployersID 
WHERE DO.mapJobsID = @intJobsID 
 AND DO.mapEmployersID = @intEmployersID 
 AND DO.ActionFlag IS NULL 
 AND (DO.eemBenefitIDTerm IS NULL 
  AND DO.eemPlanCodeTerm IS NULL 
  AND DO.eemBenefitEffectiveDateTerm IS NULL 
  AND DO.eemBenefitTerminationDateTerm IS NULL 
  AND DO.eemBenefitSelectionAmountTerm IS NULL) 
 AND (ADO.eemBenefitIDTerm IS NOT NULL 
  AND ADO.eemPlanCodeTerm IS NOT NULL 
  AND ADO.eemBenefitEffectiveDateTerm IS NOT NULL 
  AND ADO.eemBenefitTerminationDateTerm IS NOT NULL 
  AND ADO.eemBenefitSelectionAmountTerm IS NOT NULL) 
 AND (ADO.ActionFlag <> 'M' 
   OR ADO.ActionFlag IS NULL) 
 
--spouse voluntary term 
UPDATE DO 
SET DO.AdditionalInformation = CASE 
  WHEN DO.AdditionalInformation IS NULL THEN '3' 
  ELSE DO.AdditionalInformation + '3' 
 END, 
 DO.spouseBenefitIDTerm = ADO.spouseBenefitIDTerm, 
 DO.spousePlanCodeTerm = ADO.spousePlanCodeTerm, 
 DO.spouseBenefitEffectiveDateTerm = ADO.spouseBenefitEffectiveDateTerm, 
 DO.spouseBenefitTerminationDateTerm = ADO.spouseBenefitTerminationDateTerm, 
 DO.spouseBenefitSelectionAmountTerm = ADO.spouseBenefitSelectionAmountTerm 
FROM DataOutOEBBeEnroll2 DO 
 INNER JOIN ArchiveDataOutOEBBeEnroll2 ADO 
  ON DO.EmployeeID = ADO.EmployeeID 
  AND ADO.mapJobsID = DO.mapJobsID 
  AND ADO.mapEmployersID = DO.mapEmployersID 
WHERE DO.mapJobsID = @intJobsID 
 AND DO.mapEmployersID = @intEmployersID 
 AND DO.ActionFlag IS NULL 
 AND (DO.spouseBenefitIDTerm IS NULL 
  AND DO.spousePlanCodeTerm IS NULL 
  AND DO.spouseBenefitEffectiveDateTerm IS NULL 
  AND DO.spouseBenefitTerminationDateTerm IS NULL 
  AND DO.spouseBenefitSelectionAmountTerm IS NULL) 
 AND (ADO.spouseBenefitIDTerm IS NOT NULL 
  AND ADO.spousePlanCodeTerm IS NOT NULL 
  AND ADO.spouseBenefitEffectiveDateTerm IS NOT NULL 
  AND ADO.spouseBenefitTerminationDateTerm IS NOT NULL 
  AND ADO.spouseBenefitSelectionAmountTerm IS NOT NULL) 
 AND (ADO.ActionFlag <> 'M' 
   OR ADO.ActionFlag IS NULL) 
 
/************************************************************************* 
 Mark multiple records with ErrorFlag of 99 so it is not compared in 
 change logic 
*************************************************************************/ 
UPDATE DO 
SET ProductBaffCode = (SELECT MAX(RecordID) 
        FROM DataOutOEBBeEnroll2 DO2 
        WHERE DO2.EmployeeID = DO.EmployeeID 
       AND DO2.mapJobsID = @intJobsID 
       AND DO2.mapEmployersID = @intEmployersID) 
FROM DataOutOEBBeEnroll2 DO 
WHERE DO.mapJobsID = @intJobsID 
 AND DO.mapEmployersID = @intEmployersID 
 AND DO.ActionFlag = 'C' 
 
UPDATE DO 
SET ErrorFlag = 99 
FROM DataOutOEBBeEnroll2 DO 
WHERE DO.mapJobsID = @intJobsID 
 AND DO.mapEmployersID = @intEmployersID 
 AND DO.ActionFlag = 'C' 
 
/************************************************************************* 
 Change Logic 
*************************************************************************/ 
IF @intTrackChanges = 1 
 BEGIN 
  /***************************************************************** 
    Flag the New Records with a N and changes with a C 
  *****************************************************************/ 
 
  EXEC sp_Change_Mark_New_Records  @intEmployersId, 
           @intJobsID, 
           'AND (B.ActionFlag <> ''M'' OR B.ActionFlag IS NULL)', 
            0, 
            0, 
          'EmployeeID' 
 
  IF @@ERROR != 0 
   BEGIN 
    SET @intError = 200 
    GOTO ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_Change_Mark_New_Records' 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Track Changes Logic' 
 
 END 
 
/************************************************************************* 
 Log Data Changes 
*************************************************************************/ 
 
EXEC sp_br_ChangeReport_OEBB_eEnroll2 @intEmployersID, 
          @intJobsID, 
          @intLogLoadID, 
          'DataOutOEBBeEnroll2', 
          'ArchiveDataOutOEBBeEnroll2', 
          'MemberId', 
          '''mapEmployersID'', 
          ''mapJobsID'', 
          ''mapFileLoadLogID'', 
          ''RecordID'', 
          ''PersonsID'', 
          ''SubscriberMapperID'', 
          ''IsSubscriber'', 
          ''PersonsMapperID'', 
          ''DependentsMapperID'', 
          ''MapperID'', 
          ''EmployeeID'', 
          ''ParentRecordID'', 
          ''eEnroll2Count'', 
          ''ProductBAFFCode'', 
          ''OptionBAFFCode'', 
          ''CoverageLevelBAFFCode'', 
          ''AdditionalInformation'', 
          ''CampusProductsID'', 
          ''CampusOptionsID'', 
          ''CampuseeCoverageLevelsID'', 
          ''ProcessOrder'', 
          ''IncludeInFile'', 
          ''ArchiveData'', 
          ''ErrorFlag'', 
 
          ''ActionFlag''' 
 
DELETE FROM mapChangesReport 
WHERE mapJobsID = @intJobsID 
 
IF(SELECT COUNT(*) FROM mapLogOEBBChanges WHERE mapJobsID = @intJobsID AND mapEmployersID = @intEmployersId AND mapFileLoadLogID  =  @intLogLoadID ) > 0 
BEGIN 
 INSERT  INTO mapChangesReport 
 SELECT  DISTINCT 
   mlc.[mapEmployersID], 
   mlc.[mapJobsID], 
   REPLACE(DO.[MemberID] , CHAR(13), CHAR(32)), 
   DO.[FirstName], 
   DO.[LastName], 
   mlc.[FieldName], 
   mlc.[NewFieldValue], 
   mlc.[CurrentFieldValue], 
   GETDATE() 
 FROM  mapLogOEBBChanges AS mlc 
   INNER JOIN DataOutOEBBeEnroll2 AS DO 
    ON mlc.mapJobsID = DO.mapJobsID 
    AND mlc.TableID = DO.MemberId 
 WHERE  mlc.[mapJobsID]   =  @intJobsID 
 AND   mlc.[mapFileLoadLogID]  =  @intLogLoadID 
END 
ELSE 
BEGIN 
 INSERT INTO mapChangesReport 
    (mapEmployersID, mapJobsID, SSN, FirstName, LastName, FieldName, CurrentFieldValue, NewFieldValue, DataChangeDate) 
 VALUES 
 (@intEmployersID,@intJobsID,'NO CHANGES',' ',' ','',NULL,NULL,GETDATE()) 
END 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 205 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Log Data Changes' 
 
/************************************************************************* 
 Remove Error Flag from Multiple Employee Records So Changes are Archived 
*************************************************************************/ 
UPDATE DO 
SET ErrorFlag = NULL, 
 ActionFlag = CASE 
  WHEN ActionFlag IS NULL THEN 'C' 
  ELSE ActionFlag 
 END 
FROM DataOutOEBBeEnroll2 DO 
WHERE DO.mapJobsID = @intJobsID 
 AND DO.mapEmployersID = @intEmployersID 
 AND DO.ErrorFlag = 99 
 
UPDATE DO 
SET ActionFlag = 'M' 
FROM DataOutOEBBeEnroll2 DO 
WHERE DO.mapJobsID = @intJobsID 
 AND DO.mapEmployersID = @intEmployersID 
 AND DO.ActionFlag = 'C' 
 AND DO.ProductBAFFCode IS NOT NULL 
 AND DO.RecordID <> DO.ProductBAFFCode 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 207 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Remove Error Flag from Multiple Employee Records So Changes are Archived' 
 
/************************************************************************* 
 Set NewMemberID for MemberID changes 
*************************************************************************/ 
UPDATE DO 
SET NewMemberID = DO.MemberID, 
 MemberID = ADO.MemberID 
FROM DataOutOEBBeEnroll2 DO 
 INNER JOIN ArchiveDataOutOEBBeEnroll2 ADO 
 ON DO.EmployeeID = ADO.EmployeeID 
WHERE DO.mapJobsID = @intJobsID 
 AND DO.mapEmployersID = @intEmployersID 
 AND DO.MemberID <> ADO.MemberID 
 AND DO.ActionFlag = 'C' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 210 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set NewMemberID for MemberID changes' 
 
/************************************************************************* 
 Set PriDiv for changes to Division 
*************************************************************************/ 
UPDATE DO 
SET PriDiv = ADO.Division, 
 Division = DO.Division 
FROM DataOutOEBBeEnroll2 DO 
 INNER JOIN ArchiveDataOutOEBBeEnroll2 ADO 
 ON DO.EmployeeID = ADO.EmployeeID 
WHERE DO.mapJobsID = @intJobsID 
 AND DO.mapEmployersID = @intEmployersID 
 AND DO.Division <> ADO.Division 
 AND DO.ActionFlag = 'C' 
 AND ADO.ActionFlag <> 'M' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 230 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set PriDiv for changes to Division' 
 
/************************************************************************* 
 Remove Terms that were Add-Backs so we don't archive 
*************************************************************************/ 
 
UPDATE DO 
SET AdditionalInformation = NULL, 
 DO.eevBenefitIDTerm = CASE 
  WHEN DO.AdditionalInformation IN ('1','12','13') THEN NULL 
  ELSE DO.eevBenefitIDTerm 
 END, 
 DO.eevPlanCodeTerm = CASE 
  WHEN DO.AdditionalInformation IN ('1','12','13') THEN NULL 
  ELSE DO.eevPlanCodeTerm 
 END, 
 DO.eevBenefitEffectiveDateTerm = CASE 
  WHEN DO.AdditionalInformation IN ('1','12','13') THEN NULL 
  ELSE DO.eevBenefitEffectiveDateTerm 
 END, 
 DO.eevBenefitTerminationDateTerm = CASE 
  WHEN DO.AdditionalInformation IN ('1','12','13') THEN NULL 
  ELSE DO.eevBenefitTerminationDateTerm 
 END, 
 DO.eevBenefitSelectionAmountTerm = CASE 
  WHEN DO.AdditionalInformation IN ('1','12','13') THEN NULL 
  ELSE DO.eevBenefitSelectionAmountTerm 
 END, 
 DO.eemBenefitIDTerm = CASE 
  WHEN DO.AdditionalInformation IN ('12','2','23') THEN NULL 
  ELSE DO.eemBenefitIDTerm 
 END, 
 DO.eemPlanCodeTerm = CASE 
  WHEN DO.AdditionalInformation IN ('12','2','23') THEN NULL 
  ELSE DO.eemPlanCodeTerm 
 END, 
 DO.eemBenefitEffectiveDateTerm = CASE 
  WHEN DO.AdditionalInformation IN ('12','2','23') THEN NULL 
  ELSE DO.eemBenefitEffectiveDateTerm 
 END, 
 DO.eemBenefitTerminationDateTerm = CASE 
  WHEN DO.AdditionalInformation IN ('12','2','23') THEN NULL 
  ELSE DO.eemBenefitTerminationDateTerm 
 END, 
 DO.eemBenefitSelectionAmountTerm = CASE 
  WHEN DO.AdditionalInformation IN ('12','2','23') THEN NULL 
  ELSE DO.eemBenefitSelectionAmountTerm 
 END, 
 DO.spouseBenefitIDTerm = CASE 
  WHEN DO.AdditionalInformation IN ('13','23','3') THEN NULL 
  ELSE DO.spouseBenefitIDTerm 
 END, 
 DO.spousePlanCodeTerm = CASE 
  WHEN DO.AdditionalInformation IN ('13','23','3') THEN NULL 
  ELSE DO.spousePlanCodeTerm 
 END, 
 DO.spouseBenefitEffectiveDateTerm = CASE 
  WHEN DO.AdditionalInformation IN ('13','23','3') THEN NULL 
  ELSE DO.spouseBenefitEffectiveDateTerm 
 END, 
 DO.spouseBenefitTerminationDateTerm = CASE 
  WHEN DO.AdditionalInformation IN ('13','23','3') THEN NULL 
  ELSE DO.spouseBenefitTerminationDateTerm 
 END, 
 DO.spouseBenefitSelectionAmountTerm = CASE 
  WHEN DO.AdditionalInformation IN ('13','23','3') THEN NULL 
  ELSE DO.spouseBenefitSelectionAmountTerm 
 END 
FROM DataOutOEBBeEnroll2 DO 
WHERE DO.mapJobsID = @intJobsID     AND DO.mapEmployersID = @intEmployersID 
 AND DO.AdditionalInformation IS NOT NULL 
 
/************************************************************************* 
 Log the Changes if we are not running in Test Mode 
*************************************************************************/ 
EXEC sp_br_ArchiveDataOut @intEmployersID, 
       @intJobsID, 
       @intTestMode, 
       @intLogHistory = 1, 
       @intLogErrorsToArchive = 1 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 215 
  GOTO  ERRORHANDLER 
 END 
 
 
 
/************************************************************************* 
 Update the MemberID of the archived data for MemberID changes 
*************************************************************************/ 
If (@intTestMode = 0) 
	BEGIN
	UPDATE ArchiveDataOutOEBBeEnroll2 
	SET MemberID = NewMemberID 
	WHERE mapJobsID = @intJobsID 
	 AND mapEmployersID = @intEmployersID 
	 AND NewMemberID IS NOT NULL 
	 
	UPDATE ArchiveDataOutOEBBeEnroll2History 
	SET MemberID = NewMemberID 
	WHERE mapJobsID = @intJobsID 
	 AND mapEmployersID = @intEmployersID 
	 AND NewMemberID IS NOT NULL 
	 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update the MemberID of the archived data for MemberID changes' 
END
 
/************************************************************************* 
 Set Effective Date for new Employees 
*************************************************************************/ 
UPDATE OEBB 
SET EffectiveDate = CASE 
 WHEN OEBB.eevBenefitEffectiveDateActive IS NULL THEN OEBB.eemBenefitEffectiveDateActive 
 WHEN OEBB.eemBenefitEffectiveDateActive IS NULL THEN OEBB.eevBenefitEffectiveDateActive 
END 
FROM DataOutOEBBeEnroll2 OEBB 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND OEBB.ActionFlag = 'N' 
 
--Move eeBenefitEffectiveDate to EffectiveDate for New Employees 
UPDATE OEBB 
SET eevBenefitEffectiveDateActive = CASE 
 WHEN ISNULL(OEBB.eevBenefitEffectiveDateActive, 0) = ISNULL(OEBB.EffectiveDate, 0) 
  THEN NULL 
 ELSE eevBenefitEffectiveDateActive 
END, 
 eemBenefitEffectiveDateActive = CASE 
 WHEN ISNULL(OEBB.eemBenefitEffectiveDateActive, 0) = ISNULL(OEBB.EffectiveDate, 0) 
  THEN NULL 
 ELSE eemBenefitEffectiveDateActive 
END 
FROM DataOutOEBBeEnroll2 OEBB 
WHERE OEBB.mapJobsID = @intJobsID 
 AND OEBB.mapEmployersID = @intEmployersID 
 AND OEBB.ActionFlag = 'N' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 220 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set Effective Date for new Employees' 
 
/************************************************************************* 
 Set Record Count 
*************************************************************************/ 
 
SELECT @intRecordCount = COUNT(*) 
FROM DataOutOEBBeEnroll2 
WHERE ErrorFlag IS NULL 
 AND ActionFlag IS NOT NULL 
 AND mapJobsID = @intJobsID 
 AND mapEmployersID = @intEmployersID 
 
SELECT @intMinRecordID = MIN(RecordID) 
FROM DataOutOEBBeEnroll2 
WHERE ErrorFlag IS NULL 
 AND ActionFlag IS NOT NULL 
 AND mapJobsID = @intJobsID 
 AND mapEmployersID = @intEmployersID 
 
UPDATE OEBB 
SET eEnroll2Count = @intRecordCount 
FROM DataOutOEBBeEnroll2 OEBB 
WHERE RecordID = @intMinRecordID 
 AND mapJobsID = @intJobsID 
 AND mapEmployersID = @intEmployersID 
 
 
RETURN 
 
 
ERRORHANDLER: 
 --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 SELECT @varMessage = 
  CASE @intError 
   WHEN 5  THEN 'Error Removing Soft Spaces from DataIn834 Tables.' 
   WHEN 10 THEN 'Error Adding INS Records to DataOutOEBBeEnroll2' 
   WHEN 20 THEN 'Error Adding NM1 Records to DataOutOEBBeEnroll2' 
   WHEN 30 THEN 'Error Adding DMG Records to DataOutOEBBeEnroll2' 
   WHEN 40 THEN 'Error Adding REF Records to DataOutOEBBeEnroll2' 
   WHEN 50 THEN 'Error Adding Residential Addresses to DataOutOEBBeEnroll2' 
   WHEN 60 THEN 'Error Adding Mailing Addresses to DataOutOEBBeEnroll2' 
   WHEN 70 THEN 'Error Adding Date Of Hire to DataOutOEBBeEnroll2' 
   WHEN 80 THEN 'Error Adding Termination Date to DataOutOEBBeEnroll2' 
   WHEN 90 THEN 'Error Mapping Division and Class' 
   WHEN 100 THEN 'Error Adding Terminated Employee Voluntary Coverage' 
   WHEN 110 THEN 'Error Adding Active Employee Voluntary Coverage' 
   WHEN 120 THEN 'Error Adding Terminated Employee Mandatory Coverage' 
   WHEN 130 THEN 'Error Adding Active Employee Mandatory Coverage' 
   WHEN 140 THEN 'Error Adding Terminated Spouse Coverage' 
   WHEN 150 THEN 'Error Adding Active Spouse Coverage' 
   WHEN 200 THEN 'Error - sp_Change_Mark_New_Records' 
   WHEN 205 THEN 'Error Creating Data Change Report' 
   WHEN 207 THEN 'Error Removing Error Flag from Multiple Employee Records' 
   WHEN 210 THEN 'Error Setting NewMemberID' 
   WHEN 215 THEN 'Error - sp_br_ArchiveDataOut' 
   WHEN 220 THEN 'Error Setting Effective Date for new Employees' 
   WHEN 230 THEN 'Error Setting PriDiv for changes to Division' 
  END 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
 /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage 
 
 RAISERROR(@varMessage, 16, 1) 
 
 RETURN 

go
dba.stagetodbo
go
