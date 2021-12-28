create procedure stage.sp_dp_Interface_Proprietary_AncientHistory
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intLogLoadID 		as int,
								@intTestMode 		as int,
								@intAuditMode 		as int,
								@intTrackChanges 	as int,
								@intNextYearMode 	as int,
								@intJobType   		as int
								)
		

AS


/******************************************************************
Purpose :	This Procedure is called following the data processor to perform
			a standard Proprietary pull using the Ancient History tables AND the RestoreArchiveFromLoadLogID

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		11/15/2007	TD #2654 (BAEDI) and ITG #67960

History:	Richard W Collins		10/23/2008	
			Added sp_br_DeleteArchiveTablesForJob to RestoreArchiveFromLoadLogID = -1
			
			Richard W Collins		04/14/2009	TD #3443 (BAEDI) and ITG #102768
			Added Zero pad call
			
Notes:		

Sample:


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

EXEC sp_dp_Interface_Proprietary_AncientHistory	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges, @intNextYearMode
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varParamList			varchar (200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE @varLogComment			varchar(255)

DECLARE	@intADOHFileLoadLogID	int
DECLARE	@varOverrideFileLoadID	varchar (10)
DECLARE	@varPreserveArchives	varchar (10)
DECLARE	@varJobKeyValue			varchar(255)
DECLARE @bitRestore				bit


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

SET @varInterfaceSPName = 'sp_dp_Interface_Proprietary_AncientHistory'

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
	


/**********************************
	Look up the most recent mapFileLoadLogID 
	OR
	Use the Job Registry Key RestoreArchiveFromLoadLogID to look up mapFileLoadLogID
**********************************/
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'RestoreArchiveFromLoadLogID', @varOverrideFileLoadID OUTPUT


IF 	ISNULL(@varOverrideFileLoadID,0) = 0
	BEGIN
		-- Retrieve the most recent mapFileLoadLogID
		-- and restore the archives from history
		EXEC sp_br_RestoreArchiveFromAncientHistory	@intJobsID,	0

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Restore the archives from history'

	END

ELSE

BEGIN

	SET @bitRestore	= 1
	-- Check History first for mapFileLoadLogID
	IF(NOT EXISTS(SELECT mapFileLoadLogID from mapFileLoadLog WHERE mapJobsID = @intJobsID and mapFileLoadLogID = @varOverrideFileLoadID))
		BEGIN
			-- Added to allow a minus one value to not restore any history
			-- (runs the file as if no history exists)
			IF(Cast(@varOverrideFileLoadID as int) != -1)
			BEGIN
				SET @intError = 14
				GOTO ERRORHANDLER		
			END
			ELSE
			BEGIN
				SET @bitRestore	= 0
				-- Clear ArchiveDataOut to ensure blank archives are used
				EXEC sp_br_DeleteArchiveTablesForJob @intEmployersID, @intJobsID
				
				SET  @varLogComment = 'Run interface against empty archives'
				
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLogComment
			END
				
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Archives not restored from history (empty)'
			

		END

	IF(@bitRestore = 1)
	BEGIN
	-- Restore the archives from history using the regkey.
		EXEC	sp_br_RestoreArchiveFromAncientHistory	@intJobsID,	@varOverrideFileLoadID

		SET  @varLogComment = 'Restore the archives from history using mapFileLoadLogID = ' + cast(@varOverrideFileLoadID as varchar)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLogComment
	END		

END	-- IF ISNULL(@varOverrideFileLoadID,0) = 0 


						
/*************************************************************************
	Execute Job Specific Logic
	Parameter List = @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode
	
	Execute this stored procedure once per Code Section
*************************************************************************/
SET @varParamList = ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', ' + CAST(@intLogLoadID as varchar) + ', ' + 
						CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)
					
SET  @varLog = 'Parameter list for sp_JobLogic :' + @varParamList
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName,@varLog 				


EXEC sp_br_ExecuteJobLogic 		@intEmployersID, 
								@intJobsID, 
								'sp_JobLogic',  	
								@varParamList,
								@intError OUTPUT

IF(@intError > 0)
	BEGIN
		SET	@intError = 8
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
	REGISTRY KEY:	sp_JobLogic_Archive
	
	If sp_JobLogic_Archive = 0 or sp_JobLogic_Archive is not present then Archive data 
	If sp_JobLogic_Archive = 1 do not archive data (call is made within sp_JobLogic)
	
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'sp_JobLogic_Archive', @varJobKeyValue OUTPUT

IF ISNULL(@varJobKeyValue,'1') != '0' 
	BEGIN
		
		/*************************************************************************
			Archive Data for Job using Ancient History
		*************************************************************************/
		EXEC sp_br_ArchiveDataOut_AncientHistory	@intEmployersID,
													@intJobsID,
													@intTestMode,
													1,
													1
													

									
		IF @@ERROR != 0 
			BEGIN
				SET	@intError = 13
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


			
/****************************************************	
	Retrieve the most recent mapFileLoadLogID
	and save it to the RestoreArchiveFromLoadLogID Registry Key
****************************************************/
IF(@intTestMode = 0)
BEGIN

	SELECT TOP 1 	@intADOHFileLoadLogID = FLL.mapFileLoadLogID
	FROM 	mapFileLoadLog FLL
	WHERE	FLL.mapJobsID = @intJobsID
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
					UPDATE	MJR
					SET		MJR.[Value] = Cast(@intADOHFileLoadLogID as varchar)
					FROM	mapJobsRegistry MJR
					WHERE	MJR.[mapJobsID] = @intJobsID
					AND		KeyValue = 'RestoreArchiveFromLoadLogID'
				END
			ELSE
				BEGIN
					-- Insert Job Registry key if none exists.
					Insert Into mapJobsRegistry (mapEmployersID, mapJobsID, KeyValue, Value)
					SELECT	@intEmployersID, @intJobsID, 'RestoreArchiveFromLoadLogID', Cast(@intADOHFileLoadLogID as varchar)
				END

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLogComment, 0, -1, @@ERROR

		END	-- File Load LogID 
	
END	-- If TestMode = 0	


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
