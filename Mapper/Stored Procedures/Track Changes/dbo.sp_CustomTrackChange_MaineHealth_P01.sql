create procedure stage.sp_CustomTrackChange_MaineHealth_P01    
(    
 @intClientID  as int,    
 @intJobID   as int,    
 @intJobRunLogID  as int,    
 @intTestMode  as int,    
 @intAuditMode  as int,    
 @intTrackChanges as int    
)    
    
AS    
    
/******************************************************************    
Purpose :    
    
Returns : None    
    
Authors : Jeremy Gannaway  10/21/2013    
    
History :    
    
Notes :    
    
*******************************************************************/    
    
DECLARE @varStoredProc varchar(200)    
DECLARE @varLogMsg  varchar(500)    
DECLARE @vcRegValue  varchar(255)    
DECLARE @varSPName  varchar(200)    
DECLARE @varMessage  varchar(200)    
    
/*    
 DECLARE @intClientID  int    
 DECLARE @intJobID   int    
 DECLARE @intJobRunLogID int    
 DECLARE @intTestMode  int    
 DECLARE @intAuditMode  int    
 DECLARE @intTrackChanges int    
    
 SET  @intClientID  = 22057    
 SET  @intJobID   = 3157    
 SET  @intJobRunLogID = -1    
 SET  @intTestMode  = 0    
 SET  @intAuditMode  = 0    
 SET  @intTrackChanges = 1    
*/    
    
SET @varStoredProc = 'sp_CustomTrackChange_MaineHealth_P01'    
    
BEGIN TRY    
    
IF (@intTrackChanges=1)    
BEGIN    
 /*************************************************************************    
  Keep count of the number of times a closed claim has been on file    
  -If status changes from Open -> Closed set the Count (Field40) to 1    
  -Else If status changes from Closed -> Open reset the Count (Field40)    
  -Else increment the Count (Field40) by 1    
 *************************************************************************/     
 SET @varLogMsg = ' Keep count of the number of times a closed claim has been on file'    
     
 UPDATE D    
 SET Field40 =     
  CASE     
   --For status changes, set constants    
   WHEN D.mapActionCode = 'C'     
   THEN    
    CASE     
     WHEN AD.Field13 = 'Open' AND D.Field13 = 'Closed' THEN '1'    
     WHEN AD.Field13 = 'Closed' AND D.Field13 = 'Open' THEN NULL        
    END    
        
   --For non-changes    
   WHEN D.mapActionCode IS NULL AND D.Field13 = 'Closed'    
   THEN CONVERT(VARCHAR, CONVERT(INT, ISNULL( AD.Field40, '0')) + 1)    
  END    
 FROM DataIOGenericBAS D    
  INNER JOIN ArchiveDataIOGenericBAS AD    
   ON D.mapJobID = AD.mapJobID    
   AND D.KeyField1 = AD.KeyField1    
   AND D.KeyField2 = AD.KeyField2    
   AND D.KeyField3 = AD.KeyField3    
 WHERE D.mapJobId = @intJobID    
     
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
     
 /*************************************************************************    
  Error closed claims that have appeared more than 5 times - mapErrorCode 90     
 *************************************************************************/     
 SET @varLogMsg = 'Error closed claims that have appeared more than 15 times (21 days) - mapErrorCode 90'    
     
 UPDATE D    
 SET mapErrorCode = 90    
 FROM DataIOGenericBAS D    
 WHERE D.mapJobId = @intJobID    
  AND D.mapActionCode IS NULL    
  AND D.Field13 = 'Closed'    
  AND CONVERT(INT, D.Field40) > 15    
    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
     
 /*************************************************************************    
  Error out new records that are closed - mapErrorCode 91     
 *************************************************************************/     
 SET @varLogMsg = 'Error out new records that are closed - mapErrorCode 91'    
     
 UPDATE D    
 SET mapErrorCode = 91,    
  Field40 = '21'    
 FROM DataIOGenericBAS D    
 WHERE D.mapJobId = @intJobID    
  AND D.mapActionCode = 'N'     
  AND D.Field13 = 'Closed'    
    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
END    
    
END TRY    
BEGIN CATCH    
   --Get the SP Name    
   SELECT @varSPName = OBJECT_NAME(@@PROCID)    
    
   -- Store the Error Message in the var    
   SELECT @varMessage = ERROR_MESSAGE()    
    
   --This will Raise the Error with the SP Name :: Error Message Set Above    
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
    
   /*************************************************************************    
 Log Error and Conclude Job Logging to mapDataProcessorMonitor    
    *************************************************************************/    
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0    
    
   RAISERROR(@varMessage, 16, 1)    
END CATCH; 

go
dba.stagetodbo
go
