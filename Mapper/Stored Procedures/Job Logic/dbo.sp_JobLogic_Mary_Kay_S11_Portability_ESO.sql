CREATE PROCEDURE stage.sp_JobLogic_Mary_Kay_S11_Portability_ESO 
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
   data feed for Portability data from Mary Kay to ESO 
 
Inputs  :   EmployersID 
   JobID 
   LoadLogID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns :   None 
 
Authors : Thuy Bui    10/22/2004 
 
History: Thuy Bui    10/22/2004 Created 
 
   Thuy Bui    10/25/2004 For any product with option id 99 (opt out) - 
            do not need to report volumes and coverage dates. (I will update ISD.) 
 
   Thuy Bui    12/27/2004 Document Revision # 2005.01 
            Created By: Connie J. Chang 
            On: 12/17/2004 
            Details: Interface needs to create 2 separate files one for port and one 
            for convert.  Also, adding logic for class change event.  Updated email 
            addresses. 
 
   Thuy Bui    01/20/2005 Document Revision # 2005.04 
            Created By: Connie J. Chang 
            On: 1/18/2005 
            Details:  Updated inclusion/exclusion criteria for class change event. 
            Also updated fields on the record layout.  The file should be report the 
            volumes and dates for the coverages that were lost due to termination or 
            class change event.  Do not need to report product id 7 volumes or dates. 
            Updated EE termination date logic to populate with EventDate. 
 
   Thuy Bui    02/07/2005 Connie Chang <cchang>, 2/7/2005: 
            We are getting closer. On the Port file -- if the person did not have a 
            particular option (i.e. volume = 0) then leave the fields associated with 
            that product blank. You do not need to report the 0 volume. 
 
   Richard W Collins  04/07/2005 Commmented out code setting filename to date per TD #3740 
 
   Thuy Bui    11/14/2005 TD #492 - MKI-C06-Convert file to ESO: Logic update, must be done before H01 can load 
            Per our conversations, the ISD has been updated to define new logic to use when pulling and archiving records for this file 
            Coverage End Date = Coverage Begin Date - 1 days. Also, we do no report any changes except for the option changed mentioned on the ISD 
 
   Thuy Bui    11/15/2005 Per conversation w/ Eric, remove all reference w/ regard to event id 
 
   Thuy Bui    11/16/2005 A complete overhaul of the interface according to the new ISD rev 2005.18 
 
   Richard W Collins  07/05/2006 Converted to DP.NET 
 
   Gopala     02/12/2007 Added logic to exclude deceased per TD #2115 
 
   Richard W Collins  08/28/2007 Per TD #2457 (BAEDI) and ITG #62383 
            Fixed bug in TD #2115 - updates should be made after archive data out call 
 
   Gopala     01/29/2007 TD #2839 
            Added new products 9, 15. Added new columns in the table DataOutMaryKayC02UnumESO 
            for the new products and options. 
 
   Gopala     04/14/2010 TD #3819 
            Added logic to error out records with eeeventsID not 22, 36, 37 
 
   Anthony	03/22/2011 TD #117440
			If someone has no Volume for any Products they should be excluded from file
 
Notes: 
 
Sample: 
 
DECLARE @intEmployersID  int 
DECLARE @intJobsID   int 
DECLARE @intLogLoadID  int 
DECLARE @intTestMode  int 
DECLARE @intAuditMode  int 
DECLARE @intTrackChanges int 
 
SET  @intEmployersID  = 65 
SET  @intJobsID    = 678 
SET  @intLogLoadID   = -1 
SET  @intTestMode   = 1 
SET  @intAuditMode  = 0 
SET  @intTrackChanges = 0 
 
 
EXEC  [dbo].[sp_JobLogic_Mary_Kay_S11_Portability_ESO] @intEmployersID, 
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
 
 SET  @intEmployersID  = 65 
 SET  @intJobsID    = 678 
 SET  @intLogLoadID   = -1 
 SET  @intTestMode   = 1 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
 
SET NOCOUNT ON 
 
SET @varStoredProc = 'sp_JobLogic_Mary_Kay_S11_Portability_ESO' 
 
 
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
 
-- EE_Voluntary_ADD 
UPDATE DO 
SET  [EE_Voluntary_ADD_Current_Volume]    =  PC.[Volume], 
  [EE_Voluntary_ADD_Effective_Date]    =  PC.[CoverageChangeDate], 
  [EE_Voluntary_ADD_Loss_of_Coverage_Date]  =  PC.[CoverageEndDate], 
  [eeEventID]         = PC.[eeEventID] 
FROM DataOutMaryKayC02UnumESO AS DO 
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID] 
           AND PC.[PersonsID]  = DO.[PersonsID] 
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID] 
           AND PROD.[ProductsID] = PC.[ProductsID] 
           AND PROD.[EmployerKey] IN ('8','9') 
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID] 
           AND OPT.[ProductsID] = PC.[ProductsID] 
           AND OPT.[OptionsID]  = PC.[OptionsID] 
           AND OPT.[OptOutFlag] = 1 
 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[Service_Indicator] = 'PRT' 
 
--TD #2839 
UPDATE DO 
SET 
  [ProductBAFFCode8]       = PROD.[EmployerKey], 
  [OptionBAFFCode8]       = OPT.[EmployerKey] 
FROM DataOutMaryKayC02UnumESO AS DO 
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID] 
           AND PC.[PersonsID]  = DO.[PersonsID] 
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID] 
           AND PROD.[ProductsID] = PC.[ProductsID] 
           AND PROD.[EmployerKey] = '8' 
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID] 
           AND OPT.[ProductsID] = PC.[ProductsID] 
           AND OPT.[OptionsID]  = PC.[OptionsID] 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[Service_Indicator] = 'PRT' 
 
UPDATE DO 
SET 
  [ProductBAFFCode9]       = PROD.[EmployerKey], 
  [OptionBAFFCode9]       = OPT.[EmployerKey] 
FROM DataOutMaryKayC02UnumESO AS DO 
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID] 
           AND PC.[PersonsID]  = DO.[PersonsID] 
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID] 
           AND PROD.[ProductsID] = PC.[ProductsID] 
           AND PROD.[EmployerKey] = '9' 
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID] 
           AND OPT.[ProductsID] = PC.[ProductsID] 
           AND OPT.[OptionsID]  = PC.[OptionsID] 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[Service_Indicator] = 'PRT' 
 
