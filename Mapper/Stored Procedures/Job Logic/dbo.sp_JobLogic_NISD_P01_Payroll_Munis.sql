CREATE PROCEDURE stage.sp_JobLogic_NISD_P01_Payroll_Munis 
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
Purpose : This Proc will run Job specific logic for the Proprietary data feed from **NISD** to **Munis** 
 
Inputs  :   EmployersID 
   JobID 
   LoadLogID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns :   None 
 
Authors : Gopala      05/21/2010 Created 
 
History: Bobby Viall     06/23/2010 
    Added DeductionEndDate & CoverageEndDate logic 
 
    Bobby Viall     07/21/2010 
    Added and altered logic for change in field layout 
     - removed [CoverageLevel] 
     - added [HealthInsCarrier], [HealthInsPlan], [HealthInsCoverage], & [HealthInsLevel] 
 
	Jeremy Gannaway		08/10/2010 - 11/15/2010		QC#97041
	 - Major mapping changes made for initial Production release
	 
	Jeremy Gannaway		11/22/2010					QC#109214
	 - Mapping updates for 2011 (client added new options to product 1)
	 
	Sean Macklin		01-Jan-2011					QC#111672
	- Update code mapping lookups
	 
	Sean Macklin		14-Jan-2011					QC#111672
	- Add logic for Product 56
	 
Notes: 
 
Sample: 
 
DECLARE @intEmployersID  int 
DECLARE @intJobsID   int 
DECLARE @intLogLoadID  int 
DECLARE @intTestMode  int 
DECLARE @intAuditMode  int 
DECLARE @intTrackChanges int 
 
SET  @intEmployersID  = 24 
SET  @intJobsID    = 1395 
SET  @intLogLoadID   = -1 
SET  @intTestMode   = 1 
SET  @intAuditMode  = 0 
SET  @intTrackChanges = 0 
 
 
EXEC  [dbo].[sp_JobLogic_NISD_P01_Payroll_Munis] @intEmployersID, 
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
DECLARE @intNextYearMode  int 
 
/* 
 DECLARE @intEmployersID  int 
 DECLARE @intJobsID   int 
 DECLARE @intLogLoadID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intEmployersID  = 24 
 SET  @intJobsID    = 1395 
 SET  @intLogLoadID   = -1 
 SET  @intTestMode   = 1 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
SET NOCOUNT ON 
 
SET @varStoredProc = 'sp_JobLogic_NISD_P01_Payroll_Munis' 
 
 
/************************************************************************* 
 Determine Next Year Mode 
*************************************************************************/ 
SET @varLogMsg = 'Determine Next Year Mode' 
 
SELECT @intNextYearMode = CAST(ISNULL([NextYearMode], 0) AS int) 
FROM mapJobsPrefs 
WHERE [mapJobsID] = @intJobsID 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
/************************************************************************* 
CLIENT SPECIFIC TABLES 
Move the information to the CLIENT SPECIFIC TABLES 
*************************************************************************/ 
SET @varLogMsg = 'Dynamic Mapping' 
 
EXEC sp_br_DynamicMapping @intEmployersID, 
       @intJobsID, 
       @intLogLoadID, 
       1 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 10 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
/************************************************************************* 
  Additional Mapping (if any) 
*************************************************************************/ 
 
  /************************************************************************* 
    Supp Life - Retrieve RatePer and EmployeeCost 
  *************************************************************************/ 
  SET @varLogMsg = 'Supp Life - Retrieve RatePer and EmployeeCost' 
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
  DECLARE @decRatePer     decimal(18, 8) 
  DECLARE @decRate     decimal(18, 8) 
 
  IF @intNextYearMode = 1 
  BEGIN 
 
    SELECT 
      @decRatePer   =  fc.[RatePer], 
      @decRate    =  fc.[EmployeeCost] 
    FROM camNextYearFormulaValCosts AS fc 
      INNER JOIN camNextYearFormulaValues AS fv 
       ON fc.[FormulaValuesID] = fv.[FormulaValuesID] 
      INNER JOIN camEmployers AS E 
       ON E.[EmployerKey]   = CAST(@intEmployersID AS varchar) 
      INNER JOIN camNextYearProducts AS PROD 
       ON PROD.[EmployersID]  = E.[EmployersID] 
       AND PROD.[ProductsID]  = fv.[ProductsID] 
    WHERE PROD.[EmployerKey] = '14' 
 
   SET @varLogMsg = 'Supp Life - Using NY Formula Values' 
  END 
  ELSE 
  BEGIN 
 
    SELECT 
      @decRatePer   =  fc.[RatePer], 
      @decRate    =  fc.[EmployeeCost] 
    FROM camFormulaValuesCosts AS fc 
      INNER JOIN camFormulaValues AS fv 
       ON fc.[FormulaValuesID] = fv.[FormulaValuesID] 
      INNER JOIN camEmployers AS E 
       ON E.[EmployerKey]   = CAST(@intEmployersID AS varchar) 
      INNER JOIN camProducts AS PROD 
       ON PROD.[EmployersID]  = E.[EmployersID] 
       AND PROD.[ProductsID]  = fv.[ProductsID] 
    WHERE PROD.[EmployerKey] = '14' 
 
   SET @varLogMsg = 'Supp Life - Using CY Formula Values' 
  END 
 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
  /************************************************************************* 
 Map Age 
  *************************************************************************/ 
  UPDATE DO 
  SET Age = CASE 
 WHEN CONVERT(INT, Age) >= 18 AND CONVERT(INT, Age) <= 35 THEN '18-35' 
 WHEN CONVERT(INT, Age) >= 36 AND CONVERT(INT, Age) <= 49 THEN '36-49' 
 WHEN CONVERT(INT, Age) >= 50 AND CONVERT(INT, Age) <= 59 THEN '50-59' 
 WHEN CONVERT(INT, Age) >= 60 AND CONVERT(INT, Age) <= 64 THEN '60-64' 
 WHEN CONVERT(INT, Age) >= 65 AND CONVERT(INT, Age) <= 69 THEN '65-69' 
 WHEN CONVERT(INT, Age) >= 70 AND CONVERT(INT, Age) <= 99 THEN '70-99' 
  END 
  FROM DataOutNorthsideP01Payroll DO 
  WHERE DO.[mapJobsID] = @intJobsID 
