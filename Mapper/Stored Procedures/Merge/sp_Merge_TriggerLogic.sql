CREATE PROCEDURE stage.sp_Merge_TriggerLogic    
 (    
 @intEmployersID   as int,     
 @intJobsID     as int,    
 @intLoadLogID   as int,    
 @intCampusEmployersID as int,    
 @intEmailRequestID  as int,    
 @intCostProcID   as int    
 )    
    
AS    
    
    
/******************************************************************    
Purpose : This proc will call the procs that mimic the trigger logic for the Persons & PersonSalaryValue tables.     
    
Inputs  :   mapEmployersID    
   mapJobsID    
   mapFileLoadLogID    
   CampusEmployersID    
   max(EmailRequestID)    
   max(CostProcessingRecordID)    
      
Returns :   None    
    
Authors : Bobby Viall   Created: 04/21/2009    
    
History : Jeremy Gannaway Modified QC#91134 to include coverage table trigger logic      
    
Notes:  Created under BAEDI TD#3459    
    
Sample:    
    
DECLARE @intEmployersID   int    
DECLARE @intJobsID    int    
DECLARE @intLoadLogID   int    
DECLARE @intCampusEmployersID int    
DECLARE @intEmailRequestID  int    
DECLARE @intCostProcID   int    
    
SET  @intEmployersID   = xx    
SET  @intJobsID    = xx    
SET  @intLoadLogID    = xx    
SET  @intCampusEmployersID = xx    
SET  @intEmailRequestID  = xx    
SET  @intCostProcID   = xx    
    
EXEC  sp_Merge_TriggerLogic  @intEmployersID,     
        @intJobsID,    
        @intLoadLogID,    
        @intCampusEmployersID,    
        @intEmailRequestID,    
        @intCostProcID    
    
*******************************************************************/    
    
DECLARE @bError    bit    
DECLARE @varSPName   varchar(255)    
DECLARE @varMessage   varchar(255)    
DECLARE @varErrorLogMsg  varchar(255)    
    
/********************************************    
DECLARE @intEmployersID   int    
DECLARE @intJobsID    int    
DECLARE @intLoadLogID   int    
DECLARE @intCampusEmployersID int    
DECLARE @intEmailRequestID  int    
DECLARE @intCostProcID   int    
    
SET  @intEmployersID   = xx    
SET  @intJobsID    = xx    
SET  @intLoadLogID    = xx    
SET  @intCampusEmployersID = xx    
SET  @intEmailRequestID  = xx    
SET  @intCostProcID   = xx    
*********************************************/    
    
-- Persons Update Logic    
SET @varErrorLogMsg = 'Persons Update Logic'    
    
EXEC sp_Merge_Trigger_PersonsUpdate @intEmployersID, @intJobsID, @intLoadLogID, @intCampusEmployersID, @intCostProcID    
     
IF @@ERROR != 0     
 BEGIN    
  SET @bError = 1    
  GOTO ERRORHANDLER    
 END    
    
    
-- Persons Insert Logic    
SET @varErrorLogMsg = 'Persons Insert Logic'    
    
EXEC sp_Merge_Trigger_PersonsInsert @intEmployersID, @intJobsID, @intLoadLogID, @intCampusEmployersID, @intEmailRequestID    
     
IF @@ERROR != 0     
 BEGIN    
  SET @bError = 1    
  GOTO ERRORHANDLER    
 END    
    
    
-- PersonSalaryValue Update Logic    
SET @varErrorLogMsg = 'PersonSalaryValue Update Logic'    
    
EXEC sp_Merge_Trigger_PersonSalaryValueUpdate @intEmployersID, @intJobsID, @intLoadLogID, @intCampusEmployersID, @intCostProcID    
     
IF @@ERROR != 0     
 BEGIN    
  SET @bError = 1    
  GOTO ERRORHANDLER    
 END    
     
-- PersonInfoValue Insert Logic    
-- This is taken care of during data preparation    
/*    
SET @varErrorLogMsg = 'PersonInfoValue Insert Logic'    
    
EXEC sp_Merge_Trigger_PersonInfoValueInsert @intEmployersID, @intJobsID, @intLoadLogID, @intCampusEmployersID    
     
IF @@ERROR != 0     
 BEGIN    
  SET @bError = 1    
  GOTO ERRORHANDLER    
 END    
*/    
     
-- PersonCoverage Update Logic  QC#91134    
SET @varErrorLogMsg = 'PersonCoverage Update Logic'    
    
EXEC sp_Merge_Trigger_PersonCovUpdate @intEmployersID, @intJobsID    
     
IF @@ERROR != 0     
 BEGIN    
  SET @bError = 1    
  GOTO ERRORHANDLER    
 END    
    
-- PendingPersCoverage Update Logic  QC#91134    
SET @varErrorLogMsg = 'PendingPersCoverage Update Logic'    
    
EXEC sp_Merge_Trigger_PendingPersCovUpdate @intEmployersID, @intJobsID    
     
IF @@ERROR != 0     
 BEGIN    
  SET @bError = 1    
  GOTO ERRORHANDLER    
 END    
     
-- AppPersonCoverage Update Logic  QC#91134    
SET @varErrorLogMsg = 'AppPersonCoverage Update Logic'    
    
EXEC sp_Merge_Trigger_AppPersonCovUpdate  @intEmployersID, @intJobsID    
     
IF @@ERROR != 0     
 BEGIN    
  SET @bError = 1    
  GOTO ERRORHANDLER    
 END     
    
RETURN    
    
    
ERRORHANDLER:    
 -- Get the SP name
SELECT @varSPName = OBJECT_NAME(@@PROCID)


    
 -- Store the error message in the var    
 SELECT @varMessage = @varErrorLogMsg    
     
 -- This will raise the error with the SP Name :: error message set above    
 SET @varMessage = @varSPName + ' :: Error at ' + ISNULL(@varMessage,'')    
 PRINT (@varMessage)    
    
 RETURN (@bError)    


go
dba.stagetodbo
go
