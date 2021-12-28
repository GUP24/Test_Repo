CREATE PROCEDURE [STAGE].[sp_CustomTrackChange_Glazers_FML_ACA_May]  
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
Purpose : Custom Track Changing Logic                           
                                                                                          
Returns : None                                                                                          
                                                                                          
Authors : Larry Huse 5/25/16 - Initial creation - QC #205859      
                                                                            
Notes:                                                                                                                            
                                                                                          
*******************************************************************/                                                                                          
                                                                                          
                                                                                          
DECLARE @varStoredProc   varchar(200)                                                                                          
DECLARE @varLogMsg    varchar(500)                                                                                          
Declare @vcRegValue   varchar(255)                                         
                                      
DECLARE @runDate DATETIME             
declare @specialRunDate datetime                                                                                   
DECLARE @varSPName  varchar(200)                                                                                          
DECLARE @varMessage  varchar(200)                                                                                          
DECLARE @iRowCount INT                                                                               
/*                                                                                     
 DECLARE @intClientID  int                                                                   
 DECLARE @intJobID   int                        
 DECLARE @intJobRunLogID  int                                           
 DECLARE @intTestMode  int                                              
 DECLARE @intAuditMode  int                                                                                 
 DECLARE @intTrackChanges int                                                             
                                                                                          
 SET  @intClientID  = 22056                                                                                         
 SET  @intJobID    = 4486                                                                
 SET  @intJobRunLogID  = -1                                                                                          
 SET  @intTestMode   = 0                                                                                          
 SET  @intAuditMode  = 0                                                                   
 SET  @intTrackChanges = 1                                                                      
*/                                                    
                                                                               
                                                                                         
BEGIN TRY                                                                                    
      
SET @varStoredProc = object_name(@@procid)                                                                 
      
      
      
SET @varLogMsg = 'Set Run Date'        
        
EXEC sp_mapGetDBRegValue      @intClientID,        
                              @intJobID,        
                             'JobRunDate',        
                              @vcRegValue OUTPUT        
        
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)        
BEGIN        
 SET @runDate = GETDATE()        
END        
ELSE        
BEGIN        
 SET @runDate = CONVERT(datetime, @vcRegValue)        
END        
        
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @runDate, 120)        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
      
SET @varLogMsg = 'Set Special Run Date'        
        
EXEC sp_mapGetDBRegValue      @intClientID,        
                              @intJobID,        
                             'SpecialJobRunDate',        
                              @vcRegValue OUTPUT        
        
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)        
BEGIN        
 SET @specialRunDate = GETDATE()        
END        
ELSE        
BEGIN        
 SET @specialRunDate = CONVERT(datetime, @vcRegValue)        
END        
        
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @specialRunDate, 120)        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
      
      
      
IF (@intTrackChanges=1)                                                                                          
BEGIN              
      
 SET @varLogMsg = 'Set mapErrorCode = 95 if special run date = 12/31/2015 and leave period start dates are after that date'        
      
 update DataIOGenericFMLA      
 set mapErrorCode = '95'      
 where mapJobID = @intJobID      
 and convert(datetime,Field13) > @specialRunDate      
 and mapErrorCode is null      
 and @specialRunDate = '12/31/2015'      
        
 SET @iRowCount = @@ROWCOUNT                                                                                          
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                          
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                 
      
 SET @varLogMsg = 'Set mapErrorCode = 80 if special run date = 12/31/15 and leave period start dates are before 1/1/15'        
      
 update DataIOGenericFMLA      
 set mapErrorCode = '80'      
 where mapJobID = @intJobID      
 and convert(datetime,Field13) < '1/1/2015'      
 and mapErrorCode is null      
 and @specialRunDate = '12/31/2015'      
        
 SET @iRowCount = @@ROWCOUNT                                                                                          
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                          
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                     
      
      
 SET @varLogMsg = 'Set mapErrorCode = 90 if special run date = 4/30/16 and leave period start dates are after that date'        
      
 update DataIOGenericFMLA      
 set mapErrorCode = '90'      
 where mapJobID = @intJobID      
 and convert(datetime,Field13) > @specialRunDate      
 and mapErrorCode is null      
 and @specialRunDate = '4/30/2016'      
        
 SET @iRowCount = @@ROWCOUNT                                                                                          
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                          
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                 
      
 SET @varLogMsg = 'Set mapErrorCode = 85 if special run date = 4/30/16 and leave period start dates are before 1/1/16'        
      
 update DataIOGenericFMLA      
 set mapErrorCode = '85'      
 where mapJobID = @intJobID      
 and convert(datetime,Field13) < '1/1/2016'      
 and mapErrorCode is null      
 and @specialRunDate = '4/30/2016'      
        
 SET @iRowCount = @@ROWCOUNT                                                                                          
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                          
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                 
      
 --  Ray's Code to Generate May/June Reports  
 --***************************** May's File*********************************    
