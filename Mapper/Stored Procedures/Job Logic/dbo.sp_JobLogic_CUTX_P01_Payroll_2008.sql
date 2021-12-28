CREATE PROCEDURE [STAGE].[sp_JobLogic_CUTX_P01_Payroll_2008]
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
Purpose :	This Proc will run Job specific logic for the Payroll data feed 
			from Campus to Credit Union of Texas

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala					08/19/2008

History:	Gopala					08/19/2008	Created

			Gopala					10/21/2008	Modified	TD #3149
									Added logic to add back terms second time after Deduction code/amount modified.
									
									01/12/2009	Modified	TD #3149
									Removed logic to add back terms second time after Deduction code/amount modified.
									
									05/18/2009	Modified	TD #3478
									Removed logic to update Deduction code and amount. Moved them into a Business rule
									due to Archiving problems. 
									
									07/09/2009	Modified	TD #3473
									Removed all Deduction code and amount logic from the pre-track changes where 
									ArchiveDataOut file is being used for comparision.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 17
SET		@intJobsID 			= 1233
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_CUTX_P01_Payroll_2008]	@intEmployersID, 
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
DECLARE @intCampusEmployersID	int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 17
	SET		@intJobsID 			= 1233
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_CUTX_P01_Payroll_2008'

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
		Remove DeductionCode 6, 13, and 51
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[DeductionCode] IN ('6', '13', '51')

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Remove DeductionCode 6, 13, and 51', 1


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


/*************************************************************************
	Custom Updates for CUTX P01
*************************************************************************/
UPDATE	DO
SET		[CompanyCode] = 
			CASE [OrgField1ID]
				WHEN '86' THEN 'QNR'
				ELSE 'QNQ'
			END
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Custom Updates for CUTX P01 - CompanyCode', 1


UPDATE	DO
SET		[FileNumber] = CAST(CAST([FileNumber] AS int) AS varchar) + '00'
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Custom Updates for CUTX P01 - FileNumber', 1


