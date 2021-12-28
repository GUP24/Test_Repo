CREATE PROCEDURE stage.sp_BATL_CoreLogic 
        ( 
   @intClientID  int, 
   @intJobID   int, 
   @intSystemID  int, 
   @intDirectionFlag   int = 0 
 
        ) 
 
 
AS 
 
 
/****************************************************************** 
Purpose : This Proc will run core logic for a BATL job 
 
Inputs  : mapClientID 
   mapJobID 
   mapSystemID 
 
 
Returns :   None 
 
Authors : Bobby Viall  09/27/2010 
 
History :   G Finn   12/02/2010 Add call to sp_br_UpdateJobFileName and new call to Archive Inbound Data 
   G Finn   01/04/2011 Add code to update 'RestoreArchiveFromLoadLogID' Registry Key 
   G Finn   01/12/2011 Commented out Archive of Inbound data 
   G Finn   01/13/2011 Added Try/Catch Block 
   G Finn   01/25/2011 Added code to update the mapFileLoadLog Table 
   G Finn   02/25/2011 Added new mapDirectionFlag defaulted to '0' as some jobs will move data from Inbound to Outbound but other jobs will not. 
   Bobby Viall  03/17/2011 Added logic for Job Type 201, 202, & 203 
   Bobby Viall  09/08/2011 Consolidated Registry Key logic and logic for including latest active coverages and salaries 
   Bobby Viall  10/11/2011 Added DataIO_PreCancelledCoverageDateDays Job Registry key 
   Gaye Finn    10/12/2011 Changed Archive SP Name for 834 files  QC#127476 
   Bobby Viall 10/18/2011 Corrected logic for DataIO_PreCancelledCoverageDateDays registry key 
   Gaye Finn 11/02/2011 Changed to allow for JobTypeIds other than 200, 201, 202, 203 (Unclaimed Death Benefits requirement QC #144803) 
   Richard W. Collins 1/29/2014 QC #188477 Added EnableStandardConversions job registry logic to call sp_Conversion when EnableStandardConversions = 1, 
   Richard W. Collins 2/21/2014 QC #190215 Added fix to prevent updating RestoreArchive key in test mode = 1
   Richard W. Collins 12/15/2015 QC #204721 Added DataIO_ExcludeCoverageBeginChangePriorToJobRunDate RegistryKey
   Richard W. Collins 12/15/2015 QC #204721 Replaced remaining GetDate() references with JobRunDate when present 
 
   Notes : 
 
 
*******************************************************************/ 
 
DECLARE @intError   int 
DECLARE @varMessage   varchar(2000) 
DECLARE @varSPName   varchar(100) 
DECLARE @varLogMsg   varchar(255) 
 
DECLARE @intJobRunLogID  int 
DECLARE @intTestMode  int 
DECLARE @intAuditMode  int 
DECLARE @intTrackChanges int 
DECLARE @intJobTypeID  int 
DECLARE @vcRegValue   varchar(255) 
DECLARE @varParamList  varchar(200) 
 
/* 
 DECLARE @intJobID   int 
 DECLARE @intClientID  int 
 DECLARE @intSystemID  int 
 
 SET  @intJobID    = 1450 
 SET  @intClientID  = 7001 
 SET  @intSystemID   = 7 
*/ 
 
 
SET NOCOUNT ON 
 
BEGIN TRY 
 
SET @varSPName = 'sp_BATL_CoreLogic' 
 
 
/************************************************************************* 
 GET JOB PARAMETERS 
*************************************************************************/ 
SET @varLogMsg = 'Get Job Parameters' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'CurrentJobRunLogID', 
       @vcRegValue OUTPUT 
 
SET  @intJobRunLogID = @vcRegValue 
 
SELECT @intJobTypeID = mapJobsTypeID 
FROM mapJobs 
WHERE mapJobsID  = @intJobID 
 
SELECT @intTestMode  = TestMode, 
  @intAuditMode  = AuditMode, 
  @intTrackChanges = OutBoundChangesOnly 
FROM mapJobsPrefs 
WHERE mapJobsID   = @intJobID 

