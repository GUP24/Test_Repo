CREATE PROCEDURE stage.sp_JobLogic_CoPERA_P01 
        ( 
        @intEmployersID  as int, 
        @intJobsID    as int, 
        @intLogLoadID  as int, 
        @intTestMode  as int, 
        @intAuditMode  as int, 
        @intTrackChanges  as int 
        ) 
 
 
AS 
 
 
/****************************************************************** 
Purpose : This Proc will perform Job Specific logic for the PERA P01 
 
Inputs  :   EmployersID 
   JobID 
 
Returns :   None 
 
Authors : Thuy Bui   03/16/2005 
 
History: Thuy Bui   03/16/2005 Created 
 
   Thuy Bui   04/05/2005 Use InitialUserName not the one created by Campus. 
           It is stored in Vxx_Campus_Inc.Logon.ClientUserKey field. 
 
   Thuy Bui   04/27/2005 Changed logic to get death & termination dates. 
 
   Thuy Bui   09/16/2005 Per td #180 
           Set [CoverageEndDate]  =  DATEADD(d, -1, CAST(CoverageBeginDate AS datetime)) 
           for DateCode = 3 and CoverageEndDate is null 
 
   Richard W Collins 4/21/2006 Converted to DP.NET JobLogic stored procedure 
 
   Patrick Killalea 12/14/2012 Modified InitialUserName to pull EmployerKey from Persons66 per QC#164770 
 
   Patrick Killalea 03/12/2014 Added logic to update DateCode on Mapper side QC#164770 
 
   Patrick Killalea 04/10/2014 Set @intTrackChanges to 1 as the tracking logic was being bypassed QC#191543 
 
   Patrick Killalea 04/28/2014 Added code to Default Date Code to 99 and updated DateCode 3 
 
Notes: 
 
Sample: 
 
DECLARE @intEmployersID  int 
DECLARE @intJobsID   int 
DECLARE @intLogLoadID  int 
DECLARE @intTestMode  int 
DECLARE @intAuditMode  int 
DECLARE @intTrackChanges int 
 
SET  @intEmployersID  = 68 
SET  @intJobsID    = 632 
SET  @intLogLoadID   = -1 
SET  @intTestMode   = 1 
SET  @intAuditMode  = 0 
SET  @intTrackChanges = 0 
 
 
 
EXEC  sp_JobLogic_CoPERA_P01 @intEmployersID, 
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
 
SET @intTrackChanges = '1' 
 
SET @varStoredProc = 'sp_JobLogic_CoPERA_P01' 
 
/* 
 DECLARE @intEmployersID  int 
 DECLARE @intJobsID   int 
 DECLARE @intLogLoadID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intEmployersID  = 68 
 SET  @intJobsID    = 632 
 SET  @intLogLoadID   = -1 
 SET  @intTestMode   = 1 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
SET NOCOUNT ON 
 
 
 
 
/************************************************************************* 
CLIENT SPECIFIC TABLES 
Move the information to the CLIENT SPECIFIC TABLES 
*************************************************************************/ 
EXEC sp_br_DynamicMapping @intEmployersID, 
       @intJobsID, 
       @intLogLoadID, 
       1 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 7 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Dynamic Mapping' 
 
 
/************************************************************************* 
  Custom mapping 
*************************************************************************/ 
DECLARE @varSPMapperData varchar(255) 
 
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePERA',  @varSPMapperData OUTPUT 
 
 
SET ANSI_WARNINGS OFF 
 
 
create table #tmpAssg 
 ( 
  PersonsID   int, 
  AssignmentDate  smalldatetime 
 ) 
 
 
create table #tmpBeg 
 ( 
  PersonsID   int, 
  CoverageBeginDate smalldatetime 
 ) 
 
 
create table #tmpEnd 
 ( 
  PersonsID   int, 
  CoverageEndDate  smalldatetime 
 ) 
 
 
create table #tmpDeath 
 ( 
  PersonsID   int, 
  DeathDate   smalldatetime 
 ) 
 
 
create table #tmpTerm 
 ( 
  PersonsID   int, 
  TerminationDate  smalldatetime 
 ) 
 
 
create table #tmpChange 
 ( 
  PersonsID   int, 
  DataChangeDate  smalldatetime 
 ) 
 
 