--* AND DO.[mapEmployersID] = @intEmployersID 
 

 
  /************************************************************************* 
  Option Coverage Level 1
  *************************************************************************/ 
	UPDATE DO
	SET OptionCoverageLevel = OPT.EmployerKey
	FROM DataOutNorthsideP01Payroll AS DO 
	   INNER JOIN PersonsLevelCoverage50 PLC
		  ON PLC.PersonsID = DO.PersonsID 
		   AND PLC.LevelFlag = '1'
	   INNER JOIN camOptionsLevels OPT
		  ON OPT.OptionsLevelsID = PLC.OptionsLevelsID
	WHERE DO.mapJobsID = @intJobsID 
	   AND DO.ProductBAFFCode = '55'

  /************************************************************************* 
  Option Coverage Level 1
  *************************************************************************/ 
	UPDATE DO
	SET OptionCoverageLevel2 = OPT.EmployerKey
	FROM DataOutNorthsideP01Payroll AS DO 
	   INNER JOIN PersonsLevelCoverage50 PLC
		  ON PLC.PersonsID = DO.PersonsID 
		   AND PLC.LevelFlag = '2'
	   INNER JOIN camOptionsLevels OPT
		  ON OPT.OptionsLevelsID = PLC.OptionsLevelsID
	WHERE DO.mapJobsID = @intJobsID 
	   AND DO.ProductBAFFCode = '55'
 
  /************************************************************************* 
    Add a row for Basic Life for Prod 1 only (except opt 15,28,34) 
  *************************************************************************/ 
 
  SET @varLogMsg = 'Add a row for Basic Life for Prod 1' 
 
 INSERT INTO DataOutNorthsideP01Payroll ( 
  mapEmployersID, 
  mapJobsID, 
  mapFileLoadLogID, 
  PersonsID, 
  SubscriberMapperID, 
  IsSubscriber, 
  PersonsMapperID, 
  DependentsMapperID, 
  MapperID, 
  EmployeeNumber, 
  Deduction, 
  EmployeeAmtPercentage, 
  EmployerAmtPercentage, 
  DeductionStartDate, 
  DeductionEndDate, 
  CoverageBeginDate, 
  CoverageEndDate, 
  ChangeFlag, 
  FirstName, 
  LastName, 
  OptionName, 
  PayCycle, 
  HealthInsCarrier, 
  HealthInsPlan, 
  HealthInsCoverage, 
  HealthInsLevel, 
  OptionCoverageLevel, 
  Age, 
  Volume, 
  ProductBAFFCode, 
  OptionBAFFCode, 
  CoverageLevelBAFFCode, 
  AdditionalInformation, 
  CampusProductsID, 
  CampusOptionsID, 
  CampuseeCoverageLevelsID, 
  ProcessOrder, 
  IncludeInFile, 
  ArchiveData, 
  ErrorFlag, 
  ActionFlag) 
 SELECT 
  mapEmployersID, 
  mapJobsID, 
  mapFileLoadLogID, 
  PersonsID, 
  SubscriberMapperID, 
  IsSubscriber, 
  PersonsMapperID, 
  DependentsMapperID, 
  MapperID, 
  EmployeeNumber, 
  NULL, 
  EmployeeAmtPercentage, 
  EmployerAmtPercentage, 
  DeductionStartDate, 
  DeductionEndDate, 
  CoverageBeginDate, 
  CoverageEndDate, 
  ChangeFlag, 
  FirstName, 
  LastName, 
  OptionName, 
  PayCycle, 
  NULL, 
  NULL, 
  NULL, 
  NULL, 
  OptionCoverageLevel, 
  Age, 
  Volume, 
  ProductBAFFCode, 
  OptionBAFFCode, 
  CoverageLevelBAFFCode, 
  AdditionalInformation, 
  CampusProductsID, 
  CampusOptionsID, 
  CampuseeCoverageLevelsID, 
  2, 
  IncludeInFile, 
  ArchiveData, 
  ErrorFlag, 
  ActionFlag 
 FROM DataOutNorthsideP01Payroll DO 
 WHERE DO.[mapJobsID] = @intJobsID 
  AND DO.[ProductBAFFCode] = '1' 
  AND DO.[OptionBAFFCode] NOT IN ('15','28','34') 
 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
  /************************************************************************* 
    Tax Flag Mapping 
  *************************************************************************/ 
 
 SET @varLogMsg = 'Tax Flag Mapping' 
 
 UPDATE DO 
 SET NISDTaxFlag = 
  CASE 
   WHEN OPT.EmployerKey = '1' THEN 'Y' 
   WHEN OPT.EmployerKey = '2' THEN 'N' 
  END 
 FROM DataOutNorthsideP01Payroll DO 
  INNER JOIN PersonCoverage50 AS PC 
   ON  PC.mapJobsID = DO.mapJobsID 
   AND PC.PersonsID = DO.PersonsID 
  INNER JOIN camProducts AS PROD 
   ON  PROD.ProductsID = PC.ProductsID 
  INNER JOIN camOptions AS OPT 
   ON OPT.OptionsID = PC.OptionsID 
 WHERE DO.mapJobsID = @intJobsID 
  AND PROD.EmployerKey = '56' 
  AND DO.ProductBAFFCode Not In ('19','20','21','55')

 
 UPDATE DO 
 SET NISDTaxFlag = 'Y'
 FROM DataOutNorthsideP01Payroll DO 
 WHERE DO.mapJobsID = @intJobsID 
  AND DO.ProductBAFFCode In ('19','20','21','55')

  IF @@ERROR != 0 
   BEGIN 
    SET  @intError = 10 
    GOTO  ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
  /************************************************************************* 
    Deduction Codes Mapping - Product 55 
  *************************************************************************/ 
 SET @varLogMsg = 'Deduction Codes Mapping - Product 55' 
 
 UPDATE DO 
   SET 
 Deduction = car.DeductionCode, 
 HealthInsCarrier = car.HealthInsCarrier, 
 HealthInsCoverage = car.HealthInsCoverage, 
 HealthInsPlan  = car.HealthInsPlan, 
 HealthInsLevel = car.HealthInsLevel 
 FROM DataOutNorthsideP01Payroll AS DO 
 INNER JOIN carNISDP01PayrollDedCode car 
     ON DO.mapJobsID  = car.mapJobsID 
     AND car.ProductBAFFCode  = DO.ProductBAFFCode 
     AND car.OptionBAFFCode   = DO.OptionBAFFCode 
     AND car.OptionCoverageLevel = DO.OptionCoverageLevel 
     AND car.OptionCoverageLevel2 = DO.OptionCoverageLevel2
	 AND car.TaxFlagPre = DO.NISDTaxFlag 
     AND car.PayCycleID = DO.AdditionalInformation 
	 AND DO.Volume = car.Volume 
 WHERE DO.mapJobsID = @intJobsID 
   AND DO.ProductBAFFCode = '55' 
   AND DO.Deduction IS NULL 
 
  IF @@ERROR != 0 
   BEGIN 
    SET  @intError = 10 
    GOTO  ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
  /************************************************************************* 
    Deduction Codes Mapping - Product 16 
  *************************************************************************/ 
 
 SET @varLogMsg = 'Deduction Codes Mapping - Product 16' 
 
 UPDATE DO 
   SET 
 Deduction = car.DeductionCode, 
 HealthInsCarrier = car.HealthInsCarrier, 
 HealthInsCoverage = car.HealthInsCoverage, 
 HealthInsPlan  = car.HealthInsPlan, 
 HealthInsLevel = car.HealthInsLevel 
 FROM DataOutNorthsideP01Payroll AS DO 
  INNER JOIN carNISDP01PayrollDedCode car 
   ON DO.mapJobsID  = car.mapJobsID 
   AND DO.ProductBAFFCode  = car.ProductBAFFCode 
   AND DO.OptionBAFFCode   = car.OptionBAFFCode 
   AND DO.CampuseeCoverageLevelsID = car.eeCoverageLevelsID 
   AND DO.Volume = car.Volume 
   AND DO.NISDTaxFlag = car.TaxFlagPre 
   AND DO.AdditionalInformation = car.PayCycleID 
 WHERE DO.[mapJobsID] = @intJobsID 
   AND DO.ProductBAFFCode = '16' 
   AND DO.Deduction IS NULL 
 
 IF @@ERROR != 0 
  BEGIN 
 SET  @intError = 10 
 GOTO  ERRORHANDLER 
 END 
 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
  /************************************************************************* 
    Deduction Codes Mapping - Product 26 
  *************************************************************************/ 
 
  SET @varLogMsg = 'Deduction Codes Mapping - Product 26' 
 
 UPDATE DO 
   SET  Deduction   = car.DeductionCode, 
  HealthInsCarrier = car.HealthInsCarrier, 
  HealthInsCoverage = car.HealthInsCoverage, 
  HealthInsPlan  = car.HealthInsPlan, 
  HealthInsLevel = car.HealthInsLevel 
 FROM DataOutNorthsideP01Payroll AS DO 
  INNER JOIN carNISDP01PayrollDedCode car 
   ON DO.mapJobsID  = car.mapJobsID 
   AND DO.ProductBAFFCode  = car.ProductBAFFCode 
   AND DO.OptionBAFFCode   = car.OptionBAFFCode 
   AND DO.Age = car.eeAge 
   AND DO.CampuseeCoverageLevelsID = car.eeCoverageLevelsID 
   AND DO.NISDTaxFlag = car.TaxFlagPre 
   AND DO.AdditionalInformation = car.PayCycleID 
 WHERE DO.[mapJobsID] = @intJobsID 
   AND DO.ProductBAFFCode = '26' 
   AND DO.Deduction IS NULL 
 
  IF @@ERROR != 0 
   BEGIN 
    SET  @intError = 10 
    GOTO  ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
 
  /************************************************************************* 
    Deduction Codes Mapping - Basic Life 
  *************************************************************************/ 
 
  SET @varLogMsg = 'Deduction Codes Mapping - Basic Life' 
 
 UPDATE DO 
   SET  Deduction   = car.DeductionCode, 
  HealthInsCarrier = car.HealthInsCarrier, 
  HealthInsCoverage = car.HealthInsCoverage, 
  HealthInsPlan  = car.HealthInsPlan, 
  HealthInsLevel = car.HealthInsLevel 
 FROM DataOutNorthsideP01Payroll AS DO 
  INNER JOIN carNISDP01PayrollDedCode car 
   ON DO.mapJobsID  = car.mapJobsID 
   AND DO.ProductBAFFCode  = car.ProductBAFFCode 
   AND DO.OptionBAFFCode   = car.OptionBAFFCode 
   AND DO.CampuseeCoverageLevelsID = car.eeCoverageLevelsID 
   AND DO.NISDTaxFlag = car.TaxFlagPre 
   AND DO.AdditionalInformation = car.PayCycleID 
 WHERE DO.[mapJobsID] = @intJobsID 
  AND DO.ProcessOrder = 2 
  AND DO.Deduction IS NULL 
  AND car.Description LIKE 'BASIC LIFE%' 
 
  IF @@ERROR != 0 
   BEGIN 
    SET  @intError = 10 
    GOTO  ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
 /************************************************************************* 
    Deduction Codes Mapping - Prod 1, 2, 19, 20, 30 
 *************************************************************************/ 
 
 SET @varLogMsg = 'Deduction Codes Mapping - Prod 1, 2, 19, 20, 30' 
 
 UPDATE DO 
   SET  Deduction   = car.DeductionCode, 
  HealthInsCarrier = car.HealthInsCarrier, 
  HealthInsCoverage = car.HealthInsCoverage, 
  HealthInsPlan  = car.HealthInsPlan, 
  HealthInsLevel = car.HealthInsLevel 
 FROM DataOutNorthsideP01Payroll AS DO 
  INNER JOIN carNISDP01PayrollDedCode car 
   ON DO.mapJobsID  = car.mapJobsID 
   AND DO.ProductBAFFCode  = car.ProductBAFFCode 
   AND DO.OptionBAFFCode   = car.OptionBAFFCode 
   AND DO.NISDTaxFlag = car.TaxFlagPre 
   AND DO.AdditionalInformation = car.PayCycleID 
 WHERE DO.[mapJobsID] = @intJobsID 
  AND DO.Deduction IS NULL 
  AND ( 
  (DO.ProductBAFFCode = '1' AND DO.OptionBAFFCode IN ('15','28','34')) 
   OR 
  (DO.ProductBAFFCode = '2' AND DO.OptionBAFFCode IN ('6','7','8','10','11')) 
   OR 
  (DO.ProductBAFFCode IN ('19','20','30')) 
   ) 
 
 
  IF @@ERROR != 0 
   BEGIN 
    SET  @intError = 10 
    GOTO  ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
 /************************************************************************* 
    Deduction Codes Mapping - Prod 1, 2, 3, 18, 21, 24 
 *************************************************************************/ 
 
 SET @varLogMsg = 'Deduction Codes Mapping - Prod 1, 2, 3, 18, 21, 24' 
 
 UPDATE DO 
   SET  Deduction   = car.DeductionCode, 
  HealthInsCarrier = car.HealthInsCarrier, 
  HealthInsCoverage = car.HealthInsCoverage, 
  HealthInsPlan  = car.HealthInsPlan, 
  HealthInsLevel = car.HealthInsLevel 
 FROM DataOutNorthsideP01Payroll AS DO 
  INNER JOIN carNISDP01PayrollDedCode car 
   ON DO.mapJobsID  = car.mapJobsID 
   AND DO.ProductBAFFCode  = car.ProductBAFFCode 
   AND DO.OptionBAFFCode   = car.OptionBAFFCode 
   AND DO.CampuseeCoverageLevelsID = car.eeCoverageLevelsID 
   AND DO.NISDTaxFlag = car.TaxFlagPre 
   AND DO.AdditionalInformation = car.PayCycleID 
 WHERE DO.[mapJobsID] = @intJobsID 
  AND DO.Deduction IS NULL 
  AND ( 
  (DO.ProductBAFFCode = '2' AND DO.OptionBAFFCode IN ('12','13','14','15','16')) 
   OR 
  (DO.ProductBAFFCode IN ('1','3','18','21','24')) 
   ) 
  AND car.Description NOT LIKE 'BASIC LIFE%' 
 
  IF @@ERROR != 0 
   BEGIN 
    SET  @intError = 10 
    GOTO  ERRORHANDLER 
   END 

  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
  /************************************************************************* 
    Insert Prod 1 Opt 99 for Mapping Purposes 
  *************************************************************************/ 
    INSERT INTO DataOutNorthsideP01Payroll 
 ( 
  mapEmployersID, 
  mapJobsID, 
  mapFileLoadLogID, 
  PersonsID, 
  ProductBAFFCode, 
  OptionBAFFCode 
 ) 
 SELECT DISTINCT 
  @intEmployersID, 
  @intJobsID, 
  @intLogLoadID, 
  P.PersonsID, 
  PROD.EmployerKey, 
  OPT.EmployerKey 
    FROM  Persons50 AS P 
  INNER JOIN PersonCoverage50 AS PC 
   ON  PC.[mapJobsID]     =  P.[mapJobsID] 
   AND PC.[EmployersID]    =  P.[EmployersID] 
   AND PC.[PersonsID]     =  P.[PersonsID] 
  INNER JOIN camProducts AS PROD 
   ON  PROD.[ProductsID]    =  PC.[ProductsID] 
  INNER JOIN camOptions AS OPT 
   ON  OPT.[ProductsID]   =  PC.[ProductsID] 
   AND OPT.[OptionsID]    =  PC.[OptionsID] 
  INNER JOIN camPayCycle PAY 
   ON PAY.[EmployersID]   = P.[EmployersID] 
   AND PAY.[PayCycleID]   = P.[PayCycleID] 
 WHERE  P.[mapJobsID] = @intJobsID 
	 AND  PAY.[EmployerKey] = '30'
	 AND  PROD.[EmployerKey] = '1' 
	 AND  OPT.[EmployerKey] = '99' 
	 AND  PC.[CoverageEndDate] IS NULL 
 
  /************************************************************************* 
    EmployeeAmtPercentage Mapping 
  *************************************************************************/ 
 
  SET @varLogMsg = 'EmployeeAmtPercentage Mapping - 1' 
 
  UPDATE DO 
  SET  EmployeeAmtPercentage = CASE 
 WHEN DO.[ProductBAFFCode] IN ('19','20') THEN PC.[PayPeriodCostPre] 
 ELSE PC.[PayPeriodCostPost] 
  END 
  FROM DataOutNorthsideP01Payroll AS DO 
 INNER JOIN PersonCoverage50 AS PC 
  ON  PC.[PersonsID] = DO.[PersonsID] 
 INNER JOIN camProducts AS PROD 
  ON  PROD.[ProductsID]  = PC.[ProductsID] 
  AND DO.[ProductBAFFCode] = PROD.[EmployerKey] 
 INNER JOIN camOptions AS OPT 
  ON  OPT.[ProductsID]  = PC.[ProductsID] 
  AND OPT.[OptionsID] = PC.[OptionsID] 
  AND DO.[OptionBAFFCode] = OPT.[EmployerKey] 
 WHERE DO.[mapJobsID] = @intJobsID 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  SET @varLogMsg = 'EmployeeAmtPercentage Mapping - 2' 
 
  UPDATE DO 
  SET EmployeeAmtPercentage = '0.00', 
   EmployerAmtPercentage = '0.00' 
  FROM DataOutNorthsideP01Payroll AS DO 
  WHERE DO.[mapJobsID] = @intJobsID 
   AND DO.[Deduction] IN ('8930', '8931','8935') 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  SET @varLogMsg = 'EmployeeAmtPercentage Mapping - 3' 
 
  UPDATE DO 
  SET 
 EmployeeAmtPercentage = PC.PayPeriodCostPost, 
 Deduction = '2400' 
  FROM DataOutNorthsideP01Payroll AS DO 
 INNER JOIN PersonCoverage50 AS PC 
  ON  PC.[PersonsID] = DO.[PersonsID] 
 INNER JOIN camProducts AS PROD 
  ON  PROD.[ProductsID]  = PC.[ProductsID] 
  AND DO.[ProductBAFFCode] = PROD.[EmployerKey] 
 INNER JOIN camOptions AS OPT 
  ON  OPT.[ProductsID]  = PC.[ProductsID] 
  AND OPT.[OptionsID] = PC.[OptionsID] 
  AND DO.[OptionBAFFCode] = OPT.[EmployerKey] 
  WHERE DO.[mapJobsID] = @intJobsID 
 AND DO.[ProductBAFFCode] IN ('14') 
 AND DO.[OptionBAFFCode] IN ('1','2','3','4','5','6','7','9','10') 
 AND DO.[Deduction] IS NULL 
 AND DO.[Volume] <= 45000 
 AND (SELECT COUNT(PersonsID) 
   FROM DataOutNorthsideP01Payroll 
   WHERE ProductBAFFCode = '1' 
   AND OptionBAFFCode IN ('11','12','13','17','18','20','22','24','26','30','32','33','34','36','38','40','99') 
   AND PersonsID = DO.PersonsID 
   AND mapJobsID = @intJobsID) > 0 
 AND Exists (SELECT PersonsID
   From PersonCoverage50 AS PC56
  INNER JOIN camProducts AS PROD56
   ON  PROD56.ProductsID = PC56.ProductsID 
  INNER JOIN camOptions AS OPT56 
   ON OPT56.OptionsID = PC56.OptionsID 
 WHERE	PC56.mapJobsID = DO.mapJobsID 
	And PC56.PersonsID = DO.PersonsID 
	And PROD56.EmployerKey = '56' 
	And OPT56.EmployerKey = '1')
 
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 

  SET @varLogMsg = 'EmployeeAmtPercentage Mapping - 3.1' 
 
  UPDATE DO 
  SET 
 EmployeeAmtPercentage = PC.PayPeriodCostPost, 
 Deduction = '8900' 
  FROM DataOutNorthsideP01Payroll AS DO 
 INNER JOIN PersonCoverage50 AS PC 
  ON  PC.[PersonsID] = DO.[PersonsID] 
 INNER JOIN camProducts AS PROD 
  ON  PROD.[ProductsID]  = PC.[ProductsID] 
  AND DO.[ProductBAFFCode] = PROD.[EmployerKey] 
 INNER JOIN camOptions AS OPT 
  ON  OPT.[ProductsID]  = PC.[ProductsID] 
  AND OPT.[OptionsID] = PC.[OptionsID] 
  AND DO.[OptionBAFFCode] = OPT.[EmployerKey] 
  WHERE DO.[mapJobsID] = @intJobsID 
 AND DO.[ProductBAFFCode] IN ('14') 
 AND DO.[OptionBAFFCode] IN ('1','2','3','4','5','6','7','9','10') 
 AND DO.[Deduction] IS NULL 
 AND DO.[Volume] <= 45000 
 AND (SELECT COUNT(PersonsID) 
   FROM DataOutNorthsideP01Payroll 
   WHERE ProductBAFFCode = '1' 
   AND OptionBAFFCode IN ('11','12','13','17','18','20','22','24','26','30','32','33','34','36','38','40','99') 
   AND PersonsID = DO.PersonsID 
   AND mapJobsID = @intJobsID) > 0 
 AND Exists (SELECT PersonsID
   From PersonCoverage50 AS PC56
  INNER JOIN camProducts AS PROD56
   ON  PROD56.ProductsID = PC56.ProductsID 
  INNER JOIN camOptions AS OPT56 
   ON OPT56.OptionsID = PC56.OptionsID 
 WHERE	PC56.mapJobsID = DO.mapJobsID 
	And PC56.PersonsID = DO.PersonsID 
	And PROD56.EmployerKey = '56' 
	And OPT56.EmployerKey = '2')
 
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  SET @varLogMsg = 'EmployeeAmtPercentage Mapping - 4' 
 
  UPDATE DO 
  SET 
 EmployeeAmtPercentage = ((45000/@decRatePer) * @decRate), 
 Deduction = '2400' 
  FROM DataOutNorthsideP01Payroll AS DO 
 INNER JOIN PersonCoverage50 AS PC 
  ON  PC.[PersonsID] = DO.[PersonsID] 
 INNER JOIN camProducts AS PROD 
  ON  PROD.[ProductsID]  = PC.[ProductsID] 
  AND DO.[ProductBAFFCode] = PROD.[EmployerKey] 
 INNER JOIN camOptions AS OPT 
  ON  OPT.[ProductsID]  = PC.[ProductsID] 
  AND OPT.[OptionsID] = PC.[OptionsID] 
  AND DO.[OptionBAFFCode] = OPT.[EmployerKey] 
  WHERE DO.[mapJobsID] = @intJobsID 
 AND DO.[ProductBAFFCode] IN ('14') 
 AND DO.[OptionBAFFCode] IN ('1','2','3','4','5','6','7','9','10') 
 AND DO.[Deduction] IS NULL 
 AND DO.[Volume] > 45000 
 AND (SELECT COUNT(PersonsID) 
   FROM DataOutNorthsideP01Payroll 
   WHERE ProductBAFFCode = '1' 
   AND OptionBAFFCode IN ('11','12','13','17','18','20','22','24','26','30','32','33','34','36','38','40','99') 
   AND PersonsID = DO.PersonsID 
   AND mapJobsID = @intJobsID) > 0 
 AND Exists (SELECT PersonsID
   From PersonCoverage50 AS PC56
  INNER JOIN camProducts AS PROD56
   ON  PROD56.ProductsID = PC56.ProductsID 
  INNER JOIN camOptions AS OPT56 
   ON OPT56.OptionsID = PC56.OptionsID 
 WHERE	PC56.mapJobsID = DO.mapJobsID 
	And PC56.PersonsID = DO.PersonsID 
	And PROD56.EmployerKey = '56' 
	And OPT56.EmployerKey = '1')
	 
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  SET @varLogMsg = 'EmployeeAmtPercentage Mapping - 4.1' 
 
  UPDATE DO 
  SET 
 EmployeeAmtPercentage = PC.PayPeriodCostPost, 
 Deduction = '8900' 
  FROM DataOutNorthsideP01Payroll AS DO 
 INNER JOIN PersonCoverage50 AS PC 
  ON  PC.[PersonsID] = DO.[PersonsID] 
 INNER JOIN camProducts AS PROD 
  ON  PROD.[ProductsID]  = PC.[ProductsID] 
  AND DO.[ProductBAFFCode] = PROD.[EmployerKey] 
 INNER JOIN camOptions AS OPT 
  ON  OPT.[ProductsID]  = PC.[ProductsID] 
  AND OPT.[OptionsID] = PC.[OptionsID] 
  AND DO.[OptionBAFFCode] = OPT.[EmployerKey] 
  WHERE DO.[mapJobsID] = @intJobsID 
 AND DO.[ProductBAFFCode] IN ('14') 
 AND DO.[OptionBAFFCode] IN ('1','2','3','4','5','6','7','9','10') 
 AND DO.[Deduction] IS NULL 
 AND DO.[Volume] > 45000 
 AND (SELECT COUNT(PersonsID) 
   FROM DataOutNorthsideP01Payroll 
   WHERE ProductBAFFCode = '1' 
   AND OptionBAFFCode IN ('11','12','13','17','18','20','22','24','26','30','32','33','34','36','38','40','99') 
   AND PersonsID = DO.PersonsID 
   AND mapJobsID = @intJobsID) > 0 
 AND Exists (SELECT PersonsID
   From PersonCoverage50 AS PC56
  INNER JOIN camProducts AS PROD56
   ON  PROD56.ProductsID = PC56.ProductsID 
  INNER JOIN camOptions AS OPT56 
   ON OPT56.OptionsID = PC56.OptionsID 
 WHERE	PC56.mapJobsID = DO.mapJobsID 
	And PC56.PersonsID = DO.PersonsID 
	And PROD56.EmployerKey = '56' 
	And OPT56.EmployerKey = '2') 
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  SET @varLogMsg = 'EmployeeAmtPercentage Mapping - 5' 
 
  UPDATE DO 
  SET 
 EmployeeAmtPercentage = PC.PayPeriodCostPost, 
 Deduction = '8900' 
 FROM DataOutNorthsideP01Payroll AS DO 
  INNER JOIN PersonCoverage50 AS PC 
   ON  PC.[PersonsID] = DO.[PersonsID] 
  INNER JOIN camProducts AS PROD 
   ON  PROD.[ProductsID]  = PC.[ProductsID] 
   AND DO.[ProductBAFFCode] = PROD.[EmployerKey] 
  INNER JOIN camOptions AS OPT 
   ON  OPT.[ProductsID]  = PC.[ProductsID] 
   AND OPT.[OptionsID] = PC.[OptionsID] 
   AND DO.[OptionBAFFCode] = OPT.[EmployerKey] 
  WHERE DO.[mapJobsID] = @intJobsID 
   AND DO.[ProductBAFFCode] IN ('14') 
   AND DO.[OptionBAFFCode] IN ('1','2','3','4','5','6','7','9','10') 
   AND DO.[Deduction] IS NULL 
   AND (SELECT COUNT(PersonsID) 
     FROM DataOutNorthsideP01Payroll 
     WHERE ProductBAFFCode = '1' 
     AND OptionBAFFCode IN ('15','28') 
     AND PersonsID = DO.PersonsID 
     AND mapJobsID = @intJobsID) > 0 
 AND Exists (SELECT PersonsID
   From PersonCoverage50 AS PC56
  INNER JOIN camProducts AS PROD56
   ON  PROD56.ProductsID = PC56.ProductsID 
  INNER JOIN camOptions AS OPT56 
   ON OPT56.OptionsID = PC56.OptionsID 
 WHERE	PC56.mapJobsID = DO.mapJobsID 
	And PC56.PersonsID = DO.PersonsID 
	And PROD56.EmployerKey = '56' 
	And OPT56.EmployerKey In ('1','2')) 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
  /************************************************************************* 
    Add a row for Prod 14 when > 45k 
  *************************************************************************/ 
 
  SET @varLogMsg = 'Add a row for Prod 14 when > 45k' 
 
 INSERT INTO DataOutNorthsideP01Payroll ( 
  mapEmployersID, 
  mapJobsID, 
  mapFileLoadLogID, 
  PersonsID, 
  SubscriberMapperID, 
  IsSubscriber, 
  PersonsMapperID, 
  DependentsMapperID, 
  MapperID, 
  EmployeeNumber, 
  Deduction, 
  EmployeeAmtPercentage, 
  EmployerAmtPercentage, 
  DeductionStartDate, 
  DeductionEndDate, 
  CoverageBeginDate, 
  CoverageEndDate, 
  ChangeFlag, 
  FirstName, 
  LastName, 
  OptionName, 
  PayCycle, 
  HealthInsCarrier, 
  HealthInsPlan, 
  HealthInsCoverage, 
  HealthInsLevel, 
  NISDTaxFlag, 
  ProductBAFFCode, 
  OptionBAFFCode, 
  CoverageLevelBAFFCode, 
  AdditionalInformation, 
  CampusProductsID, 
  CampusOptionsID, 
  CampuseeCoverageLevelsID, 
  ProcessOrder, 
  IncludeInFile, 
  ArchiveData, 
  ErrorFlag, 
  ActionFlag 
 ) 
 SELECT 
  DO.mapEmployersID, 
  DO.mapJobsID, 
  DO.mapFileLoadLogID, 
  DO.PersonsID, 
  DO.SubscriberMapperID, 
  DO.IsSubscriber, 
  DO.PersonsMapperID, 
  DO.DependentsMapperID, 
  DO.MapperID, 
  DO.EmployeeNumber, 
  '8900', 
  PC.[PayPeriodCostPost] - ((45000/@decRatePer) * @decRate), 
  DO.EmployerAmtPercentage, 
  DO.DeductionStartDate, 
  DO.DeductionEndDate, 
  DO.CoverageBeginDate, 
  DO.CoverageEndDate, 
  DO.ChangeFlag, 
  DO.FirstName, 
  DO.LastName, 
  DO.OptionName, 
  DO.PayCycle, 
  DO.HealthInsCarrier, 
  DO.HealthInsPlan, 
  DO.HealthInsCoverage, 
  DO.HealthInsLevel, 
  'N', 
  DO.ProductBAFFCode, 
  DO.OptionBAFFCode, 
  DO.CoverageLevelBAFFCode, 
  DO.AdditionalInformation, 
  DO.CampusProductsID, 
  DO.CampusOptionsID, 
  DO.CampuseeCoverageLevelsID, 
  2, 
  DO.IncludeInFile, 
  DO.ArchiveData, 
  DO.ErrorFlag, 
  DO.ActionFlag 
 FROM DataOutNorthsideP01Payroll AS DO 
  INNER JOIN PersonCoverage50 AS PC 
   ON  PC.[PersonsID] = DO.[PersonsID] 
   AND PC.[Volume] > 45000 
  INNER JOIN camProducts AS PROD 
   ON  PROD.[ProductsID]  = PC.[ProductsID] 
   AND DO.[ProductBAFFCode] = PROD.[EmployerKey] 
  INNER JOIN camOptions AS OPT 
   ON  OPT.[ProductsID]  = PC.[ProductsID] 
   AND OPT.[OptionsID] = PC.[OptionsID] 
   AND DO.[OptionBAFFCode] = OPT.[EmployerKey] 
  WHERE DO.[mapJobsID] = @intJobsID 
   AND DO.[ProductBAFFCode] IN ('14') 
   AND DO.[OptionBAFFCode] IN ('1','2','3','4','5','6','7','9','10') 
   AND DO.[Deduction] IN ('2400') 
   AND DO.[Volume] > 45000 
   AND (SELECT COUNT(PersonsID) 
     FROM DataOutNorthsideP01Payroll 
     WHERE ProductBAFFCode = '1' 
     AND OptionBAFFCode IN ('11','12','13','17','18','20','22','24','26','30','32','33','34','36','38','40','99') 
     AND PersonsID = DO.PersonsID 
     AND mapJobsID = @intJobsID) > 0 
 AND Exists (SELECT PersonsID
   From PersonCoverage50 AS PC56
  INNER JOIN camProducts AS PROD56
   ON  PROD56.ProductsID = PC56.ProductsID 
  INNER JOIN camOptions AS OPT56 
   ON OPT56.OptionsID = PC56.OptionsID 
 WHERE	PC56.mapJobsID = DO.mapJobsID 
	And PC56.PersonsID = DO.PersonsID 
	And PROD56.EmployerKey = '56' 
	And OPT56.EmployerKey = '1')
	 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
  /*************************************************************************** 
    Delete Product 1 Option 99 Records 
  ***************************************************************************/ 
 
 DELETE FROM DataOutNorthsideP01Payroll 
 WHERE mapJobsID = @intJobsID 
  AND ProductBAFFCode = '1' 
  AND OptionBAFFCode = '99' 
 
  /************************************************************************* 
    CoverageBeginDate Mapping 
  *************************************************************************/ 
 
  SET @varLogMsg = 'CoverageBeginDate Mapping' 
 
  UPDATE DO 
  SET  CoverageBeginDate  = [dbo].[mapMaxDate] (([dbo].[mapMaxDate](PC.[CoverageBeginDate], PC.[CoverageChangeDate])), 
           ([dbo].[mapMaxDate](PROD.[ProductPlanStartDate], PC.[CoverageCostChangeDate]))) 
  FROM DataOutNorthsideP01Payroll AS DO 
  INNER JOIN PersonCoverage50 AS PC 
   ON  PC.[PersonsID]   = DO.[PersonsID] 
  INNER JOIN camProducts AS PROD 
   ON  PROD.[ProductsID]   = PC.[ProductsID] 
   AND DO.[ProductBAFFCode] = PROD.[EmployerKey] 
  INNER JOIN camOptions AS OPT 
   ON  OPT.[ProductsID]   = PC.[ProductsID] 
   AND OPT.[OptionsID]   = PC.[OptionsID] 
   AND DO.[OptionBAFFCode]  = OPT.[EmployerKey] 
  WHERE DO.[mapJobsID]   = @intJobsID 
 
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
/************************************************************************* 
CONVERSION 
*************************************************************************/ 
SET @varLogMsg = 'Conversions' 
 
