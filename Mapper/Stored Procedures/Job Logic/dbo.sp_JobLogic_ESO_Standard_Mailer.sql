CREATE PROCEDURE [STAGE].[sp_JobLogic_ESO_Standard_Mailer]
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job Standard ESO job logic for Mailer files to ESO

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		06/10/2008 TD#2989 (BAEDI) and ITG #82435

History:	Richard W Collins		08/26/2008 TD#3087 (BAEDI) and ITG #86536
									Added Registry key ESO_TC_AddBackTerm for allowing Terms to be added back
									
			Richard W Collins		08/17/2009 TD#3546 (BAEDI)
									Changed call to track changes to use PersonsID instead of MapperID
									due to indexing / performance reasons.									
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ESO_Standard_Mailer]	@intEmployersID, 
												@intJobsID,
												@intLogLoadID,
												@intTestMode,
												@intAuditMode,
												@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE @varParamList			varchar (200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE @varLogComment			varchar(255)


DECLARE @intAddBackTerm		int
DECLARE @intAddBackChange	int
DECLARE	@vcRegValue			varchar(255)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= xx
	SET		@intJobsID 			= xxx
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ESO_Standard_Mailer'

SET @intAddBackTerm = 0
SET @intAddBackChange = 0
/*************************************************************************
	Clear out PersonCoverage66 for those 
	products / options not in the ESO configuration
*************************************************************************/
SET @varLogMsg = 'Clear out PersonCoverage66 non-configured ESO'

DELETE	PC
FROM	PersonCoverage66 PC
		INNER JOIN camProducts 			AS PROD
			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
		INNER JOIN camOptions 			AS OPT
			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		LEFT JOIN mapJobsESOConfig Config
			ON	Config.[mapJobsID]			=	PC.[mapJobsID]
			AND	Config.[ProductBAFFCode]	=	PROD.[EmployerKey]
			AND Config.[OptionBAFFCode]		=	OPT.[EmployerKey]			
WHERE	PC.[mapJobsID] = @intJobsID
AND		Config.[ProductBAFFCode] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		






/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************

		DEFAULT LOGIC FOR EVENT 
		
*************************************************************************/

/*************************************************************************
	Get Job Registry Key Value for ESO_PEOI_Err_NoPendingVol
*************************************************************************/

EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'ESO_Mailer_UseDefaultEventLogic',
							@vcRegValue OUTPUT



DECLARE @intNextYear as int

IF(@vcRegValue = '1')
BEGIN

	SELECT	@intNextYear = [NextYearMode]
	FROM	mapJobsPrefs
	WHERE	mapJobsID = @intJobsID

	IF(@intNextYear = 1)
	BEGIN
		SET @varLogMsg = 'Set Default Event Indicator for Annual Enrollment'

		UPDATE	DO
		SET		Event = 'A'
		FROM	DataOutESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	END
	ELSE
	BEGIN
		SET @varLogMsg = 'Set Default Event Indicator for Ongoing Enrollment'

		UPDATE	DO
		SET		Event = 'O'
		FROM	DataOutESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	END

END

/*************************************************************************
	Execute ESO Job Specific Logic
	Parameter List = @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode
	
	Execute this stored procedure once per Code Section
*************************************************************************/
SET @varParamList = ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', ' + CAST(@intLogLoadID as varchar) 
				+ ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)
					
SET  @varLog = 'Parameter list for sp_ESO_JobLogic :' + @varParamList
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName,@varLog 				


EXEC sp_br_ExecuteJobLogic 		@intEmployersID, 
								@intJobsID, 
								'sp_ESO_JobLogic',  	
								@varParamList,
								@intError OUTPUT

IF(@intError > 1)  -- 1 is the error for job logic SP not specified
	BEGIN
		SET	@intError = 8
		GOTO ERRORHANDLER
	END