-- QC#204721
 DECLARE @dteJobRunDate DATETIME 

 EXEC sp_mapGetDBRegValue @intClientID,
						 @intJobID,
						 'JobRunDate',
						 @vcRegValue OUTPUT
			
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @dteJobRunDate = CONVERT(VARCHAR(10), GETDATE(), 101)
END
ELSE
BEGIN
	SET @dteJobRunDate = CONVERT(DATETIME, @vcRegValue)
END 
-- QC#204721 END JobRunDate retrival
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 

/************************************************************************* 
 BEGIN: Registry Key: ValidateSSISLoad
*************************************************************************/ 
 
DECLARE @ValidateSSISLoad varchar(255) 

 EXEC sp_mapGetDBRegValue @intClientID,
						 @intJobID,
						 'ValidateSSISLoad',
						 @vcRegValue OUTPUT
			
IF IsNull (@vcRegValue,'') = ''
BEGIN
	SET @ValidateSSISLoad = ''
END
ELSE
BEGIN
	SET @ValidateSSISLoad = @vcRegValue
END 

If @ValidateSSISLoad Like '%FML%'
Begin
	Set @varLogMsg = 'Validate SSIS Load - FML' 

	If Not Exists (Select * From FMLEvent Where mapjobid = @intJobID And Cast (mapJobRunDate As Date) = Cast (GetDAte() As Date))
		and Not Exists (Select * From FMLEvent_230 Where mapjobid = @intJobID And Cast (mapJobRunDate As Date) = Cast (GetDAte() As Date))
		and Not Exists (Select * From FMLEvent_231 Where mapjobid = @intJobID And Cast (mapJobRunDate As Date) = Cast (GetDAte() As Date))
		and Not Exists (Select * From FMLEvent_232 Where mapjobid = @intJobID And Cast (mapJobRunDate As Date) = Cast (GetDAte() As Date))
		Begin
			RaisError ('No FML data exists for this Job.', 16, 1)
		End

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

End

If @ValidateSSISLoad Like '%BAS%'
Begin
	Set @varLogMsg = 'Validate SSIS Load - BAS' 

	If Not Exists (Select * From BASCLaim Where mapjobid = @intJobID)
		and Not Exists (Select * From BASCLaim_230 Where mapjobid = @intJobID)
		and Not Exists (Select * From BASCLaim_231 Where mapjobid = @intJobID)
		and Not Exists (Select * From BASCLaim_232 Where mapjobid = @intJobID)
		Begin
			RaisError ('No BAS data exists for this Job.', 16, 1)
		End

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

End

/************************************************************************* 
 END: Registry Key: ValidateSSISLoad
*************************************************************************/ 

/************************************************************************* 
 BEGIN: Registry Key: DataIO_ExcludeElectionsPastXDays 
*************************************************************************/ 
 DECLARE @dteExclude datetime 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
     @intJobID, 
     'DataIO_ExcludeElectionsPastXDays', 
     @vcRegValue OUTPUT 
 
 IF(@vcRegValue IS NOT NULL) 
  BEGIN 
   SET  @dteExclude = DATEADD(d, CAST(@vcRegValue as int), @dteJobRunDate) 
 
   -- Error coverages past @dteExclude 
   SET @varLogMsg = 'DataIO_ExcludeElectionsPastXDays: Error coverages past @dteExclude' 
 
   UPDATE DataIOMemberCoverage 
   SET  mapErrorCode   = 66 
   WHERE mapJobID    = @intJobID 
    AND mapDirectionFlag  = @intDirectionFlag 
    AND mapErrorCode   IS NULL 
  AND ( CoverageBeginDate  > @dteExclude 
  OR CoverageChangeDate  > @dteExclude ) 
 
  END 
/************************************************************************* 
 END: Registry Key: DataIO_ExcludeElectionsPastXDays 
*************************************************************************/ 
 
 
/************************************************************************* 
 BEGIN: Registry Key: DataIO_ExcludeElectionsTermedWithinXDays 
*************************************************************************/ 
 DECLARE @dteTermExclude datetime 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
     @intJobID, 
     'DataIO_ExcludeElectionsTermedWithinXDays', 
     @vcRegValue OUTPUT 
 
 IF(@vcRegValue IS NOT NULL) 
  BEGIN 
   SET  @dteTermExclude = DATEADD(d, CAST(@vcRegValue as int), @dteJobRunDate) 
 
   -- Error coverages past @dteExclude 
   SET @varLogMsg = 'DataIO_ExcludeElectionsTermedWithinXDays: Error coverages past @dteTermExclude' 
 
   UPDATE DataIOMemberCoverage 
   SET  mapErrorCode   = 67 
   WHERE mapJobID    = @intJobID 
    AND mapDirectionFlag  = @intDirectionFlag 
    AND mapErrorCode  IS NULL 
    AND (CONVERT(VARCHAR(10),TerminationDate,101)  < @dteTermExclude 
    OR  CONVERT(VARCHAR(10),CoverageEndDate,101) < @dteTermExclude) 
 
  END 
