CREATE PROCEDURE stage.sp_TrackChanges_Huntington_Ingalls_L01_LTD_Extract    
        (      
          @intClientID   as int,       
          @intJobID    as int,   
          @intJobRunLogID  as int,      
          @intTestMode   as int,      
          @intAuditMode   as int,  
          @intTrackChanges  as int           
        )      
    
    
AS    
  
/******************************************************************    
Purpose : This Proc will perform post-track change logic to the   
   Huntington Ingalls L01  
    
Inputs  :   ClientID    
   JobID    
   LoadLogID    
   TestMode    
   AuditMode    
   Print SQL Only      
    
Returns :   None    
    
Authors : Jeremy Gannaway   02/24/2011  
    
History:     
    
Notes:     
  
Example: EXEC dbo.[sp_TrackChanges_Huntington_Ingalls_L01_LTD_Extract] @intClientID=20028,   
              @intJobID=1492,   
              @intJobRunLogID =-1,  
              @intTestMode=0,  
              @intAuditMode=0,  
              @intTrackChanges=1  
                
*******************************************************************/    
    
DECLARE @intError   int    
DECLARE @varMessage   varchar(2000)    
DECLARE @varSPName   varchar(100)    
DECLARE @varLogMsg   varchar(255)  
  
SET  @varSPName = 'sp_TrackChanges_Huntington_Ingalls_L01_LTD_Extract'    
  
IF(@intTrackChanges = 1)  
BEGIN  
  
/*************************************************************************  
 Set ErrorCodes for Closed Claims  
*************************************************************************/   
SET  @varLogMsg = 'Set ErrorCodes for Closed Claims'  
  
UPDATE D  
SET mapErrorCode = CASE  
 WHEN mapActionCode = 'A' THEN 99  
 WHEN mapActionCode IS NULL THEN 99   
 ELSE NULL  
END  
FROM DataIOGeneric D  
WHERE mapJobID = @intJobID  
 AND mapDirectionFlag = 0  
 AND mapRecordType = 'DT'   
 AND Field8 =  'CL'  
   
UPDATE D  
SET Field2 = STR((SELECT COUNT(*)  
      FROM DataIOGeneric  
      WHERE mapJobID = @intJobID  
     AND mapRecordType = 'DT'  
     AND mapErrorCode IS NULL  
     AND mapDirectionFlag = 0), 8)  
FROM DataIOGeneric D  
WHERE mapJobID = @intJobID  
 AND mapDirectionFlag = 0  
 AND mapRecordType = 'TR'   
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
END  
ELSE  
BEGIN  
 SET  @varLogMsg = 'Skipping since intTrackChanges=1'  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   
END  
  
/*************************************************************************  
 Set ErrorCodes for Marked Up In Error Claims  
*************************************************************************/   
SET  @varLogMsg = 'Set ErrorCodes for Marked Up In Error Claims'  
  
UPDATE D  
SET mapErrorCode = 99  
FROM DataIOGeneric D  
WHERE mapJobID = @intJobID  
 AND mapDirectionFlag = 0  
 AND mapRecordType = 'DT'  
 AND mapErrorCode IS NULL  
 AND Field9 = 'Marked Up In Error'  
   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
RETURN  
  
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
