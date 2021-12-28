CREATE PROCEDURE [STAGE].[sp_BATL_CoreLogic_Test]  
(  
 @intClientID int,  
 @intJobID int,  
 @intSystemID int,  
 @intDirectionFlag int = 0  
)  
  
AS  
  
/******************************************************************  
Purpose : This Proc will run generic core logic for CR&A jobs  
  
Inputs  : mapClientID  
   mapJobID  
   mapSystemID  
  
Returns :   None  
  
Authors : Jeremy Gannaway  10/17/2013  
  
History : Richard W. Collins  03/04/2014   
  QC #190215 Added fix to prevent updating RestoreArchive key in test mode = 1  
  
Notes :  

	********************************************************************************
	USED FOR TESTING BY SEAMUS CUNNINGHAM - MARCH 2014 - 
   ********************************************************************************
  
DECLARE @intClientID  int  
DECLARE @intJobID   int  
DECLARE @intSystemID  int  
DECLARE @intDirectionFlag int  
  
SET @intClientID  = 30000  
SET @intJobID   = 3146  
SET @intSystemID  = 0  
SET @intDirectionFlag = 0  
  
EXEC sp_BenefitFocus_CoreLogic @intClientID,   
        @intJobID,   
        @intSystemID,  
        @intDirectionFlag  
		

  
*******************************************************************/  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(2000)  
DECLARE @varSPName    varchar(100)  
DECLARE @varLogMsg    varchar(255)  
  
DECLARE @intJobRunLogID   int  
DECLARE @intTestMode   int  
DECLARE @intAuditMode   int  
DECLARE @intTrackChanges  int  
DECLARE @intJobTypeID   int  
DECLARE @vcRegValue    varchar(255)  
DECLARE @varParamList   varchar(200)  
  
SET NOCOUNT ON  
BEGIN TRY  
  
SET @varSPName = 'sp_BATL_CoreLogic_Test'  
  
/*************************************************************************  
 GET JOB PARAMETERS  
*************************************************************************/  
SET @varLogMsg = 'Get Job Parameters'  
  
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue OUTPUT  
  
SET  @intJobRunLogID = @vcRegValue  
  
SELECT @intJobTypeID = mapJobsTypeID  
FROM mapJobs  
WHERE mapJobsID = @intJobID  
  
SELECT @intTestMode = TestMode, @intAuditMode = AuditMode, @intTrackChanges = OutBoundChangesOnly  
FROM mapJobsPrefs  
WHERE mapJobsID = @intJobID  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
/*************************************************************************  
 STANDARD JOB LOGIC  
*************************************************************************/  
SET @varLogMsg = 'Standard Job Logic'  
  
EXEC sp_BATL_JobLogic_Standard @intClientID,   
        @intJobID,   
        @intSystemID,   
        @intJobRunLogID,   
        @intTestMode,   
        @intAuditMode,   
        @intTrackChanges,  
        @intDirectionFlag  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
/*************************************************************************  
 CUSTOM JOB LOGIC  
*************************************************************************/  
SET @varLogMsg = 'Custom Job Logic'  
  
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'sp_BATL_CustomJobLogic', @vcRegValue OUTPUT  
  
IF(@vcRegValue IS NOT NULL)  
BEGIN  
 SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', '  
 SET @varParamList = @varParamList + CAST(@intJobID as varchar) + ', '  
 SET @varParamList = @varParamList + CAST(@intSystemID as varchar) + ', '  
 SET @varParamList = @varParamList + CAST(@intJobRunLogID as varchar) + ', '  
 SET @varParamList = @varParamList + CAST(@intTestMode as varchar) + ', '  
 SET @varParamList = @varParamList + CAST(@intAuditMode as varchar) + ', '  
 SET @varParamList = @varParamList + CAST(@intTrackChanges as varchar)  
  
 SET  @varLogMsg = 'Parameter list for sp_BATL_CustomJobLogic :' + @varParamList  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
 SET @varLogMsg = 'Custom Job Logic'  
 EXEC sp_br_ExecuteJobLogic  @intClientID, @intJobID, 'sp_BATL_CustomJobLogic', @varParamList, @intError OUTPUT  
  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
END  
  
/*************************************************************************  
 STANDARD TRACK CHANGE LOGIC  
*************************************************************************/  
SET @varLogMsg = 'Standard Track Change Logic'  
  
IF @intTrackChanges = 1  
BEGIN  
 EXEC sp_BATL_TrackChange_Standard @intClientID, @intJobID, 0,@intJobRunLogID, @intTestMode, @intAuditMode, 0  
END  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
/*************************************************************************  
 CUSTOM TRACK CHANGE LOGIC  
*************************************************************************/  
SET @varLogMsg = 'Custom Track Change Logic'  
  
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'sp_BATL_CustomTrackChange', @vcRegValue OUTPUT  
  
IF @intTrackChanges = 1  
BEGIN  
 IF(@vcRegValue IS NOT NULL)  
 BEGIN  
  SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', '  
  SET @varParamList = @varParamList + CAST(@intJobID as varchar) + ', '  
  SET @varParamList = @varParamList + CAST(@intJobRunLogID as varchar) + ', '  
  SET @varParamList = @varParamList + CAST(@intTestMode as varchar) + ', '  
  SET @varParamList = @varParamList + CAST(@intAuditMode as varchar) + ', '  
  SET @varParamList = @varParamList + CAST(@intTrackChanges as varchar)  
  
  SET  @varLogMsg = 'Parameter list for sp_BATL_CustomTrackChange :' + @varParamList  
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  SET @varLogMsg = 'Custom Track Change Logic'  
  EXEC sp_br_ExecuteJobLogic  @intClientID, @intJobID, 'sp_BATL_CustomTrackChange', @varParamList, @intError OUTPUT  
  
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
 END  
END  
  
/*************************************************************************  
 ARCHIVE LOGIC OUTBOUND  
*************************************************************************/  
SET @varLogMsg = 'Archive Logic Outbound'  
  
EXEC sp_BATL_Archive_Test  @intClientID, @intJobID, @intSystemID, 0  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
/*************************************************************************  
 UPDATE JOB FILENAME  
*************************************************************************/  
SET @varLogMsg = 'Update the Job File Name'  
  
EXEC sp_br_UpdateJobFileName  @intClientID, @intJobID  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
/*************************************************************************  
 UPDATE LOAD LOG ID  
*************************************************************************/  
UPDATE mapFileLoadLog  
SET CompletedDateTime = GetDate(),  
 LoadSuccess = 1,  
 ArchiveFileLoadLogID = (SELECT ISNULL(Value,'-1')  
       FROM mapJobsRegistry  
       WHERE mapJobsID = @intJobID  
        AND KeyValue = 'RestoreArchiveFromLoadLogID')  
WHERE mapFileLoadLogID = @intJobRunLogID  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
/*************************************************************************                
 UPDATE RestoreArchiveFromLoadLogID Registry Key                
   
 QC #190215 - Added If (@intTestMode = 0) Clause   
*************************************************************************/               
  
SET @varLogMsg = 'Update the RestoreArchiveFromLoadLogID Registry Key TestMode = ' + Cast(@intTestMode as varchar)  
  
IF(@intTestMode = 0)  
BEGIN  
 EXEC sp_update_Job_Registry_Value @intJobID, 'RestoreArchiveFromLoadLogID', @intJobRunLogID  
  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
END  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                          
      
  
END TRY  
BEGIN CATCH  
 --Get the SP Name  
 SELECT @varSPName = OBJECT_NAME(@@PROCID)  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ERROR_MESSAGE()  
  
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0  
  
 RAISERROR(@varMessage, 16, 1)  
END CATCH; 

go
dba.stagetodbo
go