/************************************************************************* 
 END: Registry Key: DataIO_ExcludeElectionsTermedWithinXDays 
*************************************************************************/ 
 
 
/************************************************************************* 
 BEGIN: Registry Key: DataIO_ExcludeElectionsOlderThanXDays 
*************************************************************************/ 
 DECLARE @dteEffectiveDateExclude datetime 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
     @intJobID, 
     'DataIO_ExcludeElectionsOlderThanXDays', 
     @vcRegValue OUTPUT 
 
 IF(@vcRegValue IS NOT NULL) 
  BEGIN 
   SET  @dteEffectiveDateExclude = DATEADD(d, CAST(@vcRegValue as int) *-1, @dteJobRunDate) 
 
   -- Error coverages past @dteExclude 
   SET @varLogMsg = 'DataIO_ExcludeElectionsOlderThanXDays: Error coverages effective past' +  CAST(@dteEffectiveDateExclude AS VARCHAR) 
 
   UPDATE DataIOMemberCoverage 
   SET  mapErrorCode   = 68 
   WHERE mapJobID    = @intJobID 
    AND mapDirectionFlag  = @intDirectionFlag 
    AND mapErrorCode   IS NULL 
    AND ( CoverageBeginDate  < @dteEffectiveDateExclude 
  OR CoverageChangeDate  < @dteEffectiveDateExclude ) 
 
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
  END 
/************************************************************************* 
 END: Registry Key: DataIO_ExcludeElectionsOlderThanXDays 
*************************************************************************/ 
 
 
/************************************************************************* 
 BEGIN: Registry Key: DataIO_IncludeElectionsInPlanYear 
*************************************************************************/ 
 DECLARE @intPlanYear int 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
    @intJobID, 
     'DataIO_IncludeElectionsInPlanYear', 
     @vcRegValue OUTPUT 
 
 IF(@vcRegValue IS NOT NULL) 
  BEGIN 
 
   -- Error coverages not in Plan Year 
   SET @varLogMsg = 'DataIO_IncludeElectionsInPlanYear: Error coverages not in Plan Year ' + @vcRegValue
 
   UPDATE DataIOMemberCoverage 
   SET  mapErrorCode   = 69 
   WHERE mapJobID    = @intJobID 
    AND mapDirectionFlag  = @intDirectionFlag 
    AND mapErrorCode   IS NULL 
    AND ( CONVERT(VARCHAR(10),TerminationDate,101) <= CAST('01/01/' + @vcRegValue AS DATETIME) 
   OR  CONVERT(VARCHAR(10),CoverageEndDate,101) <= CAST('01/01/' + @vcRegValue AS DATETIME) ) 
 
 
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
  END 