--SET @varLogMsg = 'Set mapErrorCode = 88 if special run date = 05/31/16 and leave period start dates are before 05/01/16'        
      
-- update DataIOGenericFMLA      
-- set mapErrorCode = '82'      
-- where mapJobID = @intJobID      
-- and convert(datetime,Field13) < '05/01/2016'      
-- and mapErrorCode is null      
-- and @specialRunDate = '05/31/2016'      
        
-- SET @iRowCount = @@ROWCOUNT                                                                                          
-- SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                          
-- EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                     
      
      
-- SET @varLogMsg = 'Set mapErrorCode = 92 if special run date = 05/31/16 and leave period start dates are after that date'        
      
-- update DataIOGenericFMLA      
-- set mapErrorCode = '92'      
-- where mapJobID = @intJobID      
-- and convert(datetime,Field13) > @specialRunDate      
-- and mapErrorCode is null      
-- and @specialRunDate = '05/31/2016'      
        
-- SET @iRowCount = @@ROWCOUNT                                                                                          
-- SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                          
-- EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
     
 --************************************************************************    
     
 --***************************** June's File*********************************    
--SET @varLogMsg = 'Set mapErrorCode = 88 if special run date = 06/30/16 and leave period start dates are before 06/01/16'        
      
-- update DataIOGenericFMLA      
-- set mapErrorCode = '82'      
-- where mapJobID = @intJobID      
-- and convert(datetime,Field13) < '06/01/2016'      
-- and mapErrorCode is null      
-- and @specialRunDate = '06/30/2016'      
        
-- SET @iRowCount = @@ROWCOUNT                                                                                          
-- SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                          
-- EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                     
      
      
-- SET @varLogMsg = 'Set mapErrorCode = 92 if special run date = 06/30/16 and leave period start dates are after that date'        
      
-- update DataIOGenericFMLA      
-- set mapErrorCode = '92'      
-- where mapJobID = @intJobID      
-- and convert(datetime,Field13) > @specialRunDate      
-- and mapErrorCode is null      
-- and @specialRunDate = '06/30/2016'      
        
-- SET @iRowCount = @@ROWCOUNT                                                                                          
-- SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                          
-- EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
     
 --************************************************************************      
             
 SET @varLogMsg = 'Set mapErrorCode = 99 for future leave period start dates'        
      
 update DataIOGenericFMLA      
 set mapErrorCode = '99'      
 where mapJobID = @intJobID      
 and convert(datetime,Field13) > @runDate      
 and mapErrorCode is null      
        
 SET @iRowCount = @@ROWCOUNT                              
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                          
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                 
                     
                                                        
END                  
      
      
IF(@intTestMode = 0)      
BEGIN      
      
 update jr      
 set [Value] = NULL      
 from mapJobsRegistry jr      
 where mapJobsID = @intJobID      
 and KeyValue = 'JobRunDate'      
      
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
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                              
                                                 
                                                                                          
   RAISERROR(@varMessage, 16, 1)                                                                         
                                                                 
 END CATCH;   

go
dba.stagetodbo
go
