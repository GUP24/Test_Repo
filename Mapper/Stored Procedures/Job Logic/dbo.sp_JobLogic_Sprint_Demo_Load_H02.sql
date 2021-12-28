CREATE PROCEDURE [STAGE].[sp_JobLogic_Sprint_Demo_Load_H02]   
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
Purpose : This Proc will perform standard Inbound Interface logic for BAFF Demo files to Campus  
  
Inputs  :   EmployersID  
   JobID  
   TestMode  
   NextYearMode  
   TrackChanges  
   AuditMode  
   mapFileLoadLogID  
    
Returns :   None  
  
Authors : Thuy Bui    05/25/2006  
  
History: Anthony     06/10/2010 Modified QC #92402   
         Updated Field 26 of the Interface - Hire Date 
         
         Jeremy		08/06/2010 Modified QC#95939
         Added formatting of new field - HomePhone 
         
         Jeremy		06/27/2011 Modified
		 Modified formatting of HomePhone field
     
Notes:    
  
Sample:  
  
 DECLARE @intEmployersID   int  
 DECLARE @intJobsID    int  
 DECLARE @intTestMode    int  
    DECLARE @intNextYearMode    int  
 DECLARE @intTrackChanges     int  
 DECLARE @intAuditMode    int  
 DECLARE @intLogLoadID    int  
   
  
 SET  @intEmployersID  = 42  
 SET  @intJobsID    = 906  
 SET  @intTestMode   = 1  
 SET  @intNextYearMode  = 0  
 SET  @intTrackChanges  = 1  
 SET  @intAuditMode   = 1  
 SET  @intLogLoadID   = -1  
  
exec [sp_JobLogic_Sprint_Demo_Load_H02] @intEmployersID,   
          @intJobsID,   
          @intTestMode,   
          @intNextYearMode,   
          @intTrackChanges,   
          @intAuditMode,   
          @intLogLoadID  
*******************************************************************/  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
DECLARE @varSPName    varchar(50)  
  
DECLARE @varStaticErrorFileName varchar(255)  
DECLARE @vcDefaultNHClassDateToHireDate varchar(255)  
  
DECLARE @dteMaxDate    smalldatetime  
  
DECLARE @varStoredProc   varchar(200)  
DECLARE @varLogMsg    varchar(200)  
  
  
/*  
 DECLARE @intEmployersID   int  
 DECLARE @intJobsID    int  
 DECLARE @intTestMode    int  
    DECLARE @intNextYearMode    int  
 DECLARE @intTrackChanges     int  
 DECLARE @intAuditMode    int  
 DECLARE @intLogLoadID    int  
   
 SET  @intEmployersID  = 42  
 SET  @intJobsID    = 906  
 SET  @intTestMode   = 1  
 SET  @intNextYearMode  = 0  
 SET  @intTrackChanges  = 1  
 SET  @intAuditMode   = 1  
 SET  @intLogLoadID   = -1  
*/  
  
SET NOCOUNT ON  
  
SET @varStoredProc = 'sp_JobLogic_Sprint_Demo_Load_H02'  
  
  
/*************************************************************************  
CLIENT SPECIFIC TABLES  
Move the information from CLIENT SPECIFIC TABLES to BAFF TABLES  
*************************************************************************/  
SET @varLogMsg = 'sp_br_DynamicMapping'  
  
EXEC sp_br_DynamicMapping   @intEmployersID, @intJobsID, @intLogLoadID, 1  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
  
/*************************************************************************  
  Customized CONVERSION  
*************************************************************************/  
SET @varLogMsg = 'Customized Conversions'  
  
-- SSN  
UPDATE DI  
SET  [SSN] = LEFT(DI.[SSN], 3) + '-' + SUBSTRING(DI.[SSN], 4, 2) + '-' + RIGHT(DI.[SSN], 4)  
FROM BAFFInEmployees AS DI  
WHERE DI.[mapJobsID] = @intJobsID  
AND  LEN(LTRIM(RTRIM(DI.[SSN]))) = 9  
  
  
-- Zip  
UPDATE DI  
SET  [Zip] = LEFT(DI.[Zip], 5)  
FROM BAFFInEmployees AS DI  
WHERE DI.[mapJobsID] = @intJobsID  
AND  LEN(LTRIM(RTRIM(DI.[Zip]))) > 5  
  
  
-- ZipExt  
UPDATE DI  
SET  [ZipExt] =   
   CASE  
    WHEN LEN(LTRIM(RTRIM(DI.[ZipExt]))) >= 9 THEN RIGHT(DI.[ZipExt], 4)  
    ELSE NULL  
   END  