IF ISNULL(@varSPMapperData, '0') = '0' 
 BEGIN 
  INSERT INTO #tmpAssg 
 
  SELECT P.[PersonsID], 
    MAX(PC.[AssignmentDate]) 
  FROM Persons50 AS P 
    INNER JOIN camEmployersLocation AS EL ON EL.[EmployersID]   = P.[EmployersID] 
              AND EL.[EmployersLocationID] = P.[EmployersLocationID] 
              AND EL.[LocationFlag] = 0 
    INNER JOIN PersonCoverage50 AS PC  ON PC.[mapJobsID]    = P.[mapJobsID] 
              AND PC.[EmployersID]   = P.[EmployersID] 
              AND PC.[PersonsID]    = P.[PersonsID] 
    INNER JOIN camProducts AS PROD   ON PROD.[EmployersID]   = PC.[EmployersID] 
              AND PROD.[ProductsID]   = PC.[ProductsID] 
              AND PROD.[EmployerKey]    IN  ('14', '92', '93', '94', '95', '96', '97') 
    INNER JOIN camOptions AS OPT   ON OPT.[EmployersID]   = PC.[EmployersID] 
              AND OPT.[ProductsID]   = PC.[ProductsID]                                  AND OPT.[OptionsID]    = PC.[OptionsID] 
              AND OPT.[OptOutFlag]    =  0 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    PC.[AssignmentDate] 
 
 
  INSERT INTO #tmpBeg 
 
  SELECT P.[PersonsID], 
    MAX(PC.[CoverageBeginDate]) 
  FROM Persons50 AS P 
    INNER JOIN camEmployersLocation AS EL ON EL.[EmployersID]   = P.[EmployersID] 
              AND EL.[EmployersLocationID] = P.[EmployersLocationID] 
              AND EL.[LocationFlag] = 0 
    INNER JOIN PersonCoverage50 AS PC  ON PC.[mapJobsID]    = P.[mapJobsID] 
              AND PC.[EmployersID]   = P.[EmployersID] 
              AND PC.[PersonsID]    = P.[PersonsID] 
    INNER JOIN camProducts AS PROD   ON PROD.[EmployersID]   = PC.[EmployersID] 
              AND PROD.[ProductsID]   = PC.[ProductsID] 
              AND PROD.[EmployerKey]    IN  ('14', '92', '93', '94', '95', '96', '97') 
    INNER JOIN camOptions AS OPT   ON OPT.[EmployersID]   = PC.[EmployersID] 
              AND OPT.[ProductsID]   = PC.[ProductsID] 
              AND OPT.[OptionsID]    = PC.[OptionsID] 
              AND OPT.[OptOutFlag]    =  0 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    PC.[CoverageBeginDate] 
 
 
  INSERT INTO #tmpEnd 
 
  SELECT P.[PersonsID], 
    MAX(PC.[CoverageEndDate]) 
  FROM Persons50 AS P 
    INNER JOIN camEmployersLocation AS EL ON EL.[EmployersID]   = P.[EmployersID] 
              AND EL.[EmployersLocationID] = P.[EmployersLocationID] 
              AND EL.[LocationFlag] = 0 
    INNER JOIN PersonCoverage50 AS PC  ON PC.[mapJobsID]    = P.[mapJobsID] 
              AND PC.[EmployersID]   = P.[EmployersID] 
              AND PC.[PersonsID]    = P.[PersonsID] 
    INNER JOIN camProducts AS PROD   ON PROD.[EmployersID]   = PC.[EmployersID] 
              AND PROD.[ProductsID]   = PC.[ProductsID] 
              AND PROD.[EmployerKey]    IN  ('14', '92', '93', '94', '95', '96', '97') 
    INNER JOIN camOptions AS OPT   ON OPT.[EmployersID]   = PC.[EmployersID] 
              AND OPT.[ProductsID]   = PC.[ProductsID] 
              AND OPT.[OptionsID]    = PC.[OptionsID] 
              AND OPT.[OptOutFlag]    =  0 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    PC.[CoverageEndDate] 
 
 
  INSERT INTO #tmpDeath 
 
  SELECT P.[PersonsID], 
    P.[DeathDate] 
  FROM Persons50 AS P 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    P.[DeathDate] 
 
 
  INSERT INTO #tmpTerm 
 
  SELECT P.[PersonsID], 
    P.[TerminationDate] 
  FROM Persons50 AS P 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    P.[TerminationDate] 
 
 
  INSERT INTO #tmpChange 
 
  SELECT P.[PersonsID], 
    MAX(PC.[DataChangeDate]) 
  FROM Persons50 AS P 
    INNER JOIN camEmployersLocation AS EL ON EL.[EmployersID]   = P.[EmployersID] 
              AND EL.[EmployersLocationID] = P.[EmployersLocationID] 
              AND EL.[LocationFlag] = 0 
    INNER JOIN PersonCoverage50 AS PC  ON PC.[mapJobsID]    = P.[mapJobsID] 
              AND PC.[EmployersID]   = P.[EmployersID] 
              AND PC.[PersonsID]    = P.[PersonsID] 
    INNER JOIN camProducts AS PROD   ON PROD.[EmployersID]   = PC.[EmployersID] 
              AND PROD.[ProductsID]   = PC.[ProductsID] 
              AND PROD.[EmployerKey]    IN  ('14', '92', '93', '94', '95', '96', '97') 
    INNER JOIN camOptions AS OPT   ON OPT.[EmployersID]   = PC.[EmployersID] 
   AND OPT.[ProductsID]   = PC.[ProductsID] 
              AND OPT.[OptionsID]    = PC.[OptionsID] 
              AND OPT.[OptOutFlag]    =  0 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    PC.[DataChangeDate] 
 
 
  -- Default DateCode to CoverageBeginDate for Base pull 
  UPDATE DO 
  SET  [DateCode] = 2 
  FROM DataOutPERAP01 AS DO 
  WHERE [mapJobsID] = @intJobsID 
 END 
