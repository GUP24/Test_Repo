create procedure stage.sp_Report_Demographic_Changes_Report       
 (        
  @intmapEmployersID AS int,        
  @intmapJobsID  AS int        
 )        
        
as        
        
BEGIN        
        
/*        
** PRODUCTION DATE:        
**        
** CREATION DATE:   05/23/2002        
** AUTHOR:      Hung Bui        
** PURPOSE:     To give client a report of the demographic data changes        
**        
** MODIFICATION HISTORY: Hung Bui 05/23/2002  Created        
**       Hung Bui 09/13/2002  Modified        
**              Added code to pull data for today date only        
**       Hung Bui 11/20/2002  Modified        
**              Added code to concatenate tablename with fieldname        
**       Thuy Bui 09/05/2003  Modified        
**              Added code to put inserted record at the end        
**       Thuy Bui 11/29/2004  Corrected code to use mapJobsID instead of mapEmployersID        
**       R.Collins 08/24/2005  Modified        
**              Replaced Trunc. with Delete From per TD #4018        
**    R.Collins 10/06/2005  Modified        
**     Added code to report PersonsCoverage data on the data change report in support of Flex Credits (TD #250, BAEDI)      
**    R.Collins 09/27/2006  Modified        
**     Added code to report VWB Life 70 Coverage Change on the data change report (TD #1365, BAEDI) and ITG #43410      
**    R.Collins 01/12/2006  Modified        
**     Added code to report VWB CCP Coverage Change on the data change report (TD #1662, BAEDI) and ITG #46912      
**    R.Collins 07/14/2008  Modified        
**     Removed linked servers      
**   R.Collins 07/22/2008 Modified       
**    Fixed issue with cast of Current / New value to int      
**   Gopala    11/13/2008 Modified      
**    Added section for Dependent Data Change Report      
**   Jeremy    07/29/2010   Modified      
**    Added routine to report coverage table changes      
**      
*/        
set nocount on        
        
DECLARE @intmapFileLoadLogID int        
        
DECLARE @varLSServerName  varchar(255)        
DECLARE @varLSDatabaseName  varchar(255)        
DECLARE @intLSCurrentDatabase int        
DECLARE @intLSServerAddressesID int        
DECLARE @varLSPrefix   varchar(255)        
        
DECLARE @varSQL     varchar(8000)        
DECLARE @varRegKeyValue as varchar(255)      
DECLARE @varUpdatesCoverage varchar(255)      
/*        
 DECLARE @intmapEmployersID  int        
 DECLARE @intmapJobsID  int        
 SET @intmapEmployersID   = $          
 SET @intmapJobsID    = $         
*/        
        
-- Clean out old data        
DELETE FROM mapChangesReport        
        
        
/*************************************************************************        
LINKED SERVER        
Get the Linked Server Info and Link the Server        
Get the Prefix to append to the TableName in the rest of this sp        
*************************************************************************/        
--exec sp_Util_AddLinkServer   @intmapJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT        
        
--IF @intLSCurrentDatabase = 1        
  SET @varLSPrefix = ''        
--ELSE         
--  SET @varLSPrefix = '[' + @varLSServerName + '].[' + @varLSDatabaseName + '].[dbo].'        
         
        
/*************************************************************************        
GET CAMPUS TABLES        
        
******* YOU NEED TO GET THE TRUE EMPLOYERID FROM CAMPUS TO BE USED WITH CONSOLIDATE **********        
        
*************************************************************************/        
--exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate @intmapEmployersID, @intmapJobsID, @varLSPrefix, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1        
        
        
-- Get the last mapFileLoadLogID for this client        
SELECT  @intmapFileLoadLogID = MAX(mapFileLoadLogID)        
FROM mapLogChanges        
WHERE mapJobsID = @intmapJobsID        
        
        
/*************************************************************************      CAMPUS CLONE TABLES        
Load the PersonCampus, PersonCoverageCampus.... Tables        
*************************************************************************/        
--EXEC sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate  @intmapEmployersID, @intmapJobsID, @intmapFileLoadLogID        
        
      
/*************************************************************************        
mapLogChanges TABLE        
        
*************************************************************************/        
-- Insert client data from mapLogChanges table into mapChangesReport table        
INSERT  INTO mapChangesReport        
        
