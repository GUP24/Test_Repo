CREATE PROCEDURE stage.sp_BATL_CoreLogic_iMax
(
	@intClientID int,
	@intJobID int,
	@intSystemID int,
	@intDirectionFlag int = 0
)

AS

/******************************************************************
Purpose :	This Proc will run basic core logic for iMax outbound files

Inputs  :	mapClientID
			mapJobID
			mapSystemID

Returns :   None

Authors :	Richard W Collins	11/16/2015		QC# 203589

History :	

Notes	:

DECLARE @intClientID		int
DECLARE @intJobID			int
DECLARE @intSystemID		int
DECLARE @intDirectionFlag	int

SET @intClientID		= 99999
SET @intJobID			= 4164
SET @intSystemID		= 0
SET @intDirectionFlag	= 0

EXEC sp_BATL_CoreLogic_iMax	@intClientID, 
				@intJobID, 
				@intSystemID,
				@intDirectionFlag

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

SET NOCOUNT ON
BEGIN TRY

SET @varSPName = object_name(@@procid) 

/*************************************************************************
 GET JOB PARAMETERS
*************************************************************************/
SET @varLogMsg = 'Get Job Parameters'

EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue OUTPUT

SET  @intJobRunLogID = @vcRegValue

SELECT @intJobTypeID = mapJobsTypeID
FROM mapJobs
WHERE mapJobsID = @intJobID

SELECT @intTestMode = TestMode,	@intAuditMode = AuditMode, @intTrackChanges = OutBoundChangesOnly
FROM mapJobsPrefs
WHERE mapJobsID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 STANDARD JOB LOGIC
*************************************************************************/
SET @varLogMsg = 'Standard Job Logic'

EXEC sp_BATL_JobLogic_Standard	@intClientID, 
								@intJobID, 
								@intSystemID, 
								@intJobRunLogID, 
								@intTestMode, 
								@intAuditMode, 
								@intTrackChanges,
								@intDirectionFlag

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
 iMax Product Aggregation Logic
*************************************************************************/


/******************************************************
 Retrieve Job's mapJobDataConfigDetailID
*******************************************************/
SET @varLogMsg = ' iMax Product Aggregation Logic - mapJobDataConfigDetailID'

-- Retrieve Job's mapJobDataConfigDetailID
DECLARE @intJobDataConfigDetailID AS INT

SELECT @intJobDataConfigDetailID = de.mapJobDataConfigDetailID
FROM mapJobDataConfigDetail de
  INNER JOIN mapJobs mj
   on  mj.mapjobsid = de.mapjobid
  INNER JOIN mapEmployers me
    on me.mapEmployersID = mj.mapEmployersID
where DisplayName = 'Product Policy Config'
and me.mapEmployersID = @intClientID

SET @varLogMsg = @varLogMsg + ' ' + CAST(@intJobDataConfigDetailID as varchar)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg




/******************************************************
 Aggregate Products based on ProductID if configured
*******************************************************/

-- CALL DynamicMapping for ProcessGroup 2

/*************************************************************************      
 Dynamic Mapping - DataIOGeneric   
*************************************************************************/      

/*
SET @varLogMsg = 'Dynamic Mapping for DataIOGenericiMax Table Population'      
      
EXEC sp_br_DataIO_DynamicMapping @intClientID,      
         @intJobID,      
         @intJobDataConfigDetailID,      -- USE @intSystemID for JobDataConfigDetailID
         @intJobRunLogID,      
         2      
      
IF @@ERROR != 0       
 BEGIN      
  SET  @intError = 1      
  GOTO  ERRORHANDLER      
 END      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     

*/

-- THIS IS THE Dynamic Mapping to Convert

