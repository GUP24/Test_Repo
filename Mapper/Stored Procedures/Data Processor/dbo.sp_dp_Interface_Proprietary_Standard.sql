CREATE PROCEDURE stage.sp_dp_Interface_Proprietary_Standard
								(
								@intEmployersID as int, 
								@intJobsID 	as int,
								@intLogLoadID as int,
								@intTestMode as int,
								@intAuditMode as int,
								@intTrackChanges as int,
								@intNextYearMode as int,
								@intJobType   as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a standard Proprietary Data extraction for all employers

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
			NextYearMode
		
Returns :   None

Authors	:	Richard W Collins		03/28/2006

History:	Richard W Collins		03/28/2006	
			Created per TD #922 to be called from DP.NET
			- Added parameters now passed in from DP.NET
			- Removed Link Server, Job Prefs, LoadLogID, camTables and xxxCampus Table stored procedure calls
			
			Richard W Collins		06/12/2006	TD #922 (BAEDI)
			- Added feature to set sp_JobLogic = -1 to halt execution for debugging
			
			Richard W Collins		06/29/2006	TD #922 (BAEDI)
			- Added support for job registry key sp_JobLogic_Archive
			
			Richard W Collins		08/01/2006	TD #922 (BAEDI)
			- Added BAFF 4.0, Pre BAFF 4.0 and BAFF 6.6 calls
			
			Richard W Collins		05/14/2007	TD #2265 (BAEDI) and ITG #53925
			- Added Job Type #12 support (Multi-Level products in BAFF 5.0 format)
			
			Bobby Viall				10/10/2007  TD #922 (BAEDI)
			- Added Job Type #2 support (CoPERA (PERA Consolidation Logic))
			
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intLogLoadID 			int
	DECLARE @intTestMode 			int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE	@intNextYearMode  		int
	DECLARE @intJobType 			int
	
	

	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intLogLoadID 		= -1
	SET 	@intTestMode 		= 1
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intNextYearMode 	= 0	
	SET		@intJobType 		= 4

EXEC sp_dp_Interface_Proprietary_Standard	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges, @intNextYearMode
									
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varParamList			varchar(200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE	@varJobKeyValue			varchar(255)

/*

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intLogLoadID 			int
	DECLARE @intTestMode 			int
    DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE	@intNextYearMode  		int

	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intLogLoadID 		= -1
	SET 	@intTestMode 		= 1
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intNextYearMode 	= 0
	
	
*/

SET NOCOUNT ON

SET @varInterfaceSPName = 'sp_dp_Interface_Proprietary_Standard'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'StepCount to Zero', 0, 0

/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Clear mapErrors Table'


/*************************************************************************
	REGISTRY KEY:	DeleteDuplicatePPCCampus
	
	Delete Duplicated records from PendingPersCoverageCampus
	
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DeleteDuplicatePPCCampus', @varJobKeyValue OUTPUT

IF ISNULL(@varJobKeyValue,'0') = '1' 
	BEGIN
		
		EXEC sp_br_Delete_Duplicate_Pending_Coverage_Records	@intEmployersID, 
																@intJobsID								
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Delete Duplicate Pending Coverage Records from PendingPersCoverageCampus'				
	END

/**********************************************************************************************************
							Pre BAFF 4.0 SECTION
**********************************************************************************************************/
IF(@intJobType = 10)
BEGIN
	/*************************************************************************
		Move data from xxxCampus tables to xxx40 Tables (PersonsCampus to Persons45)
	*************************************************************************/									
	exec sp_dt_Out_MapperCampusToMapper			@intEmployersID,
												@intJobsID,
												1,
												1,
												1,
												1,
												1,
												1
	
										
	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 2
			GOTO 	ERRORHANDLER
		END
		
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Move data from xxxCampus tables to xxx Tables (PersonsCampus to Persons)'	
END

/**********************************************************************************************************
							BAFF 4.0 SECTION
**********************************************************************************************************/
IF(@intJobType = 9)
BEGIN
	/*************************************************************************
		Move data from xxxCampus tables to xxx45 Tables (PersonsCampus to Persons45)
	*************************************************************************/									
	exec sp_get_Mapper40_Tables			@intEmployersID,
										@intJobsID
	
										
	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 2
			GOTO 	ERRORHANDLER
		END
		
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Move data from xxxCampus tables to xxx40 Tables (PersonsCampus to Persons40)'	
END



/**********************************************************************************************************
							BAFF 4.5 SECTION
**********************************************************************************************************/
IF(@intJobType = 5)
BEGIN
	/*************************************************************************
		Move data from xxxCampus tables to xxx45 Tables (PersonsCampus to Persons45)
	*************************************************************************/									
	exec sp_get_Mapper45_Tables			@intEmployersID,
										@intJobsID
	
										
	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 2
			GOTO 	ERRORHANDLER
		END
		
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Move data from xxxCampus tables to xxx45 Tables (PersonsCampus to Persons45)'	
END



/**********************************************************************************************************
							BAFF 5.0 SECTION
**********************************************************************************************************/
IF(@intJobType = 2 OR @intJobType = 4 OR @intJobType = 12)
BEGIN
	/*************************************************************************
		Move data from xxxCampus tables to xxx50 Tables (PersonsCampus to Persons50)
	*************************************************************************/									
	exec sp_get_Mapper50_Tables			@intEmployersID,
										@intJobsID
	
										
	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 2
			GOTO 	ERRORHANDLER
		END
		
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Move data from xxxCampus tables to xxx50 Tables (PersonsCampus to Persons50)'	
	
END


/**********************************************************************************************************
							BAFF 6.6 SECTION
**********************************************************************************************************/
IF(@intJobType = 11)
BEGIN
	/*************************************************************************
		Move data from xxxCampus tables to xxx50 Tables (PersonsCampus to Persons50)
	*************************************************************************/									
	exec sp_dt_Out_MapperCampusToMapper66			@intEmployersID,
													@intJobsID,
													1,
													1,
													1,
													1,
													1,
													1,
													1
	
										
	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 2
			GOTO 	ERRORHANDLER
		END
		
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Move data from xxxCampus tables to xxx50 Tables (PersonsCampus to Persons50)'	
	
END


/*************************************************************************
	Delete Mapper Tables (DataOut and ArchiveDataOut)
*************************************************************************/									

EXEC sp_br_DeleteTablesForJob  @intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Delete DataOut and Archive DataOut Tables'	
	


/*************************************************************************
	Consolidate Pending Coverages for EOI
*************************************************************************/
EXEC sp_br_Consolidate_Pending_And_PersonCoverage_Tables	@intEmployersID, @intJobsID

									
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Consolidate Pending Coverages for EOI'	
	

/*************************************************************************
	Execute Job Specific Logic
	Parameter List = @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges
	This should include all of the following:
	1. Dynamic Mapping (or DataOut Stored Procedure)
	2. Track Changes
	3. Header/Trailer Logic
	4. Conversions, Formatting, ZeroPad, etc.
*************************************************************************/
SET @varParamList = ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', ' + CAST(@intLogLoadID as varchar) + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)
					
SET  @varLog = 'Parameter list for sp_JobLogic :' + @varParamList
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName,@varLog 	

EXEC sp_br_ExecuteJobLogic 		@intEmployersID, 
								@intJobsID, 
								'sp_JobLogic',  	
								@varParamList,
								@intError OUTPUT

IF(@intError > 0)
	BEGIN
		SET	@intError = 4
		GOTO ERRORHANDLER
	END
	
IF(@intError = -1)
	BEGIN
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'DEBUG HALT prior to execution of JobLogic', 0, 0
		RAISERROR('DEBUG HALT prior to execution of JobLogic', 16, 1)
		RETURN
	END	
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0,@varInterfaceSPName, 'Completed Job Logic Stored Procedure'	
		


/*************************************************************************
	REGISTRY KEY:	sp_JobLogic_Archive
	
	If sp_JobLogic_Archive = 0 or sp_JobLogic_Archive is not present then Archive data 
	If sp_JobLogic_Archive = 1 do not archive data (call is made within sp_JobLogic)
	
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'sp_JobLogic_Archive', @varJobKeyValue OUTPUT

IF ISNULL(@varJobKeyValue,'0') != '1' 
	BEGIN
		
		/**********************************************************************************************	
				Log the Changes if we are not running in Test Mode
		**********************************************************************************************/
		EXEC sp_br_ArchiveDataOut	@intEmployersID, 
									@intJobsID,
									@intTestMode,
									@intLogHistory	= 1,
									@intLogErrorsToArchive = 1
									
		IF @@ERROR != 0
		BEGIN
			SET	@intError = 5
			GOTO ERRORHANDLER
		END
							

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'ArchiveDataOut'	
	END


/*************************************************************************
Zero Pad
*************************************************************************/

--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Zero Pad'
		

/*************************************************************************
	UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	
	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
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
		SET @intError = 7
		GOTO ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Update FileName'	

/*************************************************************************
	Conclude Job Logging to mapDataProcessorMonitor
*************************************************************************/
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Step Count END', 0, 0

RETURN


ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error Deleting the Error Table'
			WHEN 2 THEN 'Error getting xxxCampus tables to xxx50 Tables'
			WHEN 3 THEN 'Error Consolidating Pending Coverages for EOI'
			WHEN 4 THEN 'Error calling the stored procedure called from Job Registry Key sp_JobLogic'
			WHEN 5 THEN 'Error Archiving the DataOut'
			WHEN 6 THEN 'Problem Updating the FileLoadLogID'
			WHEN 7 THEN 'Problem Updating the FileName'
			WHEN 8 THEN 'Error Deleting the DataOut or ArchiveDataOut Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN




go
dba.stagetodbo
go