-- SP_ADD 
UPDATE DO 
SET  [SP_ADD_Current_Volume]    =  PC.[Volume], 
  [SP_ADD_Effective_Date]    =  PC.[CoverageChangeDate], 
  [SP_ADD_Loss_of_Coverage_Date]   =  PC.[CoverageEndDate], 
  [ProductBAFFCode10]     = PROD.[EmployerKey], 
  [OptionBAFFCode10]     = OPT.[EmployerKey], 
  [eeEventID]       = PC.[eeEventID] 
FROM DataOutMaryKayC02UnumESO AS DO 
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID] 
           AND PC.[PersonsID]  = DO.[PersonsID] 
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID] 
           AND PROD.[ProductsID] = PC.[ProductsID] 
           AND PROD.[EmployerKey] = '10' 
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID] 
           AND OPT.[ProductsID] = PC.[ProductsID] 
           AND OPT.[OptionsID]  = PC.[OptionsID] 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[Service_Indicator] = 'PRT' 
 
 
-- CH_ADD 
UPDATE DO 
SET  [CH_ADD_Current_Volume]    =  PC.[Volume], 
  [CH_ADD_Effective_Date]    =  PC.[CoverageChangeDate], 
  [CH_ADD_Loss_of_Coverage_Date]   =  PC.[CoverageEndDate], 
  [ProductBAFFCode12]     = PROD.[EmployerKey], 
  [OptionBAFFCode12]     = OPT.[EmployerKey], 
  [eeEventID]       = PC.[eeEventID] 
FROM DataOutMaryKayC02UnumESO AS DO 
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID] 
           AND PC.[PersonsID]  = DO.[PersonsID] 
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID] 
           AND PROD.[ProductsID] = PC.[ProductsID] 
           AND PROD.[EmployerKey] = '12' 
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID] 
           AND OPT.[ProductsID] = PC.[ProductsID] 
           AND OPT.[OptionsID]  = PC.[OptionsID] 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[Service_Indicator] = 'PRT' 
 
 
-- EE_Voluntary_Life 
UPDATE DO 
SET  [EE_Voluntary_Life_Current_Volume]    =  PC.[Volume], 
  [EE_Voluntary_Life_Effective_Date]    =  PC.[CoverageChangeDate], 
  [EE_Voluntary_Life_Loss_of_Coverage_Date]  =  PC.[CoverageEndDate], 
  [eeEventID]         = PC.[eeEventID] 
FROM DataOutMaryKayC02UnumESO AS DO 
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID] 
           AND PC.[PersonsID]  = DO.[PersonsID] 
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID] 
           AND PROD.[ProductsID] = PC.[ProductsID] 
           AND PROD.[EmployerKey] IN ('14','15') 
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID] 
           AND OPT.[ProductsID] = PC.[ProductsID] 
           AND OPT.[OptionsID]  = PC.[OptionsID] 
           AND OPT.[OptOutFlag] = 1 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[Service_Indicator] = 'PRT' 
 
UPDATE DO 
SET 
  [ProductBAFFCode14]       = PROD.[EmployerKey], 
  [OptionBAFFCode14]       = OPT.[EmployerKey] 
FROM DataOutMaryKayC02UnumESO AS DO 
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID] 
           AND PC.[PersonsID]  = DO.[PersonsID] 
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID] 
           AND PROD.[ProductsID] = PC.[ProductsID] 
           AND PROD.[EmployerKey] = '14' 
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID] 
           AND OPT.[ProductsID] = PC.[ProductsID] 
           AND OPT.[OptionsID]  = PC.[OptionsID] 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[Service_Indicator] = 'PRT' 
 
UPDATE DO 
SET 
  [ProductBAFFCode15]       = PROD.[EmployerKey], 
  [OptionBAFFCode15]       = OPT.[EmployerKey] 
FROM DataOutMaryKayC02UnumESO AS DO 
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID] 
           AND PC.[PersonsID]  = DO.[PersonsID] 
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID] 
           AND PROD.[ProductsID] = PC.[ProductsID] 
           AND PROD.[EmployerKey] = '15' 
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID] 
           AND OPT.[ProductsID] = PC.[ProductsID] 
           AND OPT.[OptionsID]  = PC.[OptionsID] 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[Service_Indicator] = 'PRT' 
 
 
-- SP_Life 
UPDATE DO 
SET  [SP_Life_Current_Volume]    =  PC.[Volume], 
  [SP_Life_Effective_Date]    =  PC.[CoverageChangeDate], 
  [SP_Life_Loss_of_Coverage_Date]  =  PC.[CoverageEndDate], 
  [ProductBAFFCode16]     = PROD.[EmployerKey], 
  [OptionBAFFCode16]     = OPT.[EmployerKey], 
  [eeEventID]       = PC.[eeEventID] 
FROM DataOutMaryKayC02UnumESO AS DO 
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID] 
           AND PC.[PersonsID]  = DO.[PersonsID] 
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID] 
           AND PROD.[ProductsID] = PC.[ProductsID] 
           AND PROD.[EmployerKey] = '16' 
  INNER JOIN camOptions  AS OPT ON OPT.[EmployersID] = PC.[EmployersID] 
           AND OPT.[ProductsID] = PC.[ProductsID] 
           AND OPT.[OptionsID]  = PC.[OptionsID] 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[Service_Indicator] = 'PRT' 
 
 
-- CH_Life 
UPDATE DO 
SET  [CH_Life_Current_Volume]    =  PC.[Volume], 
  [CH_Life_Effective_Date]    =  PC.[CoverageChangeDate], 
  [CH_Life_Loss_of_Coverage_Date]  =  PC.[CoverageEndDate], 
  [ProductBAFFCode18]     = PROD.[EmployerKey], 
  [OptionBAFFCode18]     = OPT.[EmployerKey], 
  [eeEventID]       = PC.[eeEventID] 
