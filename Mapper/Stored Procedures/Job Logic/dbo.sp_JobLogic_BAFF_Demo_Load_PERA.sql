CREATE PROCEDURE stage.sp_JobLogic_BAFF_Demo_Load_PERA  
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
Purpose :   This store procedure is use to load a standard BAFF Demograpic changes inbound data      
      
Inputs  :   EmployersID      
   JobID      
        
Returns :   None      
      
Authors : Hung Bui  06/04/2002      
      
History : Hung Bui  06/24/2002  Created        
   Thuy Bui  08/13/2004  Added edit check code so that we can load coverage information      
   Thuy Bui  03/08/2005  Added sp_ec_codecheck_EmployersLocationname_Prior_Conversion      
   Thuy Bui  03/17/2005  sp_update_MapperData is now calling out side of BASyncData50.DLL      
      
   Nathan Johnson 04/01/2005  Modified      
           Created new Interface SP based on template, added code to set the LOADate/LOAReturn date       
           per TD #3664.      
   Thuy Bui  04/13/2005  Per TD #3772:      
           If person comes in as 4 and is 4 in Campus, then the LOA should not be updated.      
   Thuy Bui  05/25/2005  QB #240 - Version 2005.06      
           Remove edit checks: sp_ec_IllogicalDateCondition_HireDate_RetireDate & PersonStatus_Retire_Active      
   R.Collins  08/24/2005  Removed TRUNC. and replaced with Delete from      
         
   R.Collins  07/17/2007  Converted to DP.NET      
         
   Bobby Viall  2012-11-09  Changed the two SP calls from sp_ec_codecheck_EmployersLocationname_Prior_Conversion      
           to sp_ec_codecheck_EmployersLocationname_Prior_Conversion_PERA      
          
         
Notes :        
      
Sample :      
      
 DECLARE @intEmployersID   int      
 DECLARE @intJobsID    int      
 DECLARE @intTestMode    int      
    DECLARE @intNextYearMode    int      
 DECLARE @intTrackChanges     int      
 DECLARE @intAuditMode    int      
 DECLARE @intLogLoadID    int      
       
      
 SET  @intEmployersID  = 68      
 SET  @intJobsID    = 619      
 SET  @intTestMode   = 1      
 SET  @intNextYearMode  = 0      
 SET  @intTrackChanges  = 1      
 SET  @intAuditMode   = 1      
 SET  @intLogLoadID   = -1      
      
exec [sp_JobLogic_BAFF_Demo_Load_PERA] @intEmployersID, @intJobsID, @intTestMode, @intNextYearMode,       
          @intTrackChanges, @intAuditMode, @intLogLoadID      
*******************************************************************/      
DECLARE @intError    int      
DECLARE @varMessage    varchar(255)      
DECLARE @varSPName    varchar(50)      
      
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
       
 SET  @intEmployersID  = 68      
 SET  @intJobsID    = 619      
 SET  @intTestMode   = 1      
 SET  @intNextYearMode  = 0      
 SET  @intTrackChanges  = 1      
 SET  @intAuditMode   = 1      
 SET  @intLogLoadID   = -1      
*/      
      
SET NOCOUNT ON      
      
SET @varStoredProc = 'sp_JobLogic_BAFF_Demo_Load_PERA'      
      
      
/*************************************************************************      
CONVERSION      
*************************************************************************/      
SET @varLogMsg = 'Conversions'      
      
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion_PERA @intEmployersID, @intJobsID, 'BAFFInEmployees',    'EmployersLocationName'      
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion_PERA @intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment',  'EmployersLocationName'      
      
      
EXEC sp_conversion_BAFF     @intEmployersID, @intJobsID, @intLogLoadID      
      
      
IF @@ERROR != 0       
 BEGIN      
  SET  @intError = 10      
  GOTO  ERRORHANDLER      
 END      
     
      
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg       
      
      
/*************************************************************************      
  Default new hire ClassDate to HireDate      
*************************************************************************/      
SET @varLogMsg = 'New hire ClassDate to HireDate Logic'      
      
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
        
  IF @@ERROR != 0       
   BEGIN      
    SET  @intError = 11      
    GOTO  ERRORHANDLER      
   END      
      
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default new hire ClassDate to HireDate', 1      
      
  --  Rehire      
  UPDATE E      
  SET  [ClassDate] = E.[HireDate]      
  FROM BAFFInEmployees AS E      
    INNER JOIN PersonsCampus AS P  ON P.[mapJobsID] = E.[mapJobsID]      
            AND P.[SSN]   = E.[SSN]      
            AND P.[eePersonStatusID] != 14      
            AND E.[PersonStatusID]  = '14'      
  WHERE E.[mapJobsID] = @intJobsID      
        
  IF @@ERROR != 0       
   BEGIN      
    SET  @intError = 12      
    GOTO  ERRORHANDLER      
   END      
      
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default rehire ClassDate to HireDate', 1      
         
 END      
       
      
      
