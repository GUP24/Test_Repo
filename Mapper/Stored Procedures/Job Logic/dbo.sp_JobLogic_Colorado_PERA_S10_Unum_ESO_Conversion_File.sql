CREATE PROCEDURE [stage].[sp_JobLogic_Colorado_PERA_S10_Unum_ESO_Conversion_File]    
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
Purpose : This Proc will run Job specific logic for the Proprietary    
   data feed from CoPERA to ESO     
    
Inputs  :   EmployersID    
   JobID    
   LoadLogID    
   TestMode    
   AuditMode    
   TrackChanges    
      
Returns :   None    
    
Authors : Thuy Bui    04/18/2005    
    
History: Thuy Bui    04/18/2005 Created from a copy of MKI C02    
    
   Thuy Bui    05/04/2005 Connie Chang <cchang>, 5/2/2005:      
            I updated the ISD - do not inlcude members with termation date equal to     
            or less than 4/1/2005.      
            What is the issue with #3?     
            3. The life does not seem to be excluding people who did not have active     
            elections for plan 1 through 7.    
            Do not send people w/ EE_Voluntary_Life_Current_Volume &     
            EE_Voluntary_ADD_Current_Volume = 0    
       
   Richard W Collins  07/31/2006 TD #922    
            Converted to DP.NET    
                
   Jeremy Gannaway   01/15/2013 QC #164659    
            Modified Loss_Of_Coverage mappings (2) to be coverage end date - 1 day    
              
   Patrick Killalea 01/29/2013 QC #175395  
   Modified Plan Start date
   
   Jeremy Gannaway	09/18/2013	QC #182970
			Reverted changes from 1/15 (subtracting 1 day from loss of coverage dates)
    
Notes:      
    
Sample:    
    
DECLARE @intEmployersID  int    
DECLARE @intJobsID   int    
DECLARE @intLogLoadID  int    
DECLARE @intTestMode  int    
DECLARE @intAuditMode  int    
DECLARE @intTrackChanges int    
    
SET  @intEmployersID  = 68    
SET  @intJobsID    = 679    
SET  @intLogLoadID   = -1    
SET  @intTestMode   = 1    
SET  @intAuditMode  = 0    
SET  @intTrackChanges = 0    
    
    
EXEC  [dbo].[sp_JobLogic_Colorado_PERA_S10_Unum_ESO_Conversion_File] @intEmployersID,     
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
 SET  @intJobsID    = 679    
 SET  @intLogLoadID   = -1    
 SET  @intTestMode   = 1    
 SET  @intAuditMode  = 0    
 SET  @intTrackChanges = 0    
*/    
    
    
SET NOCOUNT ON    
    
SET @varStoredProc = 'sp_JobLogic_Colorado_PERA_S10_Unum_ESO_Conversion_File'    
    
    
SET @varLogMsg = 'Dynamic Mapping Start'    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg    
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
  Additional Mapping    
*************************************************************************/    
DECLARE @dtPlanStartDate datetime    
DECLARE @dtPlanEndDate  datetime    
    
    
SET @dtPlanStartDate = CAST('04/01/' + CAST(YEAR(GETDATE()) AS varchar) AS datetime)    
SET @dtPlanEndDate = CAST(MONTH(DATEADD(dd, -1, @dtPlanStartDate)) AS varchar) +    
      '/' +    
      CAST(DAY(DATEADD(dd, -1, @dtPlanStartDate)) AS varchar) +    
      '/' +    
      CAST(YEAR(DATEADD(yy, 1, @dtPlanStartDate)) AS varchar)    
    
    
/*************************************************************************    
  Age    
*************************************************************************/    
SET @varLogMsg = 'Update Age'    
    
UPDATE DO    
SET  [Age] = [dbo].[CalcAge]([EE_Birth_Date], @dtPlanStartDate)    
FROM DataOutPERAC04UnumESO AS DO    
WHERE [mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  Plan 1 Information    
*************************************************************************/    
SET @varLogMsg = 'Update Plan 1'    
    
UPDATE DO    
SET  [OptionBAFFCode14] = OPT.[EmployerKey]    
FROM DataOutPERAC04UnumESO AS DO    
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]    
           AND PC.[PersonsID]  = DO.[PersonsID]    
  INNER JOIN camProducts AS PROD  ON PROD.[EmployersID] = PC.[EmployersID]    
           AND PROD.[ProductsID] = PC.[ProductsID]    
           AND PROD.[EmployerKey] = '14'    
  INNER JOIN camOptions AS OPT  ON OPT.[EmployersID] = PC.[EmployersID]    
           AND OPT.[ProductsID] = PC.[ProductsID]    
           AND OPT.[OptionsID]  = PC.[OptionsID]    
           AND OPT.[OptOutFlag] = 0    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  Plan 2 Information    
*************************************************************************/    
SET @varLogMsg = 'Update Plan 2'    
    
UPDATE DO    
SET  [OptionBAFFCode92] = OPT.[EmployerKey]    
FROM DataOutPERAC04UnumESO AS DO    
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]    
           AND PC.[PersonsID]  = DO.[PersonsID]    
  INNER JOIN camProducts AS PROD  ON PROD.[EmployersID] = PC.[EmployersID]    
           AND PROD.[ProductsID] = PC.[ProductsID]    
           AND PROD.[EmployerKey] = '92'    
  INNER JOIN camOptions AS OPT  ON OPT.[EmployersID] = PC.[EmployersID]    
           AND OPT.[ProductsID] = PC.[ProductsID]    
           AND OPT.[OptionsID]  = PC.[OptionsID]    
           AND OPT.[OptOutFlag] = 0    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  Plan 3 Information    
*************************************************************************/    
SET @varLogMsg = 'Update Plan 3'    
    
UPDATE DO    
SET  [OptionBAFFCode93] = OPT.[EmployerKey]    
FROM DataOutPERAC04UnumESO AS DO    
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]    
           AND PC.[PersonsID]  = DO.[PersonsID]    
  INNER JOIN camProducts AS PROD  ON PROD.[EmployersID] = PC.[EmployersID]    
           AND PROD.[ProductsID] = PC.[ProductsID]    
           AND PROD.[EmployerKey] = '93'    
  INNER JOIN camOptions AS OPT  ON OPT.[EmployersID] = PC.[EmployersID]    
           AND OPT.[ProductsID] = PC.[ProductsID]    
           AND OPT.[OptionsID]  = PC.[OptionsID]    
           AND OPT.[OptOutFlag] = 0    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  Plan 4 Information    
*************************************************************************/    
SET @varLogMsg = 'Update Plan 4'    
    
UPDATE DO    
SET  [OptionBAFFCode94] = OPT.[EmployerKey]    
FROM DataOutPERAC04UnumESO AS DO    
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]    
           AND PC.[PersonsID]  = DO.[PersonsID]    
  INNER JOIN camProducts AS PROD  ON PROD.[EmployersID] = PC.[EmployersID]    
           AND PROD.[ProductsID] = PC.[ProductsID]    
           AND PROD.[EmployerKey] = '94'    
  INNER JOIN camOptions AS OPT  ON OPT.[EmployersID] = PC.[EmployersID]    
           AND OPT.[ProductsID] = PC.[ProductsID]    
           AND OPT.[OptionsID]  = PC.[OptionsID]    
           AND OPT.[OptOutFlag] = 0    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  Plan 5 Information    
*************************************************************************/    
SET @varLogMsg = 'Update Plan 5'    
    
UPDATE DO    
SET  [OptionBAFFCode95] = OPT.[EmployerKey]    
FROM DataOutPERAC04UnumESO AS DO    
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]    
           AND PC.[PersonsID]  = DO.[PersonsID]    
  INNER JOIN camProducts AS PROD  ON PROD.[EmployersID] = PC.[EmployersID]    
           AND PROD.[ProductsID] = PC.[ProductsID]    
           AND PROD.[EmployerKey] = '95'    
  INNER JOIN camOptions AS OPT  ON OPT.[EmployersID] = PC.[EmployersID]    
           AND OPT.[ProductsID] = PC.[ProductsID]    
           AND OPT.[OptionsID]  = PC.[OptionsID]    
           AND OPT.[OptOutFlag] = 0    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  Plan 6 Information    
*************************************************************************/    
SET @varLogMsg = 'Update Plan 6'    
    