SELECT        
  DISTINCT       
  mlc.[mapEmployersID],        
  mlc.[mapJobsID],        
  P.[SSN],        
  P.[FirstName],        
  P.[LastName],        
  mlc.[TableName] + '.' + mlc.[FieldName],        
  mlc.[CurrentFieldValue],        
  mlc.[NewFieldValue],        
  mfll.[FileDateTime]        
FROM  mapLogChanges AS mlc        
  INNER JOIN PersonsCampus AS P    ON  P.[PersonsID]     =   mlc.[TableID]        
  INNER JOIN mapFileLoadLog AS mfll   ON  mfll.[mapFileLoadLogID]   =   mlc.[mapFileLoadLogID]        
WHERE  mlc.[mapJobsID]   =  @intmapJobsID        
AND   mlc.[mapFileLoadLogID]  =  @intmapFileLoadLogID        
ORDER BY        
    P.[SSN]        
        
        
-- Convert EmployersLocationID - CurrentFieldValue        
UPDATE  mcr        
SET   [CurrentFieldValue] = cel.[EmployerKey]        
FROM  mapChangesReport AS mcr        
  INNER JOIN camEmployers AS ce      ON  ce.[EmployerKey]      =   CAST(mcr.[mapEmployersID] AS varchar)        
  INNER JOIN camEmployersLocation AS cel  ON  cel.[EmployersID]      =   ce.[EmployersID]        
            AND cel.[EmployerKey]    =   CAST([CurrentFieldValue] AS varchar)        
WHERE mcr.[mapJobsID] = @intmapJobsID        
AND  [FieldName] = 'Persons.EmployersLocationID'        
        
        
-- Convert EmployersLocationID - NewFieldValue        
UPDATE mcr        
SET  [NewFieldValue] = cel.[EmployerKey]        
FROM mapChangesReport AS mcr        
  INNER JOIN camEmployers AS ce         
   ON  ce.[EmployerKey]    =  CAST(mcr.[mapEmployersID] AS varchar)        
  INNER JOIN camEmployersLocation AS cel       
   ON  cel.[EmployersID]    =  ce.[EmployersID]        
   AND CAST(cel.[EmployerKey] as varchar)  =  CAST([NewFieldValue] AS varchar)        
WHERE mcr.[mapJobsID] = @intmapJobsID        
AND  [FieldName] = 'Persons.EmployersLocationID'        
        
        
-- Convert eeClassID - CurrentFieldValue        
UPDATE mcr        
SET  [CurrentFieldValue] = cc.[EmployerKey]        
FROM mapChangesReport AS mcr        
  INNER JOIN camEmployers AS ce  ON  ce.[EmployerKey]  =  CAST(mcr.[mapEmployersID] AS varchar)        
  INNER JOIN camClasses AS cc  ON  cc.[EmployersID]  =  ce.[EmployersID]        
          AND cc.[eeClassID]   =  CAST([CurrentFieldValue] AS int)        
WHERE mcr.[mapJobsID] = @intmapJobsID        
AND  [FieldName] = 'Persons.eeClassID'        
        
        
-- Convert eeClassID - NewFieldValue        
UPDATE mcr        
SET  [NewFieldValue] = cc.[EmployerKey]        
FROM mapChangesReport AS mcr        
  INNER JOIN camEmployers AS ce  ON  ce.[EmployerKey]  =  CAST(mcr.[mapEmployersID] AS varchar)        
  INNER JOIN camClasses AS cc  ON  cc.[EmployersID]  =  ce.[EmployersID]        
          AND cc.[eeClassID]   =  CAST([NewFieldValue] AS int)        
WHERE mcr.[mapJobsID] = @intmapJobsID        
AND  [FieldName] = 'Persons.eeClassID'        
        
        
-- Convert PayCycleID - CurrentFieldValue        
UPDATE mcr        
SET  [CurrentFieldValue] = cpc.[EmployerKey]        
FROM mapChangesReport AS mcr        
  INNER JOIN camEmployers AS ce  ON  ce.[EmployerKey]  =  CAST(mcr.[mapEmployersID] AS varchar)        
  INNER JOIN camPayCycle AS cpc  ON  cpc.[EmployersID]  =  ce.[EmployersID]        
          AND cpc.[PayCycleID] =  CAST([CurrentFieldValue] AS int)        
