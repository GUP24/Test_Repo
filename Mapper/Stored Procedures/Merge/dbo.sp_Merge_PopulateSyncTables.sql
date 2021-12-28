CREATE PROCEDURE stage.sp_Merge_PopulateSyncTables    
        (    
        @intEmployersID as int,     
        @intJobsID   as int,    
        @intLogLoadID as int    
        )    
    
    
AS    
    
    
/******************************************************************    
Purpose :   This stored procedure populate the Sync tables for the    
   demographic information.    
       
   Tables populated:    
   PersonsSync    
   PersonInfoValueSync    
   PersonOrgDateValueSync    
   PersonOrgValueSync    
   PersonSalaryValueSync    
       
QC#91134 PersonCoverageSync    
QC#91134 AppPersonCoverageSync    
QC#91134 PendingPersCoverageSync    
       
Inputs  :   @intEmployersID    
   @intJobsID    
      
Returns :   None    
    
Authors : Gopala        04/21/2009  TD #3458    
    
History: Jeremy        07/15/2010  QC#91134    
   Added Coverage tables    
*******************************************************************/    
    
DECLARE @intError  int    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
    
DECLARE @varErrorSPName  varchar(100)    
DECLARE @varLogMsg    varchar(200)    
    
DECLARE @varStoredProc   varchar(200)    
SET @varStoredProc = 'sp_Merge_PopulateSyncTables'    
    
/******************************************************************    
 Update CampusPersonsID into xxx50 tables    
******************************************************************/    
    
SET @varLogMsg = 'Update CampusPersonsID into xxx50 tables'    
    
EXEC sp_Merge_UpdateCampusPersonsID @intEmployersID, @intJobsID, @intLogLoadID    
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
    
/******************************************************************    
 Insert records into PersonsSync    
******************************************************************/    
    
SET @varLogMsg = 'exec PersonsSync'    
    
EXEC sp_Merge_PopulatePersonsSync @intEmployersID, @intJobsID, @intLogLoadID    
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
    
/******************************************************************    
 Insert records into PersonInfoValueSync    
******************************************************************/    
    
SET @varLogMsg = 'exec PersonInfoValueSync'    
    
EXEC sp_Merge_PopulatePersonInfoValueSync @intEmployersID, @intJobsID, @intLogLoadID    
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
    
/******************************************************************    
 Insert records into PersonOrgDateValueSync    
******************************************************************/    
    
SET @varLogMsg = 'exec PersonOrgDateValueSync'    
    
EXEC sp_Merge_PopulatePersonOrgDateValueSync @intEmployersID, @intJobsID, @intLogLoadID    
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
    
/******************************************************************    
 Insert records into PersonOrgValueSync    
******************************************************************/    
    
SET @varLogMsg = 'exec PersonOrgValueSync'    
    
EXEC sp_Merge_PopulatePersonOrgValueSync @intEmployersID, @intJobsID, @intLogLoadID    
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
    
/******************************************************************    
 Insert records into PersonSalaryValueSync    
******************************************************************/    
    
SET @varLogMsg = 'exec PersonSalaryValueSync'    
    
EXEC sp_Merge_PopulatePersonSalaryValueSync @intEmployersID, @intJobsID, @intLogLoadID    
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
    
/******************************************************************    
 Insert records into PersonCoverageSync - QC#91134    
******************************************************************/    
    
SET @varLogMsg = 'exec sp_Merge_PopulatePersonCoverageSync'    
    
EXEC sp_Merge_PopulatePersonCoverageSync @intEmployersID, @intJobsID, @intLogLoadID    
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
    
/******************************************************************    
 Insert records into AppPersonCoverageSync - QC#91134    
******************************************************************/    
    
SET @varLogMsg = 'exec sp_Merge_PopulateAppPersonCoverageSync'    
    
EXEC sp_Merge_PopulateAppPersonCoverageSync @intEmployersID, @intJobsID, @intLogLoadID    
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
    
/******************************************************************    
 Insert records into PendingPersCoverageSync - QC#91134    
******************************************************************/    
    
SET @varLogMsg = 'exec sp_Merge_PopulatePendingPersCoverageSync'    
    
EXEC sp_Merge_PopulatePendingPersCoverageSync @intEmployersID, @intJobsID, @intLogLoadID    
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
    
RETURN    
    
ERRORHANDLER:    
 --Get the SP Name    
SELECT @varSPName = OBJECT_NAME(@@PROCID)


    
 -- Store the Error Message in the var    
 SELECT @varMessage =     
  CASE @intError    
   WHEN 1 THEN 'Error There was a Problem populating PersonsSync'    
   END    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
 RAISERROR(@varMessage, 16, 1)    
    
 RETURN 

go
dba.stagetodbo
go