UPDATE DO    
SET  [OptionBAFFCode96] = OPT.[EmployerKey],    
  [ProductBAFFCode96LifeVol] = PC.[Volume],    
  [ProductBAFFCode96ADDVol] = PC.[Volume]    
FROM DataOutPERAC04UnumESO AS DO    
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]    
           AND PC.[PersonsID]  = DO.[PersonsID]    
  INNER JOIN camProducts AS PROD  ON PROD.[EmployersID] = PC.[EmployersID]    
           AND PROD.[ProductsID] = PC.[ProductsID]    
           AND PROD.[EmployerKey] = '96'    
  INNER JOIN camOptions AS OPT  ON OPT.[EmployersID] = PC.[EmployersID]    
           AND OPT.[ProductsID] = PC.[ProductsID]    
           AND OPT.[OptionsID]  = PC.[OptionsID]    
           AND OPT.[OptOutFlag] = 0    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  Plan 7 Information    
*************************************************************************/    
SET @varLogMsg = 'Update Plan 7'    
    
UPDATE DO    
SET  [OptionBAFFCode97] = OPT.[EmployerKey],    
  [ProductBAFFCode97LifeVol] = PC.[Volume],    
  [ProductBAFFCode97ADDVol] = PC.[Volume]    
FROM DataOutPERAC04UnumESO AS DO    
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID]    
           AND PC.[PersonsID]  = DO.[PersonsID]    
  INNER JOIN camProducts AS PROD  ON PROD.[EmployersID] = PC.[EmployersID]    
AND PROD.[ProductsID] = PC.[ProductsID]    
           AND PROD.[EmployerKey] = '97'    
  INNER JOIN camOptions AS OPT  ON OPT.[EmployersID] = PC.[EmployersID]    
           AND OPT.[ProductsID] = PC.[ProductsID]    
           AND OPT.[OptionsID]  = PC.[OptionsID]    
           AND OPT.[OptOutFlag] = 0    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  Plan 1 Volume Information    
*************************************************************************/    
SET @varLogMsg = 'Update Plan 1 Volume'    
    
UPDATE DO    
SET  [ProductBAFFCode14LifeVol]  =  V.[LifeVolume],    
  [ProductBAFFCode14ADDVol]  =  V.[ADDVolume]    
FROM DataOutPERAC04UnumESO AS DO    
  INNER JOIN PERAC04Volume AS V  ON V.[ProductBAFFCode] = '14'    
          AND V.[OptionBAFFCode] = DO.[OptionBAFFCode14]    
          AND DO.[Age]   >= V.[MinAge]    
          AND DO.[Age]   <= V.[MaxAge]    
WHERE DO.[mapJobsID] = @intJobsID    
AND  DO.[OptionBAFFCode14] IS NOT NULL    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  Plan 3 Volume Information    
*************************************************************************/    
SET @varLogMsg = 'Update Plan 3 Volume'    
    
UPDATE DO    
SET  [ProductBAFFCode93LifeVol]  =  V.[LifeVolume],    
  [ProductBAFFCode93ADDVol]  =  V.[ADDVolume]    
FROM DataOutPERAC04UnumESO AS DO    
  INNER JOIN PERAC04Volume AS V  ON V.[ProductBAFFCode] = '93'    
          AND V.[OptionBAFFCode] = DO.[OptionBAFFCode93]    
          AND DO.[Age]   >= V.[MinAge]    
          AND DO.[Age]   <= V.[MaxAge]    
WHERE DO.[mapJobsID] = @intJobsID    
AND  DO.[OptionBAFFCode93] IS NOT NULL    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  Plan 4 Volume Information    
*************************************************************************/    
SET @varLogMsg = 'Update Plan 4 Volume'    
    
UPDATE DO    
SET  [ProductBAFFCode94LifeVol]  =  V.[LifeVolume],    
  [ProductBAFFCode94ADDVol]  =  V.[ADDVolume]    
FROM DataOutPERAC04UnumESO AS DO    
  INNER JOIN PERAC04Volume AS V  ON V.[ProductBAFFCode] = '94'    
          AND V.[OptionBAFFCode] = DO.[OptionBAFFCode94]    
          AND DO.[Age]   >= V.[MinAge]    
          AND DO.[Age]   <= V.[MaxAge]    