/************************************************************************* 
 END: Registry Key: DataIO_IncludeElectionsInPlanYear 
*************************************************************************/ 
 
 

 
/************************************************************************* 
 BEGIN: Only Include the latest Active Coverage 
*************************************************************************/ 
 SET @varLogMsg = 'Only Include the latest Active Coverage - PendingCoverageFlag = 0' 
 
 UPDATE DataIOMemberCoverage 
 SET  mapErrorCode   = 70 
 FROM DataIOMemberCoverage Cov 
 INNER JOIN ( SELECT [MC].[mapRecordId], Rank() OVER (PARTITION BY [MC].[PlanId],[MC].[MemberID] 
               ORDER BY MC.CoverageChangeDate DESC, MC.EnrollId DESC) AS ActivityRank 
     FROM DataIOMemberCoverage MC 
     WHERE MC.mapJobID    = @intJobId 
      --AND MC.mapClientID   = @intClientId 
      AND MC.mapDirectionFlag  = @intDirectionFlag 
      AND MC.mapErrorCode   IS NULL 
      AND MC.PendingCoverageFlag = 0 
     ) AS Latest 
  ON Latest.mapRecordId = Cov.mapRecordId 
 WHERE Latest.ActivityRank > 1 
 
 
 SET @varLogMsg = 'Only Include the latest Active Coverage - PendingCoverageFlag = 1' 
 
 UPDATE DataIOMemberCoverage 
 SET  mapErrorCode   = 71 
 FROM DataIOMemberCoverage Cov 
 INNER JOIN ( SELECT [MC].[mapRecordId], Rank() OVER (PARTITION BY [MC].[PlanId],[MC].[MemberID] 
               ORDER BY MC.CoverageChangeDate DESC, MC.EnrollId DESC) AS ActivityRank 
     FROM DataIOMemberCoverage MC 
     WHERE MC.mapJobID    = @intJobId 
      --AND MC.mapClientID   = @intClientId 
      AND MC.mapDirectionFlag  = @intDirectionFlag 
      AND MC.mapErrorCode   IS NULL 
      AND MC.PendingCoverageFlag = 1 
     ) AS Latest 
  ON Latest.mapRecordId = Cov.mapRecordId 
 WHERE Latest.ActivityRank > 1 
 
 
 SET @varLogMsg = 'Only Include the latest Active Coverage - PendingCoverageFlag = 2' 
 
 UPDATE DataIOMemberCoverage 
 SET  mapErrorCode   = 72 
 FROM DataIOMemberCoverage Cov 
 INNER JOIN ( SELECT [MC].[mapRecordId], Rank() OVER (PARTITION BY [MC].[PlanId],[MC].[MemberID] 
               ORDER BY MC.CoverageChangeDate DESC, MC.EnrollId DESC) AS ActivityRank 
     FROM DataIOMemberCoverage MC 
     WHERE MC.mapJobID    = @intJobId 
      --AND MC.mapClientID = @intClientId 
      AND MC.mapDirectionFlag  = @intDirectionFlag 
      AND MC.mapErrorCode   IS NULL 
      AND MC.PendingCoverageFlag = 2 
     ) AS Latest 
  ON Latest.mapRecordId = Cov.mapRecordId 
 WHERE Latest.ActivityRank > 1 
