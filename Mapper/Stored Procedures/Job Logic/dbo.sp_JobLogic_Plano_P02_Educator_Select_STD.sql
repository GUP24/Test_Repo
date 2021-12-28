CREATE PROCEDURE stage.sp_JobLogic_Plano_P02_Educator_Select_STD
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
Purpose :	This Proc will run Job specific logic for the Proprietary 
			Payroll data feed from Campus to Plano 

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				12/11/2009		TD#3694 (BAEDI)

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 98
SET		@intJobsID 			= 1367
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Plano_P02_Educator_Select_STD]	@intEmployersID, 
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

	SET 	@intEmployersID		= 98
	SET		@intJobsID 			= 1367
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Plano_P02_Educator_Select_STD'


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
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/**********************************************************************************************	
		Logic for Benefit Plan and Elimination period
**********************************************************************************************/
SET @varLogMsg = 'Logic for Benefit Plan and Elimination period'
/*
UPDATE	DO
SET		[BenefitPlan] = OL.[EmployerKey]
FROM	DataoutPlanoP02STD DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] = DO.[mapJobsID]
			AND P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PersonCoverage50 	AS PC
			ON 	PC.[EmployersID]			=	P.[EmployersID]
			AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts 			AS PROD
			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
		INNER JOIN camOptions 			AS OPT
			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN camOptionsLevels OL
			ON	OL.[EmployersID]			=	PC.[EmployersID]
			AND	OL.[ProductsID]				=	PC.[ProductsID]
			AND	OL.[OptionsID]				=	PC.[OptionsID]
		INNER JOIN PersonsLevelCoverage50 PLC
			ON 	PLC.[EmployersID]			=	P.[EmployersID]
			AND	PLC.[PersonsCoverageID]			=	PC.[PersonsCoverageID]
			AND	PLC.[OptionsLevelsID]			=	OL.[OptionsLevelsID]
WHERE	DO.[mapJobsID] = @intJobsID
		AND	PROD.[EmployerKey] = '95'
		AND	OPT.[EmployerKey] = '2'
		AND	OL.[LevelFlag] IN (1)
*/


UPDATE	DO
SET		[EliminationPeriod] = 
				CASE OL.[OptionsLevelsID]
					WHEN 45 THEN '07'
					WHEN 46 THEN '14'
					WHEN 47 THEN '30'
					WHEN 48 THEN '90'
				END
FROM	DataoutPlanoP02STD DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] = DO.[mapJobsID]
			AND P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PersonCoverage50 	AS PC
			ON 	PC.[EmployersID]			=	P.[EmployersID]
			AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts 			AS PROD
			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
		INNER JOIN camOptions 			AS OPT
			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN camOptionsLevels OL
			ON	OL.[EmployersID]			=	PC.[EmployersID]
			AND	OL.[ProductsID]				=	PC.[ProductsID]
			AND	OL.[OptionsID]				=	PC.[OptionsID]
		INNER JOIN PersonsLevelCoverage50 PLC
			ON 	PLC.[EmployersID]			=	P.[EmployersID]
			AND	PLC.[PersonsCoverageID]		=	PC.[PersonsCoverageID]
			AND	PLC.[OptionsLevelsID]		=	OL.[OptionsLevelsID]
WHERE	DO.[mapJobsID] = @intJobsID
		AND	PROD.[EmployerKey] = '95'
		AND	OPT.[EmployerKey] = '2'
		AND	OL.[LevelFlag] = 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/**********************************************************************************************	
		Logic for EffectiveDate
**********************************************************************************************/
SET @varLogMsg = 'Logic for EffectiveDate'

UPDATE	DO
SET		[EffectiveDate] = [dbo].[mapMaxDate](
												CAST(PC.[CoverageBeginDate] AS datetime), 
												CAST(PC.[CoverageChangeDate] AS datetime)
											)
FROM	DataoutPlanoP02STD DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] = DO.[mapJobsID]
			AND P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PersonCoverage50 	AS PC
			ON 	PC.[EmployersID]			=	P.[EmployersID]
			AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts 			AS PROD
			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
		INNER JOIN camOptions 			AS OPT
			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
		AND	PROD.[EmployerKey] = '95'
		AND	OPT.[EmployerKey] = '2'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataoutPlanoP02STD', 'PSSN', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataoutPlanoP02STD', 'HireDate',101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataoutPlanoP02STD', 'DateofBirth',101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataoutPlanoP02STD', 'SignatureDate ',101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataoutPlanoP02STD', 'EffectiveDate ',101, 	0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999

		*/
		
		/**********************************************************************************************	
				Send Terms Once
		**********************************************************************************************/
		SET @varLogMsg = 'Send Terms Once'
		
		UPDATE	DO
		SET		[ErrorFlag] = '99'
		FROM	DataoutPlanoP02STD DO
				INNER JOIN ArchiveDataoutPlanoP02STD ADO
					ON 	ADO.[mapJobsID] = DO.[mapJobsID]
					AND ADO.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		ADO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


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