IF(@intError = -1)
	BEGIN
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'DEBUG HALT prior to execution of JobLogic', 0, 0
		RAISERROR('DEBUG HALT prior to execution of ESO JobLogic', 16, 1)
		RETURN
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Completed ESO Job Logic Stored Procedure'



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions for ESO Table - PreTrackChanges '

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




/*************************************************************************
BUSINESS RULES - ESO Formatting
*************************************************************************/
SET @varLogMsg = 'Business Rules - ESO Master Formatting Complete - PreTrackChanges'

EXEC sp_br_ESO_MasterFormatting 	@intEmployersID, @intJobsID, @intLogLoadID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
	

		/*************************************************************************
			Get Job Registry Key Value for Track Change Options
		*************************************************************************/
	
		-- Add Back Terms
		EXEC	sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'ESO_TC_AddBackTerm',@vcRegValue OUTPUT	
									
											
		IF(ISNULL(@vcRegValue,'') != '')
		BEGIN
			
			SET @varLogMsg = 'ESO_TC_AddBackTerm = ' + @vcRegValue
		
			SET @intAddBackTerm = CAST(@vcRegValue as int)
			
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		END
		

		EXEC	sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'ESO_TC_AddBackChange',@vcRegValue OUTPUT	
									
		-- Add Back Change
		IF(ISNULL(@vcRegValue,'') != '')
		BEGIN
			
			SET @varLogMsg = 'ESO_TC_AddBackChange = ' + @vcRegValue
		
			SET @intAddBackChange = CAST(@vcRegValue as int)
			
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		END
		
		
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											'',
											@intAddBackTerm,
											@intAddBackChange,
											-- TD #3546
											'PersonsID'



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		/*************************************************************************
			Execute ESO Track Changes Specific Logic
			Parameter List = @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode

			Execute this stored procedure once per Code Section
		*************************************************************************/
		SET @varParamList = ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', ' + CAST(@intLogLoadID as varchar) 
						+ ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)

		SET  @varLog = 'Parameter list for sp_ESO_TrackChanges_Logic :' + @varParamList
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLog 				


		EXEC sp_br_ExecuteJobLogic 		@intEmployersID, 
										@intJobsID, 
										'sp_ESO_TrackChanges_Logic',  	
										@varParamList,
										@intError OUTPUT

		IF(@intError > 1)  -- 1 is the error for job logic SP not specified
			BEGIN
				SET	@intError = 8
				GOTO ERRORHANDLER
			END

		IF(@intError = -1)
			BEGIN
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'DEBUG HALT prior to execution of JobLogic', 0, 0
				RAISERROR('DEBUG HALT prior to execution of ESO Track Changes Logic', 16, 1)
				RETURN
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Completed ESO Job Logic Stored Procedure'

		/*************************************************************************
			Get Job Registry Key Value for ESO_PC_SendNoTermsPastXDays
		*************************************************************************/
		DECLARE @intSendNoTermsPastXDays as int
	
		EXEC	sp_mapGetDBRegValue @intEmployersID, 
									@intJobsID, 
									'ESO_PC_SendNoTermsPastXDays',
									@vcRegValue OUTPUT
		
		IF(ISNULL(@vcRegValue,'') != '')
		BEGIN
		
			-- check to see that registry key is numeric
			IF(ISNumeric(@vcRegValue) = 1)
			BEGIN
			
			SET @intSendNoTermsPastXDays = CAST(@vcRegValue as int)
			
			SET @varLogMsg = 'Error #98 - Error records sent too many days in the past'

			UPDATE	DO
			SET		ErrorFlag = '98'
			FROM	DataOutESO DO
			WHERE	DO.[mapJobsID] = @intJobsID
			AND		DO.[ErrorFlag] IS NULL
			AND		DO.[TerminationDate] IS NOT NULL
			AND		DO.[ActionFlag] = 'T'
			AND		DateDiff(d,CAST(DO.[TerminationDate] as datetime),getdate()) > @intSendNoTermsPastXDays
			
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
			END

		END		
	

	END
	




RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN