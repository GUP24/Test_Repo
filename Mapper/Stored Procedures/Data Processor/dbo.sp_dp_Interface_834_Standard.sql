create procedure stage.sp_dp_Interface_834_Standard
        (
        @intEmployersID as int,
        @intJobsID  as int,
        @intLogLoadID as int,
        @intTestMode as int,
        @intAuditMode as int,
        @intTrackChanges as int,
        @intNextYearMode as int
        )


AS


/******************************************************************
Purpose : This Proc will do a standard 834 Pull for all employers

Inputs  :   EmployersID
   JobID

Returns :   None

Authors : Richard W Collins  01/30/2006

History: Richard W Collins  01/30/2006
   Created per TD #922 to be called from DP.NET
   - Added parameters now passed in from DP.NET
   - Removed Link Server, Job Prefs, LoadLogID, camTables and xxxCampus Table stored procedure calls

   Richard W Collins  06/12/2006 TD #922 (BAEDI)
   - Added feature to set sp_JobLogic = -1 to halt execution for debugging

   Richard W Collins  06/29/2006 TD #922 (BAEDI)
   - Added support for job registry key sp_JobLogic_Archive

   Richard W Collins  07/21/2006 TD #922 (BAEDI)
   - Corrected issue with RestoreArchiveFromLoadLogID at the end of the job
   to ensure those jobs without a LoadDateTime are secondary sorted by mapFileLoadLogID

   Ricahrd W Collins  08/07/2007 TD #2443 (BAEDI)
   Added logic for 834 Ancient History Restore

   Ricahrd W Collins  07/16/2008
   Removed call to sp_br_Clean834Tables_65 as these tables are truncated
   prior to the start of the job.

   Ricahrd W Collins  07/21/2008
   Added call to sp_br_Clean834ArchiveTables


Notes:

Sample:


 DECLARE @intEmployersID   int
 DECLARE @intJobsID    int
 DECLARE @intLogLoadID    int
 DECLARE @intTestMode    int
 DECLARE @intTrackChanges     int
 DECLARE @intAuditMode    int
 DECLARE @intNextYearMode    int



 SET  @intEmployersID  = xx
 SET  @intJobsID    = xxx
 SET  @intLogLoadID   = -1
 SET  @intTestMode   = 1
 SET  @intTrackChanges  = 1
 SET  @intAuditMode   = 1
 SET  @intNextYearMode  = 0

EXEC sp_dp_Interface_834_Standard @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges, @intNextYearMode
*******************************************************************/

DECLARE @intError    int
DECLARE @varMessage    varchar(255)
DECLARE @varSPName    varchar(50)

DECLARE @varParamList   varchar (200)
DECLARE @varLog     varchar(255)
DECLARE @varInterfaceSPName  varchar(50)
DECLARE @varLogComment   varchar(255)

DECLARE @intADOHFileLoadLogID int
DECLARE @varOverrideFileLoadID varchar (10)
DECLARE @varPreserveArchives varchar (10)
DECLARE @varJobKeyValue   varchar(255)
DECLARE @bitRestore    bit


/*

 DECLARE @intEmployersID   int
 DECLARE @intJobsID    int
 DECLARE @intLogLoadID    int
 DECLARE @intTestMode    int
    DECLARE @intTrackChanges     int
 DECLARE @intAuditMode    int
 DECLARE @intNextYearMode    int

 SET  @intEmployersID  = xx
 SET  @intJobsID    = xxx
 SET  @intLogLoadID   = -1
 SET  @intTestMode   = 1
 SET  @intTrackChanges  = 1
 SET  @intAuditMode   = 1
 SET  @intNextYearMode  = 0


*/

SET NOCOUNT ON

SET @varInterfaceSPName = 'sp_dp_Interface_834_Standard'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'StepCount to Zero', 0, 0



/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE  mapErrors
WHERE  mapJobsID = @intJobsID

IF @@ERROR != 0
 BEGIN
  SET  @intError = 1
  GOTO  ERRORHANDLER
 END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Clear mapErrors Table'

/*************************************************************************
 Move data from xxxCampus tables to xxx50 Tables (PersonsCampus to Persons50)
*************************************************************************/
exec sp_get_Mapper50_Tables   @intEmployersID,
         @intJobsID

IF @@ERROR != 0
 BEGIN
  SET  @intError = 2
  GOTO  ERRORHANDLER
 END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Move data from xxxCampus tables to xxx50 Tables (PersonsCampus to Persons50)'

/*************************************************************************
 Clear all DO BAFF Tables
*************************************************************************/
exec sp_br_DeleteDataOutBAFFTables @intEmployersID,
     @intJobsID


IF @@ERROR != 0
 BEGIN
  SET  @intError = 3
  GOTO  ERRORHANDLER
 END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Clear DataOutBAFF Tables'

/*************************************************************************
 Transform from xxx50 Tables to DO BAFF Tables
*************************************************************************/
exec sp_DATAOUT_BAFF_Standard_50 @intEmployersID,
     @intJobsID,
     @intLogLoadID


IF @@ERROR != 0
 BEGIN
  SET  @intError = 4
  GOTO  ERRORHANDLER
 END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Transform from xxx50 Tables to DO BAFF Tables'

/*************************************************************************
 Convert all non-BAFF Codes in DO BAFF tables to BAFF Codes
*************************************************************************/
exec sp_Conversion_BAFF_Out_50  @intEmployersID,
         @intJobsID


IF @@ERROR != 0
 BEGIN
  SET  @intError = 5
  GOTO  ERRORHANDLER
 END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Convert all non-BAFF Codes in DO BAFF tables to BAFF Codes'


/**********************************
 Copy DO BAFF to DO Single BAFF Tables
**********************************/
--Move the records into the DataOutSingleBAFF Tables
EXEC sp_br_CopyBAFFtoSingleBAFFTables @intJobsID     = @intJobsID,
          @intUpdateCore834Values = 1


IF @@ERROR != 0
 BEGIN
  SET  @intError = 6
  GOTO  ERRORHANDLER
 END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Copy DO BAFF to DO Single BAFF Tables'


/**********************************
 Clean the DataOut and Archive DataOut Tables
 Unless Job Registry Key Preserve834Archive = 1 is present for testing
**********************************/
exec sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'Preserve834Archive', @varPreserveArchives OUTPUT


/**********************************
 Execute Restore Archive from ArchiveHistory if we are
 not preserving the Archive for testing purposes
**********************************/
IF  ISNULL(@varPreserveArchives,0) = 0
 BEGIN

 /**********************************
  Clean out ArchiveData834 Out tables.
 **********************************/
 EXEC sp_br_Clean834ArchiveTables

 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Clean out ArchiveDataOut834 tables'


 /**********************************
  Look up the most recent mapFileLoadLogID
  OR
  Use the Job Registry Key RestoreArchiveFromLoadLogID to look up mapFileLoadLogID
 **********************************/
  EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'RestoreArchiveFromLoadLogID', @varOverrideFileLoadID OUTPUT

  IF  ISNULL(@varOverrideFileLoadID,0) = 0
   BEGIN
    -- Retrieve the most recent mapFileLoadLogID
    SELECT TOP 1  @intADOHFileLoadLogID = FLL.mapFileLoadLogID
    FROM  mapFileLoadLog FLL
    JOIN  ArchiveDataOut834ISAHistory ADOH
     ON FLL.mapJobsID = ADOH.mapJobsID
     AND FLL.mapFileLoadLogID = ADOH.mapFileLoadLogID
    WHERE FLL.mapJobsID = @intJobsID
    ORDER BY FLL.LoadDateTime DESC

    -- Restore the archives from history
    EXEC sp_br_Restore834ArchiveFromHistory_65 @intJobsID,
         @intADOHFileLoadLogID

    EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Restore the archives from history'

   END

  ELSE

  BEGIN

   SET @bitRestore = 1
   -- Check History first for mapFileLoadLogID
   IF(NOT EXISTS(SELECT mapFileLoadLogID from ArchiveDataOut834ISAHistory WHERE mapJobsID = @intJobsID and mapFileLoadLogID = @varOverrideFileLoadID))
    BEGIN
     -- TD #2443
     -- Raise error if the mapFileLoadLogID does not exist in the 834 Ancient History
     IF(NOT EXISTS(SELECT mapFileLoadLogID from ArchiveDataOut834ISAAncientHistory WHERE mapJobsID = @intJobsID and mapFileLoadLogID = @varOverrideFileLoadID))
     BEGIN

      -- Added to allow a minus one value to not restore any history
      -- from the 834 History (runs the file as if no history exists)
      IF(Cast(@varOverrideFileLoadID as int) != -1)
       BEGIN
        SET @intError = 14
        GOTO ERRORHANDLER
       END
       ELSE
        SET @bitRestore = 0

      EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Archives not restored from history (empty)'
     END
     -- END TD #2443 Mods
    END

   IF(@bitRestore = 1)
   BEGIN
   -- Restore the archives from history using the regkey.
    EXEC sp_br_Restore834ArchiveFromHistory_65 @intJobsID, @varOverrideFileLoadID

    SET  @varLogComment = 'Restore the archives from history using mapFileLoadLogID = ' + cast(@varOverrideFileLoadID as varchar)
    EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLogComment
   END

  END -- IF ISNULL(@varOverrideFileLoadID,0) = 0

 END  --IF ISNULL(@varPreserveArchives,0) = 0