/************************************************************************* 
 END: Only Include the latest Active Coverage 
*************************************************************************/ 
 
 
/************************************************************************* 
 BEGIN: Only include the latest Active SalaryValue 
*************************************************************************/ 
 SET @varLogMsg = 'Only Include the latest Active SalaryValue - AnnualSalary' 
 
 UPDATE DataIOSalary 
 SET  mapErrorCode = 73 
 FROM DataIOSalary Sal 
 INNER JOIN ( SELECT [SA].[mapRecordId], Rank() OVER ( PARTITION BY [SA].[SalaryName],[SA].[MemberID] 
                ORDER BY SA.SalaryBeginDate DESC) AS ActivityRank 
     FROM DataIOSalary SA 
     WHERE SA.mapJobID   = @intJobId 
      --AND SA.mapClientID  = @intClientId 
AND SA.mapDirectionFlag = @intDirectionFlag 
      AND SA.mapErrorCode  IS NULL 
      AND SA.SalaryName  = 'AnnualSalary' 
     ) AS Latest 
  ON Latest.mapRecordId = Sal.mapRecordId 
 WHERE Latest.ActivityRank > 1 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 SET @varLogMsg = 'Only Include the latest Active SalaryValue - BenefitBaseSalary' 
 
 UPDATE DataIOSalary 
 SET  mapErrorCode = 74 
 FROM DataIOSalary Sal 
 INNER JOIN ( SELECT [SA].[mapRecordId], Rank() OVER ( PARTITION BY [SA].[SalaryName],[SA].[MemberID] 
                ORDER BY SA.SalaryBeginDate DESC) AS ActivityRank 
     FROM DataIOSalary SA 
     WHERE SA.mapJobID   = @intJobId 
      --AND SA.mapClientID  = @intClientId 
      AND SA.mapDirectionFlag = @intDirectionFlag 
      AND SA.mapErrorCode  IS NULL 
      AND SA.SalaryName  = 'BenefitBaseSalary' 
     ) AS Latest 
  ON Latest.mapRecordId = Sal.mapRecordId 
 WHERE Latest.ActivityRank > 1 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 SET @varLogMsg = 'Only Include the latest Active SalaryValue - HourlyRate' 
 
 UPDATE DataIOSalary 
 SET  mapErrorCode = 75 
 FROM DataIOSalary Sal 
 INNER JOIN ( SELECT [SA].[mapRecordId], Rank() OVER ( PARTITION BY [SA].[SalaryName],[SA].[MemberID] 
                ORDER BY SA.SalaryBeginDate DESC) AS ActivityRank 
     FROM DataIOSalary SA 
     WHERE SA.mapJobID   = @intJobId 
      --AND SA.mapClientID  = @intClientId 
      AND SA.mapDirectionFlag = @intDirectionFlag 
      AND SA.mapErrorCode  IS NULL 
      AND SA.SalaryName  = 'HourlyRate' 
     ) AS Latest 
  ON Latest.mapRecordId = Sal.mapRecordId 
 WHERE Latest.ActivityRank > 1 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
 SET @varLogMsg = 'Only Include the latest Active SalaryValue - HourlyRate2' 
 
 UPDATE DataIOSalary 
 SET  mapErrorCode = 76 
 FROM DataIOSalary Sal 
 INNER JOIN ( SELECT [SA].[mapRecordId], Rank() OVER ( PARTITION BY [SA].[SalaryName],[SA].[MemberID] 
                ORDER BY SA.SalaryBeginDate DESC) AS ActivityRank 
     FROM DataIOSalary SA 
     WHERE SA.mapJobID   = @intJobId 
      --AND SA.mapClientID  = @intClientId 
      AND SA.mapDirectionFlag = @intDirectionFlag 
      AND SA.mapErrorCode  IS NULL 
      AND SA.SalaryName  = 'HourlyRate2' 
     ) AS Latest 
  ON Latest.mapRecordId = Sal.mapRecordId 
 WHERE Latest.ActivityRank > 1 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
/************************************************************************* 
 END: Only Include the latest Active Coverage 
*************************************************************************/ 

/*************************************************************************
 QC#204721 
 BEGIN: Registry Key: DataIO_ExcludeCoverageBeginChangePriorToJobRunDate 
*************************************************************************/ 

 
 EXEC sp_mapGetDBRegValue @intClientID, 
    @intJobID, 
     'DataIO_ExcludeCoverageBeginChangePriorToJobRunDate', 
     @vcRegValue OUTPUT 
 
 IF(ISNULL(@vcRegValue,'0') = '1') 
  BEGIN 
 
 
   -- Error coverages which begin prior to job run date ( 
   SET @varLogMsg = 'DataIO_ExcludeCoverageBeginChangePriorToJobRunDate: Error coverages not in Plan Year ' + @vcRegValue
 
   UPDATE DataIOMemberCoverage 
   SET  mapErrorCode   = '77' 
   WHERE mapJobID    = @intJobID 
    AND mapDirectionFlag  = @intDirectionFlag 
    AND mapErrorCode   IS NULL 
    AND ISNULL(CoverageBeginDate,'01/01/9999') <= @dteJobRunDate 
    AND ISNULL(CoverageChangeDate,'01/01/9999') <= @dteJobRunDate 

 
 
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
  END 
/************************************************************************* 
 QC#204721 
 END: Registry Key: DataIO_ExcludeCoverageBeginChangePriorToJobRunDate 
*************************************************************************/ 
 
 
 
/************************************************************************* 
 BEGIN: Registry Key: DataIO_PreCancelledCoverageDateDays 
*************************************************************************/ 
 EXEC sp_mapGetDBRegValue @intClientID, 
     @intJobID, 
     'DataIO_PreCancelledCoverageDateDays', 
     @vcRegValue OUTPUT 
 
 IF(@vcRegValue IS NOT NULL) 
  BEGIN 
   -- Set CoverageEndDate to @intDays ahead of CoverageBeginDate 
   SET @varLogMsg = 'DataIO_PreCancelledCoverageDateDays: Set CoverageEndDate to ' + CAST(@vcRegValue as varchar) + ' days ahead of CoverageBeginDate' 
 
   UPDATE DataIOMemberCoverage 
   SET  CoverageEndDate  = DATEADD(d, Cast(@vcRegValue as int), CoverageBeginDate) 
   WHERE mapJobID   = @intJobID 
    AND mapDirectionFlag = 0 
    AND DATEDIFF(d,CoverageBeginDate,CoverageEndDate) <= 0 

    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
  END 
/************************************************************************* 
 END: Registry Key: DataIO_ExcludeElectionsTermedWithinXDays 
*************************************************************************/ 
 
 
/************************************************************************* 
 STANDARD JOB LOGIC 
*************************************************************************/ 
SET @varLogMsg = 'Standard Job Logic' 
 
 
IF @intJobTypeID = 210 
 BEGIN 
  EXEC sp_BATL_JobLogic_Standard_834 @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, @intAuditMode, @intTrackChanges 
 END 
ELSE 
 
 BEGIN 
  EXEC sp_BATL_JobLogic_Standard  @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, @intAuditMode, @intTrackChanges  ,@intDirectionFlag 
 END 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/************************************************************************* 
 CUSTOM JOB LOGIC 
*************************************************************************/ 
SET @varLogMsg = 'Custom Job Logic' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'sp_BATL_CustomJobLogic', 
       @vcRegValue OUTPUT 
 
IF(@vcRegValue IS NOT NULL) 
 BEGIN 
  SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intSystemID as varchar) + ', ' + CAST(@intJobRunLogID as varchar) 
       + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar) 
 
  SET  @varLogMsg = 'Parameter list for sp_BATL_CustomJobLogic :' + @varParamList 
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
  SET @varLogMsg = 'Custom Job Logic' 
  EXEC sp_br_ExecuteJobLogic  @intClientID, @intJobID, 'sp_BATL_CustomJobLogic', @varParamList, @intError OUTPUT 
 
 
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 END 
 