WHERE DO.[mapJobsID] = @intJobsID    
AND  DO.[OptionBAFFCode94] IS NOT NULL    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  Plan 5 Volume Information    
*************************************************************************/    
SET @varLogMsg = 'Update Plan 5 Volume'    
    
UPDATE DO    
SET  [ProductBAFFCode95LifeVol]  =  V.[LifeVolume],    
  [ProductBAFFCode95ADDVol]  =  V.[ADDVolume]    
FROM DataOutPERAC04UnumESO AS DO    
  INNER JOIN PERAC04Volume AS V  ON V.[ProductBAFFCode] = '95'    
          AND V.[OptionBAFFCode] = DO.[OptionBAFFCode95]    
          AND DO.[Age]   >= V.[MinAge]    
          AND DO.[Age]   <= V.[MaxAge]    
WHERE DO.[mapJobsID] = @intJobsID    
AND  DO.[OptionBAFFCode95] IS NOT NULL    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  EE_Voluntary_Life_Current_Volume Information    
*************************************************************************/    
SET @varLogMsg = 'Update EE_Voluntary_Life_Current_Volume Information'    
    
UPDATE DO    
SET  [EE_Voluntary_Life_Current_Volume]  =  CAST(    
              (    
     ISNULL(ProductBAFFCode14LifeVol, 0) +    
              ISNULL(ProductBAFFCode92LifeVol, 0) +    
              ISNULL(ProductBAFFCode93LifeVol, 0) +    
              ISNULL(ProductBAFFCode94LifeVol, 0) +    
              ISNULL(ProductBAFFCode95LifeVol, 0) +    
              ISNULL(ProductBAFFCode96LifeVol, 0) +    
              ISNULL(ProductBAFFCode97LifeVol, 0)     
              ) AS varchar    
             )    
FROM DataOutPERAC04UnumESO AS DO    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  EE_Voluntary_Life_Effective_Date Information    
*************************************************************************/    
SET @varLogMsg = 'Update EE_Voluntary_Life_Effective_Date Information'    
    
UPDATE DO    
SET  [EE_Voluntary_Life_Effective_Date]  =      
   (    
    SELECT MIN(PC.[CoverageBeginDate])    
    FROM PersonCoverage50 AS PC     
    INNER JOIN camProducts AS PROD  ON PROD.[EmployersID] = PC.[EmployersID]    
             AND PROD.[ProductsID] = PC.[ProductsID]    
             AND PROD.[EmployerKey] IN ('14', '91', '92', '93', '94', '95', '96', '97')    
    INNER JOIN camOptions AS OPT  ON OPT.[EmployersID] = PC.[EmployersID]    
             AND OPT.[ProductsID] = PC.[ProductsID]    
             AND OPT.[OptionsID]  = PC.[OptionsID]    
             AND OPT.[OptOutFlag] = 0    
    WHERE PC.[mapJobsID]  = DO.[mapJobsID]    
    AND  PC.[PersonsID]  = DO.[PersonsID]    
   )    
FROM DataOutPERAC04UnumESO AS DO    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  EE_Voluntary_Life_Loss_of_Coverage_Date Information    
*************************************************************************/    
SET @varLogMsg = 'Update EE_Voluntary_Life_Loss_of_Coverage_Date Information'    
    
UPDATE DO    
SET  [EE_Voluntary_Life_Loss_of_Coverage_Date]  = 
   (    
    SELECT MAX(PC.[CoverageEndDate])    
    FROM PersonCoverage50 AS PC     
    INNER JOIN camProducts AS PROD  ON PROD.[EmployersID] = PC.[EmployersID]    
             AND PROD.[ProductsID] = PC.[ProductsID]    
             AND PROD.[EmployerKey] IN ('14', '92', '93', '94', '95', '96', '97')    
    INNER JOIN camOptions AS OPT  ON OPT.[EmployersID] = PC.[EmployersID]    
             AND OPT.[ProductsID] = PC.[ProductsID]    
             AND OPT.[OptionsID]  = PC.[OptionsID]    
             AND OPT.[OptOutFlag] = 0    
    WHERE PC.[mapJobsID]  = DO.[mapJobsID]    
    AND  PC.[PersonsID]  = DO.[PersonsID]    
   )
