CREATE PROCEDURE [STAGE].[sp_JobLogic_Colorado_PERA_S21_Unum_ESO_Confirmation_Mailer]                        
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
Purpose : This Proc will run Job specific logic for the Proprietary data feed                        
   from CoPERA to Unum ESO for the Confirmation Mailer                        
                        
Inputs  :   EmployersID                        
   JobID                        
   LoadLogID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns :   None                        
                        
Authors : Gopala    06/08/2006  Created per TD #1402 (BAEDI) and ITG #38250                        
                        
   Richard W Collins 06/28/2006  Continued work on this new interface                        
                           
   Richard W Collins 07/24/2006  TD #922 (BAEDI) and ITG #39198                        
   Removed call to ZeroPad                        
                           
   Richard W Collins 06/13/2007  TD #2359 (BAEDI) and ITG #55775                        
   ISD 2007.01 - New file format for 2007 file to ESO                        
                        
   Jeremy Gannaway` 08/06/2010  QC #96921                        
   Removed products 92,93,94,95 from mapping                      
                 
   Patrick Killalea 06/12/2013  QC #177101              
   Large update to job, Misc Fields moved around and Field Formats modified in Mapper also modified event indicator - Updates detailed in ISD                
                        
History:                         
                        
Notes:                          
                        
Sample:                        
                        
DECLARE @intEmployersID  int                        
DECLARE @intJobsID   int                        
DECLARE @intLogLoadID  int                        
DECLARE @intTestMode  int                        
DECLARE @intAuditMode  int                        
DECLARE @intTrackChanges int                        
                        
SET  @intEmployersID  = 68                        
SET  @intJobsID    = 913                        
SET  @intLogLoadID   = -1                        
SET  @intTestMode   = 1                        
SET  @intAuditMode  = 0                        
SET  @intTrackChanges = 0                        
                        
                        
EXEC  [dbo].[sp_JobLogic_Colorado_PERA_S21_Unum_ESO_Confirmation_Mailer] @intEmployersID,                         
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
                        
 SET  @intEmployersID  = 68                        
 SET  @intJobsID    = 913                        
 SET  @intLogLoadID   = -1                        
 SET  @intTestMode   = 1                        
 SET  @intAuditMode  = 0                        
 SET  @intTrackChanges = 0                        
*/                 
                        
                        
SET NOCOUNT ON                        
                        
SET @varStoredProc = 'sp_JobLogic_Colorado_PERA_S21_Unum_ESO_Confirmation_Mailer'                        
                        
                        
/*************************************************************************                        
CLIENT SPECIFIC TABLES                        
Move the information to the CLIENT SPECIFIC TABLES                        
*************************************************************************/                        
--GGGG                        
/*EXEC sp_br_DynamicMapping @intEmployersID,                         
       @intJobsID,                         
       @intLogLoadID,                  
       1                                   
*/                               
                        
SET @varLogMsg = 'DataOut Mapping'                        
                        
INSERT INTO DataOutPERAS21UnumESO                        
  ([mapEmployersID],                         
[mapJobsID],                         
 [mapFileLoadLogID],                         
 [PersonsID],                         
 [SubscriberMapperID],                         
 [IsSubscriber],                         
 [PersonsMapperID],                         
 [MapperID],                         
 [PolicyNumber],                         
 [Division],                         
 [ServiceIndicator],                         
 [EventIndicator],                         
 [EESSN],                         
 [EESSNType],                         
 [EEFirstName],                         
 [EEMiddleInitial],                         
 [EELastName],                         
 [EEStreetAddress1],                         
 [EEStreetAddress2],                         
 [EECity],                         
 [EEState],                         
 [EEZipCode],                         
 [EECountry]                        
)                        
(                        
                        
SELECT DISTINCT                         
 @intEmployersID,                      
 @intJobsID,                         
 @intLogLoadID,                         
 [P].[PersonsID],                         
 [P].[MapperID],                         
 1,                         
 [P].[MapperID],                         
 [P].[MapperID],                         
 '00595121',                         
 '0001',                         
 'MLG',                         
 CASE                      
 WHEN OPT2.OptionsID IS NULL THEN 'M1'                      
 ELSE 'M2'                      
 END,                       
 [P].[SSN],                         
 'SSN',                         
 UPPER(P.FirstName),                         
 UPPER(LEFT(P.MiddleName,1)),                         
 UPPER(P.LastName),                         
 UPPER(P.Address),                         
 UPPER(P.Address2),                         
 UPPER(P.City),                         
 UPPER(P.State),                         
 [P].[Zip],       
 CASE                        
     WHEN (P.State) = 'FC' THEN (P.Country)                        
     WHEN (P.State) IN ('AB', 'BC', 'MB', 'NB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'                        
     ELSE 'USA'                        
   END                        
FROM  Persons50 AS P            
  INNER JOIN camEmployersLocation AS EL ON  EL.[EmployersID]    =  P.[EmployersID]                        
            AND EL.[EmployersLocationID]  =  P.[EmployersLocationID]                        
  INNER JOIN PersonCoverage50 AS PC  ON  PC.[mapJobsID]     =  P.[mapJobsID]                        
            AND PC.[EmployersID]    =  P.[EmployersID]                  
            AND PC.[PersonsID]     =  P.[PersonsID]                        
  INNER JOIN camProducts AS PROD   ON  PROD.[EmployersID]    =  PC.[EmployersID]                        
            AND PROD.[ProductsID]    =  PC.[ProductsID]                        
  INNER JOIN camOptions AS OPT   ON  OPT.[EmployersID]    =  PC.[EmployersID]                        
            AND OPT.[ProductsID]   =  PC.[ProductsID]                        
            AND OPT.[OptionsID]    =  PC.[OptionsID]                        
            AND OPT.OptionsID IN(5058,5059,5060,5061,5071,5073)                      
  LEFT JOIN PersonCoverage50 AS OPT2   ON  OPT2.[EmployersID]    =  PC.[EmployersID]                      
   AND OPT2.PersonsID = P.PersonsID                      
            AND OPT2.[ProductsID] IN (2635,2636)                         
  INNER JOIN cameeCoverageLevels AS CL ON  CL.[eeCoverageLevelsID]  =  PC.[eeCoverageLevelsID]                              
                        
WHERE P.mapJobsID = @intJobsID                        
/*                        
and P.ssn like '999-%'                        
and P.personsid >= 1249859                        
*/                        
AND                         
 (      
  (      
    P.eePersonStatusID = 14       
   AND PROD.EmployerKey = 14      
   AND OPT.EmployerKey in ('1','2','3','4')      
  )      
 OR       
  (      
    P.eePersonStatusID in (3,4)      
   AND PROD.EmployerKey in (14,96,97) --QC#96921 removed 92,93,94,95      
   AND OPT.[OptOutFlag] = 0       
   AND PC.[CoverageEndDate] IS NULL      
  )      
 )             
)      
                        
                        
                        
                        
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
                        
/*************************************************************************                        
  Additional Mapping (if any)                        
*************************************************************************/                        
                        
/*                        
Line 16 - Number of units member is currently enrolled for                        
*/                        
--------------------------------------------------------------------------                
-- P Killalea removed per new ISD 06/11/2013                       
                        
--UPDATE DO                        
--SET  DO.[Misc1]      =  CASE                         
--           WHEN OPT.[EmployerKey] = '99' THEN '0'                        
--           ELSE  OPT.[EmployerKey]                         
--          END                        
--FROM DataOutPERAS21UnumESO AS DO                        
--  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
--           AND PC.[PersonsID]  = DO.[PersonsID]                        
--  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
--           AND PROD.[ProductsID] = PC.[ProductsID]                        
--           AND PROD.[EmployerKey] =  '14'                        
--  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID]                        
--           AND OPT.[ProductsID] = PC.[ProductsID]                        
--           AND OPT.[OptionsID]  = PC.[OptionsID]                        
--WHERE DO.[mapJobsID]    =  @intJobsID                        
-- EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc Field 1 Update', 1, -1, @@ERROR                  
--------------------------------------------------------------------------                
                
/*                        
Misc1 - Number of units member is currently enrolled for                        
*/                 
-- P Killalea added per new ISD 06/11/2013                   
                
UPDATE DO                        
SET  DO.[Misc1]      =                  
  CASE                         
           WHEN OPT.[OptionsID] = 5058 THEN '1'                        
           WHEN OPT.[OptionsID] = 5059 THEN '2'           
           WHEN OPT.[OptionsID] = 5060 THEN '3'                 
           WHEN OPT.[OptionsID] = 5061 THEN '4'                         
        END                        
FROM DataOutPERAS21UnumESO AS DO                        
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
           AND PC.[PersonsID]  = DO.[PersonsID]                        
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
           AND PROD.[ProductsID] = PC.[ProductsID]          
           AND PROD.[ProductsID] =  1245                        
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID]                        
           AND OPT.[ProductsID] = PC.[ProductsID]                        
           AND OPT.[OptionsID]  = PC.[OptionsID]            
           AND OPT.OptionsID IN(5058,5059,5060,5061)                     
WHERE DO.[mapJobsID]    =  @intJobsID                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc Field 1 Update', 1, -1, @@ERROR                            
                 
                      
/*                       
Line 17 - MonthlyCostPost for BAFF ProductID 14                        
*/                        
--------------------------------------------------------------------------                
-- P Killalea removed per new ISD 06/11/2013                 
                        
--UPDATE DO                        
--SET  DO.[Misc2]      =  LEFT(PC.[MonthlyCostPost],10)                        
--FROM DataOutPERAS21UnumESO AS DO                        
--  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
--           AND PC.[PersonsID]  = DO.[PersonsID]                        
--  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
--           AND PROD.[ProductsID] = PC.[ProductsID]                        
--           AND PROD.[EmployerKey] = '14'                        
--  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID]                        
--         AND OPT.[ProductsID] = PC.[ProductsID]                        
--           AND OPT.[OptionsID]  = PC.[OptionsID]                        
--WHERE DO.[mapJobsID]    =  @intJobsID                        
-- EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc Field 2 Update', 1, -1, @@ERROR                    
--------------------------------------------------------------------------                
                
/*                        
Misc2 - Cost for Plan 1 Including cents                      
*/                 
-- P Killalea added per new ISD 06/11/2013                   
                
UPDATE DO                        
SET  DO.[Misc2]      =  LEFT(PC.[MonthlyCostPost],10)                        
FROM DataOutPERAS21UnumESO AS DO                        
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
           AND PC.[PersonsID]  = DO.[PersonsID]             
           AND PC.[ProductsID] = 1245                       
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
           AND PROD.[ProductsID] = PC.[ProductsID]                                 
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID]                        
           AND OPT.[ProductsID] = PC.[ProductsID]                        
           AND OPT.[OptionsID]  = PC.[OptionsID]                        
WHERE DO.[mapJobsID]    =  @intJobsID                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc Field 7 Update', 1, -1, @@ERROR                   
                
                
                    
/*                        
Line 18 - MonthlyCostPost for BAFF ProductID 92                        
*/                        
--QC#96921 Commented out mapping for Misc3-6                        
/*                        
UPDATE DO                        
SET  DO.[Misc3]      =  LEFT(PC.[MonthlyCostPost],10)                        
FROM DataOutPERAS21UnumESO AS DO                        
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
           AND PC.[PersonsID]  = DO.[PersonsID]                        
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
           AND PROD.[ProductsID] = PC.[ProductsID]                        
           AND PROD.[EmployerKey] = '92'                        
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID]                        
           AND OPT.[ProductsID] = PC.[ProductsID]                        
           AND OPT.[OptionsID]  = PC.[OptionsID]                        
WHERE DO.[mapJobsID]    =  @intJobsID                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc Field 3 Update', 1, -1, @@ERROR                        
/*                        
Line 19 - MonthlyCostPost for BAFF ProductID 93                        
*/                        
                        
UPDATE DO                        
SET  DO.[Misc4]      =  LEFT(PC.[MonthlyCostPost],10)                        
FROM DataOutPERAS21UnumESO AS DO                        
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
           AND PC.[PersonsID]  = DO.[PersonsID]                        
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
           AND PROD.[ProductsID] = PC.[ProductsID]                        
           AND PROD.[EmployerKey] = '93'                        
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID]                        
           AND OPT.[ProductsID] = PC.[ProductsID]                        
           AND OPT.[OptionsID]  = PC.[OptionsID]                        
WHERE DO.[mapJobsID]    =  @intJobsID                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc Field 4 Update', 1, -1, @@ERROR                
/*                        
Line 20 - MonthlyCostPost for BAFF ProductID 94                        
*/                        
                        
UPDATE DO                        
SET  DO.[Misc5]      =  LEFT(PC.[MonthlyCostPost],10)                        
FROM DataOutPERAS21UnumESO AS DO                        
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
           AND PC.[PersonsID]  = DO.[PersonsID]                        
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
           AND PROD.[ProductsID] = PC.[ProductsID]                        
           AND PROD.[EmployerKey] = '94'        
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID]                        
           AND OPT.[ProductsID] = PC.[ProductsID]                 
           AND OPT.[OptionsID]  = PC.[OptionsID]                        
WHERE DO.[mapJobsID]    =  @intJobsID                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc Field 5 Update', 1, -1, @@ERROR                        
/*                        
Line 21 - MonthlyCostPost for BAFF ProductID 95                        
*/                        
                        
UPDATE DO                        
SET  DO.[Misc6]      =  LEFT(PC.[MonthlyCostPost],10)                        
FROM DataOutPERAS21UnumESO AS DO             
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
           AND PC.[PersonsID]  = DO.[PersonsID]                        
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
           AND PROD.[ProductsID] = PC.[ProductsID]                        
           AND PROD.[EmployerKey] = '95'                        
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID]                        
           AND OPT.[ProductsID] = PC.[ProductsID]                        
           AND OPT.[OptionsID]  = PC.[OptionsID]                        
WHERE DO.[mapJobsID]    =  @intJobsID                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc Field 6 Update', 1, -1, @@ERROR                 
*/                         
/*                        
Line 22 - MonthlyCostPost for BAFF ProductID 96                        
*/                        
                        
UPDATE DO                        
SET  DO.[Misc7]      =  LEFT(PC.[MonthlyCostPost],10)                        
FROM DataOutPERAS21UnumESO AS DO                        
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
           AND PC.[PersonsID]  = DO.[PersonsID]              
           AND PC.[ProductsID] = 1250                      
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
           AND PROD.[ProductsID] = PC.[ProductsID]                               
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID]                        
      AND OPT.[ProductsID] = PC.[ProductsID]                        
           AND OPT.[OptionsID]  = PC.[OptionsID]                        
WHERE DO.[mapJobsID]    =  @intJobsID                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc Field 7 Update', 1, -1, @@ERROR                        
                         
/*                        
Line 23 - MonthlyCostPost for BAFF ProductID 97                        
*/                        
                        
UPDATE DO                        
SET  DO.[Misc8]      =  LEFT(PC.[MonthlyCostPost],10)                 
FROM DataOutPERAS21UnumESO AS DO                        
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
           AND PC.[PersonsID]  = DO.[PersonsID]               
           AND PC.[ProductsID] = 1251                     
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
           AND PROD.[ProductsID] = PC.[ProductsID]                        
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID]                        
           AND OPT.[ProductsID] = PC.[ProductsID]                        
           AND OPT.[OptionsID]  = PC.[OptionsID]                        
WHERE DO.[mapJobsID]    =  @intJobsID                         
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc Field 8 Update', 1, -1, @@ERROR                        
/*                        
Lines 24-59              */                        
-- Create Temp Table to hold Beneficiary Data                        
create table #Beneficiary (                        
 PersonsID int,                        
 DependentsID int,                        
 DepLastFirstName varchar(200),                        
 DepFirstLastName varchar(200),                        
 DepRelation varchar(50),                        
 BenPercentage decimal(18,2) NULL,                        
 DepOrder int NULL                        
)                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'create table #Beneficiary ', 1, -1, @@ERROR                        
                         
                         
                        
SET @varLogMsg = 'Filled temp beneficiary table'                        
                        
-- Fill the Temp Table                         
insert into #Beneficiary (                        
 PersonsID,                        
 DependentsID,                        
 DepLastFirstName,                        
 DepFirstLastName,                        
 DepRelation,               
 BenPercentage                        
 )                        
 select distinct                        
  P.PersonsID,                        
  D.DependentsID,                        
  RTRIM(D.LastName) + ' ' + RTRIM(D.FirstName),                        
  RTRIM(D.FirstName) + ' ' + RTRIM(D.LastName),                        
  DR.[RelationShipName],                        
  Max(B.Percentage)                        
  FROM DataOutPERAS21UnumESO DO                        
  INNER JOIN Persons50 P                        
   ON P.[mapJobsID] = DO.[mapJobsID]                        
   AND P.[mapEmployersID] = DO.[mapEmployersID]                        
   AND P.[PersonsID] = DO.[PersonsID]       
INNER JOIN PersonCoverage50 AS PC                         
   ON PC.[mapJobsID]  = DO.[mapJobsID]                        
   AND PC.[PersonsID]  = DO.[PersonsID]     
   AND PC.ProductsID = 1245                      
  INNER JOIN Dependents50 AS D                              
   ON  D.[mapJobsID]  = P.[mapJobsID]                        
   AND D.[EmployersID]  = P.[EmployersID]                        
   AND D.[PersonsID]  = P.[PersonsID]                         
   AND D.[IsBeneficiary] in (1,3)                        
  INNER JOIN BeneficiaryCoveragePercents50 AS B                              
   ON  B.[mapJobsID]  = P.[mapJobsID]                        
   AND B.[EmployersID]  = P.[EmployersID]                        
   AND B.[PersonsID]  = P.[PersonsID]                        
   AND B.[DependentsID] = D.[DependentsID]       
   AND B.[ProductsID] = PC.[ProductsID]                    
  INNER JOIN camEmployerDependentRelation  DR                         
   ON DR.[EmployersID]   = P.[EmployersID]                        
   AND DR.[eeDependentRelationID] = D.[eeDependentRelationID]                        
  WHERE  P.[mapJobsID]   = @intJobsID                        
  AND  B.[IsPrimary]   = 0  --0 Primary beneficiary               
  --AND P.[eePersonStatusID] = 14                      
  GROUP BY                        
   P.PersonsID,                 
   D.DependentsID,                        
   RTRIM(D.LastName) + ' ' + RTRIM(D.FirstName),                        
   RTRIM(D.FirstName) + ' ' + RTRIM(D.LastName),                        
   DR.[RelationShipName]                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR                        
                         
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
                
-- Loop through records and set the Sort Order                        
declare @i int                 
                        
set @i = 1                        
                        
SET @varLogMsg = '#Beneficiary Table updated'                        
                        
while @i <=12                        
 begin                        
  update  t                        
  set  DepOrder = @i                        
  from  #Beneficiary t                        
    join  (                        
       select  t.PersonsID, min(t.DepLastFirstName) as DepLastFirstNameMin                        
       from  #Beneficiary t                        
       where  t.DepOrder is null                        
       group by                         
         t.PersonsID                        
      ) as a                        
     on  t.PersonsID  =  a.PersonsID                        
     and t.DepLastFirstName  =  a.DepLastFirstNameMin                        
  set @i = @i + 1                        
 end                        
                        
                        
                               
IF @@ERROR != 0        
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
                      
                      
------------------------------------------------------------------------------------------------------------------------------------------------------                
--NY LIFE OR Unum Transition                
-- P Killalea added per new ISD 06/11/2013                        
-- Create Temp Table to hold NYL Beneficiary Data (Not Primary)                  
                   
create table #NYLBeneficiary (                        
 PersonsID int,                        
 DependentsID int,                        
 DepLastFirstName varchar(200),                        
 DepFirstLastName varchar(200),                        
 DepRelation varchar(50),                        
 BenPercentage decimal(18,2) NULL,                        
 DepOrder int NULL                        
)                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'create table #NYLBeneficiary ', 1, -1, @@ERROR                        
                         
                         
                        
SET @varLogMsg = 'Filled temp NYL beneficiary table'                        
                        
-- Fill the Temp Table                         
insert into #NYLBeneficiary (                        
 PersonsID,                        
 DependentsID,                        
 DepLastFirstName,                        
 DepFirstLastName,                        
 DepRelation,                        
 BenPercentage                        
 )                        
 select distinct                        
  P.PersonsID,                        
  D.DependentsID,                        
  RTRIM(D.LastName) + ' ' + RTRIM(D.FirstName),                        
  RTRIM(D.FirstName) + ' ' + RTRIM(D.LastName),                        
  DR.[RelationShipName],                        
  Max(B.Percentage)                        
  FROM DataOutPERAS21UnumESO DO                        
  INNER JOIN Persons50 P                        
   ON P.[mapJobsID] = DO.[mapJobsID]                        
   AND P.[mapEmployersID] = DO.[mapEmployersID]                        
   AND P.[PersonsID] = DO.[PersonsID]                   
  INNER JOIN PersonCoverage50 pc ON PC.PersonsID = P.PersonsID AND PC.ProductsID IN (2635,2636)                    
  INNER JOIN Dependents50 AS D                              
   ON  D.[mapJobsID]  = P.[mapJobsID]                        
   AND D.[EmployersID]  = P.[EmployersID]                        
   AND D.[PersonsID]  = P.[PersonsID]                         
   AND D.[IsBeneficiary] in (1,3)                        
  INNER JOIN BeneficiaryCoveragePercents50 AS B                     
   ON  B.[mapJobsID]  = P.[mapJobsID]                        
   AND B.[EmployersID]  = P.[EmployersID]                        
   AND B.[PersonsID]  = P.[PersonsID]                  
   AND B.[DependentsID] = D.[DependentsID]      
   AND B.[ProductsID] = PC.[ProductsID]                       
  INNER JOIN camEmployerDependentRelation  DR                         
   ON DR.[EmployersID]   = P.[EmployersID]                        
   AND DR.[eeDependentRelationID] = D.[eeDependentRelationID]                        
  WHERE  P.[mapJobsID]   = @intJobsID                        
  AND  B.[IsPrimary]   = 0  --0 Primary beneficiary           
  --AND P.[eePersonStatusID] = 14                        
  GROUP BY                        
   P.PersonsID,                        
   D.DependentsID,                        
   RTRIM(D.LastName) + ' ' + RTRIM(D.FirstName),                        
   RTRIM(D.FirstName) + ' ' + RTRIM(D.LastName),                        
   DR.[RelationShipName]                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #NYLBeneficiary IsPrimary = 0 ', 1, -1, @@ERROR                        
     
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
                
-- Loop through records and set the Sort Order                        
declare @h int                        
                        
set @h = 1                        
                        
SET @varLogMsg = '#NYLBeneficiary Table updated'                        
                        
while @h <=8                        
 begin                        
  update  t                        
  set  DepOrder = @h                        
  from  #NYLBeneficiary t                        
    join  (                        
       select  t.PersonsID, min(t.DepLastFirstName) as DepLastFirstNameMin                        
       from  #NYLBeneficiary t                        
       where  t.DepOrder is null                      
       group by                         
         t.PersonsID                        
      ) as a                        
     on  t.PersonsID  =  a.PersonsID                        
     and t.DepLastFirstName  =  a.DepLastFirstNameMin                        
  set @h = @h + 1                        
 end                        
                        
                        
                               
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                  
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                      
                
-------------------------------------------------------------------------------------------------------------------------------------------                        
                        
/*************************************************************************                        
 UPDATED the Dependent Fields with the data in the #Beneficiary temp table.                        
*************************************************************************/                        
                        
SET @varLogMsg = 'UPDATED the Dependent Fields with the data in the #Beneficiary temp table.'                        
                        
                        
UPDATE  DO                        
SET                         
  [Misc9]  = LEFT(t1.DepFirstLastName,30),                        
  [Misc21]  = LEFT(t1.DepRelation,30),                        
  [Misc33] = t1.BenPercentage,                        
                        
  [Misc10]  = LEFT(t2.DepFirstLastName,30),          
  [Misc22]  = LEFT(t2.DepRelation,30),                        
  [Misc34] = t2.BenPercentage,                        
                        
  [Misc11]  = LEFT(t3.DepFirstLastName,30),                   
  [Misc23]  = LEFT(t3.DepRelation,30),                        
  [Misc35] = t3.BenPercentage,                        
                        
  [Misc12]  = LEFT(t4.DepFirstLastName,30),                        
  [Misc24]  = LEFT(t4.DepRelation,30),                        
  [Misc36] = t4.BenPercentage,                        
                        
  [Misc13]  = LEFT(t5.DepFirstLastName,30),                        
  [Misc25]  = LEFT(t5.DepRelation,30),                        
  [Misc37] = t5.BenPercentage,                        
                        
  [Misc14]  = LEFT(t6.DepFirstLastName,30),                        
  [Misc26]  = LEFT(t6.DepRelation,30),                        
  [Misc38] = t6.BenPercentage,                        
                        
  [Misc15]  = LEFT(t7.DepFirstLastName,30),                        
  [Misc27]  = LEFT(t7.DepRelation,30),                        
  [Misc39] = t7.BenPercentage,                        
                        
  [Misc16]  = LEFT(t8.DepFirstLastName,30),                        
  [Misc28]  = LEFT(t8.DepRelation,30),                        
  [Misc40] = t8.BenPercentage                
                
--------------------------------------------------------------------------                
-- P Killalea removed per new ISD 06/11/2013                 
                        
  --[Misc17]  = LEFT(t9.DepFirstLastName,30),                        
  --[Misc29]  = LEFT(t9.DepRelation,30),                        
  --[Misc41] = t9.BenPercentage,                   
                        
  --[Misc18]  = LEFT(t10.DepFirstLastName,30),                        
  --[Misc30]  = LEFT(t10.DepRelation,30),                        
  --[Misc42] = t10.BenPercentage,                        
                          
  --[Misc19]  = LEFT(t11.DepFirstLastName,30),                        
  --[Misc31]  = LEFT(t11.DepRelation,30),                        
  --[Misc43] = t11.BenPercentage,                        
                          
  --[Misc20]  = LEFT(t12.DepFirstLastName,30),                        
  --[Misc32]  = LEFT(t12.DepRelation,30),                        
  --[Misc44] = t12.BenPercentage                  
--------------------------------------------------------------------------                        
                          
 from  DataOutPERAS21UnumESO DO                        
 left outer join #Beneficiary t1                        
   on DO.PersonsID = t1.PersonsID                        
   and t1.DepOrder = 1                        
 left outer join #Beneficiary t2                        
   on DO.PersonsID = t2.PersonsID                        
   and t2.DepOrder = 2                        
 left outer join #Beneficiary t3                        
   on DO.PersonsID = t3.PersonsID                        
   and t3.DepOrder = 3                        
 left outer join #Beneficiary t4                        
   on DO.PersonsID = t4.PersonsID                        
   and t4.DepOrder = 4                       
 left outer join #Beneficiary t5                        
   on DO.PersonsID = t5.PersonsID                        
   and t5.DepOrder = 5                        
 left outer join #Beneficiary t6                        
   on DO.PersonsID = t6.PersonsID                        
and t6.DepOrder = 6                        
 left outer join #Beneficiary t7                        
   on DO.PersonsID = t7.PersonsID                        
   and t7.DepOrder = 7                        
 left outer join #Beneficiary t8                        
   on DO.PersonsID = t8.PersonsID                        
   and t8.DepOrder = 8                        
 --left outer join #Beneficiary t9                        
 --  on DO.PersonsID = t9.PersonsID                        
 --  and t9.DepOrder = 9                        
 --left outer join #Beneficiary t10                        
 --  on DO.PersonsID = t10.PersonsID                        
 --  and t10.DepOrder = 10                        
 --left outer join #Beneficiary t11                        
 --  on DO.PersonsID = t11.PersonsID                        
 --  and t11.DepOrder = 11                          
 --left outer join #Beneficiary t12                        
 --  on DO.PersonsID = t12.PersonsID                        
 --  and t12.DepOrder = 12                           
                           
                        
                               
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
-- clean up                 
drop table #Beneficiary                        
                
                
-------------------------------------------------------------------------------------------------------------------------------------------                        
                        
/*************************************************************************                        
 UPDATED the Dependent Fields with the data in the #NYLBeneficiary temp table.                        
*************************************************************************/                        
-- P Killalea added per new ISD 06/11/2013               
                        
SET @varLogMsg = 'UPDATED the Dependent Fields with the data in the #NYLBeneficiary temp table.'                        
                        
                        
UPDATE  DO                        
SET                         
  [Misc17]  = LEFT(t1.DepFirstLastName,30),                        
  [Misc68]  = LEFT(t1.DepRelation,30),                        
  [Misc80] = t1.BenPercentage,                        
                        
  [Misc18]  = LEFT(t2.DepFirstLastName,30),                        
  [Misc69]  = LEFT(t2.DepRelation,30),                        
  [Misc81] = t2.BenPercentage,                       
                        
  [Misc19]  = LEFT(t3.DepFirstLastName,30),                        
  [Misc70]  = LEFT(t3.DepRelation,30),                        
  [Misc82] = t3.BenPercentage,                        
                        
  [Misc20]  = LEFT(t4.DepFirstLastName,30),                        
  [Misc71]  = LEFT(t4.DepRelation,30),                        
  [Misc83] = t4.BenPercentage,                        
                        
  [Misc29]  = LEFT(t5.DepFirstLastName,30),                        
  [Misc72]  = LEFT(t5.DepRelation,30),                        
  [Misc84] = t5.BenPercentage,                        
                        
  [Misc30]  = LEFT(t6.DepFirstLastName,30),                        
  [Misc73]  = LEFT(t6.DepRelation,30),                        
  [Misc85] = t6.BenPercentage,                        
                        
  [Misc31]  = LEFT(t7.DepFirstLastName,30),                        
  [Misc74]  = LEFT(t7.DepRelation,30),                        
  [Misc86] = t7.BenPercentage,                        
                        
  [Misc32]  = LEFT(t8.DepFirstLastName,30),                        
  [Misc75]  = LEFT(t8.DepRelation,30),                        
  [Misc87] = t8.BenPercentage              
                       
 from  DataOutPERAS21UnumESO DO                        
 left outer join #NYLBeneficiary t1                        
   on DO.PersonsID = t1.PersonsID                        
   and t1.DepOrder = 1                        
 left outer join #NYLBeneficiary t2                        
   on DO.PersonsID = t2.PersonsID                        
   and t2.DepOrder = 2                        
 left outer join #NYLBeneficiary t3                        
   on DO.PersonsID = t3.PersonsID                        
   and t3.DepOrder = 3               
 left outer join #NYLBeneficiary t4                        
   on DO.PersonsID = t4.PersonsID                        
   and t4.DepOrder = 4                        
 left outer join #NYLBeneficiary t5                        
   on DO.PersonsID = t5.PersonsID                        
   and t5.DepOrder = 5                        
 left outer join #NYLBeneficiary t6                        
   on DO.PersonsID = t6.PersonsID                        
and t6.DepOrder = 6                        
 left outer join #NYLBeneficiary t7                        
   on DO.PersonsID = t7.PersonsID                        
   and t7.DepOrder = 7                        
 left outer join #NYLBeneficiary t8                        
   on DO.PersonsID = t8.PersonsID                        
   and t8.DepOrder = 8                                   
                        
                               
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                  
-- clean up                         
drop table #NYLBeneficiary                        
                               
                        
/*                        
Line 54 - Total Monthly Cost of Benefit                        
*/                        
                        
UPDATE DO                        
SET  DO.[Misc45] =  LEFT((CAST(                        
        (                        
         CAST(ISNULL(DO.[Misc2],0) as float) +                             
         CAST(ISNULL(DO.[Misc7],0) as float) +                        
         CAST(ISNULL(DO.[Misc8],0) as float)                        
        ) AS varchar)),30)                        
FROM DataOutPERAS21UnumESO AS DO                        
WHERE DO.[mapJobsID]    =  @intJobsID                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Misc39', 1, -1, @@ERROR                     
                 
                        
                        
/*************************************************************************                        
 Determine Anniversary Date                        
*************************************************************************/                        
                        
DECLARE @dteAnniversary as datetime                        
                        
IF(Month(getdate()) >=4)                        
 SET @dteAnniversary = Cast('04/01/' + LTRIM(RTRIM(Cast(Year(GetDate()) as varchar))) as datetime)                        
ELSE                        
 SET @dteAnniversary = Cast('04/01/' + LTRIM(RTRIM(Cast(Year(GetDate())-1 as varchar))) as datetime)                        
                        
                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Get @dteAnniversary', 1, -1, @@ERROR                        
                        
-- QC#96921 We no longer need this table since they are for productids 93,94,95                        
                        
---- Create a table to hold Volumes                        
--DECLARE @tblVol table(                        
--   minAge int,                        
--   maxAge int,                        
--   ProductID varchar(2),                        
--   Vol int)                        
                           
---- Populate Life Volume Table                           
--INSERT Into @tblVol (minAge, maxAge, ProductID, Vol)                        
--SELECT 0,29,'93',20000 union all                        
--SELECT  30,39,'93',20000 union all                    --SELECT  40,44,'93',12500 union all                        
--SELECT  45,49,'93',8500 union all                        
--SELECT  50,54,'93',5500 union all                        
--SELECT  55,59,'93',3500 union all            
--SELECT  60,64,'93',2500 union all                        
--SELECT  65,300,'93',1000 union all                        
--SELECT 0,29,'94',20000 union all                        
--SELECT  30,39,'94',20000 union all                        
--SELECT  40,44,'94',13000 union all                        
--SELECT  45,49,'94',900 union all                        
--SELECT  50,54,'94',6000 union all                        
--SELECT  55,59,'94',4000 union all                        
--SELECT  60,64,'94',3000 union all                        
--SELECT  65,300,'94',1500 union all                        
--SELECT 0,29,'95',30000 union all                        
--SELECT  30,39,'95',20000 union all                        
--SELECT  40,44,'95',15000 union all                        
--SELECT  45,49,'95',10000 union all                        
--SELECT  50,54,'95',7500 union all                        
--SELECT  55,59,'95',5000 union all                        
--SELECT  60,64,'95',3500 union all                        
--SELECT  65,300,'95',2000                         
                        
-- EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Populate @tblVol', 1, -1, @@ERROR                        
                 
                        
/*                        
Line 61 - Coverage Amount for plan 2                        
*/                        
--QC#96921 Commented out mapping for Misc46-49                        
                       
--UPDATE DO                        
--SET  DO.[Misc46]      =  LEFT(PC.[Volume],30)                        
--FROM DataOutPERAS21UnumESO AS DO                        
--  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
--           AND PC.[PersonsID]  = DO.[PersonsID]      
--  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
--           AND PROD.[ProductsID] = PC.[ProductsID]                        
--           AND PROD.[EmployerKey] = '92'                        
--WHERE DO.[mapJobsID] = @intJobsID                        
-- EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Misc46', 1, -1, @@ERROR                        
                        
                        
/*                        
Line Misc47 - Coverage amount for New York Life OR Unum Transition Plan                     
*/                    
--------------------------------------------------------------------------                
-- P Killalea added per new ISD 06/11/2013                 
                    
UPDATE DO                        
SET  DO.[Misc47]     =  PC.Volume                      
FROM DataOutPERAS21UnumESO AS DO                        
  INNER JOIN Persons50 AS P                        
   ON P.[mapJobsID]  = DO.[mapJobsID]                        
   AND P.[PersonsID]  = DO.[PersonsID]                        
  INNER JOIN PersonCoverage50 AS PC                         
   ON PC.[mapJobsID]  = DO.[mapJobsID]                        
   AND PC.[PersonsID]  = DO.[PersonsID]                        
  INNER JOIN camProducts   AS PROD                         
   ON PROD.[EmployersID] = PC.[EmployersID]                        
   AND PROD.[ProductsID] = PC.[ProductsID]                        
   AND PROD.[ProductsID] IN (2635,2636)                                   
WHERE DO.[mapJobsID] = @intJobsID                        
--AND  t.[MinAge] <= dbo.CalcAge(P.[DateOfBirth],@dteAnniversary)                        
--AND  t.[MaxAge] >= dbo.CalcAge(P.[DateOfBirth],@dteAnniversary)                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Misc47', 1, -1, @@ERROR                        
                         
--/*                        
--Line 63 - Coverage Amount for plan 4                        
--*/                        
--UPDATE DO                        
--SET  DO.[Misc48]     =  t.[Vol]                        
--FROM DataOutPERAS21UnumESO AS DO                        
--  INNER JOIN Persons50 AS P                        
--   ON P.[mapJobsID]  = DO.[mapJobsID]                        
--   AND P.[PersonsID]  = DO.[PersonsID]                        
--  INNER JOIN PersonCoverage50 AS PC                         
--   ON PC.[mapJobsID]  = DO.[mapJobsID]                        
--   AND PC.[PersonsID]  = DO.[PersonsID]                        
--  INNER JOIN camProducts   AS PROD                         
--   ON PROD.[EmployersID] = PC.[EmployersID]                        
--   AND PROD.[ProductsID] = PC.[ProductsID]                        
--   AND PROD.[EmployerKey] = '94'                        
--  INNER JOIN @tblVol  AS t                         
--   ON  t.[ProductID]   =  PROD.[EmployerKey]                        
--WHERE DO.[mapJobsID] = @intJobsID                        
--AND  t.[MinAge] <= dbo.CalcAge(P.[DateOfBirth],@dteAnniversary)                        
--AND  t.[MaxAge] >= dbo.CalcAge(P.[DateOfBirth],@dteAnniversary)                        
-- EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Misc48', 1, -1, @@ERROR                                  
                        
--/*                        
--Line 64 - Coverage Amount for plan 5                        
--*/                    
--UPDATE DO                        
--SET  DO.[Misc49]     =  t.[Vol]                        
--FROM DataOutPERAS21UnumESO AS DO                        
--  INNER JOIN Persons50 AS P                        
--   ON P.[mapJobsID]  = DO.[mapJobsID]                        
--   AND P.[PersonsID]  = DO.[PersonsID]                        
--  INNER JOIN PersonCoverage50 AS PC                         
--   ON PC.[mapJobsID]  = DO.[mapJobsID]                        
--   AND PC.[PersonsID]  = DO.[PersonsID]                 
--  INNER JOIN camProducts   AS PROD                         
--   ON PROD.[EmployersID] = PC.[EmployersID]              
--   AND PROD.[ProductsID] = PC.[ProductsID]                        
--   AND PROD.[EmployerKey] = '95'                        
--  INNER JOIN @tblVol  AS t                         
--   ON  t.[ProductID]   =  PROD.[EmployerKey]                        
--WHERE DO.[mapJobsID] = @intJobsID                        
--AND  t.[MinAge] <= dbo.CalcAge(P.[DateOfBirth],@dteAnniversary)                        
--AND  t.[MaxAge] >= dbo.CalcAge(P.[DateOfBirth],@dteAnniversary)                        
-- EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Misc49', 1, -1, @@ERROR                        
                       
/*                        
Line 65 - Coverage Amount for plan 6                        
*/                        
UPDATE DO                        
SET  DO.[Misc50]      =  LEFT(PC.[Volume],30)                        
FROM DataOutPERAS21UnumESO AS DO                        
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
           AND PC.[PersonsID]  = DO.[PersonsID]              
           AND PC.ProductsID = 1250            
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
           AND PROD.[ProductsID] = PC.[ProductsID]                        
           --AND PROD.[EmployerKey] = '96'                        
WHERE DO.[mapJobsID] = @intJobsID                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Misc50', 1, -1, @@ERROR                        
                        
/*                        
Line 66 - Coverage Amount for plan 7                        
*/                        
UPDATE DO                        
SET  DO.[Misc51]      =  LEFT(PC.[Volume],30)                        
FROM DataOutPERAS21UnumESO AS DO                        
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]                        
           AND PC.[PersonsID]  = DO.[PersonsID]              
           AND PC.ProductsID = 1251                    
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID]                        
           AND PROD.[ProductsID] = PC.[ProductsID]                        
           --AND PROD.[EmployerKey] = '97'                        
WHERE DO.[mapJobsID] = @intJobsID                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Misc51', 1, -1, @@ERROR                        
                         
                        
SET @varLogMsg = 'Mapping Complete'                        
                               
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
                        
                        
                        
                        
/*                        
                        
-- NEW For 2007 -- Contingent Beneficiary                        
-- Lines 67-102                        
*/                        
-- Create Temp Table to hold Beneficiary Data                        
create table #CBeneficiary (                        
 PersonsID int,                        
 DependentsID int,                        
 DepLastFirstName varchar(200),                        
 DepFirstLastName varchar(200),                        
 DepRelation varchar(50),                        
 BenPercentage decimal(18,2) NULL,                        
 DepOrder int NULL                        
)                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'create table #Beneficiary ', 1, -1, @@ERROR                        
                         
                         
                        
SET @varLogMsg = 'Filled temp beneficiary table'                        
                        
-- Fill the Temp Table                         
insert into #CBeneficiary (           
 PersonsID,                        
 DependentsID,                        
 DepLastFirstName,                        
 DepFirstLastName,                        
 DepRelation,                        
 BenPercentage                        
 )                        
 select distinct                        
  P.PersonsID,                        
  D.DependentsID,                        
  RTRIM(D.LastName) + ' ' + RTRIM(D.FirstName),                        
  RTRIM(D.FirstName) + ' ' + RTRIM(D.LastName),                        
  DR.[RelationShipName],                 
  Max(B.Percentage)                        
  FROM DataOutPERAS21UnumESO DO                       
  INNER JOIN Persons50 P                        
   ON P.[mapJobsID] = DO.[mapJobsID]                        
   AND P.[mapEmployersID] = DO.[mapEmployersID]                        
   AND P.[PersonsID] = DO.[PersonsID]        
  INNER JOIN PersonCoverage50 AS PC                         
   ON PC.[mapJobsID]  = DO.[mapJobsID]                        
   AND PC.[PersonsID]  = DO.[PersonsID]  
   AND PC.ProductsID = 1245                        
  INNER JOIN Dependents50 AS D                              
   ON  D.[mapJobsID]  = P.[mapJobsID]                        
  AND D.[EmployersID]  = P.[EmployersID]                        
   AND D.[PersonsID]  = P.[PersonsID]                         
   AND D.[IsBeneficiary] in (1,3)                        
  INNER JOIN BeneficiaryCoveragePercents50 AS B                              
   ON  B.[mapJobsID]  = P.[mapJobsID]                        
   AND B.[EmployersID]  = P.[EmployersID]                        
   AND B.[PersonsID]  = P.[PersonsID]                        
   AND B.[DependentsID] = D.[DependentsID]      
   AND B.[ProductsID] = PC.[ProductsID]                         
  INNER JOIN camEmployerDependentRelation  DR                         
   ON DR.[EmployersID]   = P.[EmployersID]                        
   AND DR.[eeDependentRelationID] = D.[eeDependentRelationID]                        
  WHERE  P.[mapJobsID]   = @intJobsID                        
  AND  B.[IsPrimary]   = 1  --1 ContingentPrimary beneficiary           
  --AND P.[eePersonStatusID] = 14                        
  GROUP BY                        
   P.PersonsID,                        
   D.DependentsID,                        
   RTRIM(D.LastName) + ' ' + RTRIM(D.FirstName),                        
   RTRIM(D.FirstName) + ' ' + RTRIM(D.LastName),                        
   DR.[RelationShipName]                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR                        
                         
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER             
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
                        
-- Loop through records and set the Sort Order                        
                        
set @i = 1                        
                        
SET @varLogMsg = '#Beneficiary Table updated'                        
                        
while @i <=12                        
 begin                        
  update  t                        
  set  DepOrder = @i                        
  from  #CBeneficiary t                        
    join  (                        
       select  t.PersonsID, min(t.DepLastFirstName) as DepLastFirstNameMin                        
       from  #CBeneficiary t                        
       where  t.DepOrder is null                        
       group by                         
         t.PersonsID                        
      ) as a                        
     on  t.PersonsID  =  a.PersonsID                        
     and t.DepLastFirstName  =  a.DepLastFirstNameMin                        
  set @i = @i + 1                        
 end                        
                        
                        
                               
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
------------------------------------------------------------------------------------------------------------------------------------------------------                
--NY LIFE OR Unum Transition                
-- P Killalea added per new ISD 06/11/2013                        
-- Create Temp Table to hold NYL Beneficiary Data (Primary)                
                     
create table #NYLPBeneficiary (                        
 PersonsID int,                        
 DependentsID int,                        
 DepLastFirstName varchar(200),                        
 DepFirstLastName varchar(200),                        
 DepRelation varchar(50),                        
 BenPercentage decimal(18,2) NULL,                        
 DepOrder int NULL                        
)                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'create table #NYLPBeneficiary ', 1, -1, @@ERROR                        
                         
                         
                        
SET @varLogMsg = 'Filled temp NYLP beneficiary table'                        
                        
-- Fill the Temp Table                         
insert into #NYLPBeneficiary (                        
 PersonsID,                        
 DependentsID,                        
 DepLastFirstName,                        
 DepFirstLastName,                        
 DepRelation,                        
 BenPercentage                        
 )           
 select distinct                        
  P.PersonsID,                        
  D.DependentsID,                        
  RTRIM(D.LastName) + ' ' + RTRIM(D.FirstName),                        
  RTRIM(D.FirstName) + ' ' + RTRIM(D.LastName),                        
  DR.[RelationShipName],                        
  Max(B.Percentage)                        
  FROM DataOutPERAS21UnumESO DO                        
  INNER JOIN Persons50 P                        
   ON P.[mapJobsID] = DO.[mapJobsID]                        
   AND P.[mapEmployersID] = DO.[mapEmployersID]                        
   AND P.[PersonsID] = DO.[PersonsID]                   
  INNER JOIN PersonCoverage50 PC ON PC.PersonsID = P.PersonsID AND PC.ProductsID IN (2635,2636)                       
  INNER JOIN Dependents50 AS D                              
   ON  D.[mapJobsID]  = P.[mapJobsID]                        
   AND D.[EmployersID]  = P.[EmployersID]                        
   AND D.[PersonsID]  = P.[PersonsID]                 
   AND D.[IsBeneficiary] in (1,3)                        
  INNER JOIN BeneficiaryCoveragePercents50 AS B                              
   ON  B.[mapJobsID]  = P.[mapJobsID]                        
   AND B.[EmployersID]  = P.[EmployersID]                        
   AND B.[PersonsID]  = P.[PersonsID]                        
   AND B.[DependentsID] = D.[DependentsID]     
   AND B.[ProductsID] = PC.[ProductsID]                          
  INNER JOIN camEmployerDependentRelation  DR                         
   ON DR.[EmployersID]   = P.[EmployersID]                        
   AND DR.[eeDependentRelationID] = D.[eeDependentRelationID]                        
  WHERE  P.[mapJobsID]   = @intJobsID                        
  AND  B.[IsPrimary]   = 1  --0 Primary beneficiary          
  --AND P.[eePersonStatusID] = 14                      
  GROUP BY                        
   P.PersonsID,                        
   D.DependentsID,                        
   RTRIM(D.LastName) + ' ' + RTRIM(D.FirstName),                        
   RTRIM(D.FirstName) + ' ' + RTRIM(D.LastName),                        
   DR.[RelationShipName]                        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #NYLPBeneficiary IsPrimary = 0 ', 1, -1, @@ERROR                        
                         
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
                
-- Loop through records and set the Sort Order                        
declare @g int                        
                        
set @g = 1                        
            SET @varLogMsg = '#NYLPBeneficiary Table updated'                        
                        
while @g <=8                        
 begin                        
  update  t                        
  set  DepOrder = @g                        
  from  #NYLPBeneficiary t                        
    join  (                        
       select  t.PersonsID, min(t.DepLastFirstName) as DepLastFirstNameMin                        
       from  #NYLPBeneficiary t                        
       where  t.DepOrder is null                        
       group by                         
         t.PersonsID                        
      ) as a                        
     on  t.PersonsID  =  a.PersonsID                        
     and t.DepLastFirstName  =  a.DepLastFirstNameMin                        
  set @g = @g + 1                        
 end                        
                        
                        
                               
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                                                
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                      
                
-------------------------------------------------------------------------------------------------------------------------------------------                                
                        
/*************************************************************************                        
 UPDATED the Dependent Fields with the data in the #Beneficiary temp table.                        
*************************************************************************/                        
                        
SET @varLogMsg = 'UPDATED the Dependent Fields with the data in the #Beneficiary temp table.'                        
                        
                        
UPDATE  DO                        
SET                         
  [Misc52]  = LEFT(t1.DepFirstLastName,30),              
  [Misc64]  = LEFT(t1.DepRelation,30),                        
  [Misc76] = t1.BenPercentage,                        
                        
  [Misc53]  = LEFT(t2.DepFirstLastName,30),                        
  [Misc65]  = LEFT(t2.DepRelation,30),                        
  [Misc77] = t2.BenPercentage,                        
                        
  [Misc54]  = LEFT(t3.DepFirstLastName,30),                        
  [Misc66]  = LEFT(t3.DepRelation,30),                        
  [Misc78] = t3.BenPercentage,                        
                        
  [Misc55]  = LEFT(t4.DepFirstLastName,30),                        
  [Misc67]  = LEFT(t4.DepRelation,30),                        
  [Misc79] = t4.BenPercentage                        
                
--------------------------------------------------------------------------                
-- P Killalea removed per new ISD 06/11/2013                 
                        
  --[Misc56]  = LEFT(t5.DepFirstLastName,30),                        
  --[Misc68]  = LEFT(t5.DepRelation,30),                        
  --[Misc80] = t5.BenPercentage,                        
                        
  --[Misc57]  = LEFT(t6.DepFirstLastName,30),                        
  --[Misc69]  = LEFT(t6.DepRelation,30),                        
  --[Misc81] = t6.BenPercentage,                        
                        
  --[Misc58]  = LEFT(t7.DepFirstLastName,30),                        
  --[Misc70]  = LEFT(t7.DepRelation,30),                        
  --[Misc82] = t7.BenPercentage,                        
                        
  --[Misc59]  = LEFT(t8.DepFirstLastName,30),                  
  --[Misc71]  = LEFT(t8.DepRelation,30),                        
  --[Misc83] = t8.BenPercentage,              
                        
  --[Misc60]  = LEFT(t9.DepFirstLastName,30),                        
  --[Misc72]  = LEFT(t9.DepRelation,30),                        
  --[Misc84] = t9.BenPercentage,                        
                        
  --[Misc61]  = LEFT(t10.DepFirstLastName,30),                        
  --[Misc73]  = LEFT(t10.DepRelation,30),                        
  --[Misc85] = t10.BenPercentage,                      
                          
  --[Misc62]  = LEFT(t11.DepFirstLastName,30),                        
  --[Misc74]  = LEFT(t11.DepRelation,30),                        
  --[Misc86] = t11.BenPercentage,                        
                          
  --[Misc63]  = LEFT(t12.DepFirstLastName,30),                        
  --[Misc75]  = LEFT(t12.DepRelation,30),                        
  --[Misc87] = t12.BenPercentage                        
--------------------------------------------------------------------------                
                          
 from  DataOutPERAS21UnumESO DO                        
 left outer join #CBeneficiary t1                        
   on DO.PersonsID = t1.PersonsID                        
   and t1.DepOrder = 1                        
 left outer join #CBeneficiary t2                        
   on DO.PersonsID = t2.PersonsID                        
   and t2.DepOrder = 2                     
 left outer join #CBeneficiary t3                        
   on DO.PersonsID = t3.PersonsID                        
   and t3.DepOrder = 3                        
 left outer join #CBeneficiary t4                        
   on DO.PersonsID = t4.PersonsID                        
   and t4.DepOrder = 4                        
                   
 --left outer join #CBeneficiary t5                        
 --  on DO.PersonsID = t5.PersonsID                        
 --  and t5.DepOrder = 5                        
 --left outer join #CBeneficiary t6                        
 --  on DO.PersonsID = t6.PersonsID                        
 --  and t6.DepOrder = 6                        
 --left outer join #CBeneficiary t7                        
 --  on DO.PersonsID = t7.PersonsID                        
 --  and t7.DepOrder = 7                        
 --left outer join #CBeneficiary t8                        
 --  on DO.PersonsID = t8.PersonsID                        
 --  and t8.DepOrder = 8                        
 --left outer join #CBeneficiary t9                        
 --  on DO.PersonsID = t9.PersonsID                        
 --  and t9.DepOrder = 9                        
 --left outer join #CBeneficiary t10                        
 --  on DO.PersonsID = t10.PersonsID                        
 --  and t10.DepOrder = 10                        
 --left outer join #CBeneficiary t11                        
 --  on DO.PersonsID = t11.PersonsID                        
 --  and t11.DepOrder = 11                          
 --left outer join #CBeneficiary t12                        
 --  on DO.PersonsID = t12.PersonsID                        
 --  and t12.DepOrder = 12                           
                           
                        
                               
IF @@ERROR != 0                         
 BEGIN               
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
-- clean up                         
drop table #CBeneficiary                        
                        
                        
/*************************************************************************                        
 UPDATED the Dependent Fields with the data in the #NYLPBeneficiary temp table.                        
*************************************************************************/                        
-- P Killalea added per new ISD 06/11/2013               
                        
SET @varLogMsg = 'UPDATED the Dependent Fields with the data in the #NYLPBeneficiary temp table.'                        
                        
                        
UPDATE  DO                        
SET                         
  [Misc56]  = LEFT(t1.DepFirstLastName,30),                        
  [Misc60]  = LEFT(t1.DepRelation,30),   --Should be Misc132 according to ISD however changing due to no Misc132 on table                     
  [Misc41] = t1.BenPercentage,                        
                        
  [Misc57]  = LEFT(t2.DepFirstLastName,30),                        
  [Misc61]  = LEFT(t2.DepRelation,30),   --Should be Misc133 according to ISD however changing due to no Misc133 on table           
  [Misc42] = t2.BenPercentage,                        
                        
  [Misc58]  = LEFT(t3.DepFirstLastName,30),                        
  [Misc62]  = LEFT(t3.DepRelation,30),  --Should be Misc134 according to ISD however changing due to no Misc134 on table                      
  [Misc43] = t3.BenPercentage,                        
                        
  [Misc59]  = LEFT(t4.DepFirstLastName,30),                        
  [Misc63]  = LEFT(t4.DepRelation,30),  --Should be Misc135 according to ISD however changing due to no Misc135 on table                      
  [Misc44] = t4.BenPercentage     
                       
 from  DataOutPERAS21UnumESO DO                        
 left outer join #NYLPBeneficiary t1                        
   on DO.PersonsID = t1.PersonsID                        
   and t1.DepOrder = 1                        
 left outer join #NYLPBeneficiary t2                        
   on DO.PersonsID = t2.PersonsID                        
   and t2.DepOrder = 2                        
 left outer join #NYLPBeneficiary t3                        
   on DO.PersonsID = t3.PersonsID                        
   and t3.DepOrder = 3                        
 left outer join #NYLPBeneficiary t4                        
   on DO.PersonsID = t4.PersonsID                        
   and t4.DepOrder = 4                                      
                        
                               
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
-- clean up                         
drop table #NYLPBeneficiary                        
                                
                        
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
                        
                        
EXEC sp_br_Roundto2Decimal  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc2'                        
EXEC sp_br_Roundto2Decimal  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc3'             
EXEC sp_br_Roundto2Decimal  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc4'                        
EXEC sp_br_Roundto2Decimal  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc5'                        
EXEC sp_br_Roundto2Decimal  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc6'                        
EXEC sp_br_Roundto2Decimal  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc7'                        
EXEC sp_br_Roundto2Decimal  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc8'                        
/*                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc29'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc30'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc31'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc32'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc33'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc34'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc35'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc36'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc37'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc38'                        
*/                        
                        
EXEC sp_br_Roundto2Decimal   @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc45'                         
                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc46'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc47'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc48'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc49'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc50'                        
EXEC sp_br_RoundToWholeNumber  @intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc51'                        
                        
                        
                        
                        
                        
                        
--EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'SocialSecurity', '-', '', 0                        
--EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'BirthDate',     999,  0                        
                        
                        
                        
IF @@ERROR != 0                         
 BEGIN                        
  SET  @intError = 10                        
  GOTO  ERRORHANDLER                        
 END                        
                        
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                        
                        
                        
                        
                        
                        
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