ELSE
 BEGIN
 /******************************************************
  Preserve the Archives
  -- Clean Data Out only Tables (testing purposes only)
 ******************************************************/
  EXEC sp_br_Clean834DataOut_65  @intJobsID

  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Archives preserved'


 END


IF @@ERROR != 0
 BEGIN
  SET  @intError = 7
  GOTO  ERRORHANDLER
 END

/*************************************************************************
 Execute Job Specific Logic
 Parameter List = @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode

 Execute this stored procedure once per Code Section
*************************************************************************/
SET @varParamList = ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', ' + CAST(@intLogLoadID as varchar) + ', ' + CAST(@intTestMode as varchar) + 
					', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)

SET  @varLog = 'Parameter list for sp_JobLogic :' + @varParamList
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName,@varLog


EXEC sp_br_ExecuteJobLogic   @intEmployersID,
        @intJobsID,
        'sp_JobLogic',
        @varParamList,
        @intError OUTPUT

IF(@intError > 0)
 BEGIN
  SET @intError = 8
  GOTO ERRORHANDLER
 END

IF(@intError = -1)
 BEGIN
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'DEBUG HALT prior to execution of JobLogic', 0, 0
  RAISERROR('DEBUG HALT prior to execution of JobLogic', 16, 1)
  RETURN
 END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Completed Job Logic Stored Procedure'




/*************************************************************************
 REGISTRY KEY: sp_JobLogic_Archive

 If sp_JobLogic_Archive = 0 or sp_JobLogic_Archive is not present then Archive data
 If sp_JobLogic_Archive = 1 do not archive data (call is made within sp_JobLogic)

*************************************************************************/
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'sp_JobLogic_Archive', @varJobKeyValue OUTPUT

IF ISNULL(@varJobKeyValue,'1') != '0'
 BEGIN

  /*************************************************************************
   Archive Data for 834 Jobs
  *************************************************************************/
  EXEC sp_br_Archive834DataOut @intJobsID,
          @intTestMode


  IF @@ERROR != 0
   BEGIN
    SET @intError = 13
    GOTO ERRORHANDLER
   END


  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'ArchiveDataOut'
 END







/****************************************************
 If we are not Preserving the 834 archive:

 Retrieve the most recent mapFileLoadLogID
 and save it to the RestoreArchiveFromLoadLogID Registry Key
****************************************************/
IF  ISNULL(@varPreserveArchives,0) = 0
 BEGIN

  SELECT TOP 1  @intADOHFileLoadLogID = FLL.mapFileLoadLogID
  FROM  mapFileLoadLog FLL
  JOIN  ArchiveDataOut834ISAHistory ADOH
   ON FLL.mapJobsID = ADOH.mapJobsID
   AND FLL.mapFileLoadLogID = ADOH.mapFileLoadLogID
  WHERE FLL.mapJobsID = @intJobsID
  ORDER BY
    FLL.LoadDateTime DESC,
    FLL.mapFileLoadLogID DESC

  -- Check to see if any Archives are found
  IF (ISNULL(@intADOHFileLoadLogID,'') != '')
   BEGIN

    SET  @varLogComment = 'RestoreArchiveFromLoadLogID set to ' + Cast(@intADOHFileLoadLogID as varchar)
    -- If so then insert new Job registry key OR Update existing one.
    IF exists (Select * from mapJobsRegistry Where mapJobsID = @intJobsID and KeyValue ='RestoreArchiveFromLoadLogID')
     BEGIN
      -- Update Job Registry key
      UPDATE MJR
      SET  MJR.[Value] = Cast(@intADOHFileLoadLogID as varchar)
      FROM mapJobsRegistry MJR
      WHERE MJR.[mapJobsID] = @intJobsID
      AND  KeyValue = 'RestoreArchiveFromLoadLogID'
     END
    ELSE
     BEGIN
      -- Insert Job Registry key if none exists.
      Insert Into mapJobsRegistry (mapEmployersID, mapJobsID, KeyValue, Value)
      SELECT @intEmployersID, @intJobsID, 'RestoreArchiveFromLoadLogID', Cast(@intADOHFileLoadLogID as varchar)
     END

    EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLogComment, 0, -1, @@ERROR

   END -- File Load LogID

 END -- Preserve 834 Archive


IF @@ERROR != 0
 BEGIN
  SET @intError = 14
  GOTO ERRORHANDLER
 END

/*************************************************************************
 UPDATE LOAD LOG ID
*************************************************************************/
UPDATE  mapFileLoadLog
SET  CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE  mapFileLoadLogID = @intLogLoadID


IF @@ERROR != 0
 BEGIN
  SET @intError = 20
  GOTO ERRORHANDLER
 END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'UpdateLoadLogID'

/*************************************************************************
 Update FileName for mapFileCreator and mapErrorReport if
 the StaticFileName and StaticErrorFileName keys are present
*************************************************************************/
EXEC sp_br_UpdateJobFileName @intEmployersID, @intJobsID

IF @@ERROR != 0
 BEGIN
  SET @intError = 21
  GOTO ERRORHANDLER
 END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Update FileName'

/*************************************************************************
 Conclude Job Logging to mapDataProcessorMonitor
*************************************************************************/
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Step Count END', 0, 0

RETURN


ERRORHANDLER:
 --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



 -- Store the Error Message in the var
 SELECT @varMessage =
  CASE @intError
   WHEN 1 THEN 'Error Deleting the Error Table'
   WHEN 2 THEN 'Error getting xxxCampus tables to xxx50 Tables'
   WHEN 3 THEN 'Error Clearing all DO BAFF Tables'
   WHEN 4 THEN 'Error Transforming from xxx50 Tables to DO BAFF Tables'
   WHEN 5 THEN 'Error Converting all non-BAFF Codes in DO BAFF tables to BAFF Codes'
   WHEN 6 THEN 'Error Copying DO BAFF to DO Single BAFF Tables'
   WHEN 7 THEN 'Error in Archive Retrival Logic'
   WHEN 8 THEN 'Error calling the stored procedure called from Job Registry Key sp_JobLogic'
   WHEN 9 THEN 'Error in track changes'
   WHEN 11 THEN 'Error in updating linked record IDs'
   WHEN 12 THEN 'Error in updating SE Count'
   WHEN 13 THEN 'Error in archiving data out'
   WHEN 14 THEN 'Error in Preserve Archive Logic'
   WHEN 20 THEN 'Problem Updating the FileLoadLogID'
   WHEN 21 THEN 'Problem Updating the FileName'
  END

 --This will Raise the Error with the SP Name :: Error Message Set Above
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

 /*************************************************************************
  Log Error and Conclude Job Logging to mapDataProcessorMonitor
 *************************************************************************/
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0

 RAISERROR(@varMessage, 16, 1)

 RETURN

go
dba.stagetodbo
go