/************************************************************************* 
 QC #188477
 BEGIN: Registry Key: EnableStandardConversions 
*************************************************************************/ 
DECLARE @intCurrentJobRunLogID as int
 
EXEC sp_mapGetDBRegValue 
 	@intClientID, 
        @intJobID, 
     	'EnableStandardConversions', 
     	@vcRegValue OUTPUT 
 
 IF(@vcRegValue IS NOT NULL) 
  BEGIN 
    IF(@vcRegValue='1')
    BEGIN
    	-- Retrieve Current Job Run ID
    	EXEC sp_mapGetDBRegValue
    		@intClientID, 
    		@intJobID, 
    		'CurrentJobRunLogID', 
    		@vcRegValue OUTPUT 
 
     	IF(@vcRegValue IS NOT NULL) 
  	BEGIN 
  	  SET @intCurrentJobRunLogID = Cast(@vcRegValue as int)
  	  -- Call Conversion Logic
  	  EXEC sp_DataIO_Conversion_ForJobTables @intClientID, @intJobID, @intCurrentJobRunLogID
  	END 
 
    END
 
  END 
/************************************************************************* 
 END: Registry Key: EnableStandardConversions 
*************************************************************************/ 
 
 
/************************************************************************* 
 STANDARD TRACK CHANGE LOGIC 
*************************************************************************/ 
SET @varLogMsg = 'Standard Track Change Logic' 
 
IF @intTrackChanges = 1 
 BEGIN 
  IF @intJobTypeID <> 210 
   BEGIN 
    EXEC sp_BATL_TrackChange_Standard   @intClientID, @intJobID, 0,@intJobRunLogID, @intTestMode, @intAuditMode, 0 
   END 
  /* 
  IF @intJobTypeID = 210 
   BEGIN 
    EXEC sp_TrackChanges_834_DataIO_Standard  @intClientID, @intJobID, @intJobRunLogID, @intTestMode, @intAuditMode, @intTrackChanges 
   END 
  */ 
 END 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/************************************************************************* 
 CUSTOM TRACK CHANGE LOGIC 
*************************************************************************/ 
SET @varLogMsg = 'Custom Track Change Logic' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'sp_BATL_CustomTrackChange', 
       @vcRegValue OUTPUT 
 
