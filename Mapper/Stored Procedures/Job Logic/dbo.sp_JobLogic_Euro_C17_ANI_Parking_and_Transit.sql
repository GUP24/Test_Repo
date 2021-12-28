CREATE PROCEDURE stage.sp_JobLogic_Euro_C17_ANI_Parking_and_Transit
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui		06/28/2006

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
SET		@intJobsID 			= 823
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_C17_ANI_Parking_and_Transit]	@intEmployersID, 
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

	SET 	@intEmployersID		= 45
	SET		@intJobsID 			= 823
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Euro_C17_ANI_Parking_and_Transit'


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


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'EMPSSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'DOB',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'DOH',	112								
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'PRKEFFDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'PRKTRMDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'TRNEFFDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'TRNTRMDATE',	112		


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Product 33 - Parking
*************************************************************************/		
UPDATE	DO
SET		[PRK_PP] 				=	PC.[PayPeriodCostPre],
		[PRKEFFDATE]			= 	PC.[CoverageChangeDate],
		[PRKTRMDATE]			=	PC.[CoverageEndDate],
		[ProductBAFFCode33]		=	OPT.[EmployerKey]
FROM 	DataOutEuroC17ANIParkingAndTransit DO
		INNER JOIN Persons50 AS P				ON  P.[mapJobsID]				=	DO.[mapJobsID]
												AND	P.[PersonsID]				= 	DO.[PersonsID]
		INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
												AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID] 			= 	P.[EmployersID]
												AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
												AND	PROD.[EmployerKey]			= 	'33'												
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
												AND	OPT.[ProductsID]			= 	PC.[ProductsID]
												AND OPT.[OptionsID] 			= 	PC.[OptionsID]
												AND	OPT.[OptOutFlag] 			= 	0
WHERE	P.[mapJobsID] = @intJobsID 



/*************************************************************************
	Product 36 - Transit
*************************************************************************/		
UPDATE	DO
SET		[TRN_PP] 				= 	PC.[PayPeriodCostPre],
		[TRNEFFDATE]			= 	PC.[CoverageChangeDate],
		[TRNTRMDATE]			=	PC.[CoverageEndDate],
		[ProductBAFFCode36]		=	OPT.[EmployerKey]
FROM 	DataOutEuroC17ANIParkingAndTransit DO
		INNER JOIN Persons50 AS P				ON  P.[mapJobsID]				=	DO.[mapJobsID]
												AND	P.[PersonsID]				= 	DO.[PersonsID]
		INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
												AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID] 			= 	P.[EmployersID]
												AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
												AND	PROD.[EmployerKey]			= 	'36'												
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
												AND	OPT.[ProductsID]			= 	PC.[ProductsID]
												AND OPT.[OptionsID] 			= 	PC.[OptionsID]
												AND	OPT.[OptOutFlag] 			= 	0
WHERE	P.[mapJobsID] = @intJobsID 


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
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		-- Set Coverage End Date
		-- Parking Product 33
		UPDATE	DO
		SET		[PRKTRMDATE] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate])),
				[PRKEFFDATE] = ADO.[PRKEFFDATE],
				[PRK_PP] 	 = ADO.[PRK_PP],				
				[ProductBAFFCode33] = '1'
		FROM	DataOutEuroC17ANIParkingAndTransit AS DO
				INNER JOIN ArchiveDataOutEuroC17ANIParkingAndTransit ADO	ON  DO.[mapJobsID]			=	ADO.[mapJobsID]
																			AND DO.[PersonsID]			=	ADO.[PersonsID]
																			AND	ADO.[ProductBAFFCode33]	=	'1'
																			AND	ISNULL(ADO.[PRKEFFDATE],'') != ''
				INNER JOIN PersonCoverage50 AS PC							ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
																			AND	PC.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD								ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
																			AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
																			AND	PROD.[EmployerKey]		=	'33'
				INNER JOIN camOptions AS OPT								ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
																			AND	OPT.[ProductsID]		= 	PC.[ProductsID]
																			AND OPT.[OptionsID] 		= 	PC.[OptionsID]
																			AND	OPT.[OptOutFlag] 		= 	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[PRKEFFDATE] IS NULL
		

		-- Set Coverage End Date
		-- Parking Product 36
		UPDATE	DO
		SET		[TRNTRMDATE] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate])),
				[TRNEFFDATE] = ADO.[TRNEFFDATE],
				[TRN_PP] 	 = ADO.[TRN_PP],
				[ProductBAFFCode36] = '1'
		FROM	DataOutEuroC17ANIParkingAndTransit AS DO
				INNER JOIN ArchiveDataOutEuroC17ANIParkingAndTransit ADO	ON  DO.[mapJobsID]			=	ADO.[mapJobsID]
																			AND DO.[PersonsID]			=	ADO.[PersonsID]
																			AND	ADO.[ProductBAFFCode36]	=	'1'
																			AND	ISNULL(ADO.[TRNEFFDATE],'') != ''
				INNER JOIN PersonCoverage50 AS PC							ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
																			AND	PC.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD								ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
																			AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
																			AND	PROD.[EmployerKey]		=	'36'
				INNER JOIN camOptions AS OPT								ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
																			AND	OPT.[ProductsID]		= 	PC.[ProductsID]
																			AND OPT.[OptionsID] 		= 	PC.[OptionsID]
																			AND	OPT.[OptOutFlag] 		= 	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[TRNEFFDATE] IS NULL


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Track Changes Logic'

		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutEuroC17ANIParkingAndTransit AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		(
					[PRKTRMDATE] IS NOT NULL
					AND
					[TRNTRMDATE] IS NOT NULL
				)
		AND		(
					DATEDIFF(d, CAST(ISNULL([PRKTRMDATE], '') AS datetime), GETDATE()) > 60
					AND
					DATEDIFF(d, CAST(ISNULL([TRNTRMDATE], '') AS datetime), GETDATE()) > 60
				)


		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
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


/*************************************************************************
Zero Pad
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'DOB',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'DOH',	112								
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'PRKEFFDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'PRKTRMDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'TRNEFFDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'TRNTRMDATE',	112		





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