EXEC sp_Conversion_ForJobTables @intEmployersID, 
        @intJobsID 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 10 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
 
/************************************************************************* 
BUSINESS RULE 
*************************************************************************/ 
SET @varLogMsg = 'Business Rules' 
 
-- EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutNorthsideP01Payroll', 'SocialSecurity', '-', '', 0 
 EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutNorthsideP01Payroll', 'OptionName', ',', '', 0 
-- EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutNorthsideP01Payroll', 'CoverageLevel', ',', '', 0 
 EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutNorthsideP01Payroll', 'DeductionStartDate', 101,  0 
 EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutNorthsideP01Payroll', 'DeductionEndDate', 101,  0 
 EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutNorthsideP01Payroll', 'CoverageBeginDate', 101,  0 
 EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutNorthsideP01Payroll', 'CoverageEndDate', 101,  0 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 10 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
/************************************************************************* 
 Decimal Formatting 
*************************************************************************/ 
  SET @varLogMsg = 'Decimal Formatting' 
 
  UPDATE DO 
  SET EmployeeAmtPercentage = CONVERT(VARCHAR, CONVERT(MONEY, EmployeeAmtPercentage)), 
 EmployerAmtPercentage = CONVERT(VARCHAR, CONVERT(MONEY, EmployerAmtPercentage)) 
  FROM DataOutNorthsideP01Payroll DO 
 WHERE DO.mapJobsID = @intJobsID 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 
 