ELSE 
 BEGIN 
  INSERT INTO #tmpAssg 
 
  SELECT P.[PersonsID], 
    MAX(PC.[AssignmentDate]) 
  FROM Persons50 AS P 
    INNER JOIN camEmployersLocation AS EL ON EL.[EmployersID]   = P.[EmployersID] 
              AND EL.[EmployersLocationID] = P.[EmployersLocationID] 
       AND EL.[LocationFlag] = 0 
    INNER JOIN PersonCoverage50 AS PC  ON PC.[mapJobsID]    = P.[mapJobsID] 
              AND PC.[EmployersID]   = P.[EmployersID] 
            AND PC.[PersonsID]    = P.[PersonsID] 
    INNER JOIN camProducts AS PROD   ON PROD.[EmployersID]   = PC.[EmployersID] 
              AND PROD.[ProductsID]   = PC.[ProductsID] 
              AND PROD.[EmployerKey]    IN  ('14', '92', '93', '94', '95', '96', '97') 
    INNER JOIN camOptions AS OPT   ON OPT.[EmployersID]   = PC.[EmployersID] 
              AND OPT.[ProductsID]   = PC.[ProductsID] 
              AND OPT.[OptionsID]    = PC.[OptionsID] 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    PC.[AssignmentDate] 
 
 
  INSERT INTO #tmpBeg 
 
  SELECT P.[PersonsID], 
    MAX(PC.[CoverageBeginDate]) 
  FROM Persons50 AS P 
    INNER JOIN camEmployersLocation AS EL ON EL.[EmployersID]   = P.[EmployersID] 
              AND EL.[EmployersLocationID] = P.[EmployersLocationID] 
              AND EL.[LocationFlag] = 0 
    INNER JOIN PersonCoverage50 AS PC  ON PC.[mapJobsID]    = P.[mapJobsID] 
              AND PC.[EmployersID]   = P.[EmployersID] 
              AND PC.[PersonsID]    = P.[PersonsID] 
    INNER JOIN camProducts AS PROD   ON PROD.[EmployersID]   = PC.[EmployersID] 
              AND PROD.[ProductsID]   = PC.[ProductsID] 
              AND PROD.[EmployerKey]    IN  ('14', '92', '93', '94', '95', '96', '97') 
    INNER JOIN camOptions AS OPT   ON OPT.[EmployersID]   = PC.[EmployersID] 
              AND OPT.[ProductsID]   = PC.[ProductsID] 
              AND OPT.[OptionsID]    = PC.[OptionsID] 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    PC.[CoverageBeginDate] 
 
 
  INSERT INTO #tmpEnd 
 
  SELECT P.[PersonsID], 
    MAX(PC.[CoverageEndDate]) 
  FROM Persons50 AS P 
    INNER JOIN camEmployersLocation AS EL ON EL.[EmployersID]   = P.[EmployersID] 
              AND EL.[EmployersLocationID] = P.[EmployersLocationID] 
              AND EL.[LocationFlag] = 0 
    INNER JOIN PersonCoverage50 AS PC  ON PC.[mapJobsID]    = P.[mapJobsID] 
              AND PC.[EmployersID]   = P.[EmployersID] 
              AND PC.[PersonsID]    = P.[PersonsID] 
    INNER JOIN camProducts AS PROD   ON PROD.[EmployersID]   = PC.[EmployersID] 
              AND PROD.[ProductsID]   = PC.[ProductsID] 
              AND PROD.[EmployerKey]    IN  ('14', '92', '93', '94', '95', '96', '97') 
    INNER JOIN camOptions AS OPT   ON OPT.[EmployersID]   = PC.[EmployersID] 
              AND OPT.[ProductsID]   = PC.[ProductsID] 
              AND OPT.[OptionsID]    = PC.[OptionsID] 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    PC.[CoverageEndDate] 
 
 
  INSERT INTO #tmpDeath 
 
  SELECT P.[PersonsID], 
    P.[DeathDate] 
  FROM Persons50 AS P 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    P.[DeathDate] 
 
 
  INSERT INTO #tmpTerm 
 
  SELECT P.[PersonsID], 
    P.[TerminationDate] 
  FROM Persons50 AS P 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    P.[TerminationDate] 
 
 
  INSERT INTO #tmpChange 
 
  SELECT P.[PersonsID], 
    MAX(PC.[DataChangeDate]) 
  FROM Persons50 AS P 
    INNER JOIN camEmployersLocation AS EL ON EL.[EmployersID]   = P.[EmployersID] 
             AND EL.[EmployersLocationID] = P.[EmployersLocationID] 
           AND EL.[LocationFlag] = 0 
    INNER JOIN PersonCoverage50 AS PC  ON PC.[mapJobsID]    = P.[mapJobsID] 
              AND PC.[EmployersID]   = P.[EmployersID] 
              AND PC.[PersonsID]    = P.[PersonsID] 
    INNER JOIN camProducts AS PROD   ON PROD.[EmployersID]   = PC.[EmployersID] 
              AND PROD.[ProductsID]   = PC.[ProductsID] 
              AND PROD.[EmployerKey]    IN  ('14', '92', '93', '94', '95', '96', '97') 
    INNER JOIN camOptions AS OPT   ON OPT.[EmployersID]   = PC.[EmployersID] 
              AND OPT.[ProductsID]   = PC.[ProductsID] 
              AND OPT.[OptionsID]    = PC.[OptionsID] 
  WHERE P.[mapJobsID] = @intJobsID 
  GROUP BY 
    P.[PersonsID], 
    PC.[DataChangeDate] 
 
 
 END 
 
  /********************************************************************************************** 
 Update Dates 
  **********************************************************************************************/ 
 
UPDATE DO 
SET  [AssignmentDate]  = t.[AssignmentDate] 
FROM DataOutPERAP01 AS DO 
  INNER JOIN #tmpAssg AS t ON t.[PersonsID] = DO.[PersonsID] 