FROM DataOutMaryKayC02UnumESO AS DO 
  INNER JOIN PersonCoverage50 AS PC ON PC.[mapJobsID]  = DO.[mapJobsID] 
           AND PC.[PersonsID]  = DO.[PersonsID] 
  INNER JOIN camProducts   AS PROD ON PROD.[EmployersID] = PC.[EmployersID] 
           AND PROD.[ProductsID] = PC.[ProductsID] 
           AND PROD.[EmployerKey] = '18' 
  INNER JOIN camOptions  AS OPT ON PROD.[EmployersID] = PC.[EmployersID] 
           AND OPT.[ProductsID] = PC.[ProductsID] 
           AND OPT.[OptionsID]  = PC.[OptionsID] 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[Service_Indicator] = 'PRT' 
 
 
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
  EE_Salary 
*************************************************************************/ 
UPDATE DO 
SET  [EE_Salary] = LEFT([EE_Salary], CHARINDEX('.', DO.[EE_Salary]) - 1) 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND  DO.[EE_Salary] IS  NOT NULL 
AND  CHARINDEX('.', DO.[EE_Salary]) >  0 
 
 
/************************************************************************* 
  Volume 
*************************************************************************/ 
-- 14 
UPDATE DO 
SET  [EE_Voluntary_Life_Current_Volume] = LEFT([EE_Voluntary_Life_Current_Volume], CHARINDEX('.', DO.[EE_Voluntary_Life_Current_Volume]) - 1) 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND  DO.[EE_Voluntary_Life_Current_Volume] IS  NOT NULL 
AND  CHARINDEX('.', DO.[EE_Voluntary_Life_Current_Volume]) >  0 
 
 
-- 8 
UPDATE DO 
SET  [EE_Voluntary_ADD_Current_Volume] = LEFT([EE_Voluntary_ADD_Current_Volume], CHARINDEX('.', DO.[EE_Voluntary_ADD_Current_Volume]) - 1) 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND  DO.[EE_Voluntary_ADD_Current_Volume] IS  NOT NULL 
AND  CHARINDEX('.', DO.[EE_Voluntary_ADD_Current_Volume]) >  0 
 
 
-- 16 
UPDATE DO 
SET  [SP_Life_Current_Volume] = LEFT([SP_Life_Current_Volume], CHARINDEX('.', DO.[SP_Life_Current_Volume]) - 1) 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND  DO.[SP_Life_Current_Volume] IS  NOT NULL 
AND  CHARINDEX('.', DO.[SP_Life_Current_Volume]) >  0 
 
 
-- 10 
UPDATE DO 
SET  [SP_ADD_Current_Volume] = LEFT([SP_ADD_Current_Volume], CHARINDEX('.', DO.[SP_ADD_Current_Volume]) - 1) 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND  DO.[SP_ADD_Current_Volume] IS  NOT NULL 
AND  CHARINDEX('.', DO.[SP_ADD_Current_Volume]) >  0 
 
 
-- 18 
UPDATE DO 
SET  [CH_Life_Current_Volume] = LEFT([CH_Life_Current_Volume], CHARINDEX('.', DO.[CH_Life_Current_Volume]) - 1) 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND  DO.[CH_Life_Current_Volume] IS  NOT NULL 
AND  CHARINDEX('.', DO.[CH_Life_Current_Volume]) >  0 
 
 
-- 12 
UPDATE DO 
SET  [CH_ADD_Current_Volume] = LEFT([CH_ADD_Current_Volume], CHARINDEX('.', DO.[CH_ADD_Current_Volume]) - 1) 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND  DO.[CH_ADD_Current_Volume] IS  NOT NULL 
AND  CHARINDEX('.', DO.[CH_ADD_Current_Volume]) >  0 
 
 
/************************************************************************* 
  EE_Country 
*************************************************************************/ 
UPDATE DO 
SET  [EE_Country] = 
   CASE 
    WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA' 
    WHEN [EE_State] = 'FC' THEN [EE_Country] 
    ELSE 'USA' 
   END 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
 
 
/************************************************************************* 
BUSINESS RULE 
*************************************************************************/ 
 
SET @varLogMsg = 'Business Rules' 
 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Birth_Date',       101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Hire_Date',       101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Termination_Date',      101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Effective_Date',  101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Loss_of_Coverage_Date', 101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Effective_Date',   101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Loss_of_Coverage_Date', 101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_LTC_Effective_Date',   101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_LTC_Loss_of_Coverage_Date', 101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Effective_Date',     101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Loss_of_Coverage_Date',   101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_ADD_Effective_Date',     101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_ADD_Loss_of_Coverage_Date',   101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Effective_Date',     101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Loss_of_Coverage_Date',   101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_ADD_Effective_Date',     101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_ADD_Loss_of_Coverage_Date',   101 
 
 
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
           @vcAdditionalClause = 
            ' 
             AND A.[Service_Indicator] = B.[Service_Indicator] 
            ', 
           @intAddBackTerm  = 0, 
           @intAddBackChange = 0 
 
  IF @@ERROR != 0 
   BEGIN 
    SET @intError = 10 
    GOTO ERRORHANDLER 
   END 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
  /********************************************************************************************** 
    Set Coverage End Date for termed records 
  **********************************************************************************************/ 
  /* 
  DECLARE @varValue varchar(255) 
  SET  @varValue = CAST(GETDATE() as varchar) 
 
  EXEC sp_TC_StampTermDate @intEmployersID   = @intEmployersID, 
         @intJobsID     = @intJobsID, 
         @varTableName   = 'DataOutActivisionC09ADPFSAED', 
         @varActionFlag   = 'T', 
         @varDOFieldName   = 'HealthCareIneligibleDate', 
         @intCoverageDate  = 1, 
         @varCampusVersionTable = '50', 
         @varDateMinus1Day  = 'CoverageBeginDate', 
         @varProductEmployerKey = '19', 
         @varDateForNulls  = @varValue, 
         @intConvertDateFormat = 999 
 
 
  */ 
 
 
  /************************************************************************* 
    Customized change tracking 
  *************************************************************************/ 
  -- EE_Voluntary_Life 
