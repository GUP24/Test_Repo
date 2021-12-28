CREATE PROCEDURE stage.sp_TCS_JobLogic_MAHLEBehr_T01                  
       (                    
        @intClientID    as int,                     
  @intJobID      as int,                  
  @intSystemID  as int,                  
  @intJobRunLogID  as int,                  
  @intTestMode    as int,                    
  @intAuditMode    as int,                    
  @intTrackChanges as int                    
       )                    
                    
AS                    
                                                                                                                                     
/******************************************************************                    
Purpose : Perform custom job logic for the MAHLEBehr T01                  
                    
Inputs  :                     
                  
Returns :   None                    
                    
Authors : Jay Buckley 11/16/2015   QC# 204714
                    
History:                    
                   
Notes:                    
                   
*******************************************************************/                    
                  
/*                  
 DECLARE @intClientID  int                  
 DECLARE @intJobID   int                  
 DECLARE @intSystemID  int                  
 DECLARE @intJobRunLogID  int                  
 DECLARE @intTestMode  int                  
 DECLARE @intAuditMode  int                  
 DECLARE @intTrackChanges int                  
                  
 SET  @intClientID  = 22034                
 SET  @intJobID    = 2992                
 SET  @intSystemID  = 1                  
 SET  @intJobRunLogID  = -1                  
 SET  @intTestMode   = 1                  
 SET  @intAuditMode  = 0                  
 SET  @intTrackChanges = 0                  
                   
 EXEC sp_TCS_JobLogic_MAHLEBehr_T01 @intClientID,                  
         @intJobID,                  
         @intSystemID,                  
         @intJobRunLogID,                  
         @intTestMode,                  
         @intAuditMode,                  
         @intTrackChanges                  
*/                  
                  
                    
DECLARE @intError   int                    
DECLARE @varMessage   varchar(2000)                    
DECLARE @varSPName   varchar(100)                    
DECLARE @varLogMsg   varchar(255)                  
                  
DECLARE @vcRegValue   varchar(255)                  
                  
SET  @varSPName = 'sp_TCS_JobLogic_MAHLEBehr_T01'                   
                  
/******************************************************************                    
  First error Out All of the Header Records
  Then restore earliest one
  and finalize the data within it
*******************************************************************/                     
SET @varLogMsg = 'Update Header Records'                     
                    
UPDATE H            
SET mapErrorCode = '99'            
FROM DataIOTCSHeader H            
WHERE mapClientID = @intClientID            
	and mapJobID = @intJobID            
  	and mapDirectionFlag = 0


UPDATE H            
SET mapErrorCode = NULL,
	ProcessDateTime = REPLACE((CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'),' ', '-')
FROM DataIOTCSHeader H            
WHERE H.mapClientID = @intClientID            
 	and H.mapJobID = @intJobID            
 	and H.mapDirectionFlag = 0
	and mapRecordID = (select min(mapRecordID) from DataIOTCSHeader     
 		WHERE mapClientID = @intClientID            
			AND mapJobID = @intJobID            
 			AND mapDirectionFlag = 0)    
                   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
IF @@ERROR != 0                       
 BEGIN      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END   
 
/******************************************************************                    
  Error Out All Trailer Records then restore earliest one
*******************************************************************/                     
SET @varLogMsg = 'Error Out One of the Trailer Records'                     
                 
UPDATE T                  
SET mapErrorCode = '99'                  
FROM DataIOTCSTrailer T                  
WHERE mapClientID = @intClientID              
 AND mapJobID = @intJobID            
 AND mapDirectionFlag = 0    

UPDATE T                  
SET mapErrorCode = NULL
FROM DataIOTCSTrailer T                  
WHERE T.mapClientID = @intClientID              
 AND T.mapJobID = @intJobID            
 AND T.mapDirectionFlag = 0     
  and mapRecordID =(select    
 min(mapRecordID) from DataIOTCSTrailer     
 WHERE mapClientID = @intClientID            
 AND mapJobID = @intJobID            
 AND mapDirectionFlag = 0)    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                 
                 
/******************************************************************                                                                      
  Update Trailer Counts                                                                      
*******************************************************************/                                                                       
SET @varLogMsg = 'Update Trailer Counts'                                                                       
                                                                      
EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                              
                                               
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
            
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                                                       
RETURN                                                                      
            
/******************************************************************                                                                      
  Error Handler                                                                      
*******************************************************************/                               
ERRORHANDLER:                    
  --Get the SP Name                  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


           
 -- Store the Error Message in the var                  
 SELECT @varMessage =                   
  CASE @intError                  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                  
   ELSE 'General Error at ' + Cast(@intError as varchar)                  
  END                  
                  
 --This will Raise the Error with the SP Name :: Error Message Set Above                  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                  
                   
 /*************************************************************************                  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                  
 *************************************************************************/                  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                
                   
 RAISERROR(@varMessage, 16, 1)                
                  
 RETURN

go
dba.stagetodbo
go
