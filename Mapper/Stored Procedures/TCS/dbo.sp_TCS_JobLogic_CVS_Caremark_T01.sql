CREATE PROCEDURE stage.sp_TCS_JobLogic_CVS_Caremark_T01 
 ( 
  @intEmployersID   as int, 
  @intJobsID      as int, 
  @intLogLoadID    as int, 
  @intTestMode    as int, 
  @intAuditMode    as int, 
  @intTrackChanges as int 
 ) 
 
AS 
 
/****************************************************************** 
Purpose : This Proc will run Job specific logic for the TCS data feed 
   from CVS-Caremark to Unum's Navilink system 
 
Inputs  :   EmployersID 
   JobID 
   LoadLogID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns :   None 
 
Authors : Richard W Collins  TD #xxxx 4/6/2009 
 
History: Gopala     Modified 5/8/2009 TD #3443 
         Added logic for Process Eligibility Group Mapping 
 
   Gopala     Use table carCVSCaremarkT01DivisionMapping for Division mapping. 
 
   Anthony     TD #3600 10/2/2009 
         Change Interface to use OrgFields instead of InfoFields 
 
   Richard W Collins  TD #3600 11/13/2009 
         Added coding to fix mismapped InfoField5 NULLS = 'N/A' 
 
      Gopala        TD #3600  11/20/2009 
             Added logic to use OrgField1 for StateWorked (instead of InfoField2) 
 
       Gopala     TD #3701 12/10/2009 
             Updated Division mapping logic for NY 
 
       Anthony     TD #92803 06/11/2010 
             Updated Employee Post Tax and Product for Prod 6 Opt 3 
 
       Jeremy     QC#98237 08/18/2010 
             Added updated PEG mapping 
 
      Jeremy     QC #127363 06/17/2011 
            Updated Employee Post Tax and Product for Prod 6 Opt 3 
 
Notes: 
 
Sample: 
 
DECLARE @intEmployersID  int 
DECLARE @intJobsID   int 
DECLARE @intLogLoadID  int 
DECLARE @intTestMode  int 
DECLARE @intAuditMode  int 
DECLARE @intTrackChanges int 
 
SET  @intEmployersID  = 131 
SET  @intJobsID    = 1303 
SET  @intLogLoadID   = -1 
SET  @intTestMode   = 1 
SET  @intAuditMode  = 0 
SET  @intTrackChanges = 0 
 
 
EXEC  [dbo].[sp_TCS_JobLogic_CVS_Caremark_T01] @intEmployersID, 
             @intJobsID, 
             @intLogLoadID, 
             @intTestMode, 
             @intAuditMode, 
             @intTrackChanges 
*******************************************************************/ 
 
DECLARE @intError    int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(200) 
 
/* 
 DECLARE @intEmployersID  int 
 DECLARE @intJobsID   int 
 DECLARE @intLogLoadID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intEmployersID  = 131 
 SET  @intJobsID    = 1303 
 SET  @intLogLoadID   = -1 
 SET  @intTestMode   = 1 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
 
 
SET NOCOUNT ON 
 
SET @varStoredProc = 'sp_TCS_JobLogic_CVS_Caremark_T01' 
 
/******************************************************************************************** 
 
   TCS Field Mappings 
 
********************************************************************************************/ 
SET @varLogMsg = 'TCS Field Mappings for EmployeeID and EmployeeIDType Demo records' 
 
UPDATE DO 
SET  EmployeeID    = P.[EmployerKey], 
  EmployeeIDType   = 'EEID' 
FROM DataOutTCSDemo DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID = DO.PersonsID 
WHERE DO.[mapJobsID] = @intJobsID 
AND  ISNULL(P.[EmployerKey],'') != '' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
 
SET @varLogMsg = 'TCS Field Mappings for Demo records' 
 
UPDATE  DO 
SET     WorkStateProvince  = COFV.[EmployerKey],  --TD #3600 11/20/2009 
       Occupation    = PIV.[InfoField3] 
FROM    DataOutTCSDemo DO 
        INNER JOIN PersonInfoValue50 PIV 
     ON PIV.PersonsID = DO.PersonsID 
 
    INNER JOIN PersonOrgValue50  POV 
      ON DO.PersonsID     = POV.PersonsID 
    INNER JOIN camOrgFieldsValues31 COFV 
      ON  COFV.OrgFieldID = POV.OrgField1ID 
 
