CREATE PROCEDURE stage.sp_JobLogic_TCS_EnergySolutions          
 (                                                  
  @intClientID    as int,                                                   
  @intJobID      as int,                                                
  @intSystemID  as int,                                                 
  @intLogLoadID    as int,                                                  
  @intTestMode    as int,                                                  
  @intAuditMode    as int                                                                               
 )                                                  
                                                
AS                                                
                                                
/******************************************************************                                                
Purpose : Update Trailer records into DataOutTables                                  
                                               
Inputs  :   ClientID                                                
   JobID                                                
   LoadLogID                                                
   TestMode                                                
   AuditMode                                                
   TrackChanges                                                
                                                  
Returns :   None                                                
                                                
Authors : Patrick Killalea   02/29/2012                                                
                                                
History : Jay Buckley 06/27/2012        
    update reporting group to ensure a lentght of 6        
       
    P Killalea 07/28/2014    
    Update Coverage record to default PEG group for LTD QC#181622         
                                              
Notes :   06/27/2012                                          
                                                
*******************************************************************/                                                
                                                
DECLARE @intError    int                                                
DECLARE @varMessage    varchar(255)                                                
DECLARE @varSPName    varchar(50)                                                
                                                
DECLARE @varStoredProc   varchar(200)                                                
DECLARE @varLogMsg    varchar(200)                                                
                                                
BEGIN TRY                                                                
SET @varStoredProc = 'sp_JobLogic_TCS_EnergySolutions'                                                                
                                                      
BEGIN                                  
                                                
SET NOCOUNT ON                                      
-- Update FMLA 2 record to ensure Reporting Group is a lenghth of 6        
SET @varLogMsg = 'Update FMLA2 Data'                                          
                                          
UPDATE DataOutTCSFMLA2                  
SET ReportingGroup = (SELECT RIGHT(('000000'+ReportingGroup),6))        
WHERE mapJobsID = @intJobID                                 
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg           
    
-- Update Coverage record to default PEG group for LTD       
SET @varLogMsg = 'Default PEG group for LTD'   --QC#181622       
                                          
UPDATE DataOutTCSCoverage                  
SET PolicyEligibilityGroupClass = '001'      
WHERE Product = '0038' AND mapJobsID = @intJobID                                 
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                                                           
                    
-- Update Trailer Count Data                                        
SET @varLogMsg = 'Update Trailer Count Data'                                          
  
--sp_help DataOutTCSTrailer                            
UPDATE DataOutTCSTrailer                  
SET TotalFMLA1DataRecords = (SELECT RIGHT('000000000'+CAST(COUNT(*)AS VARCHAR),9) FROM DataOutTCSFMLA1 WHERE mapJobsID = @intJobID),                  
 TotalFMLA2DataRecords = (SELECT RIGHT('000000000'+CAST(COUNT(*)AS VARCHAR),9) FROM DataOutTCSFMLA2 WHERE mapJobsID = @intJobID) ,  
 TotalCoverageRecords = (SELECT RIGHT('000000000'+CAST(COUNT(*)AS VARCHAR),9) FROM DataOutTCSCoverage WHERE mapJobsID = @intJobID),  
 TotalIndividualBasicDataRecords = (SELECT RIGHT('000000000'+CAST(COUNT(*)AS VARCHAR),9) FROM DataOutTCSDemo WHERE mapJobsID = @intJobID)                       
WHERE mapJobsID = @intJobID                                 
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                                                 
                                                
                                                
END                                                             
                                                                
                                                                
END TRY                                               
                                                   
 BEGIN CATCH                                                                
                                                                
                                                    
                             
      --Get the SP Name                                                                
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                                                                
                                                                
   -- Store the Error Message in the var                                                   
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                                
                                                                
   --This will Raise the Error with the SP Name :: Error Message Set Above                                                                
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                
                                                                
   /*************************************************************************                                                                
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                                                
   EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0                                                                
                                                                
                   
   RAISERROR(@varMessage, 16, 1)                                                                
                                                                
 END CATCH;   

go
dba.stagetodbo
go