--TD #2839 
  UPDATE DO 
  SET  [EE_Voluntary_Life_Current_Volume]    =  ADO.[EE_Voluntary_Life_Current_Volume], 
    [EE_Voluntary_Life_Effective_Date]    =  ADO.[EE_Voluntary_Life_Effective_Date], 
    [EE_Voluntary_Life_Loss_of_Coverage_Date]  =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [EE_Termination_Date]      =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [ActionFlag]        = 'C' 
  FROM DataOutMaryKayC02UnumESO AS DO 
    INNER JOIN PersonCoverage50 AS PC     ON PC.[mapJobsID]  = DO.[mapJobsID] 
                 AND PC.[PersonsID]  = DO.[PersonsID] 
    INNER JOIN camProducts   AS PROD     ON PROD.[ProductsID] = PC.[ProductsID] 
                 AND PROD.[EmployerKey] = '14' 
    INNER JOIN camOptions  AS OPT     ON OPT.[ProductsID] = PC.[ProductsID] 
                 AND OPT.[OptionsID]  = PC.[OptionsID] 
    INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
                 AND ADO.[MapperID]  = DO.[MapperID] 
                 AND ADO.[ProductBAFFCode14] IS NOT NULL 
                 AND ISNULL(ADO.[ProductBAFFCode14], '') = ISNULL(DO.[ProductBAFFCode14], '') 
                 AND ADO.[Service_Indicator] = DO.[Service_Indicator] 
                 AND ( 
                   ( 
                    ISNULL(ADO.[OptionBAFFCode14], '') = '1' AND 
                    ISNULL(DO.[OptionBAFFCode14], '') IN ('98', '99') 
                   ) OR 
                   ( 
                    ADO.[EE_Voluntary_Life_Loss_of_Coverage_Date] IS NULL      AND 
                    DO.[EE_Voluntary_Life_Loss_of_Coverage_Date] IS NOT NULL 
                   ) 
                  ) 
  WHERE DO.[mapJobsID]    =  @intJobsID 
  AND  DO.[Service_Indicator] = 'PRT' 
  AND  DO.[ProductBAFFCode14] IS NOT NULL 
 
  UPDATE DO 
  SET  [EE_Voluntary_Life_Current_Volume]    =  ADO.[EE_Voluntary_Life_Current_Volume], 
    [EE_Voluntary_Life_Effective_Date]    =  ADO.[EE_Voluntary_Life_Effective_Date], 
    [EE_Voluntary_Life_Loss_of_Coverage_Date]  =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [EE_Termination_Date]      =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [ActionFlag]        = 'C' 
  FROM DataOutMaryKayC02UnumESO AS DO 
    INNER JOIN PersonCoverage50 AS PC     ON PC.[mapJobsID]  = DO.[mapJobsID] 
                 AND PC.[PersonsID]  = DO.[PersonsID] 
    INNER JOIN camProducts   AS PROD     ON PROD.[ProductsID] = PC.[ProductsID] 
                 AND PROD.[EmployerKey] = '15' 
    INNER JOIN camOptions  AS OPT     ON OPT.[ProductsID] = PC.[ProductsID] 
                 AND OPT.[OptionsID]  = PC.[OptionsID] 
    INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
                 AND ADO.[MapperID]  = DO.[MapperID] 
                 AND ADO.[ProductBAFFCode15] IS NOT NULL 
                 AND ISNULL(ADO.[ProductBAFFCode15], '') = ISNULL(DO.[ProductBAFFCode15], '') 
                 AND ADO.[Service_Indicator] = DO.[Service_Indicator] 
                 AND ( 
                   ( 
                    ISNULL(ADO.[OptionBAFFCode15], '') = '1' AND 
                    ISNULL(DO.[OptionBAFFCode15], '') IN ('98', '99') 
                   ) OR 
                   ( 
                    ADO.[EE_Voluntary_Life_Loss_of_Coverage_Date] IS NULL      AND 
                    DO.[EE_Voluntary_Life_Loss_of_Coverage_Date] IS NOT NULL 
                   ) 
                  ) 
  WHERE DO.[mapJobsID]    =  @intJobsID 
  AND  DO.[Service_Indicator] = 'PRT' 
  AND  DO.[ProductBAFFCode15] IS NOT NULL 
 
