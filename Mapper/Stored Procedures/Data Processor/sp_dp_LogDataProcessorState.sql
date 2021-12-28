CREATE PROCEDURE stage.sp_dp_LogDataProcessorState
								(
								@intJobsID 	as int,
								@intFileLoadLogID as int,
								@intMapDataProcessorID as int,
								@varDataProcessorCommand as varchar(50),
								@varDataProcessorDetails as varchar(255),
								@intDetailLevel as int = 0,
								@intStepCountOverride as int = -1,
								@intErr	as int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will insert a record into mapDataProcessorMonitor to log the progress of a Mapper Job

Inputs  :   JobID
			FileLoadLogID
			mapDataProcessorID
			DataProcessorCommand	Can be a DP Command Name or a Stored procedure name
			DataProcessorDetails	Detailed description of step executed
			DetailLevel				Set to 0 to log always, Set to 1 to log only when DP_LogDetail = 1
			StepCountOverride		Set to -1 for next step count, otherwise set step count to value
									passed in
									
			intErr					Set to @@ERROR by calling procedure for error trapping if needed
			
Returns :   None

Authors	:	Richard W Collins		03/31/2006

History:	Richard W Collins		03/31/2006		TD #922 (BAEDI)

			Richard W Collins		06/16/2006		TD #922 (BAEDI)
			Added Error handling using @intErr to contain @@ERROR 
			from calling procedure
			
			
Notes:		

Sample:

	DECLARE @intJobsID					int
	DECLARE @intFileLoadLogID 			int
	DECLARE @intMapDataProcessorID 		int
	DECLARE @varDataProcessorCommand	varchar(50)
	DECLARE @varDataProcessorDetails	varchar(255)
	DECLARE	@intDetailLevel				int
	DECLARE	@intStepCountOverride		int
	DECLARE	@intErr						int
		
	SET 	@intJobsID 					= xx
	SET 	@intFileLoadLogID 			= xxx
	SET		@intMapDataProcessorID		= 0
	SET 	@varDataProcessorCommand  	= 'xxx'
	SET 	@varDataProcessorDetails  	= 'xxxx'
	SET		@intDetailLevel 			= 0
	SET		@intStepCountOverride 		= -1
	SET		@intErr 					= 0
	
	EXEC sp_dp_LogDataProcessorState		@intJobsID, @intFileLoadLogID, @intMapDataProcessorID, 
											@varDataProcessorCommand, @varDataProcessorDetails, @dteCommandCompletion, @intDetailLevel
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSysErrMessage		varchar(255)
DECLARE	@varSPName				varchar(255)

DECLARE @dteCommandCompletion	datetime
DECLARE @intStepCount			int
DECLARE @intJobType				int
DECLARE @intEmployersID			int

DECLARE @varLogDetail			varchar(10)
DECLARE @varDebugPrint			varchar(10)
DECLARE @varDebugPrintSQL		varchar(7500)
DECLARE @varDebugPrintSQLKey	varchar(25)
Declare @intClientID			int


/*

	DECLARE @intJobsID					int
	DECLARE @intFileLoadLogID 			int
	DECLARE @intMapDataProcessorID 		int
	DECLARE @varDataProcessorCommand	varchar(50)
	DECLARE @varDataProcessorDetails	varchar(255)
	DECLARE	@intDetailLevel				int
	DECLARE	@intStepCountOverride		int
	DECLARE	@intErr						int
	
	SET 	@intJobsID 					= xx
	SET 	@intFileLoadLogID 			= xxx
	SET		@intMapDataProcessorID		= 0
	SET 	@varDataProcessorCommand 	= 'xxx'
	SET 	@varDataProcessorDetails  	= 'xxxx'
	SET 	@dteCommandCompletion 		= getdate()
	SET		@intDetailLevel 			= 0
	SET		@intStepCountOverride 		= -1
	SET		@intErr 					= 0

	
*/

SET NOCOUNT ON

/*************************************************************************
	Check for any errors passed in from the calling sp and raise them
	halting execution
*************************************************************************/	
IF(IsNull (@intFileLoadLogID,-1) = -1)
Begin

		Select @intClientID = mapEmployersID
		From mapJobs
		Where mapJobsID = @intJobsID

		Exec sp_mapGetDBRegValue @intClientID,
								 @intJobsID,
								 'CurrentJobRunLogID',
								 @intFileLoadLogID Output

		Set @intFileLoadLogID = IsNull (@intFileLoadLogID,-1)
End

IF(@intErr != 0)
BEGIN

	SET @varSPName = @varDataProcessorCommand 
	SET @varMessage = LEFT('ERROR ' + Cast(@intErr as varchar) + ' in ' + @varDataProcessorDetails,255)
	

	INSERT INTO mapDataProcessorMonitor (mapJobsID, mapFileLoadLogID, mapDataProcessorID, DataProcessorCommand, DataProcessorDetails, CommandCompletionDateTime, StepCount, DetailLevel)
	SELECT @intJobsID, @intFileLoadLogID, @intMapDataProcessorID, @varDataProcessorCommand , @varMessage, @dteCommandCompletion, 0 as StepCount, 0 as DetailLevel
	
	SELECT @varSysErrMessage = Left(Text,255)
	FROM	sys.messages
	WHERE	message_id = @intErr
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = ISNULL(@varSPName,'') + ' :: ' + ISNULL(@varSysErrMessage,'') + ' :: ' + ISNULL(@varDataProcessorDetails,'')
	RAISERROR(@varMessage, 16, 1)
	
	RETURN
END

SET @dteCommandCompletion = getdate()

/*************************************************************************
	Get Job Type and EmployersID
*************************************************************************/	
SELECT 	@intJobType = mapJobsTypeID,
		@intEmployersID = mapEmployersID
FROM	mapJobs
WHERE	mapJobsID = @intJobsID


/*************************************************************************
	Determine if we are logging detailed debugging information to the
	mapDataProcessorMonitor table
*************************************************************************/	
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DP_LogDetail', @varLogDetail OUTPUT

IF(ISNULL(@varLogDetail,'') = '')
  EXEC sp_dp_GetDataProcessorRegistryKeyValue @intJobType, 'DP_LogDetail', @varLogDetail OUTPUT	

									
/*************************************************************************
	Insert new record into mapDataProcessorMonitor
	(Unless we are not logging detailed information per the registry key)
*************************************************************************/
IF(ISNULL(@varLogDetail,'0') != '0' OR @intDetailLevel != 1)
BEGIN
		
	/*************************************************************************
		Override step count if specified.
	*************************************************************************/		
	IF(@intStepCountOverride != -1)
			SET @intStepCount = @intStepCountOverride
	ELSE
		BEGIN
			/*************************************************************************
				Get Next Step Count 
			*************************************************************************/	
			SELECT 	TOP 1 	@intStepCount = ISNULL(StepCount,0)
			FROM	mapDataProcessorMonitor
			ORDER BY 
					mapDataProcessorMonitorID DESC
						
			SET 	@intStepCount = @intStepCount - ((1000) * (@intDetailLevel-1)) + (1 * @intDetailLevel)
			
			IF(@intDetailLevel = 0)
				SET 	@intStepCount = Cast((@intStepCount / 1000) as int) * 1000
		END	
		
	/*************************************************************************
	Insert new record into mapDataProcessorMonitor
	*************************************************************************/	
			
	INSERT INTO mapDataProcessorMonitor (mapJobsID, mapFileLoadLogID, mapDataProcessorID, DataProcessorCommand, DataProcessorDetails, CommandCompletionDateTime, StepCount, DetailLevel)
	SELECT @intJobsID, @intFileLoadLogID, @intMapDataProcessorID, @varDataProcessorCommand, @varDataProcessorDetails, @dteCommandCompletion, @intStepCount, @intDetailLevel
END


/*************************************************************************
	Debug Print (if job registry key is present)
*************************************************************************/

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DP_DebugPrintAll', @varDebugPrintSQL OUTPUT

IF(ISNULL(@varDebugPrint,'0') = '1')
	PRINT @varDataProcessorCommand + ' ' + @varDataProcessorDetails + ' ' + cast(@dteCommandCompletion as varchar) + ' ' + cast(@intStepCount as varchar) + ' ' + cast(@intDetailLevel as varchar)


/*************************************************************************
	Execute Debug SQL for Detail Level 0 if needed
*************************************************************************/
IF(@intDetailLevel = 0)
BEGIN
	/*************************************************************************
		Debug SQL (Step Count)
	*************************************************************************/
	SET @varDebugPrintSQLKey = 'DP_DebugSQL[' + cast(@intStepCount as varchar) + ']'
	
	EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, @varDebugPrintSQLKey, @varDebugPrintSQL OUTPUT
	
	
	IF(ISNULL(@varDebugPrintSQL,'') != '')
		EXEC (@varDebugPrintSQL)
		
	
	/*************************************************************************
		Debug SQL All Data Processor Log Steps
	*************************************************************************/
	
	SET @varDebugPrintSQLKey = 'DP_DebugSQLAll'
	
	EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, @varDebugPrintSQLKey, @varDebugPrintSQL OUTPUT
	
	IF(ISNULL(@varDebugPrintSQL,'') != '')
		EXEC (@varDebugPrintSQL)
		
END	

	/*************************************************************************
		Update DataChangeDate of Jobs Queue row to prevent Long Running jobs triggering alert unless stuck.
	*************************************************************************/
	
	Update mapJobsQueue
		Set DataChangeDate = GetDate()
	From mapJobsQueue
	Where mapJobsId = @intJobsID
		And Status like '5%'

	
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
			WHEN 1 THEN 'Error There was a Problem Inserting a new record into mapDataProcessorMonitor'
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
