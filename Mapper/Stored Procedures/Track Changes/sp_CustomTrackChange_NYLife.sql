CREATE PROCEDURE [STAGE].[sp_CustomTrackChange_NYLife]                                              
      (                                              
       @intClientID    as int,                                              
       @intJobID      as int,                                              
       @intJobRunLogID  as int,                                              
       @intTestMode    as int,                                              
       @intAuditMode    as int,                                              
       @intTrackChanges as int                                              
      )                                              
                                              
                                              
AS                                            
                                          
--EXEC DBA.STAGETODBO                                              
                                              
/******************************************************************                                              
Purpose : Error out ZH and ZJ records from the NY Life Payroll file where they did not previously have a ZG or ZI record        
                                              
Returns : None                                              
                                              
Authors : Patrick Killalea 01/Feb/2013                                            
                                              
History:                                              
                                              
Notes:                           
                                           
                                              
*******************************************************************/                                              
                                              
                                              
DECLARE @varStoredProc   varchar(200)                                              
DECLARE @varLogMsg    varchar(500)                                              
DECLARE @vcRegValue    varchar(255)                                              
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
                                              
 SET  @intClientID  = 22034                                              
 SET  @intJobID    = 2815                                              
 SET  @intJobRunLogID  = -1                                              
 SET  @intTestMode   = 0                                              
 SET  @intAuditMode  = 0                                              
 SET  @intTrackChanges = 1                                              
*/                                              
                                   
                                             
BEGIN TRY                                              
SET @varStoredProc = 'sp_CustomTrackChange_NYLife'                                              
                                    
IF (@intTrackChanges=1)                                              
BEGIN                                   
                                                             
/******************************************************************                                
  Error ZH Records which were not previously in the archive with a ZG                                                                                          
*******************************************************************/                                                                                      
SET @varLogMsg = 'Error ZH Records which were not previously sent with a ZG'                    
                                  
UPDATE DataIOGenericFMLA         
SET mapErrorCode = CASE WHEN (ARC.mapRecordID IS NULL) THEN 22  END    
FROM DataIOGenericFMLA DI       
LEFT JOIN  (SELECT mapRecordID,KeyField1,KeyField2 FROM DataIOGenericFMLA WHERE mapJobID=@intJobID) ARC   
ON DI.KeyField1=ARC.KeyField1 AND ARC.KeyField2='ZG'
WHERE     
DI.mapJobID = @intJobID        
AND DI.Keyfield2 = 'ZH'        
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
  
/******************************************************************                                
  Error ZJ Records which were not previously in the archive with a ZI                                                                                          
*******************************************************************/                                                                                      
SET @varLogMsg = 'Error ZJ Records which were not previously in the archive with a ZI'   
        
UPDATE DataIOGenericFMLA         
SET mapErrorCode = CASE WHEN (ARC.mapRecordID IS NULL) THEN 22  END    
FROM DataIOGenericFMLA DI       
LEFT JOIN  (SELECT mapRecordID,KeyField1,KeyField2 FROM DataIOGenericFMLA WHERE mapJobID=@intJobID) ARC   
ON DI.KeyField1=ARC.KeyField1 AND ARC.KeyField2='ZI'
WHERE     
DI.mapJobID = @intJobID        
AND DI.Keyfield2 = 'ZJ'                    
                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                               
  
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