FROM BAFFInEmployees AS DI  
WHERE DI.[mapJobsID] = @intJobsID  
  
  
-- HireDate   -- Removed Per QC# - 92402 (TAB)  
--UPDATE DI  
--SET  [HireDate] = CONVERT(varchar, PC.[HireDate], 101)  
--FROM BAFFInEmployees AS DI  
--  INNER JOIN PersonsCampus AS PC ON PC.[mapJobsID] = DI.[mapJobsID]  
--          AND PC.[SSN]  = DI.[SSN]  
--WHERE DI.[mapJobsID] = @intJobsID  
  
  
-- ClassDate  
UPDATE DI  
SET  [ClassDate] =   
   CASE  
    WHEN PC.[eeClassID] != DI.[ClassID] THEN CONVERT(  
                 varchar,  
                 [dbo].[mapMaxDate] (  
                      CAST(PC.[HireDate] AS datetime),  
                      GETDATE()  
                      ),  
                 101  
                 )  
    ELSE CONVERT(varchar, PC.[HireDate], 101)  
   END  
FROM BAFFInEmployees AS DI  
  INNER JOIN PersonsCampus AS PC ON PC.[mapJobsID] = DI.[mapJobsID]  
          AND PC.[SSN]  = DI.[SSN]  
WHERE DI.[mapJobsID] = @intJobsID  
  
  
-- AddressChangeDate  
UPDATE DI  
SET  [AddressChangeDate] =   
   CASE  
    WHEN PC.[Zip] != DI.[Zip] THEN CONVERT(  
               varchar,  
               [dbo].[mapMaxDate] (  
                    CAST(PC.[HireDate] AS datetime),  
                    GETDATE()  
                    ),  
               101  
               )  
    ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)  
   END  
FROM BAFFInEmployees AS DI  
  INNER JOIN PersonsCampus AS PC ON PC.[mapJobsID] = DI.[mapJobsID]  
          AND PC.[SSN]  = DI.[SSN]  
WHERE DI.[mapJobsID] = @intJobsID  
  
  
-- LocationChangeDate  
UPDATE DI  
SET  [AddressChangeDate] =   
   CASE  
    WHEN PC.[EmployersLocationID] != DI.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)  
    ELSE PC.[LocationChangeDate]  
   END  
FROM BAFFInEmployees AS DI  
  INNER JOIN PersonsCampus AS PC ON PC.[mapJobsID] = DI.[mapJobsID]  
          AND PC.[SSN]  = DI.[SSN]  
WHERE DI.[mapJobsID] = @intJobsID  

-- HomePhone QC#95939
UPDATE DI  
SET  [HomePhone] = LEFT(DI.[HomePhone], 3) + '-' + SUBSTRING(DI.[HomePhone], 4, 3) + '-' + RIGHT(DI.[HomePhone], 4)  
FROM BAFFInEmployees AS DI  
WHERE DI.[mapJobsID] = @intJobsID  
	AND DI.[HomePhone] LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'   
  
SET @varLogMsg = 'sp_br_ChangeDateFormat'  
  
UPDATE E  
SET  [DateOfBirth] = LEFT(E.[DateOfBirth], 2) + '/' + SUBSTRING(E.[DateOfBirth], 3, 2) + '/' + RIGHT(E.[DateOfBirth], 4)  
FROM BAFFInEmployees AS E  
WHERE E.[mapJobsID] = @intJobsID  
AND  LEN(LTRIM(RTRIM(E.[DateOfBirth]))) = 8  
  
  
UPDATE E  
SET  [HireDate] = LEFT(E.[HireDate], 2) + '/' + SUBSTRING(E.[HireDate], 3, 2) + '/' + RIGHT(E.[HireDate], 4)  
FROM BAFFInEmployees AS E  
WHERE E.[mapJobsID] = @intJobsID  
AND  LEN(LTRIM(RTRIM(E.[HireDate]))) = 8  
  
  
UPDATE E  
SET  [AdjustedHireDate] = LEFT(E.[AdjustedHireDate], 2) + '/' + SUBSTRING(E.[AdjustedHireDate], 3, 2) + '/' + RIGHT(E.[AdjustedHireDate], 4)  
FROM BAFFInEmployees AS E  
WHERE E.[mapJobsID] = @intJobsID  
AND  LEN(LTRIM(RTRIM(E.[AdjustedHireDate]))) = 8  
  
  
UPDATE E  
SET  [ClassDate] = LEFT(E.[ClassDate], 2) + '/' + SUBSTRING(E.[ClassDate], 3, 2) + '/' + RIGHT(E.[ClassDate], 4)  
FROM BAFFInEmployees AS E  
WHERE E.[mapJobsID] = @intJobsID  
AND  LEN(LTRIM(RTRIM(E.[ClassDate]))) = 8  
  
  
UPDATE E  
SET  [AddressChangeDate] = LEFT(E.[AddressChangeDate], 2) + '/' + SUBSTRING(E.[AddressChangeDate], 3, 2) + '/' + RIGHT(E.[AddressChangeDate], 4)  
FROM BAFFInEmployees AS E  
WHERE E.[mapJobsID] = @intJobsID  
AND  LEN(LTRIM(RTRIM(E.[AddressChangeDate]))) = 8  
  
  
UPDATE E  
SET  [LocationChangeDate] = LEFT(E.[LocationChangeDate], 2) + '/' + SUBSTRING(E.[LocationChangeDate], 3, 2) + '/' + RIGHT(E.[LocationChangeDate], 4)  
FROM BAFFInEmployees AS E  
WHERE E.[mapJobsID] = @intJobsID  
AND  LEN(LTRIM(RTRIM(E.[LocationChangeDate]))) = 8  
  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
   
  