/*********************************************************** 
UPDATE THE TERMINATION RECORDS 
***********************************************************/ 
IF @intTrackChanges = 1 
 BEGIN 
  /********************************************* 
    Flag the New Records with a N 
  *********************************************/ 
  SET @varLogMsg = 'sp_Change_Mark_New_Records' 
 
  EXEC sp_Change_Mark_New_Records  @intEmployersID, 
           @intJobsID, 
           @vcAdditionalClause = 
            ' 
            AND ISNULL(A.[ProductBAFFCode], '''') = ISNULL(B.[ProductBAFFCode], '''') 
            AND ISNULL(A.[ProcessOrder], 0)   = ISNULL(B.[ProcessOrder], 0) 
            ', 
           @intAddBackTerm  = 1 
 
 
  IF @@ERROR != 0 
   BEGIN 
    SET @intError = 10 
    GOTO ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  /********************************************************************************************** 
    Track Changes for  EE Amt/Percent, ER Amt/Percent, or Enrollment Date/Coverage Begin Date. 
  **********************************************************************************************/ 
 
  SET @varLogMsg = 'Track Changes for  EE Amt/Percent, ER Amt/Percent, or Enrollment Date/Coverage Begin Date' 
 
  UPDATE A 
  SET [ActionFlag] = CASE 
  WHEN ISNULL(CAST(A.[EmployeeAmtPercentage] AS varchar),'') != ISNULL(CAST(B.[EmployeeAmtPercentage] AS varchar),'') THEN 'C2' 
  WHEN ISNULL(CAST(A.[EmployerAmtPercentage] AS varchar),'') != ISNULL(CAST(B.[EmployerAmtPercentage] AS varchar),'') THEN 'C2' 
  WHEN ISNULL(CAST(A.[CoverageBeginDate] AS varchar),'') != ISNULL(CAST(B.[CoverageBeginDate] AS varchar),'') THEN 'C2' 
 END 
  FROM DataOutNorthsideP01Payroll AS A 
 INNER JOIN ArchiveDataOutNorthsideP01Payroll AS B 
  ON  A.[mapJobsID]  =  B.[mapJobsID] 
  AND A.[MapperID]  =  B.[MapperID] 
        AND ISNULL(A.[ProductBAFFCode], '') = ISNULL(B.[ProductBAFFCode], '') 
        AND ISNULL(A.[ProcessOrder], 0)   = ISNULL(B.[ProcessOrder], 0) 
   WHERE A.ActionFlag IS NULL 
 AND A.mapJobsID = @intJobsID 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  /********************************************************************************************** 
    Add back records that have a different deduction code due to an option change 
  **********************************************************************************************/ 
 
  SET @varLogMsg = 'Add back changed records' 
 
  INSERT INTO DataOutNorthsideP01Payroll 
  SELECT DISTINCT 
 B.[mapEmployersID], 
 B.[mapJobsID], 
 @intLogLoadID, 
 B.[PersonsID], 
 B.[SubscriberMapperID], 
 B.[IsSubscriber], 
 B.[PersonsMapperID], 
 B.[DependentsMapperID], 
 B.[MapperID], 
 B.[EmployeeNumber], 
 B.[Deduction], 
 B.[EmployeeAmtPercentage], 
 B.[EmployerAmtPercentage], 
 B.[DeductionStartDate], 
 B.[DeductionEndDate], 
 B.[CoverageBeginDate], 
 B.[CoverageEndDate], 
 B.[ChangeFlag], 
 B.[FirstName], 
 B.[LastName], 
 B.[OptionName], 
 B.[PayCycle], 
 B.[HealthInsCarrier], 
 B.[HealthInsPlan], 
 B.[HealthInsCoverage], 
 B.[HealthInsLevel], 
 B.[NISDTaxFlag], 
 B.[OptionCoverageLevel], 
 B.[Age], 
 B.[Volume], 
 B.[ProductBAFFCode], 
 B.[OptionBAFFCode], 
 B.[CoverageLevelBAFFCode], 
 B.[AdditionalInformation], 
 B.[CampusProductsID], 
 B.[CampusOptionsID], 
 B.[CampuseeCoverageLevelsID], 
 B.[ProcessOrder], 
 B.[IncludeInFile], 
 B.[ArchiveData], 
 NULL AS [ErrorFlag], 
 'TC' AS [ActionFlag],
 B.OptionCoverageLevel2 
FROM  DataOutNorthsideP01Payroll AS A 
  INNER JOIN ArchiveDataOutNorthsideP01Payroll AS B 
   ON  A.mapJobsID  =  B.mapJobsID 
   AND A.MapperID  =  B.MapperID 
            AND ISNULL(A.ProductBAFFCode, '') = ISNULL(B.ProductBAFFCode, '') 
            AND ISNULL(A.ProcessOrder, 0)   = ISNULL(B.ProcessOrder, 0) 
  WHERE A.mapJobsID = @intJobsID 
 AND A.ActionFlag = 'C' 
-- AND A.OptionBAFFCode <> B.OptionBAFFCode 
-- AND A.Deduction <> B.Deduction 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  /********************************************************************************************** 
    Set Coverage End Date for termed records 
  **********************************************************************************************/ 
 
  SET @varLogMsg = 'Set Coverage End Date for termed records' 
 
  DECLARE @varValue varchar(255) 
  SET  @varValue = CAST(GETDATE() as varchar) 
 
  EXEC sp_TC_StampTermDate @intEmployersID   = @intEmployersID, 
         @intJobsID     = @intJobsID, 
         @varTableName   = 'DataOutNorthsideP01Payroll', 
         @varActionFlag   = 'TC', 
         @varDOFieldName   = 'CoverageEndDate', 
         @intCoverageDate  = 1, 
         @varCampusVersionTable = '50', 
         @varDateMinus1Day  = 'CoverageBeginDate', 
         @varProductEmployerKey = '1', 
         @varDateForNulls  = @varValue, 
         @intConvertDateFormat = null, 
         @TermOnly    = 0 
 
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  /********************************************************************************************** 
    Update DeductionStartDate 
  **********************************************************************************************/ 
 
  SET @varLogMsg = 'DeductionStartDate - New' 
   UPDATE DO 
   SET  DeductionStartDate = CASE 
           WHEN (DATEPART(D, P.HireDate) = 1) THEN P.HireDate 
           ELSE (dateadd(d, -datepart(d,P.HireDate)+1, (dateadd(m,1,P.HireDate)))) 
           END 
   FROM DataOutNorthsideP01Payroll AS DO 
   INNER JOIN Persons50 AS P 
    ON P.[PersonsID]  =  DO.[PersonsID] 
   WHERE DO.[mapJobsID]  = @intJobsID 
    AND DO.[ActionFlag]  = 'N' 
 
    EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  SET @varLogMsg = 'DeductionStartDate - Change' 
   UPDATE DO 
   SET  DeductionStartDate  = [dbo].[mapMaxDate] (([dbo].[mapMaxDate](PC.[CoverageBeginDate], PC.[CoverageChangeDate])), 
            ([dbo].[mapMaxDate](PROD.[ProductPlanStartDate], PC.[CoverageCostChangeDate]))) 
   FROM DataOutNorthsideP01Payroll AS DO 
   INNER JOIN PersonCoverage50 AS PC 
    ON  PC.[PersonsID]   = DO.[PersonsID] 
   INNER JOIN camProducts AS PROD 
    ON  PROD.[ProductsID]   = PC.[ProductsID] 
    AND DO.[ProductBAFFCode] = PROD.[EmployerKey] 
   INNER JOIN camOptions AS OPT 
    ON  OPT.[ProductsID]   = PC.[ProductsID] 
    AND OPT.[OptionsID]   = PC.[OptionsID] 
    AND DO.[OptionBAFFCode]  = OPT.[EmployerKey] 
   WHERE DO.[mapJobsID]   = @intJobsID 
    AND (DO.[ActionFlag]   != 'N' 
  OR DO.[ActionFlag] IS NULL) 
 
 
    EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  /********************************************************************************************** 
    Update CoverageEndDate 
  **********************************************************************************************/ 
 
  SET @varLogMsg = 'CoverageEndDate' 
   UPDATE DO 
   SET  CoverageEndDate   = IsNull(PC.[CoverageEndDate], DateAdd(day, -1, PC.[CoverageBeginDate])) 
   FROM DataOutNorthsideP01Payroll AS DO 
   INNER JOIN PersonCoverage50 AS PC 
    ON  PC.[PersonsID]   = DO.[PersonsID] 
   INNER JOIN camProducts AS PROD 
    ON  PROD.[ProductsID]   = PC.[ProductsID] 
    AND DO.[ProductBAFFCode] = PROD.[EmployerKey] 
--   INNER JOIN camOptions AS OPT 
--   ON  OPT.[ProductsID]   = PC.[ProductsID] 
--    AND OPT.[OptionsID]   = PC.[OptionsID] 
--    AND DO.[OptionBAFFCode]  = OPT.[EmployerKey] 
   WHERE DO.[mapJobsID] = @intJobsID 
    AND DO.[ActionFlag] IN ('T','TC') 
    AND DO.[ErrorFlag] IS NULL 
    AND DO.[ProcessOrder] = '1' 
 
   UPDATE DO 
   SET  CoverageEndDate   = IsNull(PC.[CoverageEndDate], DateAdd(day, -1, PC.[CoverageBeginDate])) 
   FROM DataOutNorthsideP01Payroll AS DO 
   INNER JOIN PersonCoverage50 AS PC 
    ON  PC.[PersonsID]   = DO.[PersonsID] 
   INNER JOIN camProducts AS PROD 
    ON  PROD.[ProductsID]   = PC.[ProductsID] 
    AND DO.[ProductBAFFCode] = PROD.[EmployerKey] 
--   INNER JOIN camOptions AS OPT 
--   ON  OPT.[ProductsID]   = PC.[ProductsID] 
--    AND OPT.[OptionsID]   = PC.[OptionsID] 
--    AND DO.[OptionBAFFCode]  = OPT.[EmployerKey] 
   WHERE DO.[mapJobsID] = @intJobsID 
    AND DO.[ActionFlag] IN ('T','TC') 
    AND DO.[ErrorFlag] IS NULL 
    AND DO.[ProcessOrder] = '2' 
 
    EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
 
  /********************************************************************************************** 
    Update DeductionEndDate 
  **********************************************************************************************/ 
 
  SET @varLogMsg = 'DeductionEndDate' 
   UPDATE DO 
   SET  DeductionEndDate  = DATEADD(d, -1, DATEADD(m, DATEDIFF(m, 0, DO.[CoverageEndDate]), 0)) 
   FROM DataOutNorthsideP01Payroll AS DO 
   WHERE DO.[mapJobsID]   = @intJobsID 
    AND DO.[ActionFlag]   IN ('T','TC') 
 
    EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
 
  /********************************************************************************************** 
    Update Action Flag 
  **********************************************************************************************/ 
 
  SET @varLogMsg = 'Action Flag' 
   UPDATE DO 
   SET  ChangeFlag   = '2' 
   FROM DataOutNorthsideP01Payroll AS DO 
   WHERE DO.[mapJobsID]  = @intJobsID 
    AND DO.[ActionFlag]  IN ('T','TC','C2') 
 
   UPDATE DO 
   SET ActionFlag = 'C' 
   FROM DataOutNorthsideP01Payroll AS DO 
   WHERE DO.[mapJobsID] = @intJobsID 
    AND DO.[ActionFlag] = 'C2' 
 
    EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  /********************************************************************************************** 
    Error Out Paycycle Changes that are seen as Terms 
  **********************************************************************************************/ 
  SET @varLogMsg = 'Error Out Paycycle Changes that are seen as Terms ' 
 
 UPDATE DO 
   SET  ErrorFlag = '90' 
   FROM DataOutNorthsideP01Payroll DO 
 INNER JOIN Persons50 P 
  ON P.mapJobsID = DO.mapJobsID 
  AND P.MapperID = DO.MapperID 
 INNER JOIN camPayCycle PAY 
   ON PAY.EmployersID = P.EmployersID
   AND PAY.PayCycleID = P.PayCycleID 
 WHERE DO.mapJobsID = @intJobsID 
    AND DO.ActionFlag = 'T' 
    AND PAY.EmployerKey NOT IN ('30') 
 
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
 END 
 
/************************************************************************* 
 Date Formatting 
*************************************************************************/ 
 
  EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutNorthsideP01Payroll', 'DeductionStartDate', 101,  0 
  EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutNorthsideP01Payroll', 'DeductionEndDate',  101,  0 
  EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutNorthsideP01Payroll', 'CoverageEndDate',  101,  0 
 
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