WHERE mcr.[mapJobsID] = @intmapJobsID        
AND  [FieldName] = 'Persons.PayCycleID'        
        
        
-- Convert PayCycleID - CurrentFieldValue        
UPDATE mcr        
SET  [NewFieldValue] = cpc.[EmployerKey]        
FROM mapChangesReport AS mcr        
  INNER JOIN camEmployers AS ce  ON  ce.[EmployerKey]  =  CAST(mcr.[mapEmployersID] AS varchar)        
  INNER JOIN camPayCycle AS cpc  ON  cpc.[EmployersID]  =  ce.[EmployersID]        
          AND  cpc.[PayCycleID]  =  CAST([NewFieldValue] AS int)        
WHERE mcr.[mapJobsID] = @intmapJobsID        
AND  [FieldName] = 'Persons.PayCycleID'        
        
        
-- Convert OrgField_ID - CurrentFieldValue        
UPDATE mcr        
SET  [CurrentFieldValue] = cofv.[EmployerKey]        
FROM mapChangesReport AS mcr        
  INNER JOIN camEmployers AS ce    ON  ce.[EmployerKey]  =  CAST(mcr.[mapEmployersID] AS varchar)        
  INNER JOIN camOrgFieldsValues31 AS cofv ON  cofv.[EmployersID]  =  ce.[EmployersID]        
            AND cofv.[OrgFieldID]  =  CAST([CurrentFieldValue] AS int)        
WHERE mcr.[mapJobsID] = @intmapJobsID        
AND  [FieldName] LIKE '%OrgField_ID%'        
        
        
-- Convert OrgField_ID - NewFieldValue        
UPDATE mcr        
SET  [NewFieldValue] = cofv.[EmployerKey]        
FROM mapChangesReport AS mcr        
  INNER JOIN camEmployers AS ce    ON  ce.[EmployerKey]  =  CAST(mcr.[mapEmployersID] AS varchar)        
  INNER JOIN camOrgFieldsValues31 AS cofv ON  cofv.[EmployersID]  =  ce.[EmployersID]        
            AND cofv.[OrgFieldID]  =  CAST([NewFieldValue] AS int)        
WHERE mcr.[mapJobsID] = @intmapJobsID        
AND  [FieldName] LIKE '%OrgField_ID%'        
      
      
EXEC sp_mapGetDBRegValue @intmapEmployersID, @intmapJobsID, 'UpdatesCoverageTables', @varUpdatesCoverage out      
      
IF(CONVERT(int,@varUpdatesCoverage) = 1)      
BEGIN      
 /*********************************************************************      
  PersonCoverage - QC#91134      
 *********************************************************************/      
 INSERT INTO mapChangesReport    
 SELECT DISTINCT      
  mlc.[mapEmployersID],        
  mlc.[mapJobsID],        
  P.[SSN],        
  P.[FirstName],        
  P.[LastName],        
  mlc.[TableName] + '.' + mlc.[FieldName] + ' - ' + CP.[ProductName],        
  mlc.[CurrentFieldValue],        
  mlc.[NewFieldValue],      
  mfll.[FileDateTime]        
 FROM  mapLogChanges AS mlc        
   INNER JOIN PersonCoverageCampus AS PC ON PC.[PersonsCoverageID] = mlc.[TableID]      
             AND mlc.[TableName] = 'PersonCoverage'      
   INNER JOIN PersonsCampus AS P   ON  P.[PersonsID]     =  PC.[PersonsID]        
   INNER JOIN camProducts AS CP ON PC.[ProductsID] = CP.[ProductsID]      
          AND CP.[EmployersID] = @intmapEmployersID      
   INNER JOIN mapFileLoadLog AS mfll  ON  mfll.[mapFileLoadLogID]  =  mlc.[mapFileLoadLogID]        
 WHERE  mlc.[mapJobsID]   =  @intmapJobsID        
 AND   mlc.[mapFileLoadLogID]  =  @intmapFileLoadLogID        
 ORDER BY        
   P.[SSN]        
         
 /*********************************************************************      
  AppPersonCoverage - QC#91134      
 *********************************************************************/      