/*************************************************************************  
Copy Data From BAFFIn Tables To Error Tables  
*************************************************************************/  
SET @varLogMsg = 'sp_copy_BAFFIn40_Tables'  
  
  
EXEC sp_copy_BAFFIn40_Tables  @intEmployersID, @intJobsID  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
  
/*************************************************************************  
CONVERSION  
*************************************************************************/  
SET @varLogMsg = 'sp_ec_codecheck_EmployersLocationname_Prior_Conversion'  
  
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion @intEmployersID, @intJobsID, 'BAFFInEmployees',    'EmployersLocationName'  
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion @intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment',  'EmployersLocationName'  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
  
EXEC sp_conversion_BAFF     @intEmployersID, @intJobsID, @intLogLoadID  
  
SET @varLogMsg = 'Conversions'  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
   
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg   
  
  
/*************************************************************************  
  Default new hire ClassDate to HireDate  
*************************************************************************/  
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DefaultNHClassDateToHireDate', @vcDefaultNHClassDateToHireDate OUTPUT  
  
IF  ISNULL(@vcDefaultNHClassDateToHireDate, '0') = '1'  
 BEGIN  
  -- New Hire  
  UPDATE E  
  SET  [ClassDate] = E.[HireDate]  
  FROM BAFFInEmployees AS E  
    LEFT JOIN PersonsCampus AS P  ON P.[mapJobsID] = E.[mapJobsID]  
            AND P.[SSN]   = E.[SSN]  
  WHERE E.[mapJobsID] = @intJobsID  
  AND  P.[SSN] IS Null  
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default new hire ClassDate to HireDate', 1, -1, @@ERROR  
  
  --  Rehire  
  UPDATE E  
  SET  [ClassDate] = E.[HireDate]  
  FROM BAFFInEmployees AS E  
    INNER JOIN PersonsCampus AS P  ON P.[mapJobsID] = E.[mapJobsID]  
            AND P.[SSN]   = E.[SSN]  
            AND P.[eePersonStatusID] != 14  
            AND E.[PersonStatusID]  = '14'  
  WHERE E.[mapJobsID] = @intJobsID  
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default rehire ClassDate to HireDate', 1, -1, @@ERROR  
     
 END  
   
SET @varLogMsg = 'New hire ClassDate to HireDate Logic'  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
   
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg   
  
  
/*************************************************************************  
EDIT CHECKS  
*************************************************************************/  
SET @varLogMsg = 'Edit Check BAFF'  
  
EXEC sp_EditCheck_BAFF      @intEmployersID, @intJobsID  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
   
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg   

/*************************************************************************  
BUSINESS RULES  
*************************************************************************/  
SET @varLogMsg = 'Business Rule Edit checks'  
  
SET @dteMaxDate = GETDATE()  
  
EXEC sp_ec_CoverageLevelCheck    @intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate  
EXEC sp_ec_ValidCoverageLevelCheck   @intEmployersID, @intJobsID  
EXEC sp_ec_ZeroCoverageLevelCheck   @intEmployersID, @intJobsID  
  
-- Clean out the table first  
-- TRUNCATE TABLE DataOrphanRecord  
DELETE  
FROM DataOrphanRecord  
WHERE [mapJobsID] = @intJobsID  
   
   
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Clear DataOrphanRecord Table',1   
  
EXEC sp_ec_DC_no_DP       @intEmployersID, @intJobsID, 'BAFFInDependents',   'BAFFInDependentCoverage', 'DependentsID'  
EXEC sp_ec_DC_no_EC       @intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage',  'ProductsID',     'OptionsID',  'SSN',    'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'  
EXEC sp_ec_DP_no_EM       @intEmployersID, @intJobsID, 'BAFFInEmployees',   'BAFFInDependents',   'SSN',    'EmployeeSSN'  
EXEC sp_ec_EC_no_EM       @intEmployersID, @intJobsID, 'BAFFInEmployees',   'BAFFInEmployeeCoverage',  'SSN'  
  
EXEC sp_br_TaxFlag        @intEmployersID, @intJobsID  
  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
   
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg   
  
  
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
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN