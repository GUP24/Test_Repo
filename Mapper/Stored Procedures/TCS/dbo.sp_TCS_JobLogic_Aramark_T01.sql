CREATE PROCEDURE stage.sp_TCS_JobLogic_Aramark_T01          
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
Purpose : This Proc will run job-specific logic for the TCS file processor          
          
Inputs  :   EmployersID          
   JobID          
   LoadLogID          
   TestMode          
   AuditMode          
   TrackChanges          
            
Returns :   None          
          
Authors : Jeremy Gannaway   QC#94437  07/02/2010          
          
History:           
          
Notes:            
          
Sample:          
          
DECLARE @intEmployersID  int          
DECLARE @intJobsID   int          
DECLARE @intLogLoadID  int          
DECLARE @intTestMode  int          
DECLARE @intAuditMode  int          
DECLARE @intTrackChanges int          
          
SET  @intEmployersID  = 20002          
SET  @intJobsID    = 1401          
SET  @intLogLoadID   = -1          
SET  @intTestMode   = 1          
SET  @intAuditMode  = 0          
SET  @intTrackChanges = 0          
          
          
EXEC  [dbo].[sp_TCS_JobLogic_Aramark_T01]    @intEmployersID,           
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
          
 SET  @intEmployersID  = 20002          
 SET  @intJobsID    = 1401          
 SET  @intLogLoadID   = -1          
 SET  @intTestMode   = 1          
 SET  @intAuditMode  = 0          
 SET  @intTrackChanges = 0          
*/          
          
          
          
SET NOCOUNT ON          
          
SET @varStoredProc = 'sp_TCS_JobLogic_Aramark_T01'          
   
/*****************************************************************************          
 TCS Mapping - Choice defaults to '01' if Null or Blank          
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - Choice defaults to 01 if Null or Blank'        
        
UPDATE DOCovg        
SET DOCovg.[Choice] = CASE        
 WHEN DOCovg.[Choice] IS NULL THEN '01'     
 ELSE DOCovg.[Choice]   
 END        
FROM DataOutTCSCoverage DOCovg         
WHERE DOCovg.[mapEmployersID] = @intEmployersID        
 and DOCovg.[mapJobsID] = @intJobsID        
      
/*****************************************************************************          
 PEG Mapping - Policy 00116419          
******************************************************************************/           
SET @varLogMsg = 'PEG Mapping - Policy 00116419'          
          
UPDATE DOCovg            
SET  [PolicyEligibilityGroupClass] = CASE            
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '001' AND DOR8.[PayFrequency] = 01 THEN '002'            
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '001' AND DOR8.[PayFrequency] = 40 THEN '003'          
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '001' AND DOR8.[PayFrequency] = 41 THEN '004'          
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '001' AND DOR8.[PayFrequency] = 50 THEN '017'          
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '005' AND DOR8.[PayFrequency] = 01 THEN '006'   
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '005' AND DOR8.[PayFrequency] = 40 THEN '007'          
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '005' AND DOR8.[PayFrequency] = 41 THEN '008'          
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '009' AND DOR8.[PayFrequency] = 41 THEN '010'          
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '011' AND DOR8.[PayFrequency] = 41 THEN '012'
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '012' AND DOR8.[PayFrequency] = 41 THEN '012'         
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '013' AND DOR8.[PayFrequency] = 41 THEN '014'          
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '016' AND DOR8.[PayFrequency] = 01 THEN '018'          
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '016' AND DOR8.[PayFrequency] = 40 THEN '019'          
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '016' AND DOR8.[PayFrequency] = 41 THEN '020'          
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '021' AND DOR8.[PayFrequency] = 01 THEN '021'          
 WHEN DOCovg.[PolicyEligibilityGroupClass] = '022' AND DOR8.[PayFrequency] = 41 THEN '022'          
 ELSE '999'           
 END            
FROM DataOutTCSCoverage DOCovg            
INNER JOIN DataOutTCSDemo DODemo            
 ON DOCovg.[mapJobsID] = DODemo.[mapJobsID]            
 AND DOCovg.[EmployeeID] = DODemo.[EmployeeID]          
INNER JOIN DataOutTCSCustomReporting DOR8          
 ON DODemo.[EmployeeTaxpayerID] = DOR8.[SSN]          
WHERE DOCovg.[Policy] = '00116419'            
           
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR          
      
/*****************************************************************************          
 Remove NULL records        
******************************************************************************/           
SET @varLogMsg = 'Remove NULL Records'   

DELETE FROM DataOutTCSDemo
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSCoverage
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSDeduction
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA1
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA2
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )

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
