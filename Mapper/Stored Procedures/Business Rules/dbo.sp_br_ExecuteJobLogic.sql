create procedure stage.sp_br_ExecuteJobLogic
								(
								@intEmployersID as int, 
								@intJobsID 	as int,
								@varJobRegistryKey as varchar(50),
								@varParameterList as varchar(2000),
								@intSPError as int OUTPUT,
								@intDebugPrint as int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will execute a stored procedure based on the given job registry key

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		03/16/2006

History:	Richard W Collins		03/16/2006		TD #922 (BAEDI)

			Richard W Collins		06/09/2006		TD #922 (BAEDI) 
			Updated to allow debugging of interface by returning error code = -1
			when sp_JobLogic stored procedure in registry is set to -1.
			The global Job type stored procedure will halt execution when error code
			returned is -1
			
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @varJobRegistryKey		varchar(50)
	DECLARE @varParameterList		varchar(2000)
	DECLARE @intDebugPrint 			int
	
	
	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@varJobRegistryKey  = 'sp_JobLogic'
	SET 	@varParameterList  = 'xx, xxx, -1, 0, 1'
	SET 	@intDebugPrint 		= 0

	EXEC sp_br_ExecuteJobLogic		@intEmployersID, @intJobsID, @varJobRegistryKey, @varParameterList, @intError OUTPUT 
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(255)

DECLARE @varLog					varchar(255)
DECLARE @intLogLoadID			int

/*

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @varJobRegistryKey		varchar(50)
	DECLARE @intDebugPrint 			int
	DECLARE @varParameterList		varchar(2000)
	DECLARE @intSPError				int
	
	SET 	@intEmployersID 		= xx
	SET 	@intJobsID 				= xxx
	SET 	@varJobRegistryKey  	= 'sp_JobLogic'
	SET 	@varParameterList  		= '74,861,-1,1,1' -- (employerID, JobsID, mapFileLoadLogID, TestMode, AuditMode)
	SET		@intSPError				= 0
	SET 	@intDebugPrint 			= 0
	
*/

SET NOCOUNT ON
SET @intSPError = 0					

/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT
										
/*************************************************************************
	Get Stored procedure Name
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							@varJobRegistryKey,
							@varSPName OUTPUT
							
							
							
/*************************************************************************
	If stored procedure name is present EXECUTE 
*************************************************************************/
IF (@varSPName IS NOT NULL)
	BEGIN
		
		-- Halt execution if JobLogic stored procedure is named -1
		-- for debugging purposes
		IF(@varSPName = '-1') 
			SET @intSPError = -1	
		ELSE
			BEGIN
				-- Log to mapDataProcessorMonitor
				SET	 @varLog = 'JobLogic SP Name: [' + @varSPName + ']'
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_br_ExecuteJobLogic', @varLog

				-- Execute  Stored procedure with parameter list passed in.
				SET	@varSPName = 'EXEC ' + @varSPName + ' ' + @varParameterList

				IF (@intDebugPrint = 0)
					EXEC (@varSPName)
				ELSE
					PRINT (@varSPName)


				IF @@ERROR != 0 
					BEGIN
						SET @intError = 1
						GOTO ERRORHANDLER
					END
			END				
	END
ELSE
	BEGIN
		-- Log to mapDataProcessorMonitor
		SET	 @varLog = 'No JobLogic SP Specified'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_br_ExecuteJobLogic', @varLog
		-- Return 1 to indiate no Stored procedure found.
		SET @intSPError = 1
	END
	
	

	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END


RETURN 


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Executing ' + @varSPName
			WHEN 2 THEN 'Error There was a problem at the conclusion of this stored procedure'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