INSERT INTO mapChangesReport     
SELECT DISTINCT      
  mlc.[mapEmployersID],        
  mlc.[mapJobsID],        
  P.[SSN],        
  P.[FirstName],        
  P.[LastName],        
  mlc.[TableName] + '.' + mlc.[FieldName] + ' - ' + CP.[ProductName],        
  mlc.[CurrentFieldValue],        
  mlc.[NewFieldValue],      
  mfll.[FileDateTime]        
 FROM  mapLogChanges AS mlc        
   INNER JOIN PersonCoverageCampus AS PC ON PC.[PersonsCoverageID] = mlc.[TableID]      
             AND mlc.[TableName] = 'AppPersonCoverage'      
   INNER JOIN PersonsCampus AS P   ON  P.[PersonsID]     =  PC.[PersonsID]        
   INNER JOIN camProducts AS CP ON PC.[ProductsID] = CP.[ProductsID]      
          AND CP.[EmployersID] = @intmapEmployersID      
   INNER JOIN mapFileLoadLog AS mfll  ON  mfll.[mapFileLoadLogID]  =  mlc.[mapFileLoadLogID]        
 WHERE  mlc.[mapJobsID]   =  @intmapJobsID        
 AND   mlc.[mapFileLoadLogID]  =  @intmapFileLoadLogID        
 ORDER BY        
   P.[SSN]       
         
 /*********************************************************************      
  PendingPersCoverage - QC#91134      
 *********************************************************************/      
INSERT INTO mapChangesReport     
SELECT DISTINCT      
  mlc.[mapEmployersID],        
  mlc.[mapJobsID],        
  P.[SSN],        
  P.[FirstName],        
  P.[LastName],        
  mlc.[TableName] + '.' + mlc.[FieldName] + ' - ' + CP.[ProductName],        
  mlc.[CurrentFieldValue],        
  mlc.[NewFieldValue],      
  mfll.[FileDateTime]        
 FROM  mapLogChanges AS mlc        
   INNER JOIN PersonCoverageCampus AS PC ON PC.[PersonsCoverageID] = mlc.[TableID]      
             AND mlc.[TableName] = 'PendingPersCoverage'      
   INNER JOIN PersonsCampus AS P   ON  P.[PersonsID]     =  PC.[PersonsID]        
   INNER JOIN camProducts AS CP ON PC.[ProductsID] = CP.[ProductsID]      
          AND CP.[EmployersID] = @intmapEmployersID      
   INNER JOIN mapFileLoadLog AS mfll  ON  mfll.[mapFileLoadLogID]  =  mlc.[mapFileLoadLogID]        
 WHERE  mlc.[mapJobsID]   =  @intmapJobsID        
 AND   mlc.[mapFileLoadLogID]  =  @intmapFileLoadLogID        
 ORDER BY        
   P.[SSN]      
         
END      
ELSE      
BEGIN      
 /*********************************************************************      
  Add PersonsCoverage to the data change report      
  TD #250      
 *********************************************************************/      
 INSERT  INTO mapChangesReport        
         
 SELECT  DISTINCT      
   mlc.[mapEmployersID],        
   mlc.[mapJobsID],        
   P.[SSN],        
   P.[FirstName],        
   P.[LastName],        
   mlc.[TableName] + '.' + mlc.[FieldName],        
   mlc.[CurrentFieldValue],        
   mlc.[NewFieldValue],        
   mfll.[FileDateTime]        
 FROM  mapLogChanges AS mlc        
   INNER JOIN PersonCoverageCampus AS PC ON PC.[PersonsCoverageID] = mlc.[TableID]      
             AND mlc.[TableName] = 'PersonCoverage'      
   INNER JOIN PersonsCampus AS P   ON  P.[PersonsID]     =  PC.[PersonsID]        
   INNER JOIN mapFileLoadLog AS mfll  ON  mfll.[mapFileLoadLogID]  =  mlc.[mapFileLoadLogID]        
 WHERE  mlc.[mapJobsID]   =  @intmapJobsID        
 AND   mlc.[mapFileLoadLogID]  =  @intmapFileLoadLogID        
 ORDER BY        
     P.[SSN]        
END        
        
-- Add inserted record information        
INSERT INTO mapChangesReport        
      
SELECT  DISTINCT      
  [mapEmployersID],        
  [mapJobsID],        
  [SSN],        
  [FirstName],        
  [LastName],        
  'INSERTED',        
  NULL,        
  NULL,        
  [DataChangeDate]        
FROM  Persons50        
WHERE  [mapJobsID] = @intmapJobsID        
AND   [ChangeFlag] = 'I'        
        
        
        
EXEC sp_mapGetDBRegValue @intmapEmployersID, @intmapJobsID, 'VWB_Life70_DataChangeReport', @varRegKeyValue OUTPUT      
      
