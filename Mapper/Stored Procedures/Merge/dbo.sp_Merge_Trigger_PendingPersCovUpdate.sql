CREATE PROCEDURE stage.sp_Merge_Trigger_PendingPersCovUpdate    
(    
 @intEmployersID as int,     
 @intJobsID   as int    
)    
    
AS    
    
/*************************************************************************    
Purpose : This proc will mimic the Trg_PendingPersCov_Before_Update logic    
    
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
    
UPDATE PCS    
SET CoverageEndDate =     
 CASE    
  WHEN PCS.CoverageEndDate IS NOT NULL     
   AND PCS.CoverageEndDate < PCS.CoverageChangeDate THEN CoverageChangeDate    
  ELSE CoverageEndDate    
 END    
FROM PendingPersCoverageSync PCS    
 WHERE PCS.mapJobsID = @intJobsID       
  AND  PCS.mapEmployersID = @intEmployersID       
  AND  PCS.mapFileLoadLogID = @intLogLoadID       
  AND  PCS.ChangeFlag IN ('U')      
      
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
/*************************************************************************            
 Check TerminationAssignmentDate    
*************************************************************************/            
SET @varLogMsg = 'Check TerminationAssignmentDate'            
    
UPDATE PCS    
SET TerminationAssignmentDate =     
 CASE    
  WHEN PCS.CoverageEndDate IS NOT NULL     
   AND TerminationAssignmentDate IS NULL THEN CONVERT(SmallDateTime, GETDATE(), 101)    
  WHEN PCS.CoverageEndDate IS NULL     
   AND TerminationAssignmentDate IS NOT NULL THEN NULL    
  ELSE TerminationAssignmentDate    
 END    
FROM PendingPersCoverageSync PCS    
 WHERE PCS.mapJobsID = @intJobsID       
  AND  PCS.mapEmployersID = @intEmployersID       
  AND  PCS.mapFileLoadLogID = @intLogLoadID       
  AND  PCS.ChangeFlag IN ('U')      
      
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
    
/*************************************************************************            
 Check CoverageCostChangeDate    
*************************************************************************/            
SET @varLogMsg = 'Check CoverageCostChangeDate'            
    
UPDATE PCS    
SET CoverageCostChangeDate =     
 CASE    
  WHEN CONVERT(SmallDateTime, PCS.CoverageCostChangeDate, 101) <     
   CONVERT(SmallDateTime, PCS.CoverageChangeDate, 101)    
   OR PCS.CoverageCostChangeDate IS NULL THEN CoverageChangeDate      
  ELSE CoverageCostChangeDate    
 END    
FROM PendingPersCoverageSync PCS    
 WHERE PCS.mapJobsID = @intJobsID       
  AND  PCS.mapEmployersID = @intEmployersID       
  AND  PCS.mapFileLoadLogID = @intLogLoadID       
  AND  PCS.ChangeFlag IN ('U')      
      
UPDATE PCS    
SET CoverageCostChangeDate = CONVERT(varchar, PCS.CoverageCostChangeDate, 101)    
FROM PendingPersCoverageSync PCS    
 WHERE PCS.mapJobsID = @intJobsID       
  AND  PCS.mapEmployersID = @intEmployersID       
  AND  PCS.mapFileLoadLogID = @intLogLoadID       
  AND  PCS.ChangeFlag IN ('U')     
    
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
