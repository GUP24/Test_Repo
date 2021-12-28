create procedure stage.sp_dp_pb_Standard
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
Purpose :	This Proc will do a standard pull from Plane.biz tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins						05/15/2008	

History:	Richard W Collins						10/24/2008
			Added code to Delete associated proprietary tables												
												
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
			SET 	@intJobType 		= 1110

EXEC sp_dp_pb_Standard	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges, @intNextYearMode,  @intJobType
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varLog					varchar(255)
DECLARE @varParamList			varchar(255)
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
	DECLARE @intJobType 			int

	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intLogLoadID 		= -1
	SET 	@intTestMode 		= 1
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intNextYearMode 	= 0	
	SET 	@intJobType 		= 1110
*/

SET NOCOUNT ON

SET @varInterfaceSPName = 'sp_dp_pb_Standard'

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
	Delete Mapper Tables (DataOut)
*************************************************************************/									

EXEC sp_br_DeleteTablesForJob  @intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Delete DataOut Tables'	
	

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