FROM DataOutPERAC04UnumESO AS DO    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
     
/*************************************************************************    
  EE_Voluntary_ADD_Current_Volume Information    
*************************************************************************/    
SET @varLogMsg = 'Update EE_Voluntary_ADD_Current_Volume Information'    
    
UPDATE DO    
SET  [EE_Voluntary_ADD_Current_Volume]  =  CAST(    
              (    
              ISNULL(ProductBAFFCode14ADDVol, 0) +    
              ISNULL(ProductBAFFCode92ADDVol, 0) +    
              ISNULL(ProductBAFFCode93ADDVol, 0) +    
              ISNULL(ProductBAFFCode94ADDVol, 0) +    
              ISNULL(ProductBAFFCode95ADDVol, 0)     
              ) AS varchar    
             )    
FROM DataOutPERAC04UnumESO AS DO    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  EE_Voluntary_ADD_Effective_Date Information    
*************************************************************************/    
SET @varLogMsg = 'Update EE_Voluntary_ADD_Effective_Date Information'    
    
UPDATE DO    
SET  [EE_Voluntary_ADD_Effective_Date]  =      
   (    
    SELECT MIN(PC.[CoverageBeginDate])    
    FROM PersonCoverage50 AS PC     
    INNER JOIN camProducts AS PROD  ON PROD.[EmployersID] = PC.[EmployersID]    
             AND PROD.[ProductsID] = PC.[ProductsID]    
             AND PROD.[EmployerKey] IN ('14', '92', '93', '94', '95')    
    INNER JOIN camOptions AS OPT  ON OPT.[EmployersID] = PC.[EmployersID]    
             AND OPT.[ProductsID] = PC.[ProductsID]    
             AND OPT.[OptionsID]  = PC.[OptionsID]    
             AND OPT.[OptOutFlag] = 0    
    WHERE PC.[mapJobsID]  = DO.[mapJobsID]    
    AND  PC.[PersonsID]  = DO.[PersonsID]    
   )    
FROM DataOutPERAC04UnumESO AS DO    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  EE_Voluntary_ADD_Loss_of_Coverage_Date Information    
*************************************************************************/    
SET @varLogMsg = 'Update EE_Voluntary_ADD_Loss_of_Coverage_Date Information'    
    
UPDATE DO    
SET  [EE_Voluntary_ADD_Loss_of_Coverage_Date]  = 
   (    
    SELECT MAX(PC.[CoverageEndDate])    
    FROM PersonCoverage50 AS PC     
    INNER JOIN camProducts AS PROD  ON PROD.[EmployersID] = PC.[EmployersID]    
             AND PROD.[ProductsID] = PC.[ProductsID]    
             AND PROD.[EmployerKey] IN ('14', '91', '92', '93', '94', '95')    
    INNER JOIN camOptions AS OPT  ON OPT.[EmployersID] = PC.[EmployersID]    
             AND OPT.[ProductsID] = PC.[ProductsID]    
             AND OPT.[OptionsID]  = PC.[OptionsID]    
             AND OPT.[OptOutFlag] = 0    
    WHERE PC.[mapJobsID]  = DO.[mapJobsID]    
    AND  PC.[PersonsID]  = DO.[PersonsID]    
   )
FROM DataOutPERAC04UnumESO AS DO    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*************************************************************************    
  EE_Country    
  If EE State equals FC, then populate with the value in the field or space fill.    
      
  If EE State equals AB, BC, MB, NB, NL, NT, NS, NU, ON, PE, QC, SK or YT, then populate with ?CANADA?.    
      
  If not, then populate with ?USA?.    
*************************************************************************/    
SET @varLogMsg = 'Update EE_Country Information'    
    
UPDATE DO    
SET  [EE_Country]  =      
   CASE    
    WHEN [EE_State] = 'FC' THEN [EE_Country]    
    WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'    
    ELSE 'USA'    
   END    
FROM DataOutPERAC04UnumESO AS DO    
WHERE DO.[mapJobsID] = @intJobsID    
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
    