WHERE DO.[mapJobsID] = @intJobsID 
 
 
UPDATE DO 
SET  [CoverageBeginDate]  = t.[CoverageBeginDate] 
FROM DataOutPERAP01 AS DO 
  INNER JOIN #tmpBeg AS t ON t.[PersonsID] = DO.[PersonsID] 
WHERE DO.[mapJobsID] = @intJobsID 
 
 
UPDATE DO 
SET  [CoverageEndDate]  = t.[CoverageEndDate] 
FROM DataOutPERAP01 AS DO 
  INNER JOIN #tmpEnd AS t ON t.[PersonsID] = DO.[PersonsID] 
WHERE DO.[mapJobsID] = @intJobsID 
 
 
UPDATE DO 
SET  [DeathDate]  = [dbo].[mapMaxDate]( 
            CAST(tD.[DeathDate] AS datetime), 
            CAST(tT.[TerminationDate] AS datetime) 
            ) 
 
FROM DataOutPERAP01 AS DO 
  INNER JOIN #tmpDeath  AS tD ON tD.[PersonsID] = DO.[PersonsID] 
  INNER JOIN #tmpTerm  AS tT ON tT.[PersonsID] = DO.[PersonsID] 
WHERE DO.[mapJobsID] = @intJobsID 
 
 
UPDATE DO 
SET  [RejectedDate]  = t.[DataChangeDate] 
FROM DataOutPERAP01 AS DO 
  INNER JOIN #tmpChange AS t ON t.[PersonsID] = DO.[PersonsID] 
WHERE DO.[mapJobsID] = @intJobsID 
 
 
  IF @@ERROR != 0 
   BEGIN 
    SET @intError = 9 
    GOTO ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Dates' 
 
  /********************************************************************************************** 
 Default Date Code to 99 
  **********************************************************************************************/ 
 
UPDATE DO 
SET DateCode = 99 
FROM DataOutPERAP01 DO 
WHERE DO.mapJobsID = @intJobsID 
 
 
  IF @@ERROR != 0 
   BEGIN 
    SET @intError = 9 
    GOTO ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default Date Code to 99' 
 
  /********************************************************************************************** 
    Date Code Logic 
  **********************************************************************************************/ 
 
--DateCode 1 
--Pending Election - Pending Approval 
UPDATE DO 
SET DateCode = 1 
 
FROM DataOutPERAP01 DO 
LEFT JOIN PersonCoverage50 AS PC 
ON  PC.[mapJobsID] = DO.[mapJobsID] 
AND PC.[PersonsID] = DO.[PersonsID] 
AND ((PC.ProductsID = '1245' AND PC.OptionsID IN ('5058','5059','5060','5061')) 
 OR (PC.ProductsID = '1250' AND PC.OptionsID = '5071') 
 OR (PC.ProductsID = '1251' AND PC.OptionsID = '5073')) 
AND (ISNULL(CAST(PC.CoverageEndDate AS DateTime),'01/01/9999') < GETDATE()) 
LEFT JOIN AppPersonCoverage50 AS APC 
ON  APC.[mapJobsID] = DO.[mapJobsID] 
AND APC.[PersonsID] = DO.[PersonsID] 
AND APC.ProductsID = '1245' 
LEFT JOIN PendingPersCoverage50 AS PPC 
ON  PPC.[mapJobsID] = DO.[mapJobsID] 
AND PPC.[PersonsID] = DO.[PersonsID] 
AND PPC.ProductsID = '1245' 
WHERE 
PC.PersonsID IS NULL 
AND (APC.PersonsID IS NOT NULL OR PPC.PersonsID IS NOT NULL) 
AND DO.mapJobsID = @intJobsID 
 
 
--DateCode 2 
--Approved Active Election - No Longer Pending 
UPDATE DO 
SET DateCode = 2 
 
FROM DataOutPERAP01 DO 
INNER JOIN PersonCoverage50 AS PC 
ON  PC.[mapJobsID] = DO.[mapJobsID] 
AND PC.[PersonsID] = DO.[PersonsID] 
LEFT JOIN PersonCoverage50 AS PC1 
ON  PC1.[mapJobsID] = DO.[mapJobsID] 
AND PC1.[PersonsID] = DO.[PersonsID] 
AND (PC1.ProductsID = '1250' AND PC.OptionsID = '5071') 
AND (ISNULL(CAST(PC1.CoverageEndDate AS DateTime),'01/01/9999') > GETDATE()) 
LEFT JOIN PersonCoverage50 AS PC2 
ON  PC2.[mapJobsID] = DO.[mapJobsID] 
AND PC2.[PersonsID] = DO.[PersonsID] 
AND (PC2.ProductsID = '1251' AND PC.OptionsID = '5073') 
AND (ISNULL(CAST(PC2.CoverageEndDate AS DateTime),'01/01/9999') > GETDATE()) 
 
WHERE (ISNULL(CAST(PC.CoverageEndDate AS DateTime),'01/01/9999') > GETDATE()) 
AND (PC.ProductsID = '1245' AND PC.OptionsID IN ('5058','5059','5060','5061')) 
AND (DAY(PC.CoverageBeginDate) = 1) 
AND PC1.PersonsID IS NULL 
AND PC2.PersonsID IS NULL 
AND DO.mapJobsID = @intJobsID 
 
