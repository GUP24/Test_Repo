CREATE PROCEDURE stage.sp_JobLogic_CVS_Caremark_P03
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Campus** to **CVS**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				05/17/2010		Created 	TD #3840

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 1117
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_CVS_Caremark_P03]	@intEmployersID, 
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


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 135
	SET		@intJobsID 			= 1361
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_CVS_Caremark_P03'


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
		Additional Mapping (if any)
*************************************************************************/

/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business rule'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP03', 'CoverageBeginDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP03', 'ElectionDate',	101, 	0


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
SET @varLogMsg = 'Update terminations'

IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/

		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												'
													AND A.[ProductBAFFCode] 	= 	B.[ProductBAFFCode]
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END

		/*************************************************************************
				Update CoverageElection for opt outs
		*************************************************************************/

		SET @varLogMsg = 'Update CoverageElection for opt outs' 

		UPDATE	DO
		SET		[CoverageElection] = 'Terminate'
		FROM	DataOutCVSCaremarkP03 AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ActionFlag]	=	'T'

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
				Update CoverageBeginDate for opt outs
		*************************************************************************/

		SET @varLogMsg = 'Update CoverageBeginDate for opt outs' 

		UPDATE	DO
		SET		[CoverageBeginDate] = 	PC.[CoverageBeginDate],
				[ElectionDate]		=	PC.[AssignmentDate]
		FROM	DataOutCVSCaremarkP03 AS DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
				INNER JOIN PersonCoverage50 	AS PC
					ON 	PC.[EmployersID]			=	P.[EmployersID]
					AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts 			AS PROD
					ON	PROD.[ProductsID] 			= 	PC.[ProductsID]
					AND	PROD.[EmployerKey] 			= 	DO.[ProductBAFFCode]
				INNER JOIN camOptions 			AS OPT
					ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
					AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag]	=	'T'

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutEuroP01ADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '18',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 113
*/

		/**********************************************************************************************	
				Do not send term more than once
		**********************************************************************************************/
/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutEuroP01ADP',
									@vcColumnName	= 'EffectiveEndDate',
									@intTimeOrDays	= 1

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/

	EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP03', 'CoverageBeginDate',	101, 	0
	EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCVSCaremarkP03', 'ElectionDate',	101, 	0


END

/*************************************************************************/

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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

go
dba.stagetodbo
go
