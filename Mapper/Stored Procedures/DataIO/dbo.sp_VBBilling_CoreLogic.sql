CREATE PROCEDURE stage.sp_VBBilling_CoreLogic
(
	@intClientID  int,
	@intJobID   int,
	@intSystemID  int,
	@intDirectionFlag   int = 0
)

AS

/******************************************************************
Purpose :	This Proc will run core logic for a VB Billing job

Inputs  :	mapClientID
			mapJobID
			mapSystemID


Returns :   None

Authors :	Jeremy Gannaway		01/29/2012		QC# 153138

History :	Richard W. Collins 	03/04/2014 
		QC #190215 Added fix to prevent updating RestoreArchive key in test mode = 1

Notes	:

DECLARE @intClientID		int
DECLARE @intJobID			int
DECLARE @intSystemID		int
DECLARE @intDirectionFlag	int

SET @intClientID		= 30002
SET @intJobID			= 1614
SET @intSystemID		= 3
SET @intDirectionFlag	= 0

EXEC sp_VBBilling_CoreLogic	@intClientID, 
							@intJobID, 
							@intSystemID

*******************************************************************/

DECLARE @intError				int
DECLARE @varMessage				varchar(2000)
DECLARE @varSPName				varchar(100)
DECLARE @varLogMsg				varchar(255)

DECLARE @intJobRunLogID			int
DECLARE @intTestMode			int
DECLARE @intAuditMode			int
DECLARE @intTrackChanges		int
DECLARE @intJobTypeID			int
DECLARE @vcRegValue				varchar(255)
DECLARE @varParamList			varchar(200)

DECLARE @VBUseChangeView		varchar(255)
DECLARE @VBViewFrequencyCode	varchar(255)
DECLARE @VBChangesOnly			varchar(255)
DECLARE @VBGrouping				varchar(255)
DECLARE @VBCustomDynamicMapping	varchar(255)

SET NOCOUNT ON
BEGIN TRY

SET @varSPName = 'sp_VBBilling_CoreLogic'

/*************************************************************************
 GET JOB PARAMETERS
*************************************************************************/
SET @varLogMsg = 'Get Job Parameters'

EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue OUTPUT

SET  @intJobRunLogID = @vcRegValue

EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'VBCustomDynamicMapping', @VBCustomDynamicMapping OUTPUT

SELECT @intJobTypeID = mapJobsTypeID
FROM mapJobs
WHERE mapJobsID = @intJobID

SELECT @intTestMode = TestMode,	@intAuditMode = AuditMode, @intTrackChanges = OutBoundChangesOnly
FROM mapJobsPrefs
WHERE mapJobsID = @intJobID

EXEC sp_get_VB_Billing_Parameters
	@intJobID, @intClientID, 0, @VBUseChangeView OUTPUT, @VBViewFrequencyCode OUTPUT, @VBChangesOnly OUTPUT, @VBGrouping OUTPUT

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 STANDARD JOB LOGIC
*************************************************************************/
SET @varLogMsg = 'Standard Job Logic'

IF (@VBCustomDynamicMapping = '1')
BEGIN
	EXEC sp_br_DataIO_DynamicMapping @intClientID, @intJobID, @intSystemID,	@intJobRunLogID, 1
	SET @varLogMsg = @varLogMsg + ' - Custom DM'
END
ELSE IF (@VBUseChangeView = '1')
BEGIN
	IF (@VBGrouping = 'SSN')
	BEGIN
		EXEC sp_br_DataIO_DynamicMapping @intClientID, @intJobID, @intSystemID,	@intJobRunLogID, 11
		SET @varLogMsg = @varLogMsg + ' - SSN Level (ChangeView)'
	END
	ELSE IF (@VBGrouping = 'SSNProduct')
	BEGIN
		EXEC sp_br_DataIO_DynamicMapping @intClientID, @intJobID, @intSystemID, @intJobRunLogID, 12
		SET @varLogMsg = @varLogMsg + ' - SSNProduct Level (ChangeView)'
	END
	ELSE --Policy
	BEGIN
		EXEC sp_br_DataIO_DynamicMapping @intClientID, @intJobID, @intSystemID, @intJobRunLogID, 10
		SET @varLogMsg = @varLogMsg + ' - Policy Level (ChangeView)'
	END
END
ELSE IF (@VBUseChangeView = '0')
BEGIN
	IF (@VBGrouping = 'SSN')
	BEGIN
		EXEC sp_br_DataIO_DynamicMapping @intClientID, @intJobID, @intSystemID, @intJobRunLogID, 21
		SET @varLogMsg = @varLogMsg + ' - SSN Level (PolicyCurrent)'
	END
	ELSE IF (@VBGrouping = 'SSNProduct')
	BEGIN
		EXEC sp_br_DataIO_DynamicMapping @intClientID, @intJobID, @intSystemID, @intJobRunLogID, 22
		SET @varLogMsg = @varLogMsg + ' - SSNProduct Level (PolicyCurrent)'
	END
	ELSE --Policy
	BEGIN
		EXEC sp_br_DataIO_DynamicMapping @intClientID, @intJobID, @intSystemID, @intJobRunLogID, 20
		SET @varLogMsg = @varLogMsg + ' - Policy Level (PolicyCurrent)'
	END
END

EXEC sp_Conversion_ForJobTables @intClientID, @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 CUSTOM JOB LOGIC
*************************************************************************/
SET @varLogMsg = 'Custom Job Logic'

EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'sp_VBBilling_CustomJobLogic', @vcRegValue OUTPUT

IF(@vcRegValue IS NOT NULL)
BEGIN
	SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', '
	SET @varParamList = @varParamList + CAST(@intJobID as varchar) + ', '
	SET @varParamList = @varParamList + CAST(@intSystemID as varchar) + ', '
	SET @varParamList = @varParamList + CAST(@intJobRunLogID as varchar) + ', '
	SET @varParamList = @varParamList + CAST(@intTestMode as varchar) + ', '
	SET @varParamList = @varParamList + CAST(@intAuditMode as varchar) + ', '
	SET @varParamList = @varParamList + CAST(@intTrackChanges as varchar)

	SET  @varLogMsg = 'Parameter list for sp_VBBilling_CustomJobLogic :' + @varParamList
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	SET @varLogMsg = 'Custom Job Logic'
	EXEC sp_br_ExecuteJobLogic  @intClientID, @intJobID, 'sp_VBBilling_CustomJobLogic', @varParamList, @intError OUTPUT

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

EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'sp_VBBilling_CustomTrackChange', @vcRegValue OUTPUT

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

		SET  @varLogMsg = 'Parameter list for sp_VBBilling_CustomTrackChange :' + @varParamList
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		SET @varLogMsg = 'Custom Track Change Logic'
		EXEC sp_br_ExecuteJobLogic  @intClientID, @intJobID, 'sp_VBBilling_CustomTrackChange', @varParamList, @intError OUTPUT

		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	END
END

/*************************************************************************
 ARCHIVE LOGIC OUTBOUND
*************************************************************************/
SET @varLogMsg = 'Archive Logic Outbound'

EXEC sp_BATL_Archive  @intClientID, @intJobID, @intSystemID, 0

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

	-- Store the Error Message in the var
	SET @varMessage = 'Error Number is:' + Cast(ERROR_NUMBER() as varchar)
	SET @varMessage = @varMessage + ';Error Message is: ' + ERROR_MESSAGE()
	SET @varMessage = @varMessage + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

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