--DateCode 3             ADDED AS OF 05/01/2014 
--First Cancellation / Termination Number 
UPDATE DO 
SET DateCode = 3 
 
FROM DataOutPERAP01 DO 
INNER JOIN ArchiveDataOutPERAP01 ADO 
ON ADO.[mapJobsID] = DO.[mapJobsID] 
AND ADO.[PersonsID] = DO.[PersonsID] 
AND ADO.[ProductBAFFCode] = DO.[ProductBAFFCode] 
AND ADO.[OptionBAFFCode] = DO.[OptionBAFFCode] 
 
WHERE DO.[ProductBAFFCode] IN (1245,1250,1251) 
AND ADO.[CoverageEndDate] IS NULL 
AND ISNULL(DO.CoverageEndDate,'1/1/9999') < GETDATE() 
AND DO.[mapJobsID] = @intJobsID 
 
 
--DateCode 3 
--Cancellation / Termination / Opt Out 
UPDATE DO 
SET DateCode = 3 
 
FROM DataOutPERAP01 DO 
INNER JOIN PersonCoverage50 AS PC 
ON  PC.[mapJobsID] = DO.[mapJobsID] 
AND PC.[PersonsID] = DO.[PersonsID] 
INNER JOIN Persons50 AS P 
ON  P.[mapJobsID] = DO.[mapJobsID] 
AND P.[PersonsID] = DO.[PersonsID] 
 
--1245 Ended 
LEFT JOIN ArchiveDataOutPERAP01 AS ArcEnded1245 ON ArcEnded1245.[mapJobsID] = DO.[mapJobsID] 
AND ArcEnded1245.[PersonsID] = DO.[PersonsID] AND ArcEnded1245.[ProductBAFFCode] = DO.[ProductBAFFCode] 
AND ArcEnded1245.[OptionBAFFCode] = DO.[OptionBAFFCode] AND ArcEnded1245.[ProductBAFFCode] = 1245 AND ArcEnded1245.CoverageEndDate IS NULL 
LEFT JOIN DataOutPERAP01 AS DOEnded1245 ON DOEnded1245.[mapJobsID] = ArcEnded1245.[mapJobsID] 
AND DOEnded1245.[PersonsID] = ArcEnded1245.[PersonsID] AND DOEnded1245.[ProductBAFFCode] = ArcEnded1245.[ProductBAFFCode] 
AND DOEnded1245.[OptionBAFFCode] = ArcEnded1245.[OptionBAFFCode] AND DOEnded1245.[ProductBAFFCode] = 1245 AND ISNULL(DOEnded1245.CoverageEndDate,'1/1/9999') < GETDATE() 
 
--1250 Ended 
LEFT JOIN ArchiveDataOutPERAP01 AS ADOEnded1250 ON ADOEnded1250.[mapJobsID] = DO.[mapJobsID] 
AND ADOEnded1250.[PersonsID] = DO.[PersonsID] AND ADOEnded1250.[ProductBAFFCode] = DO.[ProductBAFFCode] 
AND ADOEnded1250.[OptionBAFFCode] = DO.[OptionBAFFCode] AND ADOEnded1250.[ProductBAFFCode] = 1250 AND ADOEnded1250.CoverageEndDate IS NULL 
LEFT JOIN DataOutPERAP01 AS DOEnded1250 ON DOEnded1250.[mapJobsID] = ADOEnded1250.[mapJobsID] 
AND DOEnded1250.[PersonsID] = ADOEnded1250.[PersonsID] AND DOEnded1250.[ProductBAFFCode] = ADOEnded1250.[ProductBAFFCode] 
AND DOEnded1250.[OptionBAFFCode] = ADOEnded1250.[OptionBAFFCode] AND DOEnded1250.[ProductBAFFCode] = 1250 AND ISNULL(DOEnded1250.CoverageEndDate,'1/1/9999') < GETDATE() 
 
--1251 Ended 
LEFT JOIN ArchiveDataOutPERAP01 AS ADOEnded1251 ON ADOEnded1251.[mapJobsID] = DO.[mapJobsID] 
AND ADOEnded1251.[PersonsID] = DO.[PersonsID] AND ADOEnded1251.[ProductBAFFCode] = DO.[ProductBAFFCode] 
AND ADOEnded1251.[OptionBAFFCode] = DO.[OptionBAFFCode] AND ADOEnded1251.[ProductBAFFCode] = 1251 AND ADOEnded1251.CoverageEndDate IS NULL 
LEFT JOIN DataOutPERAP01 AS DOEnded1251 ON DOEnded1251.[mapJobsID] = ADOEnded1251.[mapJobsID] 
AND DOEnded1251.[PersonsID] = ADOEnded1251.[PersonsID] AND DOEnded1251.[ProductBAFFCode] = ADOEnded1251.[ProductBAFFCode] 
AND DOEnded1251.[OptionBAFFCode] = ADOEnded1251.[OptionBAFFCode] AND DOEnded1251.[ProductBAFFCode] = 1251 AND ISNULL(DOEnded1251.CoverageEndDate,'1/1/9999') < GETDATE() 
 