--TD #2839 
  -- EE_Voluntary_ADD 
  UPDATE DO 
  SET  [EE_Voluntary_ADD_Current_Volume]    =  ADO.[EE_Voluntary_ADD_Current_Volume], 
    [EE_Voluntary_ADD_Effective_Date]    =  ADO.[EE_Voluntary_ADD_Effective_Date], 
    [EE_Voluntary_ADD_Loss_of_Coverage_Date]  =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [EE_Termination_Date]      =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [ActionFlag]        = 'C' 
  FROM DataOutMaryKayC02UnumESO AS DO 
    INNER JOIN PersonCoverage50 AS PC     ON PC.[mapJobsID]  = DO.[mapJobsID] 
                 AND PC.[PersonsID]  = DO.[PersonsID] 
    INNER JOIN camProducts   AS PROD     ON PROD.[ProductsID] = PC.[ProductsID] 
                 AND PROD.[EmployerKey] = '8' 
    INNER JOIN camOptions  AS OPT     ON OPT.[ProductsID] = PC.[ProductsID] 
                 AND OPT.[OptionsID]  = PC.[OptionsID] 
    INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
                 AND ADO.[MapperID]  = DO.[MapperID] 
                 AND ADO.[ProductBAFFCode8] IS NOT NULL 
                 AND ISNULL(ADO.[ProductBAFFCode8], '') = ISNULL(DO.[ProductBAFFCode8], '') 
                 AND ADO.[Service_Indicator] = DO.[Service_Indicator] 
                 AND ( 
          ( 
                    ISNULL(ADO.[OptionBAFFCode8], '') = '1' AND 
                    ISNULL(DO.[OptionBAFFCode8], '') IN ('98', '99') 
                   ) OR 
                   ( 
                    ADO.[EE_Voluntary_ADD_Loss_of_Coverage_Date] IS NULL      AND 
                    DO.[EE_Voluntary_ADD_Loss_of_Coverage_Date] IS NOT NULL 
                   ) 
                  ) 
  WHERE DO.[mapJobsID]    =  @intJobsID 
  AND  DO.[Service_Indicator] = 'PRT' 
  AND  DO.[ProductBAFFCode8] IS NOT NULL 
 
  -- EE_Voluntary_ADD 
  UPDATE DO 
  SET  [EE_Voluntary_ADD_Current_Volume]    =  ADO.[EE_Voluntary_ADD_Current_Volume], 
    [EE_Voluntary_ADD_Effective_Date]    =  ADO.[EE_Voluntary_ADD_Effective_Date], 
    [EE_Voluntary_ADD_Loss_of_Coverage_Date]  =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [EE_Termination_Date]      =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [ActionFlag]        = 'C' 
  FROM DataOutMaryKayC02UnumESO AS DO 
    INNER JOIN PersonCoverage50 AS PC     ON PC.[mapJobsID]  = DO.[mapJobsID] 
                 AND PC.[PersonsID]  = DO.[PersonsID] 
    INNER JOIN camProducts   AS PROD     ON PROD.[ProductsID] = PC.[ProductsID] 
                 AND PROD.[EmployerKey] = '9' 
    INNER JOIN camOptions  AS OPT     ON OPT.[ProductsID] = PC.[ProductsID] 
                 AND OPT.[OptionsID]  = PC.[OptionsID] 
    INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
                 AND ADO.[MapperID]  = DO.[MapperID] 
                 AND ADO.[ProductBAFFCode9] IS NOT NULL 
                 AND ISNULL(ADO.[ProductBAFFCode9], '') = ISNULL(DO.[ProductBAFFCode9], '') 
                 AND ADO.[Service_Indicator] = DO.[Service_Indicator] 
                 AND ( 
                   ( 
                    ISNULL(ADO.[OptionBAFFCode9], '') = '1' AND 
                    ISNULL(DO.[OptionBAFFCode9], '') IN ('98', '99') 
                   ) OR 
                   ( 
                    ADO.[EE_Voluntary_ADD_Loss_of_Coverage_Date] IS NULL      AND 
                    DO.[EE_Voluntary_ADD_Loss_of_Coverage_Date] IS NOT NULL 
                   ) 
                  ) 
  WHERE DO.[mapJobsID]    =  @intJobsID 
  AND  DO.[Service_Indicator] = 'PRT' 
  AND  DO.[ProductBAFFCode9] IS NOT NULL 
 
  -- SP_Life 
  UPDATE DO 
  SET  [SP_Life_Current_Volume]    =  ADO.[SP_Life_Current_Volume], 
    [SP_Life_Effective_Date]    =  ADO.[SP_Life_Effective_Date], 
    [SP_Life_Loss_of_Coverage_Date]  =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [EE_Termination_Date]    =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [ActionFlag]      = 'C' 
  FROM DataOutMaryKayC02UnumESO AS DO 
    INNER JOIN PersonCoverage50 AS PC     ON PC.[mapJobsID]  = DO.[mapJobsID] 
                 AND PC.[PersonsID]  = DO.[PersonsID] 
    INNER JOIN camProducts   AS PROD     ON PROD.[ProductsID] = PC.[ProductsID] 
                 AND PROD.[EmployerKey] = '16' 
    INNER JOIN camOptions  AS OPT     ON OPT.[ProductsID] = PC.[ProductsID] 
                 AND OPT.[OptionsID]  = PC.[OptionsID] 
    INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
                 AND ADO.[MapperID]  = DO.[MapperID] 
                 AND ADO.[ProductBAFFCode16] IS NOT NULL 
                 AND ISNULL(ADO.[ProductBAFFCode16], '') = ISNULL(DO.[ProductBAFFCode16], '') 
                 AND ADO.[Service_Indicator] = DO.[Service_Indicator] 
                 AND ( 
                   ( 
                    ISNULL(ADO.[OptionBAFFCode16], '') IN ('1','2') AND 
                    ISNULL(DO.[OptionBAFFCode16], '') IN ('98', '99') 
      ) OR 
                   ( 
                    ADO.[SP_Life_Loss_of_Coverage_Date] IS NULL      AND 
                    DO.[SP_Life_Loss_of_Coverage_Date] IS NOT NULL 
                   ) 
                  ) 
  WHERE DO.[mapJobsID]    =  @intJobsID 
  AND  DO.[Service_Indicator] = 'PRT' 
  AND  DO.[ProductBAFFCode16] IS NOT NULL 
 
 
  -- SP_ADD 
  UPDATE DO 
  SET  [SP_ADD_Current_Volume]   =  ADO.[SP_ADD_Current_Volume], 
    [SP_ADD_Effective_Date]   =  ADO.[SP_ADD_Effective_Date], 
    [SP_ADD_Loss_of_Coverage_Date]  =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [EE_Termination_Date]   =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [ActionFlag]     = 'C' 
  FROM DataOutMaryKayC02UnumESO AS DO 
    INNER JOIN PersonCoverage50 AS PC     ON PC.[mapJobsID]  = DO.[mapJobsID] 
                 AND PC.[PersonsID]  = DO.[PersonsID] 
    INNER JOIN camProducts   AS PROD     ON PROD.[ProductsID] = PC.[ProductsID] 
                 AND PROD.[EmployerKey] = '10' 
    INNER JOIN camOptions  AS OPT     ON OPT.[ProductsID] = PC.[ProductsID] 
                 AND OPT.[OptionsID]  = PC.[OptionsID] 
    INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
                 AND ADO.[MapperID]  = DO.[MapperID] 
                 AND ADO.[ProductBAFFCode10] IS NOT NULL 
                 AND ISNULL(ADO.[ProductBAFFCode10], '') = ISNULL(DO.[ProductBAFFCode10], '') 
                 AND ADO.[Service_Indicator] = DO.[Service_Indicator] 
                 AND ( 
                   ( 
                    ISNULL(ADO.[OptionBAFFCode10], '') IN ('1','2') AND 
                    ISNULL(DO.[OptionBAFFCode10], '') IN ('98', '99') 
                   ) OR 
                   ( 
                    ADO.[SP_ADD_Loss_of_Coverage_Date] IS NULL      AND 
                    DO.[SP_ADD_Loss_of_Coverage_Date] IS NOT NULL 
                   ) 
                  ) 
  WHERE DO.[mapJobsID]    =  @intJobsID 
  AND  DO.[Service_Indicator] = 'PRT' 
  AND  DO.[ProductBAFFCode10] IS NOT NULL 
 
 
  -- CH_Life 
  UPDATE DO 
  SET  [CH_Life_Current_Volume]    =  ADO.[CH_Life_Current_Volume], 
    [CH_Life_Effective_Date]    =  ADO.[CH_Life_Effective_Date], 
    [CH_Life_Loss_of_Coverage_Date]  =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [EE_Termination_Date]    =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [ActionFlag]      = 'C' 
  FROM DataOutMaryKayC02UnumESO AS DO 
    INNER JOIN PersonCoverage50 AS PC     ON PC.[mapJobsID]  = DO.[mapJobsID] 
                 AND PC.[PersonsID]  = DO.[PersonsID] 
    INNER JOIN camProducts   AS PROD     ON PROD.[ProductsID] = PC.[ProductsID] 
                 AND PROD.[EmployerKey] = '18' 
    INNER JOIN camOptions  AS OPT     ON OPT.[ProductsID] = PC.[ProductsID] 
                 AND OPT.[OptionsID]  = PC.[OptionsID] 
    INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
                 AND ADO.[MapperID]  = DO.[MapperID] 
                 AND ADO.[ProductBAFFCode18] IS NOT NULL 
                 AND ISNULL(ADO.[ProductBAFFCode18], '') = ISNULL(DO.[ProductBAFFCode18], '') 
                 AND ADO.[Service_Indicator] = DO.[Service_Indicator] 
                 AND ( 
                   ( 
                    ISNULL(ADO.[OptionBAFFCode18], '') = '1' AND 
                    ISNULL(DO.[OptionBAFFCode18], '') IN ('98', '99') 
                   ) OR 
                   ( 
                    ADO.[CH_Life_Loss_of_Coverage_Date] IS NULL      AND 
                    DO.[CH_Life_Loss_of_Coverage_Date] IS NOT NULL 
                   ) 
                  ) 
  WHERE DO.[mapJobsID]    =  @intJobsID 
  AND  DO.[Service_Indicator] = 'PRT' 
  AND  DO.[ProductBAFFCode18] IS NOT NULL 
 
 
  -- CH_ADD 
  UPDATE DO 
  SET  [CH_ADD_Current_Volume]   =  ADO.[CH_ADD_Current_Volume], 
    [CH_ADD_Effective_Date]   =  ADO.[CH_ADD_Effective_Date], 
    [CH_ADD_Loss_of_Coverage_Date]  =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [EE_Termination_Date]   =  ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)), 
    [ActionFlag]     = 'C' 
  FROM DataOutMaryKayC02UnumESO AS DO 
    INNER JOIN PersonCoverage50 AS PC     ON PC.[mapJobsID]  = DO.[mapJobsID] 
                 AND PC.[PersonsID]  = DO.[PersonsID] 
    INNER JOIN camProducts   AS PROD     ON PROD.[ProductsID] = PC.[ProductsID] 
                 AND PROD.[EmployerKey] = '12' 
    INNER JOIN camOptions  AS OPT     ON OPT.[ProductsID] = PC.[ProductsID] 
                 AND OPT.[OptionsID]  = PC.[OptionsID] 
    INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
                 AND ADO.[MapperID]  = DO.[MapperID] 
                 AND ADO.[ProductBAFFCode12] IS NOT NULL 
                 AND ISNULL(ADO.[ProductBAFFCode12], '') = ISNULL(DO.[ProductBAFFCode12], '') 
                 AND ADO.[Service_Indicator] = DO.[Service_Indicator] 
                 AND ( 
                   ( 
                    ISNULL(ADO.[OptionBAFFCode12], '') = '1' AND 
                    ISNULL(DO.[OptionBAFFCode12], '') IN ('98', '99') 
                   ) OR 
                   ( 
                    ADO.[CH_ADD_Loss_of_Coverage_Date] IS NULL      AND 
                    DO.[CH_ADD_Loss_of_Coverage_Date] IS NOT NULL 
                   ) 
                  ) 
  WHERE DO.[mapJobsID]    =  @intJobsID 
  AND  DO.[Service_Indicator] = 'PRT' 
  AND  DO.[ProductBAFFCode12] IS NOT NULL 
 
 
  /********************************************************************************************** 
    Do not send term 
  **********************************************************************************************/ 
 
  /* 
  EXEC sp_br_DoNotSendTerm @intJobsID, 
         @vcTableName = 'DataOUTxxx', 
         @vcColumnName = 'Fieldxxx', 
         @intTimeOrDays = 0 
  */ 
 
  UPDATE DO 
  SET  [ErrorFlag] = 2 
  FROM DataOutMaryKayC02UnumESO AS DO 
    INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO 
     ON  ADO.[mapJobsID]  =  DO.[mapJobsID] 
     AND ADO.[MapperID]   =  DO.[MapperID] 
     AND ADO.[ErrorFlag]  IS NULL 
     AND ISNULL(ADO.[EE_Voluntary_Life_Loss_of_Coverage_Date], '') =  ISNULL(DO.[EE_Voluntary_Life_Loss_of_Coverage_Date], '') 
     AND ISNULL(ADO.[EE_Voluntary_ADD_Loss_of_Coverage_Date], '') =  ISNULL(DO.[EE_Voluntary_ADD_Loss_of_Coverage_Date], '') 
     AND ISNULL(ADO.[SP_Life_Loss_of_Coverage_Date], '')    =  ISNULL(DO.[SP_Life_Loss_of_Coverage_Date], '') 
     AND ISNULL(ADO.[SP_ADD_Loss_of_Coverage_Date], '')    =  ISNULL(DO.[SP_ADD_Loss_of_Coverage_Date], '') 
     AND ISNULL(ADO.[CH_Life_Loss_of_Coverage_Date], '')    =  ISNULL(DO.[CH_Life_Loss_of_Coverage_Date], '') 
     AND ISNULL(ADO.[CH_ADD_Loss_of_Coverage_Date], '')    =  ISNULL(DO.[CH_ADD_Loss_of_Coverage_Date], '') 
  WHERE DO.[mapJobsID]  =  @intJobsID 
  AND  DO.[ErrorFlag]  IS NULL 
 
 
  IF @@ERROR != 0 
  BEGIN 
   SET  @intError = 10 
   GOTO  ERRORHANDLER 
  END 
 
  SET @varLogMsg = 'Track Changes Logic' 
 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1 
 
 END 
 
 