IF @intTrackChanges = 1 
 BEGIN 
  IF(@vcRegValue IS NOT NULL) 
   BEGIN 
    SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intJobRunLogID as varchar) 
          + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar) 
 
    SET  @varLogMsg = 'Parameter list for sp_BATL_CustomTrackChange :' + @varParamList 
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
    SET @varLogMsg = 'Custom Track Change Logic' 
    EXEC sp_br_ExecuteJobLogic  @intClientID, @intJobID, 'sp_BATL_CustomTrackChange', @varParamList, @intError OUTPUT 
 
 
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
   END 
 END 
 
 /************************************************************************* 
 BEGIN: Registry Key: Validate Record Count
*************************************************************************/ 
Declare @AbortStatement VarChar (max)
Declare @AbortRowCount Int

EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'AbortRowCount', 
       @vcRegValue OUTPUT 

Set @AbortRowCount = cast (@vcRegValue  As int)

EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'AbortRowCountStatement', 
       @vcRegValue OUTPUT 
 
Set @AbortStatement = @vcRegValue

If @AbortRowCount Is Not Null
Begin
	Set @varLogMsg = 'Validate Record Count' 

	Declare @Res Table (RCount Int)
	Declare @RowCount int
	Declare @ErrorStatement VarChar (255)

	Set @AbortStatement = Replace (@AbortStatement,'@intJobsID',cast (@intJobID As varchar))
	Set @AbortStatement = Replace (@AbortStatement,'@intJobID',cast (@intJobID As varchar))

	Insert Into @Res
	Exec (@AbortStatement)

	Select @RowCount  = RCount From @Res
	If @RowCount> @AbortRowCount
	Begin
		Set @ErrorStatement = 'Row count (' + Cast (@RowCount As VarChar) + ') exceeds threshhold row count (' + Cast (@AbortRowCount As VarChar) + ').'
		RaisError (@ErrorStatement, 16, 1)
	End

	Exec  sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
End

/************************************************************************* 
 END: Registry Key: Validate Record Count
*************************************************************************/ 



/************************************************************************* 
 ARCHIVE LOGIC OUTBOUND 
*************************************************************************/ 
SET @varLogMsg = 'Archive Logic Outbound' 
 
 
 
IF @intJobTypeID IN (201, 202, 203) 
 BEGIN 
 EXEC sp_BATL_Archive_ESO @intClientID, @intJobID, @intSystemID, 0 
 END 
ELSE 
IF @intJobTypeID = 210 
 BEGIN 
 EXEC sp_BATL_834Archive  @intClientID, @intJobID, @intSystemID, 0 
 END 
ELSE 
 BEGIN 
 EXEC sp_BATL_Archive  @intClientID, @intJobID, @intSystemID, 0 
 END 
 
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
UPDATE          mapFileLoadLog 
SET 
CompletedDateTime = GetDate(), 
LoadSuccess = 1, 
ArchiveFileLoadLogID = (SELECT ISNULL(Value,'-1') FROM mapJobsRegistry WHERE  mapJobsID   = @intJobID  AND KeyValue   = 'RestoreArchiveFromLoadLogID') 
 
WHERE mapFileLoadLogID = @intJobRunLogID 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 
/************************************************************************* 
 UPDATE RestoreArchiveFromLoadLogID Registry Key 
 
 QC #190215 - Added If (@intTestMode = 0) Clause 
*************************************************************************/ 

SET @varLogMsg = 'Update the RestoreArchiveFromLoadLogID Registry Key TestMode = ' + Cast(@intTestMode as varchar)

IF(@intTestMode = 0)
BEGIN

	DELETE FROM mapJobsRegistry Where  mapJobsID   = @intJobID  AND KeyValue   = 'RestoreArchiveFromLoadLogID' 

	INSERT INTO mapJobsRegistry 
	   (mapEmployersID, mapJobsID, KeyValue, Value, DataChangeDate, AuditLogonID) 
	SELECT 
	 @intClientID, @intJobID, 'RestoreArchiveFromLoadLogID', @intJobRunLogID, GetDate(), 'MCC' 

END 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
END TRY 
 
 BEGIN CATCH 
 
      --Get the SP Name 
   SELECT @varSPName = OBJECT_NAME(@@PROCID) 
 
   -- Store the Error Message in the var 
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar) 
 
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
