CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_Standard  
        (  
        @intClientID   as int,   
        @intJobID    as int,  
        @intJobRunLogID  as int,  
        @intTestMode   as int,  
        @intAuditMode  as int  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This procedure will call all standard 834 DataIO track changes stored procedures.  
  
Inputs  :   ClientID  
   JobID  
   JobRunLogID  
   TestMode  
   AuditMode  
    
Returns :   None  
  
Authors :	Bobby Viall   10/11/2010  
  
History :	Bobby Viall   10/11/2011  
				Added calls to SPs to error out duplicate member-level records 
			Bobby Viall   10/14/2011  
				Removed calls to SPs to error out duplicate member-level records
  
Notes :  
  
*******************************************************************/  
  
DECLARE @intError   int  
DECLARE @varMessage   varchar(255)  
DECLARE @varSPName   varchar(50)  
  
DECLARE @varStoredProc  varchar(200)  
DECLARE @varLogMsg   varchar(500)  
  
SET @varStoredProc = 'sp_TrackChanges_834_DataIO_Standard'  
  
SET @varLogMsg = 'Starting 834 Track Changes'  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END    
  
  
/************************************************************  
 Remove the IncludeInFile flag for all the tables  
************************************************************/  
IF @intAuditMode != 1  
 BEGIN  
  SET @varLogMsg = 'Remove the IncludeInFile flag for all the tables'  
    
  EXEC sp_TrackChanges_834_DataIO_NoInclude  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
         
  EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
  IF @@ERROR != 0   
   BEGIN  
    SET @intError = 1  
    GOTO ERRORHANDLER  
   END                  
 END  
  
  
/************************************************************  
 Track Changes for each Loop in the 834  
************************************************************/  
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_Loop_2000'  
  
EXEC sp_TrackChanges_834_DataIO_Loop_2000  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
       
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
   
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_Loop_2100A'  
  
EXEC sp_TrackChanges_834_DataIO_Loop_2100A  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
  
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
   
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_Loop_2100C'  
  
EXEC sp_TrackChanges_834_DataIO_Loop_2100C  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
  
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
   
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_Loop_2100D'  
  
EXEC sp_TrackChanges_834_DataIO_Loop_2100D  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
  
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
   
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_Loop_2100E'  
  
EXEC sp_TrackChanges_834_DataIO_Loop_2100E  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END   
   
   
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_Loop_2100F'  
  
EXEC sp_TrackChanges_834_DataIO_Loop_2100F  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
  
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_Loop_2100G'  
  
EXEC sp_TrackChanges_834_DataIO_Loop_2100G  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
  
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END   
   
   
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_Loop_2200'  
  
EXEC sp_TrackChanges_834_DataIO_Loop_2200  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
  
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END   
  
  
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_Loop_2300'  
  
EXEC sp_TrackChanges_834_DataIO_Loop_2300  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
  
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_Loop_2310'  
  
EXEC sp_TrackChanges_834_DataIO_Loop_2310  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
  
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_Loop_2320'  
  
EXEC sp_TrackChanges_834_DataIO_Loop_2320  @intClientID, @intJobID, @intJobRunLogID, @intTestMode  
  
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END   
   
  
/*** Remove any Segments that do not contain useful data. ***/  
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_RemoveBlankSegments'  
  
EXEC sp_TrackChanges_834_DataIO_RemoveBlankSegments  @intJobID  
  
EXEC sp_dp_LogDataProcessorState      @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
   
-- Remove any term records whose term date is older than 'x' days.   
-- ('DaysToSendTerms' registry key)       
-- or ALL terms if the PositiveOnlyFile = 1 registry key is present.                                
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_RemoveExpiredTermRecords'  
  
EXEC sp_TrackChanges_834_DataIO_RemoveExpiredTermRecords  @intClientID, @intJobID  
  
EXEC sp_dp_LogDataProcessorState       @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
/***  Send entire enrollment transaction for any records marked as 'changed'.  ***/  
IF @intAuditMode != 1  
 BEGIN    
  SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_IncludeEntireTransactionForChangedMembers'  
    
  EXEC sp_TrackChanges_834_DataIO_IncludeEntireTransactionForChangedMembers  @intJobID  
    
  EXEC sp_dp_LogDataProcessorState           @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
  IF @@ERROR != 0   
   BEGIN  
    SET @intError = 1  
    GOTO ERRORHANDLER  
END    
 END           
  
  
/***  Remove any Dependent Records that still appear on the file without a Subscriber  ***/  
SET @varLogMsg = 'Completed sp_TrackChanges_834_DataIO_RemoveOrphanedDependents'  
  
EXEC sp_TrackChanges_834_DataIO_RemoveOrphanedDependents @intClientID, @intJobID  
  
EXEC sp_dp_LogDataProcessorState       @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END   
     
  
/*** Convert any dates that are invalid after they were added back ***/  
SET @varLogMsg = 'Completed sp_br_DataIO_ChangeDateFormat_For_Job'  
  
EXEC sp_br_DataIO_ChangeDateFormat_For_Job  @intJobID, 'DataIO834DTP', 'DTP03_Date_Time_Period', 112  
  
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END   
  
  
/*** Error out duplicate member-level records that were created for track changes / archiving ***/  
--SET @varLogMsg = 'Error out duplicate member-level records'  
  
--EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834INS', 0   
--EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834NM1', 0   
--EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834PER', 0   
--EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834N3', 0   
--EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834N4', 0   
--EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834DMG', 0   
--EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834ICM', 0   
--EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834LUI', 0   
  
--EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834DTP', 0   
--EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834REF', 0   
  
  
--EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1  
      
--IF @@ERROR != 0   
-- BEGIN  
--  SET @intError = 1  
--  GOTO ERRORHANDLER  
-- END   
  
  
  
  
RETURN  
  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'  
   END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
