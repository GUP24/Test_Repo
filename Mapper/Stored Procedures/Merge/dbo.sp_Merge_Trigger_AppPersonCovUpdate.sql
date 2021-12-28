CREATE PROCEDURE stage.sp_Merge_Trigger_AppPersonCovUpdate    
(    
 @intEmployersID as int,     
 @intJobsID   as int    
)    
    
AS    
    
/*************************************************************************    
Purpose : This proc will mimic the Trg_AppPersCov_Before_Update logic    
    
Inputs  :   mapEmployersID    
   mapJobsID    
      
Returns :   None    
    
Authors : Jeremy Gannaway  07/26/2009    
    
History :     
    
Notes : Created under QC#91134, more logic may need to be added for future    
   jobs as only the logic that was needed for QC#91134 is implemented here    
    
Sample :    
    
DECLARE @intEmployersID int    
DECLARE @intJobsID  int    
    
SET @intEmployersID = 131    
SET @intJobsID  = 1400    
    
EXEC  sp_Merge_Trigger_PendingPersCovUpdate  @intEmployersID, @intJobsID              
    
*************************************************************************/    
    
DECLARE @intError    int      
DECLARE @varMessage    varchar(255)      
DECLARE @varSPName    varchar(50)      
    
DECLARE @varStoredProc   varchar(200)      
DECLARE @varLogMsg    varchar(200)      
DECLARE @intLogLoadID   int      
      
SET NOCOUNT ON      
      
SET @varStoredProc = 'sp_Merge_Trigger_PendingPersCovUpdate'      
      
/*************************************************************************      
 Get current Load Log ID for this job      
*************************************************************************/      
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Get Load Log ID', 1      
    
/*************************************************************************            
 Check CoverageEndDate      
*************************************************************************/            
SET @varLogMsg = 'Check CoverageEndDate'            
    
UPDATE APCS    
SET CoverageEndDate =     
 CASE    
  WHEN APCS.CoverageEndDate IS NOT NULL     
   AND APCS.CoverageEndDate < APCS.CoverageChangeDate THEN CoverageChangeDate    
  ELSE CoverageEndDate    
 END    
FROM AppPersonCoverageSync APCS    
 WHERE APCS.mapJobsID = @intJobsID       
  AND  APCS.mapEmployersID = @intEmployersID       
  AND  APCS.mapFileLoadLogID = @intLogLoadID       
  AND  APCS.ChangeFlag IN ('U')      
      
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
/*************************************************************************            
 Check TerminationAssignmentDate    
*************************************************************************/            
SET @varLogMsg = 'Check TerminationAssignmentDate'            
    
UPDATE APCS    
SET TerminationAssignmentDate =     
 CASE    
  WHEN APCS.CoverageEndDate IS NOT NULL     
   AND TerminationAssignmentDate IS NULL THEN CONVERT(SmallDateTime, GETDATE(), 101)    
  WHEN APCS.CoverageEndDate IS NULL     
   AND TerminationAssignmentDate IS NOT NULL THEN NULL    
  ELSE TerminationAssignmentDate    
 END    
FROM AppPersonCoverageSync APCS    
 WHERE APCS.mapJobsID = @intJobsID       
  AND  APCS.mapEmployersID = @intEmployersID       
  AND  APCS.mapFileLoadLogID = @intLogLoadID       
  AND  APCS.ChangeFlag IN ('U')      
      
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
/*************************************************************************            
 Check CoverageCostChangeDate    
*************************************************************************/            
SET @varLogMsg = 'Check CoverageCostChangeDate'            
    
UPDATE APCS    
SET CoverageCostChangeDate =     
 CASE    
  WHEN CONVERT(SmallDateTime, APCS.CoverageCostChangeDate, 101) <     
   CONVERT(SmallDateTime, APCS.CoverageChangeDate, 101)    
   OR APCS.CoverageCostChangeDate IS NULL THEN CoverageChangeDate      
  ELSE CoverageCostChangeDate    
 END    
FROM AppPersonCoverageSync APCS    
 WHERE APCS.mapJobsID = @intJobsID       
  AND  APCS.mapEmployersID = @intEmployersID       
  AND  APCS.mapFileLoadLogID = @intLogLoadID       
  AND  APCS.ChangeFlag IN ('U')      
      
UPDATE APCS    
SET CoverageCostChangeDate = CONVERT(varchar, APCS.CoverageCostChangeDate, 101)    
FROM AppPersonCoverageSync APCS    
 WHERE APCS.mapJobsID = @intJobsID       
  AND  APCS.mapEmployersID = @intEmployersID       
  AND  APCS.mapFileLoadLogID = @intLogLoadID       
  AND  APCS.ChangeFlag IN ('U')     
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
RETURN    
    
ERRORHANDLER:          
 --Get the SP Name            
SELECT @varSPName = OBJECT_NAME(@@PROCID)


            
 -- Store the Error Message in the var            
 SELECT @varMessage =             
  CASE @intError            
   WHEN 1 THEN 'Error at ' + @varLogMsg            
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