--1245 Opt Out 
LEFT JOIN ArchiveDataOutPERAP01 AS ADOOptOut1245 ON ADOOptOut1245.[mapJobsID] = DO.[mapJobsID] 
AND ADOOptOut1245.[PersonsID] = DO.[PersonsID] AND ADOOptOut1245.[ProductBAFFCode] = DO.[ProductBAFFCode] 
AND ADOOptOut1245.[OptionBAFFCode] = DO.[OptionBAFFCode] AND ADOOptOut1245.[ProductBAFFCode] = 1245 AND ADOOptOut1245.[OptionBAFFCode] != 5062 
LEFT JOIN DataOutPERAP01 AS DOOptOut1245 ON DOOptOut1245.[mapJobsID] = ADOOptOut1245.[mapJobsID] 
AND DOOptOut1245.[PersonsID] = ADOOptOut1245.[PersonsID] AND DOOptOut1245.[ProductBAFFCode] = ADOOptOut1245.[ProductBAFFCode] 
AND DOOptOut1245.[ProductBAFFCode] = 1245 AND DOOptOut1245.[OptionBAFFCode] = 5062 
 
--1250 Opt Out 
LEFT JOIN ArchiveDataOutPERAP01 AS ADOOptOut1250 ON ADOOptOut1250.[mapJobsID] = DO.[mapJobsID] 
AND ADOOptOut1250.[PersonsID] = DO.[PersonsID] AND ADOOptOut1250.[ProductBAFFCode] = DO.[ProductBAFFCode] 
AND ADOOptOut1250.[OptionBAFFCode] = DO.[OptionBAFFCode] AND ADOOptOut1250.[ProductBAFFCode] = 1250 AND ADOOptOut1250.[OptionBAFFCode] != 5072 
LEFT JOIN DataOutPERAP01 AS DOOptOut1250 ON DOOptOut1250.[mapJobsID] = ADOOptOut1250.[mapJobsID] 
AND DOOptOut1250.[PersonsID] = ADOOptOut1250.[PersonsID] AND DOOptOut1250.[ProductBAFFCode] = ADOOptOut1250.[ProductBAFFCode] 
AND DOOptOut1250.[ProductBAFFCode] = 1250 AND DOOptOut1250.[OptionBAFFCode] = 5072 
 
--1251 Opt Out 
LEFT JOIN ArchiveDataOutPERAP01 AS ADOOptOut1251 ON ADOOptOut1251.[mapJobsID] = DO.[mapJobsID] 
AND ADOOptOut1251.[PersonsID] = DO.[PersonsID] AND ADOOptOut1251.[ProductBAFFCode] = DO.[ProductBAFFCode] 
AND ADOOptOut1251.[OptionBAFFCode] = DO.[OptionBAFFCode] AND ADOOptOut1251.[ProductBAFFCode] = 1251 AND ADOOptOut1251.[OptionBAFFCode] != 5074 
LEFT JOIN DataOutPERAP01 AS DOOptOut1251 ON DOOptOut1251.[mapJobsID] = ADOOptOut1251.[mapJobsID] 
AND DOOptOut1251.[PersonsID] = ADOOptOut1251.[PersonsID] AND DOOptOut1251.[ProductBAFFCode] = ADOOptOut1251.[ProductBAFFCode] 
AND DOOptOut1251.[ProductBAFFCode] = 1251 AND DOOptOut1251.[OptionBAFFCode] = 5074 
 
WHERE P.eePersonStatusID != 2 
AND (DOEnded1245.MapperID IS NOT NULL OR DOEnded1250.MapperID IS NOT NULL OR DOEnded1251.MapperID IS NOT NULL 
 OR DOOptOut1245.MapperID IS NOT NULL OR DOOptOut1250.MapperID IS NOT NULL OR DOOptOut1251.MapperID IS NOT NULL) 
AND DO.[mapJobsID] = @intJobsID 
 
 
--DateCode 4                        --Death of Employee 
UPDATE DO 
SET DateCode = 4 
 
FROM DataOutPERAP01 DO 
INNER JOIN Persons50 P 
ON  P.[mapJobsID] = DO.[mapJobsID] 
AND P.[PersonsID] = DO.[PersonsID] 
LEFT JOIN PersonCoverage50 AS PC1 
ON  PC1.[mapJobsID] = DO.[mapJobsID] 
AND PC1.[PersonsID] = DO.[PersonsID] 
AND PC1.ProductsID = 1245 
AND (ISNULL(CAST(PC1.CoverageEndDate AS DateTime),'01/01/9999') > GETDATE()) 
LEFT JOIN PersonCoverage50 AS PC2 
ON  PC2.[mapJobsID] = DO.[mapJobsID] 
AND PC2.[PersonsID] = DO.[PersonsID] 
AND PC2.ProductsID = 1250 
AND (ISNULL(CAST(PC2.CoverageEndDate AS DateTime),'01/01/9999') > GETDATE()) 
LEFT JOIN PersonCoverage50 AS PC3 
ON  PC3.[mapJobsID] = DO.[mapJobsID] 
AND PC3.[PersonsID] = DO.[PersonsID] 
AND PC3.ProductsID = 1251 
AND (ISNULL(CAST(PC3.CoverageEndDate AS DateTime),'01/01/9999') > GETDATE()) 
 
WHERE P.eePersonStatusID = 2 
AND PC1.PersonsID IS NULL 
AND PC2.PersonsID IS NULL 
AND PC3.PersonsID IS NULL 
AND DO.mapJobsID = @intJobsID 
 