IF ISNULL(@varRegKeyValue,'') ='1'      
 BEGIN      
       
 INSERT INTO mapChangesReport        
       
 SELECT  DISTINCT      
   P.[mapEmployersID],        
   P.[mapJobsID],        
   P.[SSN],        
   P.[FirstName],        
   P.[LastName],        
   'UPDATED ProductPlanCode ' + DI.[ProductBAFFCode],        
   ISNULL(PCC.PayPeriodCostPost,0),        
   Cast(DI.[DeductionAmount] as Decimal(18,2))/100,        
   APC.[DataChangeDate]        
 FROM  Persons50 P      
  INNER JOIN DataInVWBLife70 DI       
   ON DI.mapJobsID = P.mapJobsID       
   AND DI.SocialSecurityNumber = P.SSN      
  INNER JOIN AppPersonCoverage50 APC      
   ON APC.mapJobsID = DI.mapJobsID      
   AND APC.CampusPersonsID = P.CampusPersonsID      
   AND APC.ProductsID = DI.ProductTypePlanCode      
  LEFT JOIN PersonCoverageCampus PCC      
   ON PCC.mapJobsID = DI.mapJobsID      
   AND PCC.PersonsID = P.CampusPersonsID      
   AND PCC.ProductsID = DI.ProductTypePlanCode      
  LEFT JOIN camProducts PROD      
   ON PROD.EmployersID = PCC.EmployersID      
   AND PROD.ProductsID = PCC.ProductsID      
  LEFT JOIN camOptions OPT      
   ON OPT.EmployersID = PCC.EmployersID      
   AND OPT.ProductsID = PCC.ProductsID         
   AND OPT.OptionsID = PCC.OptionsID      
 WHERE P.[mapJobsID] = @intmapJobsID        
 AND  DI.[ErrorFlag] IS NULL      
 AND  APC.[ChangeFlag] = 'I'      
       
        
        
      
 END      
      
        
      
      
EXEC sp_mapGetDBRegValue @intmapEmployersID, @intmapJobsID, 'VWB_CCP_DataChangeReport', @varRegKeyValue OUTPUT      
      
IF ISNULL(@varRegKeyValue,'') ='1'      
 BEGIN      
       
 INSERT INTO mapChangesReport        
       
 SELECT  DISTINCT      
   P.[mapEmployersID],        
   P.[mapJobsID],        
   P.[SSN],        
   P.[FirstName],        
   P.[LastName],        
   'UPDATED ProductPlanCode ' + DI.[ProductBAFFCode],        
   ISNULL(PCC.PayPeriodCostPost,0),        
   DI.[DeductionAmt]/100,        
   APC.[DataChangeDate]        
 FROM  Persons50 P      
  INNER JOIN DataInVWBLife70 DI       
   ON DI.mapJobsID = P.mapJobsID       
   AND DI.SocialSecurityNumber = P.SSN      
  INNER JOIN AppPersonCoverage50 APC      
   ON APC.mapJobsID = DI.mapJobsID      
   AND APC.CampusPersonsID = P.CampusPersonsID      
   AND APC.ProductsID = DI.ProductTypePlanCode      
  LEFT JOIN PersonCoverageCampus PCC      
   ON PCC.mapJobsID = DI.mapJobsID      
   AND PCC.PersonsID = P.CampusPersonsID      
   AND PCC.ProductsID = DI.ProductTypePlanCode      
  LEFT JOIN camProducts PROD      
   ON PROD.EmployersID = PCC.EmployersID      
   AND PROD.ProductsID = PCC.ProductsID      
  LEFT JOIN camOptions OPT      
   ON OPT.EmployersID = PCC.EmployersID      
   AND OPT.ProductsID = PCC.ProductsID         
   AND OPT.OptionsID = PCC.OptionsID      
 WHERE P.[mapJobsID] = @intmapJobsID        
 AND  DI.[ErrorFlag] IS NULL      
 AND  APC.[ChangeFlag] IN ('I','S')      
       
        
        
      
 END      
      
EXEC sp_mapGetDBRegValue @intmapEmployersID, @intmapJobsID, 'GLTC_DataChangeReport', @varRegKeyValue OUTPUT      
      