/************************************************************************* 
 Date Formatting for Terms added back (if needed) 
*************************************************************************/ 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Termination_Date',      101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Loss_of_Coverage_Date', 101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Loss_of_Coverage_Date', 101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_LTC_Loss_of_Coverage_Date', 101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Loss_of_Coverage_Date',   101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_ADD_Loss_of_Coverage_Date',   101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Loss_of_Coverage_Date',   101 
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_ADD_Loss_of_Coverage_Date',   101 
 
EXEC sp_br_RoundToWholeNumber @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Current_Volume' 
EXEC sp_br_RoundToWholeNumber @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Current_Volume' 
EXEC sp_br_RoundToWholeNumber @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Current_Volume' 
EXEC sp_br_RoundToWholeNumber @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_ADD_Current_Volume' 
EXEC sp_br_RoundToWholeNumber @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Current_Volume' 
EXEC sp_br_RoundToWholeNumber @intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_ADD_Current_Volume' 
 
 
 
SET @varLogMsg = 'Term add-back Formatting' 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 10 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting' 
 
/********************************************************************************************** 
  Do not send data if the all of the products volume is 0 or null 
  We need to do it here so we can archive the previous information 
**********************************************************************************************/ 
UPDATE DO 
SET  [ErrorFlag] = 1 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND  DO.[ErrorFlag]  IS NULL 
AND 
  ( 
   ( 
    ISNULL(DO.[EE_Voluntary_Life_Current_Volume], '0') = '0' AND 
    ISNULL(DO.[EE_Voluntary_ADD_Current_Volume], '0') = '0'  AND 
    ISNULL(DO.[SP_Life_Current_Volume], '0') = '0'    AND 
    ISNULL(DO.[SP_ADD_Current_Volume], '0') = '0'    AND 
    ISNULL(DO.[CH_Life_Current_Volume], '0') = '0'    AND 
    ISNULL(DO.[CH_ADD_Current_Volume], '0') = '0' 
   ) OR 
   ( 
    [EE_Voluntary_Life_Loss_of_Coverage_Date] IS NULL AND 
    [EE_Voluntary_ADD_Loss_of_Coverage_Date] IS NULL AND 
    [SP_Life_Current_Volume]     IS NULL AND 
    [SP_ADD_Loss_of_Coverage_Date]    IS NULL AND 
    [CH_Life_Loss_of_Coverage_Date]    IS NULL AND 
    [CH_ADD_Loss_of_Coverage_Date]    IS NULL 
   ) 
  ) 
 