--DateCode 5 
--Coverage Rejection 
UPDATE DO 
SET DateCode = 5 
FROM DataOutPERAP01 DO 
LEFT JOIN RejectedAppPersonCoverage50 RA 
ON  RA.[mapJobsID] = DO.[mapJobsID] 
AND RA.[PersonsID] = DO.[PersonsID] 
AND RA.ProductsID = 1245 
AND RA.OptionsID IN (5058,5059,5060,5061) 
LEFT JOIN RejectedPendingPersCoverage50 RP 
ON  RP.[mapJobsID] = DO.[mapJobsID] 
AND RP.[PersonsID] = DO.[PersonsID] 
AND RP.ProductsID = 1245 
AND RP.OptionsID IN (5058,5059,5060,5061) 
LEFT JOIN PersonCoverage50 AS PC1 
ON  PC1.[mapJobsID] = DO.[mapJobsID] 
AND PC1.[PersonsID] = DO.[PersonsID] 
AND PC1.ProductsID = 1245 
AND (ISNULL(CAST(PC1.CoverageEndDate AS DateTime),'01/01/9999') > GETDATE()) 
AND PC1.OptionsID IN (5058,5059,5060,5061) 
LEFT JOIN PersonCoverage50 AS PC2 
ON  PC2.[mapJobsID] = DO.[mapJobsID] 
AND PC2.[PersonsID] = DO.[PersonsID] 
AND PC2.ProductsID = 1250 
AND (ISNULL(CAST(PC2.CoverageEndDate AS DateTime),'01/01/9999') > GETDATE()) 
AND PC2.OptionsID = 5071 
LEFT JOIN PersonCoverage50 AS PC3 
ON  PC3.[mapJobsID] = DO.[mapJobsID] 
AND PC3.[PersonsID] = DO.[PersonsID] 
AND PC3.ProductsID = 1251 
AND (ISNULL(CAST(PC3.CoverageEndDate AS DateTime),'01/01/9999') > GETDATE()) 
AND PC3.OptionsID = 5073 
 
WHERE DO.mapJobsID = @intJobsID 
AND PC1.PersonsID IS NULL 
AND PC2.PersonsID IS NULL 
AND PC3.PersonsID IS NULL 
AND (RA.PersonsID IS NOT NULL OR RP.PersonsID IS NOT NULL) 
 
  IF @@ERROR != 0 
   BEGIN 
    SET @intError = 9 
    GOTO ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Date Code Logic' 
 
  /********************************************************************************************** 
    End of Date Code Logic 
  **********************************************************************************************/ 
 
  /********************************************************************************************** 
    Custom Mapping 
  **********************************************************************************************/ 
UPDATE DO 
SET 
  [CoverageEndDate]  =  DATEADD(d, -1, CAST(CoverageBeginDate AS datetime)) 
FROM DataOutPERAP01 AS DO 
WHERE [mapJobsID] = @intJobsID 
AND  [DateCode] = 3 
AND  [CoverageEndDate] IS NULL 
 
UPDATE DO 
SET  [Date] = 
   CASE [DateCode] 
    WHEN '1' THEN [AssignmentDate] 
    WHEN '2' THEN [CoverageBeginDate] 
    WHEN '3' THEN [CoverageEndDate] 
    WHEN '4' THEN [DeathDate] 
    WHEN '5' THEN [RejectedDate] 
    ELSE [Date] 
   END 
FROM DataOutPERAP01 AS DO 
WHERE [mapJobsID] = @intJobsID 
 
 
DROP TABLE #tmpAssg 
DROP TABLE #tmpBeg 
DROP TABLE #tmpEnd 
DROP TABLE #tmpDeath 
DROP TABLE #tmpTerm 
DROP TABLE #tmpChange 
 
SET ANSI_WARNINGS ON 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 6 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Custom Mapping' 
 
/************************************************************************* 
CONVERSION 
*************************************************************************/ 
EXEC sp_Conversion_ForJobTables @intEmployersID, 
        @intJobsID 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 8 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Conversions' 
 
/************************************************************************* 
BUSINESS RULE 
*************************************************************************/ 
EXEC sp_br_SSN_To_AllNumeric  @intEmployersID, @intJobsID, 'DataOutPERAP01', 'MemberSSN' 
 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutPERAP01', 'Date', 101 
 
 
/********************************************************************************************** 
  InitialUserName 
**********************************************************************************************/ 
 
UPDATE DO 
SET 
  [InitialUserName] = L.[EmployerKey] 
FROM DataOutPERAP01 AS DO 
  INNER JOIN Persons66 AS L ON L.[UserName] = DO.[InitialUserName] 
