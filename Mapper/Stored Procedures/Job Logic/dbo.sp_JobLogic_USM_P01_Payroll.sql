CREATE PROCEDURE stage.sp_JobLogic_USM_P01_Payroll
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

Authors	:	Thuy Bui		06/29/2006

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 84
SET		@intJobsID 			= 833
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_USM_P01_Payroll]	@intEmployersID, 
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

	SET 	@intEmployersID		= 84
	SET		@intJobsID 			= 833
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_USM_P01_Payroll'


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
		If CoverageEndDate is null: PayPeriodCostPost 
		If CoverageEndDate is not null: Send all zeros
		Format 9(5)V99 with leading zeros.
*************************************************************************/
UPDATE	DO
SET		[Cost14]	=	
			CASE
				WHEN PC.[CoverageEndDate] IS NULL THEN CAST( PC.[PayPeriodCostPost] AS varchar )
				ELSE DO.[Cost14]
			END,
		[CoverageEndDate14] = PC.[CoverageEndDate]
FROM	DataOutUSMP01Life AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	=	'14'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '63'


UPDATE	DO
SET		[Cost16]	=	
			CASE
				WHEN PC.[CoverageEndDate] IS NULL THEN CAST( PC.[PayPeriodCostPost] AS varchar )
				ELSE DO.[Cost16]
			END,
		[CoverageEndDate16] = PC.[CoverageEndDate]
FROM	DataOutUSMP01Life AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	=	'16'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '63'


UPDATE	DO
SET		[Cost18]	=	
			CASE
				WHEN PC.[CoverageEndDate] IS NULL THEN CAST( PC.[PayPeriodCostPost] AS varchar )
				ELSE DO.[Cost18]
			END,
		[CoverageEndDate18] = PC.[CoverageEndDate]
FROM	DataOutUSMP01Life AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	=	'18'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '63'


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutUSMP01Life', 	'SSN'
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutUSMP01LTD', 	'SSN'


/*************************************************************************
		If CoverageEndDate is null: PayPeriodCostPost 
		If CoverageEndDate is not null: Send all zeros
		Format 9(5)V99 with leading zeros.
*************************************************************************/
UPDATE	DO
SET		[Cost]	=	'0'
FROM	DataOutUSMP01LTD AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '6'
AND		DO.[CoverageEndDate] IS NOT NULL


UPDATE	DO
SET		[Cost]	=	CAST(
							CAST( (	CAST(DO.[Cost14] AS float) + 
									CAST(DO.[Cost16] AS float) + 
									CAST(DO.[Cost18] AS float)
									) AS decimal(18, 2)
								) AS varchar
						)
FROM	DataOutUSMP01Life AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '63'


EXEC sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutUSMP01Life', 	'Cost',	'.', ''
EXEC sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutUSMP01LTD', 	'Cost', '.', ''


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
											@vcAdditionalClause	= 
												'
													AND ISNULL(A.[AdditionalInformation], '''')	=	ISNULL(B.[AdditionalInformation], '''')
												',
											@intAddBackTerm		= 1,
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
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutUSMP01LTD',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '6',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		UPDATE	DO
		SET		[Cost14] = '0',
				[CoverageEndDate14] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutUSMP01Life AS DO
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND	PROD.[EmployerKey] 	=	'14'
				INNER JOIN camOptions AS OPT 		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND	OPT.[OptOutFlag] 	= 	1
		WHERE	DO.[mapJobsID] 					= 	@intJobsID
		AND		ISNULL(DO.[ActionFlag], '''') 	= 	'T'


		UPDATE	DO
		SET		[Cost16] = '0',
				[CoverageEndDate16] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutUSMP01Life AS DO
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND	PROD.[EmployerKey] 	=	'16'
				INNER JOIN camOptions AS OPT 		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND	OPT.[OptOutFlag] 	= 	1
		WHERE	DO.[mapJobsID] 					= 	@intJobsID
		AND		ISNULL(DO.[ActionFlag], '''') 	= 	'T'


		UPDATE	DO
		SET		[Cost18] = '0',
				[CoverageEndDate18] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutUSMP01Life AS DO
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND	PROD.[EmployerKey] 	=	'18'
				INNER JOIN camOptions AS OPT 		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND	OPT.[OptOutFlag] 	= 	1
		WHERE	DO.[mapJobsID] 					= 	@intJobsID
		AND		ISNULL(DO.[ActionFlag], '') 	= 	'T'


		/*************************************************************************
				If CoverageEndDate is null: PayPeriodCostPost 
				If CoverageEndDate is not null: Send all zeros
				Format 9(5)V99 with leading zeros.
		*************************************************************************/
		UPDATE	DO
		SET		[Cost]	=	'0'
		FROM	DataOutUSMP01LTD AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ProductBAFFCode] = '6'
		AND		DO.[CoverageEndDate] IS NOT NULL


		UPDATE	DO
		SET		[Cost]	=	CAST(
									CAST( (	CAST(DO.[Cost14] AS float) + 
											CAST(DO.[Cost16] AS float) + 
											CAST(DO.[Cost18] AS float)
											) AS decimal(18, 2)
										) AS varchar
								)
		FROM	DataOutUSMP01Life AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ProductBAFFCode] = '63'


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Track Changes Logic'

		--	Life
		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutUSMP01Life AS DO
				INNER JOIN ArchiveDataOutUSMP01Life AS ADO 	ON 	ADO.[mapJobsID] = 	DO.[mapJobsID]
															AND	ADO.[MapperID] 	= 	DO.[MapperID]
															AND	CAST(ISNULL(ADO.[Cost], 0) AS float)	=  CAST('0' AS float)
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag]	IS	NULL
		AND		CAST(ISNULL(DO.[Cost], 0) AS float)	=  CAST('0' AS float)


		--	LTD
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutUSMP01LTD',
									@vcColumnName	= 'CoverageEndDate',
									@intTimeOrDays	= 1


		EXEC sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutUSMP01Life', 	'Cost',	'.', ''
		EXEC sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutUSMP01LTD', 	'Cost', '.', ''
		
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
