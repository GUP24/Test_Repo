create procedure stage.sp_dp_pb_BAFF_Standard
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
Purpose :	This Proc will do a standard BAFF Pull from Plane.biz tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala							04/18/2008	

History:	Gopala							10/30/2008	Modified
														Modified to use sp_pb_pbBAFFxxxxx stored procedures
														instead of sp_pb_BAFFxxxxx stored procedures. 
												
												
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
			SET 	@intJobType 		= 1100

EXEC sp_dp_pb_BAFF_Standard	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges, @intNextYearMode,  @intJobType
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varLog					varchar(255)
DECLARE @varParamList			varchar(255)
DECLARE @varInterfaceSPName		varchar(50)

DECLARE	@varJobKeyValue			varchar(255)
DECLARE	@intADOHFileLoadLogID	int
DECLARE	@varOverrideFileLoadID	varchar (10)
DECLARE	@varPreserveArchives	varchar (10)


/*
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
	SET 	@intJobType 		= 1100
*/

SET NOCOUNT ON

SET @varInterfaceSPName = 'sp_dp_pb_BAFF_Standard'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'StepCount to Zero', 0, 0

/**********************************************************************************************************
				Delete the BAFF Tables entries for the job
**********************************************************************************************************/
exec sp_Delete_pbBAFF_DATAOUT_Tables 	@intJobsID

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

/**********************************************************************************************************
							BAFF 4.0 SECTION
**********************************************************************************************************/
SET @varLog = 'sp_dp_pb_pbBAFF_Standard'

/*************************************************************************
Move the information from Plane.biz tables to DataOutBAFF tables
*************************************************************************/
-- Employees
EXEC sp_pb_pbBAFFEmployeeSelect		@intEmployersID, 
									@intJobsID,
									@intLogLoadID
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1101
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from pbTables to DOpbBAFFEmployees'		

-- Employee Coverage 
-- Registry key is to check to see if we are creating a BEFORE (Current elections) or 
-- AFTER (New elections) - since they are obtained from different tables in Plane.biz
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'pbBeforeElections', @varJobKeyValue OUTPUT

IF ISNULL(@varJobKeyValue,'0') = '1' 
		EXEC sp_pb_pbBAFFEmpCoverageSelectCoreCurrent	@intEmployersID, 
													@intJobsID,
													@intLogLoadID
ELSE
		EXEC sp_pb_pbBAFFEmpCoverageSelectCore		@intEmployersID, 
													@intJobsID,
													@intLogLoadID
										
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1102
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from pbTables to DOpbBAFFEmployeeCoverage'		

-- Dependents
EXEC sp_pb_pbBAFFDepOnlyInfoSelect		@intEmployersID, 
										@intJobsID,
										@intLogLoadID
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1103
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from pbTables to DOpbBAFFDependents'		

-- Dependent Coverage
-- Registry key is to check to see if we are creating a BEFORE (Current elections) or 
-- AFTER (New elections) - since they are obtained from different tables in Plane.biz
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'pbBeforeElections', @varJobKeyValue OUTPUT

IF ISNULL(@varJobKeyValue,'0') = '1' 
		EXEC sp_pb_pbBAFFDepCoverageSelectCoreCurrent	@intEmployersID, 
													@intJobsID,
													@intLogLoadID
ELSE
		EXEC sp_pb_pbBAFFDepCoverageSelectCore		@intEmployersID, 
													@intJobsID,
													@intLogLoadID

													
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1104
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'MMove data from pbTables to DOpbBAFFDependentCoverage'		

/**********************************
	Creating MapperIDs
**********************************/

EXEC sp_pb_pbBAFF_MapperID 		@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1106
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Create MapperIDs'


/****************************************
	Change all OptionsID to 99 by Default
*****************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'pbDefaultOptOutsTo99', @varJobKeyValue OUTPUT

IF ISNULL(@varJobKeyValue,'0') = '0' 
		BEGIN
			UPDATE EC
			SET OptionsID = '99'
			FROM	DataOutBAFFEmployeeCoverage EC
			WHERE	EC.[mapJobsID] = @intJobsID
			AND	EC.[OptionsID] IN ('97','98')

			UPDATE DC
			SET OptionsID = '99'
			FROM	DataOutBAFFDependentCoverage DC
			WHERE	DC.[mapJobsID] = @intJobsID
			AND	DC.[OptionsID] IN ('97','98')
		END


/**********************************
	Copy DO BAFF to DO Single BAFF Tables
**********************************/
--Move the records into the DataOutSingleBAFF Tables
/*
EXEC sp_br_CopyBAFFtoSingleBAFFTables	@intJobsID 				= @intJobsID,
										@intUpdateCore834Values = 1
									
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1120
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Copy DO BAFF to DO Single BAFF Tables'
*/	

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
	Execute Job Specific Logic - if any
	Parameter List = @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges
*************************************************************************/
SET @varParamList = ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', ' + CAST(@intLogLoadID as varchar) + ', ' + CAST(@intTestMode as varchar) + ', ' + 
					CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)

SET  @varLog = 'Parameter list for sp_JobLogic :' + @varParamList

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

EXEC sp_br_ExecuteJobLogic 		@intEmployersID, 
								@intJobsID, 
								'sp_JobLogic',  	
								@varParamList,
								@intError OUTPUT
								
IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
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
	BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID
					
					
IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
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
		SET @intError = 3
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
		SET @intError = 4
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
			WHEN 1101 	THEN 'Error Moving data from EM Plane.biz to DataOutBAFF'
			WHEN 1102 	THEN 'Error Moving data from EC Plane.biz to DataOutBAFF'
			WHEN 1103 	THEN 'Error Moving data from DE Plane.biz to DataOutBAFF'
			WHEN 1104 	THEN 'Error Moving data from DC Plane.biz to DataOutBAFF'
			WHEN 1105 	THEN 'Error Moving data from EM Plane.biz to DataOutBAFF'
			WHEN 1106 	THEN 'Error Creating MapperIDs'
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