WHERE  DO.[mapJobsID] = @intJobsID 
 
 
/* 
DECLARE @DB_Inc  varchar(20) 
DECLARE @vcServer  varchar(50) 
DECLARE @vcDB   varchar(50) 
 
DECLARE @SQL   varchar(1000) 
DECLARE @SQL1   nvarchar(1000) 
DECLARE @paramdef  nvarchar(1000) 
 
 
SELECT @vcServer  =  ServerName, 
  @vcDB  = DataBaseName 
FROM mapServerAddresses AS SA 
  INNER JOIN mapJobs AS J ON J.[mapJobsID] =  @intJobsID 
WHERE SA.[mapServerAddressesID] = J.[SourceServerAddressID] 
 
 
Set @SQL =  ' 
   Select  @DB_Inc = IncCampusDatabaseName 
   from  [' + @vcServer + '].[' + @vcDB + '].[dbo].[eeDatabaseName] 
   ' 
 
Set @SQL1 = N'' + ltrim(@SQL)+'' 
 
Set @paramdef = N' @DB_Inc varchar(20) OutPut' 
 
-- select @SQL1 
EXEC sp_executesql @SQL1, @paramdef, @DB_Inc Output 
 
 
SET @SQL = 
 ' 
 UPDATE DO 
 SET 
   [InitialUserName] = L.[ClientUserKey] 
 FROM DataOutPERAP01 AS DO 
   INNER JOIN [' + @vcServer + '].[' + @DB_Inc + '].[dbo].[logon] AS L ON L.[UserName] = DO.[InitialUserName] 
 WHERE  DO.[mapJobsID] = ' + CAST(@intJobsID AS varchar) 
 
 
-- PRINT @SQL 
EXEC(@SQL) 
 
*/ 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 13 
 
  GOTO ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Business Rules' 
 
/*********************************************************** 
UPDATE THE TERMINATION RECORDS 
***********************************************************/ 
IF @intTrackChanges = 1 
 BEGIN 
  /********************************************* 
    Flag the New Records with a N 
  *********************************************/ 
 EXEC sp_Change_Mark_New_Records  @intEmployersID, 
           @intJobsID, 
           @vcAdditionalClause = '', 
           @intAddBackTerm  = 0, 
           @intAddBackChange = 0 
 
 
  IF @@ERROR != 0 
   BEGIN 
SET @intError = 9 
    GOTO ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Track Changes - Mark New Records' 
 
 
  /********************************************************************************************** 
    Customized track changes 
  **********************************************************************************************/ 
  UPDATE DO 
  SET  [ActionFlag] = 'C' 
  FROM DataOutPERAP01 AS DO 
    INNER JOIN ArchiveDataOutPERAP01 AS ADO ON ADO.[mapJobsID] = DO.[mapJobsID] 
              AND ADO.[MapperID] = DO.[MapperID] 
              AND ADO.[DateCode] != DO.[DateCode] 
              AND ( 
                ( 
                 ADO.[DateCode] = '1' AND 
DO.[DateCode] IN ('2', '3', '4', '5') 
                ) OR 
                ( 
                 ADO.[DateCode] = '2' AND 
                 DO.[DateCode] IN ('3', '4') 
                ) OR 
                ( 
                 ADO.[DateCode] = '3' AND 
                 DO.[DateCode] IN ('1', '2') 
                ) OR 
                ( 
               ADO.[DateCode] != '4' AND 
           DO.[DateCode] = '4' 
                ) OR 
                ( 
                 ADO.[DateCode] = '5' AND 
    DO.[DateCode] IN ('1', '2') 
                ) 
               ) 
  WHERE DO.[mapJobsID] = @intJobsID 
  AND  DO.[ActionFlag] IS NULL 
 
  IF @@ERROR != 0 
   BEGIN 
    SET @intError = 9 
    GOTO ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Track Changes - Customized Track Changes' 
 
  /********************************************************************************************** 
    Set Coverage End Date for termed records 
  **********************************************************************************************/ 
  /* 
  DECLARE @varValue varchar(255) 
  SET  @varValue = CAST(GETDATE() as varchar) 
 
  EXEC sp_TC_StampTermDate @intEmployersID   = @intEmployersID, 
         @intJobsID     = @intJobsID, 
         @varTableName   = '', 
         @varActionFlag   = 'T', 
         @varDOFieldName   = 'xxxxDate', 
         @intCoverageDate  = 1, 
         @varCampusVersionTable = '50', 
         @varDateMinus1Day  = 'CoverageBeginDate', 
         @varProductEmployerKey = 'xx', 
         @varDateForNulls  = @varValue, 
         @intConvertDateFormat = 101 
 
 
  IF @@ERROR != 0 
   BEGIN 
    SET @intError = 10 
    GOTO ERRORHANDLER 
   END 
  */ 
 
 
  /********************************************************************************************** 
      Do not send term 
  **********************************************************************************************/ 
  /* 
  EXEC sp_br_DoNotSendTerm @intJobsID, 
         @vcTableName = 'DataOUTxxx', 
         @vcColumnName = 'Fieldxxx', 
         @intTimeOrDays = 0 
  */ 
 
 END 
 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 11 
 
  GOTO ERRORHANDLER 
 END 
 
/************************************************************************* 
HEADER / TRAILER 
*************************************************************************/ 
 
RETURN 
 
 
ERRORHANDLER: 
 --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 SELECT @varMessage = 
  CASE @intError 
   WHEN 1  THEN 'Error There was a Problem with sp_get_Job_Prefs.' 
   WHEN 2  THEN 'Error There was a Problem with sp_LogLoad_NoSelect.' 
   WHEN 3  THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.' 
   WHEN 4  THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn' 
   WHEN 5  THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.' 
   WHEN 6  THEN 'Error There was a Problem with Custom Mapping' 
   WHEN 7  THEN 'Error There was a Problem with sp_br_DynamicMapping.' 
   WHEN 8  THEN 'Error There was a Problem with sp_Conversion_ForJobTables.' 
   WHEN 9  THEN 'Error There was a Problem with sp_Change_Mark_New_Records.' 
   WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.' 
   WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.' 
   WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.' 
   WHEN 13 THEN 'Error There was a Problem with Updating IntialUserName.' 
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