UPDATE	DO
SET		[DeductionAmount] = 
			CASE [DeductionCode]
				WHEN '81' THEN Null
				ELSE CAST((PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) AS varchar)
			END,
		[DeductionFactor] = 
			CASE [DeductionCode]
				WHEN '81' THEN 
					CASE 
						WHEN CAST([Volume] AS float) = 0 THEN Null
						ELSE PC.[Volume]
					END
				ELSE Null
			END
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[mapJobsID] 	= DO.[mapJobsID]
			AND	PC.[PersonsID]	= DO.[PersonsID]
			AND PC.[ProductsID] = DO.[CampusProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[CoverageEndDate] IS NULL
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Custom Updates for CUTX P01 - Deduction Amt', 1


/**********************************************************************************************	
	A tilda prior to the code indicates that this deduction has been canceled
	(coverage end date has a valid value) for this employee
**********************************************************************************************/
/* TD #3473
UPDATE	DO
SET		[DeductionCode] = '~' + DO.[DeductionCode],
		[DeductionAmount] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] != '81'
AND		DO.[CoverageEndDate] IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Tilda Logic #1', 1


UPDATE	DO
SET		[DeductionCode] = '~' + DO.[DeductionCode],
		[DeductionAmount] = Null,
		[DeductionFactor] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] = '81'
AND		DO.[CoverageEndDate] IS NOT NULL
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Tilda Logic #2', 1
*/

-- Initialize to 'Y'
UPDATE	DO
SET		[CancelGTLCoverageCalc] = 'Y',
		[CancelGTLInsuranceCalc] = 'Y'
FROM	DataOutCUTXP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Initialize CancelGTLCoverageCalc, CancelGTLInsuranceCalc to Y', 1


-- If ProductID 13 is in effect, set to N
UPDATE	NotProd13
SET		[CancelGTLCoverageCalc] =
			CASE 
				WHEN Prod13.[CoverageEndDate] IS NULL THEN 'N'
				ELSE NotProd13.[CancelGTLCoverageCalc]
			END,
		[CancelGTLInsuranceCalc] =
			CASE 
				WHEN Prod13.[CoverageEndDate] IS NULL THEN 'N'
				ELSE NotProd13.[CancelGTLInsuranceCalc]
			END
FROM	DataOutCUTXP01Payroll AS NotProd13
		INNER JOIN DataOutCUTXP01Payroll AS Prod13
			ON	Prod13.[mapJobsID] 	= NotProd13.[mapJobsID]
			AND	Prod13.[MapperID]	= NotProd13.[MapperID]
WHERE	NotProd13.[mapJobsID] = @intJobsID
AND		NotProd13.[ProductBAFFCode] != '13'
AND		Prod13.[ProductBAFFCode] = '13'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'If ProductID 13 is in effect, set to N', 1


/* TD #3473
UPDATE	DO
SET		[DeductionCode] =
			CASE
				WHEN LEFT(DO.[DeductionCode], 1) = '~' THEN DO.[DeductionCode]
				ELSE '~' + DO.[DeductionCode]
			END,
		[DeductionAmount] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] != '81'
AND		CAST(ISNULL(DO.[DeductionAmount], 0) AS float) = 0

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Tilda Logic #3', 1


UPDATE	DO
SET		[DeductionCode] =
			CASE
				WHEN LEFT(DO.[DeductionCode], 1) = '~' THEN DO.[DeductionCode]
				ELSE '~' + DO.[DeductionCode]
			END,
		[DeductionAmount] = Null,
		[DeductionFactor] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] = '81'
AND		CAST(ISNULL(DO.[DeductionFactor], 0) AS float) = 0

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Tilda Logic #4', 1


SET @varLogMsg = 'Tilda Logic Completed'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/

/*************************************************************************
	Set CancelGTLCoverageCalc and CancelGTLInsuranceCalc
*************************************************************************/
SET @varLogMsg = 'Set CancelGTLCoverageCalc and CancelGTLInsuranceCalc to Y for Cancelled GLTC'	

UPDATE	DO
SET		CancelGTLCoverageCalc = 'Y',
		CancelGTLInsuranceCalc = 'Y'
FROM	DataOutCUTXP01Payroll DO
		INNER JOIN PersonCoverage50 PC
			ON PC.[mapJobsID] = DO.[mapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
			AND	PC.[CoverageEndDate] IS NOT NULL
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions OPT
			ON 	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			


SET @varLogMsg = 'Set CancelGTLCoverageCalc and CancelGTLInsuranceCalc to N for Active GLTC'	

UPDATE	DO
SET		CancelGTLCoverageCalc = 'N',
		CancelGTLInsuranceCalc = 'N'
FROM	DataOutCUTXP01Payroll DO
		INNER JOIN PersonCoverage50 PC
			ON PC.[mapJobsID] = DO.[mapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
			AND	PC.[CoverageEndDate] IS NULL
		INNER JOIN camProducts PROD
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND PROD.[ProductsID]	=	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions OPT
			ON 	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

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
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												' 
													AND B.[ProductBAFFCode] = A.[ProductBAFFCode] 
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		
		
		SET @varLogMsg = 'TC - Set Coverage End Date for termed records (ActionFlag = T)'
		
		
		UPDATE	DO
		SET		[CoverageEndDate] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutCUTXP01Payroll AS DO
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts 		AS PROD ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			

		SET @varLogMsg = 'TC - Set Coverage End Date for termed records (ActionFlag = T + CED NULL)'

		UPDATE	DO
		SET		[CoverageEndDate] = GETDATE()
		FROM	DataOutCUTXP01Payroll AS DO
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts 		AS PROD ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[CoverageEndDate] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/**********************************************************************************************	
				Remove deduction codes 6, 13, and 51
		**********************************************************************************************/
		SET @varLogMsg = 'TC - Remove deduction codes 6,13 and 51 (ErrorFlag 1)'
		
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutCUTXP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[DeductionCode] IN ('6', '13', '51', '~6', '~13', '~51')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		-- A tilda prior to the code indicates that this deduction has been canceled
		-- (coverage end date has a valid value or DeductionAmount is null or 0) for this employee
		--	Non 401K products
/* TD #3478 - moved to Business rules due to archive problems
		SET @varLogMsg = 'TC - non 401k Tilda logic'
		
		UPDATE	DO
		SET		[DeductionCode] = 
					CASE
						WHEN LEFT([DeductionCode], 1) != '~' THEN '~' + [DeductionCode]
						ELSE [DeductionCode]
					END,
				[DeductionAmount] = NULL
		FROM	DataOutCUTXP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[DeductionCode] != '81'
		AND		(
					[CoverageEndDate] IS NOT NULL	OR
					CAST(ISNULL([DeductionAmount], 0) AS float) = CAST(0 AS float)
				)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
*/
		-- (coverage end date has a valid value or DeductionFactor is null or 0) for this employee
		--	401K product
		SET @varLogMsg = 'TC - 401k Tilda logic'
/* TD #3478
		UPDATE	DO
		SET		[DeductionCode] = 
					CASE
						WHEN LEFT([DeductionCode], 1) != '~' THEN '~' + [DeductionCode]
						ELSE [DeductionCode]
					END,
				[DeductionAmount] = Null,
				[DeductionFactor] = Null
		FROM	DataOutCUTXP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[DeductionCode] = '81'
		AND		[ErrorFlag] IS NULL
		AND		(
					[CoverageEndDate] IS NOT NULL	OR
					CAST(ISNULL([DeductionFactor], 0) AS float) = CAST(0 AS float)
				)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
*/
		/**********************************************************************************************	
				Active coverage w/ null amount or factor
				401K products
		**********************************************************************************************/
		
		SET @varLogMsg = 'TC - Err Active coverage w/ null amount or factor	401K products (ErrorFlag = 10)'
		
		UPDATE	DO
		SET		[ErrorFlag] = 10
		FROM	DataOutCUTXP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[ActionFlag] IS NULL
		AND		[ProductBAFFCode] = '49'
		AND		[CoverageEndDate] IS NULL
		AND		CAST(ISNULL([DeductionFactor], 0) AS float) = CAST(0 AS float)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/**********************************************************************************************	
				Active coverage w/ null amount
				Non 401K products
		**********************************************************************************************/
		SET @varLogMsg = 'TC - Err Active coverage w/ null amount or factor	non 401K products (ErrorFlag = 11)'
		
		UPDATE	DO
		SET		[ErrorFlag] = 11
		FROM	DataOutCUTXP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[ActionFlag] IS NULL
		AND		[ProductBAFFCode] != '49'
		AND		[CoverageEndDate] IS NULL
		AND		CAST(ISNULL([DeductionAmount], 0) AS float) = CAST(0 AS float)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/**********************************************************************************************	
				Send Terms Only if the CoverageEndDate is past the Run Date
		**********************************************************************************************/
		SET @varLogMsg = 'Send Terms if past run date'
		
		UPDATE	DO
		SET		[ErrorFlag] = 88
		FROM	DataOutCUTXP01Payroll DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[CoverageEndDate] IS NOT NULL
		AND		CAST(DO.[CoverageEndDate] AS DATETIME) > GETDATE()
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		/**********************************************************************************************	
				Send Terms Once
		**********************************************************************************************/
		SET @varLogMsg = 'Send Terms Once'
		
		UPDATE	DO
		SET		[ErrorFlag] = 99
		FROM	DataOutCUTXP01Payroll DO
				INNER JOIN ArchiveDataOutCUTXP01Payroll ADO
					ON 	ADO.[mapJobsID] = DO.[mapJobsID]
					AND ADO.[PersonsID] = DO.[PersonsID]
					AND	ADO.[ProductBAFFCode] = DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		ADO.[ActionFlag] = 'T'
		AND		(ADO.[ErrorFlag] = 99 OR ADO.[ErrorFlag] IS NULL)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/*********************************************
				Flag the New Records with a N
				TD #3149
		*********************************************/
/*		
		SET @varLogMsg = 'TC - sp_Change_Mark_New_Records (2nd run)'
		
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												' 
													AND B.[ProductBAFFCode] = A.[ProductBAFFCode] 
												',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0
											
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		SET @varLogMsg = 'Track Changes Logic'

				IF @@ERROR != 0 
				BEGIN
					SET		@intError = 10
					GOTO 	ERRORHANDLER
				END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
*/		

			
	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
/*
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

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