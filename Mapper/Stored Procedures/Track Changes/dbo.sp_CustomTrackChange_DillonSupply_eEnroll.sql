                                         
CREATE PROCEDURE [stage].sp_CustomTrackChange_DillonSupply_eEnroll                                                
      (                                                  
       @intClientID    as int,                                                  
       @intJobID      as int,                                                  
       @intJobRunLogID  as int,                                                  
       @intTestMode    as int,                                                  
       @intAuditMode    as int,                                                  
       @intTrackChanges as int                                                  
      )                                                  
                                                  
                                                  
AS                                                
                                              
                                             
                                                  
/******************************************************************                                                  
Purpose :                                                  
.........................  (Job Id# 5192)                                        
                                                  
Returns : None                                                  
                                                  
Authors : Larry Huse 7/6/17 - QC #207493                           
                                                  
History:                                                  
                                                 
                                                  
Notes:                                                  
                                                  
*******************************************************************/                                                  
                                                  
                                                  
DECLARE @varStoredProc   varchar(200)                                                  
DECLARE @varLogMsg    varchar(500)                                                  
                                          
DECLARE @varSPName  varchar(200)                                                  
DECLARE @varMessage  varchar(200)                                                  
DECLARE @iRowCount INT                    
DECLARE @intPayrollCenterInfoSegmentID   INT                 
                                            
/*                                                  
 DECLARE @intClientID  int                                                  
 DECLARE @intJobID   int                                                  
 DECLARE @intJobRunLogID  int                                                  
 DECLARE @intTestMode  int                                                  
 DECLARE @intAuditMode  int                                                  
 DECLARE @intTrackChanges int                                                  
                                                  
 SET  @intClientID  = 2028                                                  
 SET  @intJobID    = 1889                                            
 SET  @intJobRunLogID  = -1                                                  
 SET  @intTestMode   = 0                                                  
 SET  @intAuditMode  = 0                                                  
 SET  @intTrackChanges = 1                                                  
*/                                                  
                                                  
BEGIN TRY                                                  
SET @varStoredProc = object_name(@@procid) 
                                                  
IF (@intTrackChanges=1)                                                  
BEGIN      
                               
/************************************************************************************************                                    
   Update PRIDiv Field and set it to the previous division for Change Records                   
************************************************************************************************/                                         
                                                 
SET @varLogMsg = 'Update PRIDiv Field and set it to the previous division for Change Records'                                                  
                                                     
UPDATE DataIO                      
 SET DataIO.PriDiv = Arc.Division                      
FROM                       
 DataIOeEnrollV2 DataIO                      
INNER JOIN                       
 ArchiveDataIOeEnroll Arc ON DataIO.MemberId = Arc.MemberId AND DataIO.mapJobID = Arc.mapJobID AND DataIO.Division <> Arc.Division                      
WHERE                       
 DataIO.mapActionCode = 'C'                      
AND                       
 DataIO.mapJobId=@intJobID                      
                      
                       
                                 
SET @iRowCount = @@ROWCOUNT                               
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                  
                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                     
                         
                    
                  
                     
                       
                      
END                              
                                                  
END TRY                                                  
                                                  
BEGIN CATCH                                                  
                                                  
            
                                          
   -- Store the Error Message in the var                                              
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                
                                                  
   --This will Raise the Error with the SP Name :: Error Message Set Above                                                  
   SET @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')                                                  
                                                  
   /*************************************************************************                                                  
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                                  
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                  
                                                  
                                                  
   RAISERROR(@varMessage, 16, 1)                                                  
                                                  
 END CATCH; 

go

DBA.stagetodbo
go