/*************************************************************************    
BUSINESS RULE    
*************************************************************************/    
SET @varLogMsg = 'Business Rules'    
    
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Birth_Date',        101    
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Hire_Date',        101    
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Termination_Date',      101    
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Voluntary_Life_Effective_Date',   101    
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Voluntary_Life_Loss_of_Coverage_Date', 101    
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Voluntary_ADD_Effective_Date',   101    
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutPERAC04UnumESO', 'EE_Voluntary_ADD_Loss_of_Coverage_Date',  101    
    
    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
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
           @vcAdditionalClause = '',    
           @intAddBackTerm  = 0,    
           @intAddBackChange = 0    
    
    
  IF @@ERROR != 0     
   BEGIN    
    SET @intError = 9    
    GOTO ERRORHANDLER    
   END    
    
    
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
    Do not send term more than once    
  **********************************************************************************************/    
  /*    
  EXEC sp_br_DoNotSendTerm @intJobsID,    
         @vcTableName = 'DataOUTxxx',    
         @vcColumnName = 'Fieldxxx',    
         @intTimeOrDays = 0    
  */    
  UPDATE DO    
  SET  [ErrorFlag] = 1    
  FROM DataOutPERAC04UnumESO AS DO    
    INNER JOIN ArchiveDataOutPERAC04UnumESO AS ADO    
     ON  ADO.[mapJobsID]   =  DO.[mapJobsID]    
     AND ADO.[MapperID]    =  DO.[MapperID]    
     AND ADO.[ErrorFlag]   IS NULL    
     AND ISNULL(ADO.[EE_Voluntary_Life_Loss_of_Coverage_Date], '') =  ISNULL(DO.[EE_Voluntary_Life_Loss_of_Coverage_Date], '')    
     AND ISNULL(ADO.[EE_Voluntary_ADD_Loss_of_Coverage_Date], '') =  ISNULL(DO.[EE_Voluntary_ADD_Loss_of_Coverage_Date], '')    
  WHERE DO.[mapJobsID]  =  @intJobsID    
  AND  DO.[ErrorFlag]  IS NULL    
  AND  DO.[EE_Voluntary_Life_Loss_of_Coverage_Date] IS NOT NULL    
  AND  DO.[EE_Voluntary_ADD_Loss_of_Coverage_Date] IS NOT NULL    
      
  IF @@ERROR != 0     
  BEGIN    
   SET  @intError = 10    
   GOTO  ERRORHANDLER    
  END    
      
  SET @varLogMsg = 'Track Changes Logic'    
    
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1    
    
 END    
     
UPDATE DO    
SET  [ErrorFlag] = 2    
FROM DataOutPERAC04UnumESO AS DO    
WHERE DO.[mapJobsID]  =  @intJobsID    
AND  DO.[ErrorFlag]  IS NULL    
AND  CAST(DO.[EE_Termination_Date] AS datetime) < '04/01/2005'    
    
    
UPDATE DO    
SET  [ErrorFlag] = 3    
FROM DataOutPERAC04UnumESO AS DO    
WHERE DO.[mapJobsID]  =  @intJobsID    
AND  DO.[ErrorFlag]  IS NULL    
AND  CAST(DO.[EE_Voluntary_Life_Current_Volume] AS decimal(18, 2))  =  CAST('0' AS decimal(18, 2))    
AND  CAST(DO.[EE_Voluntary_ADD_Current_Volume] AS decimal(18, 2))  =  CAST('0' AS decimal(18, 2))    
    
/*************************************************************************    
 Date Formatting for Terms added back (if needed)    
*************************************************************************/    
--EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',    999,  0    
    
/*    
SET @varLogMsg = 'Term add-back Formatting'    
    
IF @@ERROR != 0     
 BEGIN    
  SET  @intError = 10    
  GOTO  ERRORHANDLER    
 END    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'    
*/    
    
/*************************************************************************    
  HEADER / TRAILER    
*************************************************************************/    
/*    
SET @varLogMsg = 'HEADER / TRAILER'     
    
    
    
IF @@ERROR != 0     
   BEGIN    
    SET  @intError = 10    
    GOTO  ERRORHANDLER    
  END    
     
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg    
    
*/    
    
    
RETURN    
    
    
ERRORHANDLER:    
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

	
    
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