INSERT INTO DataIOGenericPlanSource 
(
mapJobID,
mapJobRunLogID,
mapDirectionFlag,
mapSystemID,
mapClientID,
mapRecordType,
KeyField1,
KeyField2,
KeyField3,
Field1,
Field2,
Field3,
Field4,
Field5,
Field6,
Field7,
Field8,
Field9,
Field10,
Field11,
Field12,
Field13,
Field14,
Field15,
Field16,
Field17
)


SELECT DISTINCT DIO.mapJobID,
mapJobRunLogID,
mapDirectionFlag,
mapSystemID,
DIO.mapClientID,
'D-Agr',
DIO.KeyField1,  
DIO.Keyfield2, 
LEFT(DIO.KeyField3,LEN(DIO.KeyField3)-1) as KeyField3,
DIO.Field1,
DIO.Field2,
DIO.Field3,
DIO.Field4,
DIO.Field5,
D2.Field6Sum,
D2.Field7Sum,
DIO.Field8,
DIO.Field9,
DIO.Field10,
DIO.Field11,
DIO.Field12,
DIO.Field13,
DIO.Field14,
DIO.Field15,
DIO.Field16,
DIO.Field17
FROM DataIOGenericPlanSource DIO
  INNER JOIN mapJobDataConfig mjd
    ON mjd.mapJobID = DIO.mapJobID
    AND mjd.mapJobDataConfigDetailID = 
    (
       SELECT de.mapJobDataConfigDetailID
       FROM mapJobDataConfigDetail de
         INNER JOIN mapJobs mj
           ON  mj.mapjobsid = de.mapjobid
         INNER JOIN mapEmployers me
           ON  me.mapEmployersID = mj.mapEmployersID
       WHERE DisplayName = 'Product Policy Config'  -- Name of mapJobDataConfigDetail Display Name
       AND me.mapEmployersID = @intClientID
        )  -- Dynamic Mapping USE @intSystemID
  INNER JOIN mapJobVBProduct vb
    on vb.mapJobID = DIO.mapJobID
    AND vb.ProductID = mjd.Field2
    AND DIO.KeyField2 = mjd.Field1
  INNER JOIN (
    SELECT mapJobID, KeyField1, KeyField2, SUM(CAST(Field6 as decimal(20,4))) as Field6Sum, SUM(CAST(Field7 as decimal(20,4))) as Field7Sum
    FROM DataIOGenericPlanSource 
    WHERE mapRecordType = 'D'
    GROUP BY mapJobID, KeyField1, KeyField2
    HAVING COUNT(*) > 1
      ) as D2
    ON D2.KeyField1 = DIO.KeyField1
    AND D2.KeyField2 = DIO.KeyField2
    AND D2.mapjobID = DIO.mapJobID
WHERE DIO.mapJobID = @intJobID
AND DIO.Field16 = 'EE'  -- Only Map EE Records duplicated and combined

-- END Dynamic Mapping Conversion


/*************************************************************************      
 iMax Product Aggregation Logic - Error 22 any duplicated rows   
*************************************************************************/   

SET @varLogMsg = ' iMax Product Aggregation Logic - Error 22 any duplicated rows'

UPDATE D1
SET mapErrorCode = '22'
FROM DataIOGenericPlanSource D1
  INNER JOIN DataIOGenericPlanSource D2
    ON D1.mapJobID = D2.mapJobID
    AND D1.KeyField1 = D2.KeyField1
    AND D1.KeyField2 = D2.KeyField2
WHERE D1.mapJobID =  @intJobID
AND D1.mapRecordType = 'D'
AND D2.mapRecordType = 'D-Agr'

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
 UPDATE RestoreArchiveFromLoadLogID REGISTRY KEY 
*************************************************************************/

SET @varLogMsg = 'Update the RestoreArchiveFromLoadLogID Registry Key TestMode = ' + Cast(@intTestMode as varchar)

IF(@intTestMode = 0)
BEGIN
	EXEC sp_update_Job_Registry_Value @intJobID, 'RestoreArchiveFromLoadLogID', @intJobRunLogID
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