WHERE DO.[mapJobsID] = @intJobsID 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
SET @varLogMsg = 'TCS Field Mappings for WorkStateProvince (Use State from Persons if no InfoField3 exists)' 
 
UPDATE DO 
SET  WorkStateProvince  = P.[State] 
FROM DataOutTCSDemo DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID = DO.PersonsID 
WHERE DO.[mapJobsID] = @intJobsID 
AND  ISNULL(DO.[WorkStateProvince],'') = '' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
 
SET @varLogMsg = 'TCS Field Mappings for EmployeeID Coverage records' 
 
UPDATE DO 
SET  EmployeeID    = P.[EmployerKey] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID = DO.PersonsID 
WHERE DO.[mapJobsID] = @intJobsID 
AND  ISNULL(P.[EmployerKey],'') != '' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
 
/******************************************************************************************** 
 
   Coverage Product Mapping 
 
********************************************************************************************/ 
 
 
/***************************************************************************** 
 Product Mapping - Product 5 
******************************************************************************/ 
 
SET @varLogMsg = 'Coverage Product Mapping - Product 5' 
 
UPDATE DO 
SET  Product =  CASE 
      WHEN DO.[OptionBAFFCode] = '1' THEN '0008' 
      WHEN DO.[OptionBAFFCode] = '3' THEN '0045' 
      WHEN DO.[OptionBAFFCode] = '5' THEN '0469' 
     END, 
  Earnings = cast(cast(PSV.Salary1Value/52 as decimal(18,2)) as varchar), 
  EarningsPeriod = 'WK ' 
FROM DataOutTCSCoverage DO 
  INNER JOIN PersonSalaryValue50 PSV 
   ON PSV.PersonsID = DO.PersonsID 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '5' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Product Mapping - Product 52 
******************************************************************************/ 
SET @varLogMsg = 'Coverage Product Mapping - Product 52' 
 
UPDATE DO 
SET  Product  = '0469', 
  Earnings  = cast(cast(PSV.Salary1Value/52 as decimal(18,2)) as varchar), 
  EarningsPeriod = 'WK ' 
FROM DataOutTCSCoverage DO 
  INNER JOIN PersonSalaryValue50 PSV 
   ON PSV.PersonsID = DO.PersonsID 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '52' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Product Mapping - Product 70 
******************************************************************************/ 
SET @varLogMsg = 'Coverage Product Mapping - Product 70' 
 
UPDATE DO 
SET  Product  = '0469', 
  Earnings  = cast(cast(PSV.Salary1Value/52 as decimal(18,2)) as varchar), 
  EarningsPeriod = 'WK ' 
FROM DataOutTCSCoverage DO 
  INNER JOIN PersonSalaryValue50 PSV 
   ON PSV.PersonsID = DO.PersonsID 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '70' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Product Mapping - Product 6 
******************************************************************************/ 
 
SET @varLogMsg = 'Coverage Product Mapping - Product 6' 
 
UPDATE DO 
SET  Product   = '0038', 
  Earnings  = cast(cast(PSV.Salary1Value/12 as decimal(18,2)) as varchar), 
  EarningsPeriod = 'MO ' 
FROM DataOutTCSCoverage DO 
  INNER JOIN PersonSalaryValue50 PSV 
   ON PSV.PersonsID = DO.PersonsID 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '6' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
/***************************************************************************** 
 Policy Mapping 
******************************************************************************/ 
 
SET @varLogMsg = 'Policy Mapping' 
 
UPDATE DO 
SET  Policy   = 
     CASE Product 
      WHEN '0469' THEN '00135037' 
      WHEN '0038' THEN '00135038' 
      WHEN '0008' THEN '00135036' 
      WHEN '0045' THEN '00135035' 
     END 
