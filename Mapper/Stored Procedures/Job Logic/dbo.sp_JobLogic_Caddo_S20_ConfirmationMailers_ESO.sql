CREATE PROCEDURE stage.sp_JobLogic_Caddo_S20_ConfirmationMailers_ESO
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from
			Campus to ESO for the Caddo ISD Confirmation Mailer

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		03/05/2007		Created per TD #2189 (BAEDI) and ITG #49850

History:	Richard W Collins		05/17/2007		TD #2323 (BAEDI) and ITG #53925
			Modified Elimination period mapping for BAFF Codes 56 or 61
			
			Richard W Collins		08/02/2007		TD #2445 (BAEDI) and ITG #60402
			New logic for track changes on additional fields Elimination period, Monthly benefit,
			Monthly cost and Benefit duration.
Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int
DECLARE		@intTestMode		int
DECLARE		@intAuditMode		int
DECLARE		@intTrackChanges	int

SET 		@intEmployersID		= 100
SET			@intJobsID 			= 1021
SET			@intLogLoadID 		= -1
SET			@intTestMode 		= 1
SET			@intAuditMode		= 0
SET			@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Caddo_S20_ConfirmationMailers_ESO]	@intEmployersID, 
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

	SET 	@intEmployersID		= 100
	SET		@intJobsID 			= 1021
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Caddo_S20_ConfirmationMailers_ESO'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							
SET @varLogMsg = 'Dynamic Mapping'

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
		Product BAFF Code
*************************************************************************/
SET @varLogMsg = 'Set ProductBAFFCode and BenefitDuration with ProductBAFFCode'

UPDATE	DO
SET		[ProductBAFFCode]		=	PROD.[EmployerKey],
		[BenefitDuration]		=	PROD.[EmployerKey]
FROM	DataOutCaddoS20ConfirmationMailerESO DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID] 		=	DO.[mapJobsID]
			AND		P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC		
			ON 		PC.[mapJobsID] 		= 	P.[mapJobsID]
			AND		PC.[EmployersID] 	= 	P.[EmployersID]
			AND		PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			
			ON 		PROD.[EmployersID] 	= 	PC.[EmployersID]
			AND		PROD.[ProductsID] 	= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT			
			ON 		OPT.[EmployersID] 	= 	PC.[EmployersID]
			AND		OPT.[ProductsID]	= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] IN ('56','60','61', '64')
AND		PC.[CoverageEndDate] IS NULL
AND		OPT.[OptOutFlag] = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

	
/*************************************************************************
		Monthly Benefit
*************************************************************************/
SET @varLogMsg = 'Monthly Benefit'

UPDATE	DO
SET		[MonthlyBenefit]		=	OPT.[EmployerKey]
FROM	DataOutCaddoS20ConfirmationMailerESO DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID] 		=	DO.[mapJobsID]
			AND		P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC		
			ON 		PC.[mapJobsID] 		= 	P.[mapJobsID]
			AND		PC.[EmployersID] 	= 	P.[EmployersID]
			AND		PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			
			ON 		PROD.[EmployersID] 	= 	PC.[EmployersID]
			AND		PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT			
			ON 		OPT.[EmployersID] 	= 	PC.[EmployersID]
			AND		OPT.[ProductsID]	= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] IN ('56','60','61', '64')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	
SET @varLogMsg = 'Conversions'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




SET @varLogMsg = 'Business Rules'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Country Logic
*************************************************************************/
SET @varLogMsg = 'Country Logic'

UPDATE	DO
SET		[Country] = 
			CASE
				WHEN [State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [State] = 'FC' THEN Upper([Country])
				ELSE 'USA'
			END
FROM	DataOutCaddoS20ConfirmationMailerESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	


/*************************************************************************
		Elimination Period
		-- TD #2323 - modified EliminationPeriod mapping for BAFF Code 56 or 61
*************************************************************************/
SET @varLogMsg = 'Elimination Period'

UPDATE	DO
SET		[EliminationPeriod]		=	CASE 
										WHEN DO.[ProductBAFFCode] IN ('56','61') THEN '0/7'
										WHEN DO.[ProductBAFFCode] IN ('60','64') THEN '30/30'
									END
FROM	DataOutCaddoS20ConfirmationMailerESO DO
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
		Cost and EffectiveDate
*************************************************************************/
SET @varLogMsg = 'Cost and EffectiveDate'

UPDATE	DO
SET		[MonthlyCost]			=	PC.[MonthlyCostPost],
		[EffectiveDate]			=	dbo.MapMaxDate(PC.[CoverageBeginDate],PC.[CoverageChangeDate])
FROM	DataOutCaddoS20ConfirmationMailerESO DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID] 		=	DO.[mapJobsID]
			AND		P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC		
			ON 		PC.[mapJobsID] 		= 	P.[mapJobsID]
			AND		PC.[EmployersID] 	= 	P.[EmployersID]
			AND		PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			
			ON 		PROD.[EmployersID] 	= 	PC.[EmployersID]
			AND		PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND		PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		INNER JOIN camOptions AS OPT			
			ON 		OPT.[EmployersID] 	= 	PC.[EmployersID]
			AND		OPT.[ProductsID]	= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
BUSINESS RULE
*************************************************************************/

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCaddoS20ConfirmationMailerESO', 'DateOfBirth',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCaddoS20ConfirmationMailerESO', 'EffectiveDate',	101
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCaddoS20ConfirmationMailerESO', 'MonthlyBenefit'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutCaddoS20ConfirmationMailerESO', 'MonthlyBenefit'


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		SET @varLogMsg = 'sp_Change_Mark_New_Records'
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1



		SET @varLogMsg = 'Track Changes Logic'
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END

/****************************************
	TD #2455
	Remove Records with eePersonStatusID != 14
****************************************/
SET @varLogMsg = 'Remove Records with eePersonStatusID != 14'

UPDATE 	DO
SET		ErrorFlag = '1'
FROM	DataOutCaddoS20ConfirmationMailerESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[eePersonStatusID] != 14
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/****************************************
	TD #2455
	Remove records for eePersonsStatusID going from 10 to 14 marked as a Change
****************************************/
SET @varLogMsg = 'Remove records for eePersonsStatusID going from 10 to 14 marked as a Change'

UPDATE 	DO
SET		ErrorFlag = '2'
FROM	DataOutCaddoS20ConfirmationMailerESO DO
		INNER JOIN ArchiveDataOutCaddoS20ConfirmationMailerESO ADO
			ON		ADO.[mapJobsID] 		=	DO.[mapJobsID]
			AND		ADO.[PersonsID]			=	DO.[PersonsID]
			AND		DO.[eePersonStatusID]	=	14
			AND		ADO.[eePersonStatusID]	=	10	
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'C'
AND		DO.[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
HEADER / TRAILER
*************************************************************************/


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