/********************************************************************************************** 
  Per TD #2839 
  If someone changes from Class 1, 2, 3, 4, 5 or 98 to Class 6 they should be excluded 
  from this file as that move will generate a term record that isn’t valid. 
  If someone changes from Class 6 to Class 1, 2, 3, 4, 5 or 98 they should be excluded 
  from this file as that move will generate a term record that isn’t valid. 
**********************************************************************************************/ 
/* 
UPDATE DO 
SET  [ErrorFlag] = 4 
FROM DataOutMaryKayC02UnumESO DO 
  INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
               AND ADO.[MapperID]  = DO.[MapperID] 
               AND ADO.[ClassBAFFCode] IN ('1','2','3','4','5','98') 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[ClassBAFFCode]  = '6' 
 
 
UPDATE DO 
SET  [ErrorFlag] = 5 
FROM DataOutMaryKayC02UnumESO DO 
  INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
               AND ADO.[MapperID]  = DO.[MapperID] 
               AND ADO.[ClassBAFFCode] = '6' 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[ClassBAFFCode]  IN ('1','2','3','4','5','98') 
*/ 
/********************************************************************************************** 
  Log the Changes if we are not running in Test Mode 
**********************************************************************************************/ 
EXEC sp_br_ArchiveDataOut @intEmployersID, 
       @intJobsID, 
       @intTestMode, 
       @intLogHistory = 1, 
       @intLogErrorsToArchive = 1 
 
 
/********************************************************************************************** 
 -- TD #2457 - moved coding from above ArchiveDataOut call to below to prevent 
  archival of data for formatting presentation purposes 
 
  If Event Indicator = "D" and EE has Prod 8 or 14 Plus Other Prods, Blank out EE fields 
  TD #2115 
**********************************************************************************************/ 
UPDATE DO 
SET DO.EE_Voluntary_Life_Current_Volume = Null, 
 DO.EE_Voluntary_Life_Effective_Date = Null, 
 DO.EE_Voluntary_Life_Loss_of_Coverage_Date = Null, 
 DO.EE_Voluntary_ADD_Current_Volume = Null, 
 DO.EE_Voluntary_ADD_Effective_Date = Null, 
 DO.EE_Voluntary_ADD_Loss_of_Coverage_Date = Null 
FROM DataOutMaryKayC02UnumESO DO 
WHERE DO.mapJobsid = @intJobsID 
AND DO.Event_Indicator = 'D' 
AND (DO.ProductBAFFCode10 = '10' OR DO.ProductBAFFCode12 = '12' OR DO.ProductBAFFCode16 = '16' OR DO.ProductBAFFCode18 = '18') 
AND 
( 
(DO.ProductBAFFCode8  = '8') OR 
(DO.ProductBAFFCode14 = '14') OR 
(DO.ProductBAFFCode9  = '9') OR 
(DO.ProductBAFFCode15 = '15') 
) 
AND  DO.[ErrorFlag]  IS NULL 
 
/********************************************************************************************** 
 -- TD #2457 - moved coding from above ArchiveDataOut call to below to prevent 
  archival of data for formatting presentation purposes 
 
  Do not send data if Event Indicator = "D" and EE has only Prod 8 or 14 (or 9 or 15) 
  TD #2115 
**********************************************************************************************/ 
UPDATE DO 
SET  [ErrorFlag] = 3 
FROM DataOutMaryKayC02UnumESO DO 
WHERE DO.mapJobsid = @intJobsID 
AND DO.Event_Indicator = 'D' 
AND (DO.ProductBAFFCode8 = '8' or DO.ProductBAFFCode14 = '14' or DO.ProductBAFFCode9 = '9' or DO.ProductBAFFCode15 = '15') 
AND 
( 
(DO.OptionBAFFCode10 is Null OR DO.OptionBAFFCode10 in ('98', '99')) AND 
(DO.OptionBAFFCode12 is Null OR DO.OptionBAFFCode12 in ('98', '99')) AND 
(DO.OptionBAFFCode16 is Null OR DO.OptionBAFFCode16 in ('98', '99')) AND 
(DO.OptionBAFFCode18 is Null OR DO.OptionBAFFCode18 in ('98', '99')) 
) 
AND  DO.[ErrorFlag]  IS NULL 
 