FROM DataOutTCSCoverage DO 
WHERE DO.[mapJobsID] = @intJobsID 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/* 
***************************************************************************** 
 Division Mapping -- Case #1 InfoField2 Only 
****************************************************************************** 
 
SET @varLogMsg = 'Division Mapping -- Case #1 InfoField2 Only' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    = PIV.PersonsID 
  INNER JOIN carCVSCaremarkT01Mapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.InfoField2   =  PIV.InfoField2 
   AND c.InfoField4   =  'N/A' 
   AND c.InfoField5   =  'N/A' 
   AND c.BAFFPayCycleID  =  'N/A' 
WHERE DO.[mapJobsID] = @intJobsID 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
***************************************************************************** 
 Division Mapping -- Case #2 InfoField4 and PayCycle Only 
****************************************************************************** 
 
SET @varLogMsg = 'Division Mapping -- Case #2 InfoField3 and PayCycle Only' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    =  DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    =  PIV.PersonsID 
   AND PIV.InfoField2  NOT IN ('HI','NY') 
  INNER JOIN carCVSCaremarkT01Mapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.InfoField2   =  'N/A' 
   AND c.InfoField4   =  PIV.InfoField4 
   AND c.InfoField5   =  'N/A' 
   AND c.BAFFPayCycleID  =  PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
***************************************************************************** 
 Division Mapping -- Case #3 InfoField4,InfoField5 and PayCycle 
****************************************************************************** 
 
SET @varLogMsg = 'Division Mapping -- Case #3 InfoField4,InfoField5 and PayCycle' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    =  DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    =  PIV.PersonsID 
   AND PIV.InfoField2  NOT IN ('HI','NY') 
  INNER JOIN carCVSCaremarkT01Mapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.InfoField2   =  'N/A' 
   AND c.InfoField4   =  PIV.InfoField4 
   AND c.InfoField5   =  PIV.InfoField5 
   AND c.BAFFPayCycleID  =  PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
***************************************************************************** 
 Division Mapping -- Case #4 for HI and NY only 
****************************************************************************** 
 
SET @varLogMsg = 'Division Mapping -- Case #4 HI and NY Only' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    = PIV.PersonsID 
   AND PIV.InfoField2 IN ('HI','NY') 
  INNER JOIN carCVSCaremarkT01Mapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.InfoField2   =  PIV.InfoField2 
   AND c.InfoField4   =  PIV.InfoField4 
   AND c.InfoField5   =  'N/A' 
   AND c.BAFFPayCycleID  =  PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
*/ 
 
/*************** NEW DIVISION MAPPING 6/3/2009 *******************************/ 
/***************************************************************************** 
 Division Mapping -- Case #1 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #1 NY Only' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID    = PIV.PersonsID 
--   AND PIV.InfoField2 IN ('NY') 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID   = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID  = POV.OrgField1ID 
   AND COFV1.EmployerKey IN ('NY') 
-- QC #3701 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID  = POV.OrgField2ID 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.BAFFOptionsID  = DO.OptionBAFFCode 
   AND c.InfoField2   =  COFV1.EmployerKey 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Division Mapping -- Case #2 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #2 HI Only' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID    = PIV.PersonsID 
--   AND PIV.InfoField2 IN ('HI') 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
   AND COFV1.EmployerKey IN ('HI') 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.BAFFOptionsID  = DO.OptionBAFFCode 
   AND c.InfoField2   =  COFV1.EmployerKey 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Division Mapping -- Case #3a 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #3a Any State PROD 6,70' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID    = PIV.PersonsID 
--   AND PIV.InfoField4 IN ('HEADQ','DISTR') 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID   = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
   AND COFV2.EmployerKey IN ('HEADQ','DISTR') 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.InfoField2   =  'Any State' 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Division Mapping -- Case #4a 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #4a Not CA PROD 6,70' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID    = PIV.PersonsID 
--   AND PIV.InfoField2 NOT IN ('CA') 
--   AND PIV.InfoField4 IN ('HEADQ','DISTR') 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
   AND COFV1.EmployerKey NOT IN('CA') 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
   AND COFV2.EmployerKey IN ('HEADQ','DISTR') 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.InfoField2   =  'Not CA' 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Division Mapping -- Case #3b 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #3b Any State PROD 6,70' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    = PIV.PersonsID 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.InfoField2   =  'Any State' 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.InfoField5   =  ISNULL(PIV.InfoField5,'N/A') 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Division Mapping -- Case #3c 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #3c Any State PROD 6,70 - InfoField5 NA' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    = PIV.PersonsID 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.InfoField2   =  'Any State' 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.InfoField5   =  'N/A' 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
/***************************************************************************** 
 Division Mapping -- Case #4b 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #4b Not CA PROD 6,70' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    = PIV.PersonsID 
--   AND PIV.InfoField2 NOT IN ('CA') 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
   AND COFV1.EmployerKey NOT IN ('CA') 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.InfoField2   =  'Not CA' 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.InfoField5   =  ISNULL(PIV.InfoField5,'N/A') 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
/***************************************************************************** 
 Division Mapping -- Case #4c 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #4c Not CA PROD 6,70 - InfoField5 NA' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    = PIV.PersonsID 
--   AND PIV.InfoField2 NOT IN ('CA') 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
   AND COFV1.EmployerKey NOT IN ('CA') 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.InfoField2   =  'Not CA' 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.InfoField5   =  'N/A' 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
/***************************************************************************** 
 Division Mapping -- Case #5 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #5 CA PROD 6,70' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    = PIV.PersonsID 
--   AND PIV.InfoField2 IN ('CA') 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
   AND COFV1.EmployerKey IN ('CA') 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.InfoField2   =  'CA' 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.InfoField5   =  ISNULL(PIV.InfoField5,'N/A') 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Division Mapping -- Case #6 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #6 Not PR PROD 6,70' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    = PIV.PersonsID 
--   AND PIV.InfoField2 NOT IN ('CA') 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
   AND COFV1.EmployerKey NOT IN ('PR') 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.InfoField2   =  'Not PR' 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.InfoField5   =  ISNULL(PIV.InfoField5,'N/A') 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Division Mapping -- Case #6b 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #6b Not PR PROD 6,70 - InfoField5 NA' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    = PIV.PersonsID 
--   AND PIV.InfoField2 NOT IN ('CA') 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
   AND COFV1.EmployerKey NOT IN ('PR') 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.InfoField2   =  'Not PR' 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.InfoField5   =  'N/A' 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
/***************************************************************************** 
 Division Mapping -- Case #7 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #7 PR PROD 6,70' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    = PIV.PersonsID 
--   AND PIV.InfoField2 IN ('CA') 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
   AND COFV1.EmployerKey IN ('PR') 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.InfoField2   =  'PR' 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.InfoField5   =  ISNULL(PIV.InfoField5,'N/A') 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 Division Mapping -- Case #7 
******************************************************************************/ 
SET @varLogMsg = 'Division Mapping -- Case #7 PR PROD 6,70 - InfoField5 NA' 
 