IF ISNULL(@varRegKeyValue,'') ='1'      
 BEGIN      
       
 INSERT INTO mapChangesReport        
       
 SELECT  DISTINCT      
   P.[mapEmployersID],        
   P.[mapJobsID],        
   P.[SSN],        
   P.[FirstName],        
   P.[LastName],        
   'UPDATED GLTC Action - ' + DI.[ActionCode],        
   ISNULL(PCC.[PayPeriodCostPost],0),        
   ISNULL(APC.[PayPeriodCostPost],0),        
   APC.[DataChangeDate]        
 FROM  Persons50 P      
  INNER JOIN DataInGLTC DI       
   ON DI.mapJobsID = P.mapJobsID       
   AND DI.SSN = P.SSN      
  INNER JOIN carGLTC car       
   ON DI.mapJobsID = car.mapJobsID       
  INNER JOIN AppPersonCoverage50 APC      
   ON APC.mapJobsID = DI.mapJobsID      
   AND APC.CampusPersonsID = P.CampusPersonsID      
   AND APC.ProductsID = DI.CampusProductsID      
  LEFT JOIN PersonCoverageCampus PCC      
   ON PCC.mapJobsID = DI.mapJobsID      
   AND PCC.PersonsID = P.CampusPersonsID      
   AND PCC.ProductsID = DI.CampusProductsID      
  LEFT JOIN camProducts PROD      
   ON PROD.EmployersID = PCC.EmployersID      
   AND PROD.ProductsID = PCC.ProductsID      
  LEFT JOIN camOptions OPT      
   ON OPT.EmployersID = PCC.EmployersID      
   AND OPT.ProductsID = PCC.ProductsID         
   AND OPT.OptionsID = PCC.OptionsID      
 WHERE P.[mapJobsID] = @intmapJobsID        
 AND  DI.[ErrorFlag] IS NULL      
 AND  APC.[ChangeFlag] IN ('I','S')      
       
 END      
      
EXEC sp_mapGetDBRegValue @intmapEmployersID, @intmapJobsID, 'IDI_DataChangeReport', @varRegKeyValue OUTPUT      
      
IF ISNULL(@varRegKeyValue,'') ='1'      
 BEGIN      
       
 INSERT INTO mapChangesReport        
       
 SELECT  DISTINCT      
   P.[mapEmployersID],        
   P.[mapJobsID],        
   P.[SSN],        
   P.[FirstName],        
   P.[LastName],        
   'UPDATED IDI Action - ' + DI.[RecordIndicator],        
   ISNULL(PCC.[PayPeriodCostPost],0),        
   ISNULL(APC.[PayPeriodCostPost],0),        
   APC.[DataChangeDate]        
 FROM  Persons50 P      
  INNER JOIN DataInIDIDeduction DI       
   ON DI.mapJobsID = P.mapJobsID       
   AND DI.EmployeeSSN = P.SSN      
  INNER JOIN carIDI car       
   ON DI.mapJobsID = car.mapJobsID       
  INNER JOIN AppPersonCoverage50 APC      
   ON APC.mapJobsID = DI.mapJobsID      
   AND APC.CampusPersonsID = P.CampusPersonsID      
   AND APC.ProductsID = DI.CampusProductsID      
  LEFT JOIN PersonCoverageCampus PCC      
   ON PCC.mapJobsID = DI.mapJobsID      
   AND PCC.PersonsID = P.CampusPersonsID      
   AND PCC.ProductsID = DI.CampusProductsID      
  LEFT JOIN camProducts PROD      
   ON PROD.EmployersID = PCC.EmployersID      
   AND PROD.ProductsID = PCC.ProductsID      
  LEFT JOIN camOptions OPT      
   ON OPT.EmployersID = PCC.EmployersID      
   AND OPT.ProductsID = PCC.ProductsID         
   AND OPT.OptionsID = PCC.OptionsID      
 WHERE P.[mapJobsID] = @intmapJobsID        
 AND  DI.[ErrorFlag] IS NULL      
 AND  APC.[ChangeFlag] IN ('I','S')      
       
 END      
        
END        
      
      
EXEC sp_mapGetDBRegValue @intmapEmployersID, @intmapJobsID, 'Dependents_DataChangeReport', @varRegKeyValue OUTPUT      
      
IF ISNULL(@varRegKeyValue,'') ='1'      
 BEGIN      
       
  -- Add inserted record information        
  INSERT INTO mapChangesReport        
      
  SELECT  DISTINCT      
    [mapEmployersID],        
    [mapJobsID],        
    [SSN],        
    [FirstName],        
    [LastName],        
    'Dependent INSERTED',        
    NULL,        
    NULL,        
    [DataChangeDate]        
  FROM  Dependents66        
  WHERE  [mapJobsID] = @intmapJobsID        
  AND   [ChangeFlag] = 'I'        
        
    -- Add change record information      
    EXEC sp_Change_Mark_Dependent_Records @intmapEmployersID, @intmapJobsID      
        
END        
       
----EXEC DBA.StageToDBO 

go
dba.stagetodbo
go