/********************************************************************************************** 
 -- TD #3819 - Error out eeEvents not = 22, 36, 37 
**********************************************************************************************/ 
UPDATE DO 
SET  [ErrorFlag] = 5 
FROM DataOutMaryKayC02UnumESO DO 
WHERE DO.mapJobsid = @intJobsID 
AND DO.Event_Indicator NOT IN ('D', 'T') 
AND DO.[ErrorFlag]  IS NULL 
 
/********************************************************************************************** 
  Do not send data for that product if the any of the product's volume is 0 or null 
**********************************************************************************************/ 
UPDATE DO 
SET  [EE_Voluntary_Life_Current_Volume] = NULL, 
  [EE_Voluntary_Life_Effective_Date] = NULL, 
  [EE_Voluntary_Life_Loss_of_Coverage_Date] = NULL 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND  ( 
   ISNULL(DO.[EE_Voluntary_Life_Current_Volume], '0') = '0' OR 
   [EE_Voluntary_Life_Loss_of_Coverage_Date] IS NULL 
  ) 
 
 
UPDATE DO 
SET  [EE_Voluntary_ADD_Current_Volume] = NULL, 
  [EE_Voluntary_ADD_Effective_Date] = NULL, 
  [EE_Voluntary_ADD_Loss_of_Coverage_Date] = NULL 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND 
  ( 
   ISNULL(DO.[EE_Voluntary_ADD_Current_Volume], '0') = '0'  OR 
   [EE_Voluntary_ADD_Loss_of_Coverage_Date] IS NULL 
  ) 
 
 
UPDATE DO 
SET  [SP_Life_Current_Volume] = NULL, 
  [SP_Life_Effective_Date] = NULL, 
  [SP_Life_Loss_of_Coverage_Date] = NULL 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND  ( 
   ISNULL(DO.[SP_Life_Current_Volume], '0') = '0' OR 
   [SP_Life_Loss_of_Coverage_Date] IS NULL 
  ) 
 
 
UPDATE DO 
SET  [SP_ADD_Current_Volume] = NULL, 
  [SP_ADD_Effective_Date] = NULL, 
  [SP_ADD_Loss_of_Coverage_Date] = NULL 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND 
  ( 
   ISNULL(DO.[SP_ADD_Current_Volume], '0') = '0' OR 
   [SP_ADD_Loss_of_Coverage_Date] IS NULL 
  ) 
 
 
UPDATE DO 
SET  [CH_Life_Current_Volume] = NULL, 
  [CH_Life_Effective_Date] = NULL, 
  [CH_Life_Loss_of_Coverage_Date] = NULL 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND 
  ( 
   ISNULL(DO.[CH_Life_Current_Volume], '0') = '0' OR 
   [CH_Life_Loss_of_Coverage_Date] IS NULL 
  ) 
 
 
UPDATE DO 
SET  [CH_ADD_Current_Volume] = NULL, 
  [CH_ADD_Effective_Date] = NULL, 
  [CH_ADD_Loss_of_Coverage_Date] = NULL 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND 
  ( 
   ISNULL(DO.[CH_ADD_Current_Volume], '0') = '0' OR 
   [CH_ADD_Loss_of_Coverage_Date] IS NULL 
  ) 

/**********************************************************************************************
Per TD #117440  - TAB
If someone has no Volume for any Products they should be excluded from file
**********************************************************************************************/
UPDATE DO 
SET  [ErrorFlag] = 1 
FROM DataOutMaryKayC02UnumESO AS DO 
WHERE DO.[mapJobsID]  =  @intJobsID 
AND  DO.[ErrorFlag]  IS NULL 
AND 
  ( 
   ( 
    ISNULL(DO.[EE_Voluntary_Life_Current_Volume], '0') = '0' AND 
    ISNULL(DO.[EE_Voluntary_ADD_Current_Volume], '0') = '0'  AND 
    ISNULL(DO.[SP_Life_Current_Volume], '0') = '0'    AND 
    ISNULL(DO.[SP_ADD_Current_Volume], '0') = '0'    AND 
    ISNULL(DO.[CH_Life_Current_Volume], '0') = '0'    AND 
    ISNULL(DO.[CH_ADD_Current_Volume], '0') = '0' 
   ) OR 
   ( 
    [EE_Voluntary_Life_Loss_of_Coverage_Date] IS NULL AND 
    [EE_Voluntary_ADD_Loss_of_Coverage_Date] IS NULL AND 
    [SP_Life_Current_Volume]     IS NULL AND 
    [SP_ADD_Loss_of_Coverage_Date]    IS NULL AND 
    [CH_Life_Loss_of_Coverage_Date]    IS NULL AND 
    [CH_ADD_Loss_of_Coverage_Date]    IS NULL 
   ) 
  ) 
/********************************************************************************************** 
  Per TD #2839 
  If someone changes from Class 1, 2, 3, 4, 5 or 98 to Class 6 they should be excluded 
  from this file as that move will generate a term record that isn’t valid. 
  If someone changes from Class 6 to Class 1, 2, 3, 4, 5 or 98 they should be excluded 
  from this file as that move will generate a term record that isn’t valid. 
**********************************************************************************************/ 
 
UPDATE DO 
SET  [ErrorFlag] = 4 
FROM DataOutMaryKayC02UnumESO DO 
  INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
     AND ADO.[MapperID]  = DO.[MapperID] 
               AND ADO.[ClassBAFFCode] IN ('1','2','3','4','5','98') 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[ClassBAFFCode]  = '6' 
 
 
UPDATE DO 
SET  [ErrorFlag] = 5 
FROM DataOutMaryKayC02UnumESO DO 
  INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO ON ADO.[mapJobsID]  = DO.[mapJobsID] 
               AND ADO.[MapperID]  = DO.[MapperID] 
               AND ADO.[ClassBAFFCode] = '6' 
WHERE DO.[mapJobsID]    =  @intJobsID 
AND  DO.[ClassBAFFCode]  IN ('1','2','3','4','5','98') 
 
/************************************************************************* 
HEADER / TRAILER 
*************************************************************************/ 
 
 
-- Send data in UPPER case 
EXEC sp_br_JobApplyFunctionToFields @intEmployersID, @intJobsID, 'UPPER' 
 
 
 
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