IF @@ERROR != 0       
 BEGIN      
  SET  @intError = 10      
  GOTO  ERRORHANDLER      
 END      
       
      
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg       
      
      
      
/******************************************************************      
Per TD #3664:      
 - If a member's PersonStatusId changes from 14 (Active) to 4 (Inactive),      
   then populate the LOA date with the file send date.      
 - If a member's PersonStatusId change from 4 (Inactive) to 14 (Active),      
   then populate the LOA Return date with the file send date.      
*******************************************************************/      
UPDATE EM      
SET  [LeaveofAbsenceDate] = convert(varchar, getdate(), 101)      
FROM BAFFInEmployees AS EM      
  INNER JOIN PersonsCampus AS P ON  P.[mapJobsID]  =  EM.[mapJobsID]      
          AND P.[SSN]   =  EM.[SSN]      
          AND P.[eePersonStatusID] = 14      
WHERE EM.[mapJobsID] = @intJobsID      
AND  EM.[PersonStatusID] = 4      
AND  EM.[LeaveofAbsenceDate] IS NULL      
      
      
UPDATE EM      
SET  [LeaveofAbsenceDate]   =  P.[LeaveofAbsenceDate],      
  [LeaveofAbsenceReturnDate]  =  convert(varchar, getdate(), 101)      
FROM BAFFInEmployees AS EM      
  INNER JOIN PersonsCampus AS P ON  P.[mapJobsID]  =  EM.[mapJobsID]      
          AND P.[SSN]   =  EM.[SSN]      
          AND P.[eePersonStatusID] = 4      
WHERE EM.[mapJobsID] = @intJobsID      
AND  EM.[PersonStatusID] = 14      
AND  EM.[LeaveofAbsenceReturnDate] IS NULL      
      
      
/******************************************************************      
Per TD #3772:      
  If person comes in as 4 and is 4 in Campus, then the LOA should not be updated.      
*******************************************************************/      
UPDATE EM      
SET  [LeaveofAbsenceDate] = P.[LeaveofAbsenceDate]      
FROM BAFFInEmployees AS EM      
  INNER JOIN PersonsCampus AS P ON  P.[mapJobsID]  =  EM.[mapJobsID]                AND P.[SSN]   =  EM.[SSN]      
          AND P.[eePersonStatusID] = 4      
          AND ISNULL(P.[LeaveofAbsenceDate], '')  !=  ISNULL(EM.[LeaveofAbsenceDate], '')      
WHERE EM.[mapJobsID] = @intJobsID      
AND  EM.[PersonStatusID] = 4      
      
      
      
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
      
      
      
      
EXEC sp_ec_PERA_Death_Status    @intEmployersID, @intJobsID, 'BAFFInEmployees'      
      
/*************************************************************************      
  Remove edit checks: sp_ec_IllogicalDateCondition_HireDate_RetireDate       
  & PersonStatus_Retire_Active      
*************************************************************************/      
DECLARE @intmapErrorCodesID  int      
      
      
SELECT @intmapErrorCodesID  =  [mapErrorCodesID]      
FROM  mapErrorCodes      
WHERE  LOWER(rtrim(ltrim([StoredProcedure]))) = 'sp_ec_IllogicalDateCondition_HireDate_RetireDate'      
      
      
IF ISNULL(@intmapErrorCodesID, 0) > 0      
 BEGIN      
  UPDATE E      
  SET  [ErrorFlag] = NULL      
  FROM BAFFInEmployees AS E      
  WHERE E.[mapJobsID] = @intJobsID      
  AND  ISNULL(E.[ErrorFlag], 0) = @intmapErrorCodesID      
      
      
  DELETE        
  FROM mapErrors      
  WHERE  [mapJobsID]   =  @intJobsID      
  AND  [mapErrorCodesID] = @intmapErrorCodesID      
 END      
      
      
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
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0      
       
       
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 

go
dba.stagetodbo
go