UPDATE DO 
SET  Division =  c.[Division] 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID    = DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID  = P.[PayCycleID] 
  INNER JOIN PersonInfoValue50 PIV 
   ON P.PersonsID    = PIV.PersonsID 
--   AND PIV.InfoField2 IN ('CA') 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV1 
   ON  COFV1.OrgFieldID = POV.OrgField1ID 
   AND COFV1.EmployerKey IN ('PR') 
  INNER JOIN camOrgFieldsValues31 COFV2 
   ON  COFV2.OrgFieldID = POV.OrgField2ID 
  INNER JOIN carCVSCaremarkT01DivisionMapping c 
   ON c.mapJobsID    =  DO.mapJobsID 
   AND c.BAFFProductsID = DO.ProductBAFFCode 
   AND c.InfoField2   =  'PR' 
   AND c.InfoField4   =  COFV2.EmployerKey 
   AND c.InfoField5   =  'N/A' 
   AND c.BAFFPayCycleID =   PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
/***************************************************************************** 
  Set AdditionalInformation to hold EE in 1st Year (HireDate < 1 yr from today) 
******************************************************************************/ 
 
SET @varLogMsg = 'Set AdditionalInformation to hold EE in 1st Year (HireDate < 1 yr from today)' 
 
UPDATE DO 
SET  AdditionalInformation = 'YES' 
FROM DataOutTCSCoverage DO 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DATEADD(yy,1,CAST(DO.[AdditionalInformation] as DateTime)) >= getdate() 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
 
/***************************************************************************** 
  Set AdditionalInformation to hold EE beyond 1st Year (HireDate >= 1 yr from today) 
******************************************************************************/ 
 
SET @varLogMsg = 'Set AdditionalInformation to hold EE beyond 1st Year (HireDate >= 1 yr from today)' 
 
UPDATE DO 
SET  AdditionalInformation = 'NO' 
FROM DataOutTCSCoverage DO 
WHERE DO.[mapJobsID] = @intJobsID 
AND  AdditionalInformation != 'YES' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 PolicyEligibilityGroupClass Mapping -- 
 TD #3443 
******************************************************************************/ 
 
SET @varLogMsg = 'PolicyEligibilityGroupClass Mapping -- Case #1 - prod 5' 
 
UPDATE DO 
SET  PolicyEligibilityGroupClass =  c.PEGClass 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID      =  DO.[PersonsID] 
--  INNER JOIN camPayCycle   PAY 
--   ON PAY.PayCycleID    = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID      =  PIV.PersonsID 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camClasses cC 
   ON P.eeClassID     = cC.eeClassID 
  INNER JOIN carCVSCaremarkPEGMapping c 
   ON c.mapJobsID      =  DO.mapJobsID 
   AND c.BAFFProductsID   = DO.ProductBAFFCode 
   AND c.BAFFOptionsID    = DO.OptionBAFFCode 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '5' 
 
UPDATE DO 
SET  PolicyEligibilityGroupClass =  c.PEGClass 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID      =  DO.[PersonsID] 
--  INNER JOIN camPayCycle   PAY 
--   ON PAY.PayCycleID    = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID      =  PIV.PersonsID 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV 
   ON  COFV.OrgFieldID    = POV.OrgField1ID 
  INNER JOIN camClasses cC 
   ON P.eeClassID     = cC.eeClassID 
  INNER JOIN carCVSCaremarkPEGMapping c 
   ON c.mapJobsID      =  DO.mapJobsID 
   AND c.BAFFProductsID   = DO.ProductBAFFCode 
   AND c.BAFFOptionsID    = DO.OptionBAFFCode 
   AND c.InfoField2    = COFV.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '5' 
 
UPDATE DO 
SET  PolicyEligibilityGroupClass =  c.PEGClass 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID      =  DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID    = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID      =  PIV.PersonsID 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV 
   ON  COFV.OrgFieldID    = POV.OrgField1ID 
  INNER JOIN camClasses cC 
   ON P.eeClassID     = cC.eeClassID 
  INNER JOIN carCVSCaremarkPEGMapping c 
   ON c.mapJobsID      =  DO.mapJobsID 
   AND c.BAFFProductsID   = DO.ProductBAFFCode 
   AND c.BAFFOptionsID    = DO.OptionBAFFCode 
   AND c.InfoField2    = COFV.EmployerKey 
   AND c.BAFFPayCycleID   = PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '5' 
 
UPDATE DO 
SET  PolicyEligibilityGroupClass =  c.PEGClass 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID      =  DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID    = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID      =  PIV.PersonsID 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV 
   ON  COFV.OrgFieldID    = POV.OrgField1ID 
  INNER JOIN camClasses cC 
   ON P.eeClassID     = cC.eeClassID 
  INNER JOIN carCVSCaremarkPEGMapping c 
   ON c.mapJobsID      =  DO.mapJobsID 
   AND c.BAFFProductsID   = DO.ProductBAFFCode 
   AND c.BAFFOptionsID    = DO.OptionBAFFCode 
   AND c.BAFFClassID    = cC.EmployerKey 
   AND c.InfoField2    = COFV.EmployerKey 
   AND c.BAFFPayCycleID   = PAY.EmployerKey 
--   AND c.HireDateLessThanOneYear = DO.AdditionalInformation 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '5' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
-- Special code for HI - use last 3 letters from Division. 
UPDATE DO 
SET  PolicyEligibilityGroupClass =  RIGHT(DO.[Division ],3) 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID      =  DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID    = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID      =  PIV.PersonsID 
--   AND PIV.[InfoField2]   = 'HI' 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV 
   ON  COFV.OrgFieldID    = POV.OrgField1ID 
   AND COFV.EmployerKey   = 'HI' 
  INNER JOIN camClasses cC 
   ON P.eeClassID     = cC.eeClassID 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '5' 
AND  DO.[OptionBAFFCode] = '3' 
 
/***************************************************************************** 
 PolicyEligibilityGroupClass Mapping -- 
 TD #3443 
******************************************************************************/ 
 
SET @varLogMsg = 'PolicyEligibilityGroupClass Mapping -- Case #2 - Prod 6' 
 
UPDATE DO 
SET  PolicyEligibilityGroupClass =  c.PEGClass 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID      =  DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID    = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID      =  PIV.PersonsID 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV 
   ON  COFV.OrgFieldID    = POV.OrgField1ID 
  INNER JOIN camClasses cC 
   ON P.eeClassID     = cC.eeClassID 
  INNER JOIN carCVSCaremarkPEGMapping c 
   ON c.mapJobsID      =  DO.mapJobsID 
   AND c.BAFFProductsID   = DO.ProductBAFFCode 
   AND c.BAFFOptionsID    = DO.OptionBAFFCode 
   AND c.BAFFClassID    = cC.EmployerKey 
   AND c.InfoField2    = COFV.EmployerKey 
   AND c.BAFFPayCycleID   = PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '6' 
 
UPDATE DO 
SET  PolicyEligibilityGroupClass =  c.PEGClass 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID      =  DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID    = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID      =  PIV.PersonsID 
--   AND PIV.InfoField2 <> 'CA' 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV 
   ON  COFV.OrgFieldID    = POV.OrgField1ID 
   AND COFV.EmployerKey <> 'CA' 
  INNER JOIN camClasses cC 
   ON P.eeClassID     = cC.eeClassID 
  INNER JOIN carCVSCaremarkPEGMapping c 
   ON c.mapJobsID      =  DO.mapJobsID 
   AND c.BAFFProductsID   = DO.ProductBAFFCode 
   AND c.BAFFOptionsID    = DO.OptionBAFFCode 
   AND c.BAFFClassID    = cC.EmployerKey 
   AND c.InfoField2    = 'NOT CA' 
   AND c.BAFFPayCycleID   = PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '6' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
UPDATE DO 
SET  PolicyEligibilityGroupClass =  c.PEGClass 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID      =  DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID    = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID      =  PIV.PersonsID 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camClasses cC 
   ON P.eeClassID     = cC.eeClassID 
  INNER JOIN carCVSCaremarkPEGMapping c 
   ON c.mapJobsID      =  DO.mapJobsID 
   AND c.BAFFProductsID   = DO.ProductBAFFCode 
   AND c.BAFFOptionsID    = DO.OptionBAFFCode 
   AND c.BAFFClassID    = cC.EmployerKey 
   AND c.InfoField2    = 'N/A' 
   AND c.BAFFPayCycleID   = PAY.EmployerKey 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '6' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
 PolicyEligibilityGroupClass Mapping -- 
 TD #3443 
******************************************************************************/ 
 
SET @varLogMsg = 'PolicyEligibilityGroupClass Mapping -- Case #3' 
 
UPDATE DO 
SET  PolicyEligibilityGroupClass =  c.PEGClass 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID      =  DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID    = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID      =  PIV.PersonsID 
--   AND PIV.InfoField2    =  'CA' 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV 
   ON  COFV.OrgFieldID    = POV.OrgField1ID 
   AND COFV.EmployerKey   = 'CA' 
  INNER JOIN camClasses cC 
   ON P.eeClassID     = cC.eeClassID 
  INNER JOIN carCVSCaremarkPEGMapping c 
   ON c.mapJobsID      =  DO.mapJobsID 
   AND c.BAFFProductsID   = DO.ProductBAFFCode 
   AND c.BAFFOptionsID    = DO.OptionBAFFCode 
   AND c.BAFFClassID    = cC.EmployerKey 
   AND c.InfoField2    = COFV.EmployerKey 
   AND c.BAFFPayCycleID   = PAY.EmployerKey 
--   AND c.HireDateLessThanOneYear = DO.AdditionalInformation 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '70' 
 
UPDATE DO 
SET  PolicyEligibilityGroupClass =  c.PEGClass 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID      =  DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID    = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID      =  PIV.PersonsID 
--   AND PIV.InfoField2    <>  'CA' 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camOrgFieldsValues31 COFV 
   ON  COFV.OrgFieldID    = POV.OrgField1ID 
   AND COFV.EmployerKey   <> 'CA' 
  INNER JOIN camClasses cC 
   ON P.eeClassID     = cC.eeClassID 
  INNER JOIN carCVSCaremarkPEGMapping c 
   ON c.mapJobsID      =  DO.mapJobsID 
   AND c.BAFFProductsID   = DO.ProductBAFFCode 
   AND c.BAFFOptionsID    = DO.OptionBAFFCode 
   AND c.BAFFClassID    = cC.EmployerKey 
   AND c.InfoField2    = 'Not CA' 
   AND c.BAFFPayCycleID   = PAY.EmployerKey 
--   AND c.HireDateLessThanOneYear = DO.AdditionalInformation 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '70' 
 
 
UPDATE DO 
SET  PolicyEligibilityGroupClass =  c.PEGClass 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID      =  DO.[PersonsID] 
  INNER JOIN camPayCycle   PAY 
   ON PAY.PayCycleID    = P.[PayCycleID] 
--  INNER JOIN PersonInfoValue50 PIV 
--   ON P.PersonsID      =  PIV.PersonsID 
  INNER JOIN PersonOrgValue50  POV 
   ON P.PersonsID     = POV.PersonsID 
  INNER JOIN camClasses cC 
   ON P.eeClassID     = cC.eeClassID 
  INNER JOIN carCVSCaremarkPEGMapping c 
   ON c.mapJobsID      =  DO.mapJobsID 
   AND c.BAFFProductsID   = DO.ProductBAFFCode 
   AND c.BAFFOptionsID    = DO.OptionBAFFCode 
   AND c.BAFFClassID    = cC.EmployerKey 
   AND c.InfoField2    = 'N/A' 
   AND c.BAFFPayCycleID   = PAY.EmployerKey 
--   AND c.HireDateLessThanOneYear = 'N/A' 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] = '70' 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
  PolicyEligibilityGroupClass Mapping -- When using Division - QC#98237 
******************************************************************************/ 
 
SET @varLogMsg = 'PolicyEligibilityGroupClass Mapping -- When using Division' 
 
UPDATE DO 
 SET PolicyEligibilityGroupClass = RIGHT(Division, 3) 
FROM DataOutTCSCoverage DO 
WHERE DO.[mapJobsID] = @intJobsID 
 AND DO.[PolicyEligibilityGroupClass] = 'DIV' 
 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
/***************************************************************************** 
  PolicyEligibilityGroupClass Mapping > 1st year EE 
******************************************************************************/ 
/* 
SET @varLogMsg = 'Coverage Mappign PolicyEligibilityGroupClass field > 1st year EE' 
 
UPDATE DO 
SET  PolicyEligibilityGroupClass = 
  CASE 
   WHEN PC.[EmployerKey] = '70' THEN '002' 
   WHEN PC.[EmployerKey] = '60' THEN '004' 
   WHEN PC.[EmployerKey] = '30' THEN '005' 
  END 
FROM DataOutTCSCoverage DO 
  INNER JOIN Persons66 P 
   ON P.PersonsID = DO.PersonsID 
  INNER JOIN camPayCycle PC 
   ON PC.PayCycleID = P.PayCycleID 
WHERE DO.[mapJobsID] = @intJobsID 
-- Hire Date in AdditionalInfo field 
-- EE is beyond 1st year 
AND  DATEADD(y,1,CAST(DO.[AdditionalInformation] as DateTime)) < getdate() 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 */ 
 
 
/***************************************************************************** 
 EmployeePostTaxContribution Mapping -- 
 TD #3443 
******************************************************************************/ 
 
SET @varLogMsg = 'EmployeePostTaxContribution Mapping' 
 
UPDATE DO 
SET  EmployeePostTaxContribution = 
    CASE 
/* 
     WHEN ((DO.ProductBAFFCode = '70' AND OptionBAFFCode in ('1','2','3') 
      AND PolicyEligibilityGroupClass in ('001','003','005','007','009'))) 
       THEN '000000' 
     WHEN ((DO.ProductBAFFCode = '70' AND OptionBAFFCode in ('1','2','3') 
      AND PolicyEligibilityGroupClass in ('002','004','006','008'))) 
       THEN '087000' 
     WHEN ((DO.ProductBAFFCode = '6' AND OptionBAFFCode in ('1','2'))) 
       THEN '100000' 
     ELSE '099999' 
*/ 
 
     WHEN (DO.ProductBAFFCode = '70' AND OptionBAFFCode in ('1','3')) 
       THEN '000000' 
     WHEN (DO.ProductBAFFCode = '70' AND OptionBAFFCode in ('2')) 
       THEN '099999' 
     WHEN (DO.ProductBAFFCode = '6' AND OptionBAFFCode in ('1','2')) 
       THEN '100000' 
     WHEN (DO.ProductBAFFCode = '6' AND OptionBAFFCode in ('3')) -- TD #(92803 - TAB) 
       THEN '100000'          -- QC #127363 
     ELSE '099999' 
    END 
FROM DataOutTCSCoverage DO 
WHERE DO.[mapJobsID] = @intJobsID 
AND  DO.[ProductBAFFCode] IN ('5','6','70') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
RETURN 
 
 
ERRORHANDLER: 
 --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 SELECT @varMessage = 
  CASE @intError 
   WHEN 10 THEN 'Error at ' + @varLogMsg 
   ELSE 'General Error at #' + Cast(@intError as varchar) 
  END 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
 /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0 
 
 
 RAISERROR(@varMessage, 16, 1) 
 
 RETURN 

go
dba.stagetodbo
go
