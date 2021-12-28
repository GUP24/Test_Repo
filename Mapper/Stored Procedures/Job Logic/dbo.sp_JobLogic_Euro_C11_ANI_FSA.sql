Create Procedure [stage].[sp_JobLogic_Euro_C11_ANI_FSA]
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

Authors	:	Thuy Bui		06/27/2006

History:	Thuy Bui		12/16/2005		TD #789, Euro-C11 ANI FSA: Old addresses sent on terminations

			Thuy Bui		01/24/2006		TD #1003, Euro - C11 ANI FSA - update to interface layout and inclusion
			
			Sean Macklin	22-Nov-2010		QC #108927 Add Product 19

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 740
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_C11_ANI_FSA]	@intEmployersID, 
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
	SET		@intJobsID 			= 740
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Euro_C11_ANI_FSA'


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
		Additional mappings for coverage information - HCFSA
*************************************************************************/
UPDATE	DO
SET		[YR_MED_FSA]		=	PC.[GoalAmount],
		[PP_MED_FSA]		=	PC.[PayPeriodCostPre],
		[FSAEFFDATE]		=	PC.[CoverageBeginDate],
		[FSATRMDATE]		=	PC.[CoverageEndDate]
FROM	DataOutEuroC11ANIFSA AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'19'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
		And IsNull (OPT.[EmployerKey],'0') <> '4'

/*************************************************************************
		Additional mappings for coverage information - DCFSA
*************************************************************************/
UPDATE	DO
SET		[YR_DCA]			=	PC.[GoalAmount],
		[PP_DCA]			=	PC.[PayPeriodCostPre],
		[DCAEFFDATE]		=	PC.[CoverageBeginDate],
		[DCATERMDATE]		=	PC.[CoverageEndDate]
FROM	DataOutEuroC11ANIFSA AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'20'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID

/*************************************************************************
		Additional mappings for coverage information - Medical
*************************************************************************/
UPDATE	DO
SET		[CORE_PP]			=	PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost],
		[COREFFDATE]		=	PC.[CoverageBeginDate],
		[CORETRMDATE]		=	PC.[CoverageEndDate]
FROM	DataOutEuroC11ANIFSA AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'1'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Additional mappings for coverage information - Dental
*************************************************************************/
UPDATE	DO
SET		[VISION_PP]			=	PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost],
		[VISEFFDATE]		=	PC.[CoverageBeginDate],
		[VISTRMDATE]		=	PC.[CoverageEndDate]
FROM	DataOutEuroC11ANIFSA AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'3'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Additional mappings for coverage information - Vision
*************************************************************************/
UPDATE	DO
SET		[DENTAL_PP]			=	PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost],
		[DENEFFDATE]		=	PC.[CoverageBeginDate],
		[DENTRMDATE]		=	PC.[CoverageEndDate]
FROM	DataOutEuroC11ANIFSA AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'2'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Additional mappings for coverage information - Vision
*************************************************************************/
UPDATE	DO
SET		[IOI_YR]			=	PC.[GoalAmount],
		[IOI_PP]			=	PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost],
		[IOIEFFDATE]		=	PC.[CoverageBeginDate],
		[IOITRMDATE]		=	PC.[CoverageEndDate]
FROM	DataOutEuroC11ANIFSA AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'32'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Additional mappings for coverage information - Vision
*************************************************************************/
UPDATE	DO
SET		[ADP_YR]			=	PC.[GoalAmount],
		[ADP_PP]			=	PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost],
		[ADPEFFDATE]		=	PC.[CoverageBeginDate],
		[ADPTRMDATE]		=	PC.[CoverageEndDate]
FROM	DataOutEuroC11ANIFSA AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'31'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Additional mappings for coverage information - Limited Health Care
*************************************************************************/
UPDATE	DO
SET		[YR_LP_FSA]			=	PC.[GoalAmount],
		[PP_LP_FSA]			=	PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost],
		[LPEFFDATE]			=	PC.[CoverageBeginDate],
		[LPTRMDATE]			=	PC.[CoverageEndDate]
FROM	DataOutEuroC11ANIFSA AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'19'
		INNER JOIN camOptions AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[EmployerKey]	=	'4'

WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'EMPSSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'FSAEFFDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'FSATRMDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DCAEFFDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DCATERMDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'COREFFDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'CORETRMDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'VISEFFDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'VISTRMDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DENEFFDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DENTRMDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'LIFEFFDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'LIFETRMDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'IOIEFFDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'IOITRMDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'ADPEFFDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'ADPTRMDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'LPEFFDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'LPTRMDATE',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DateOfBirth',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DateOfHire',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'AdditionalInformation',	112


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
				Only track changes on FSA & DCA because other core product only included if FSA products pulled.
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		UPDATE	DO
		SET		[CORETRMDATE] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutEuroC11ANIFSA AS DO
				INNER JOIN PersonCoverage50 AS PC 				ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
																AND	PC.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 					ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'1'
				INNER JOIN camOptions AS OPT 					ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PC.[OptionsID]
																AND	(
																		OPT.[OptOutFlag] 		= 	1
																		OR 
																		PC.[CoverageEndDate] 	IS 	NOT NULL
																	)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		DO.[COREFFDATE] IS NOT NULL
		
	
		UPDATE	DO
		SET		[DENTRMDATE] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutEuroC11ANIFSA AS DO
				INNER JOIN PersonCoverage50 AS PC 				ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
																AND	PC.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 					ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'2'
				INNER JOIN camOptions AS OPT 					ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PC.[OptionsID]
																AND	(
																		OPT.[OptOutFlag] 		= 	1
																		OR PC.[CoverageEndDate] 	IS 	NOT NULL
																	)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		DO.[DENEFFDATE] IS NOT NULL

	
		UPDATE	DO
		SET		[VISTRMDATE] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutEuroC11ANIFSA AS DO
				INNER JOIN PersonCoverage50 AS PC 				ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
																AND	PC.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 					ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'3'
				INNER JOIN camOptions AS OPT 					ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PC.[OptionsID]
																AND	(
																		OPT.[OptOutFlag] 		= 	1
																		OR
																		PC.[CoverageEndDate] 	IS 	NOT NULL
																	)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		DO.[VISEFFDATE] IS NOT NULL

	
		UPDATE	DO
		SET		[FSATRMDATE] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutEuroC11ANIFSA AS DO
				INNER JOIN PersonCoverage50 AS PC 				ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
																AND	PC.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 					ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'19'
				INNER JOIN camOptions AS OPT 					ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PC.[OptionsID]
																AND	(
																		OPT.[OptOutFlag] 		= 	1
																		OR
																		PC.[CoverageEndDate] 	IS 	NOT NULL
																	)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		DO.[FSAEFFDATE] IS NOT NULL

	
		UPDATE	DO
		SET		[DCATERMDATE] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutEuroC11ANIFSA AS DO
				INNER JOIN PersonCoverage50 AS PC 				ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
																AND	PC.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 					ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'20'
				INNER JOIN camOptions AS OPT 					ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PC.[OptionsID]
																AND	(
																		OPT.[OptOutFlag] 		= 	1
																		OR 
																		PC.[CoverageEndDate] 	IS 	NOT NULL
																	)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		DO.[DCAEFFDATE] IS NOT NULL

	
		UPDATE	DO
		SET		[IOITRMDATE] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutEuroC11ANIFSA AS DO
				INNER JOIN PersonCoverage50 AS PC 				ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
																AND	PC.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 					ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'32'
				INNER JOIN camOptions AS OPT 					ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PC.[OptionsID]
																AND	(
																		OPT.[OptOutFlag] 		= 	1
																		OR
																		PC.[CoverageEndDate] 	IS 	NOT NULL
																	)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		DO.[IOIEFFDATE] IS NOT NULL

	
		UPDATE	DO
		SET		[ADPTRMDATE] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutEuroC11ANIFSA AS DO
				INNER JOIN PersonCoverage50 AS PC 				ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
																AND	PC.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 					ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'31'
				INNER JOIN camOptions AS OPT 					ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PC.[OptionsID]
																AND	(
																		OPT.[OptOutFlag] 		= 	1
																		OR
																		PC.[CoverageEndDate] 	IS 	NOT NULL
																	)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		DO.[ADPEFFDATE] IS NOT NULL

	
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		/**********************************************************************************************	
				Do not send term
				How long should the terminated members remain on the file? 60 days
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		UPDATE	DO
		SET		[AdditionalInformation] = 
					CASE
						WHEN [AdditionalInformation] IS NULL THEN DO.[FSATRMDATE]
						ELSE dbo.mapMaxDate(
												CAST([AdditionalInformation] 	AS datetime),
												CAST([FSATRMDATE] 				AS datetime)
											)
					END
		FROM	DataOutEuroC11ANIFSA AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[FSATRMDATE] IS NOT NULL


		UPDATE	DO
		SET		[AdditionalInformation] = 
					CASE
						WHEN [AdditionalInformation] IS NULL THEN DO.[DCATERMDATE]
						ELSE dbo.mapMaxDate(
												CAST([AdditionalInformation] 	AS datetime),
												CAST([DCATERMDATE] 				AS datetime)
											)
					END
		FROM	DataOutEuroC11ANIFSA AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[DCATERMDATE] IS NOT NULL


		UPDATE	DO
		SET		[AdditionalInformation] = 
					CASE
						WHEN [AdditionalInformation] IS NULL THEN DO.[FSATRMDATE]
						ELSE dbo.mapMaxDate(
												CAST([AdditionalInformation] 	AS datetime),
												CAST([FSATRMDATE] 				AS datetime)
											)
					END
		FROM	DataOutEuroC11ANIFSA AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[FSATRMDATE] IS NOT NULL


		UPDATE	DO
		SET		[AdditionalInformation] = 
					CASE
						WHEN [AdditionalInformation] IS NULL THEN DO.[CORETRMDATE]
						ELSE dbo.mapMaxDate(
												CAST([AdditionalInformation] 	AS datetime),
												CAST([CORETRMDATE] 				AS datetime)
											)
					END
		FROM	DataOutEuroC11ANIFSA AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[CORETRMDATE] IS NOT NULL


		UPDATE	DO
		SET		[AdditionalInformation] = 
					CASE
						WHEN [AdditionalInformation] IS NULL THEN DO.[VISTRMDATE]
						ELSE dbo.mapMaxDate(
												CAST([AdditionalInformation] 	AS datetime),
												CAST([VISTRMDATE] 				AS datetime)
											)
					END
		FROM	DataOutEuroC11ANIFSA AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[VISTRMDATE] IS NOT NULL


		UPDATE	DO
		SET		[AdditionalInformation] = 
					CASE
						WHEN [AdditionalInformation] IS NULL THEN DO.[DENTRMDATE]
						ELSE dbo.mapMaxDate(
												CAST([AdditionalInformation] 	AS datetime),
												CAST([DENTRMDATE] 				AS datetime)
											)
					END
		FROM	DataOutEuroC11ANIFSA AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[DENTRMDATE] IS NOT NULL


		UPDATE	DO
		SET		[AdditionalInformation] = 
					CASE
						WHEN [AdditionalInformation] IS NULL THEN DO.[IOITRMDATE]
						ELSE dbo.mapMaxDate(
												CAST([AdditionalInformation] 	AS datetime),
												CAST([IOITRMDATE] 				AS datetime)
											)
					END
		FROM	DataOutEuroC11ANIFSA AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[IOITRMDATE] IS NOT NULL


		UPDATE	DO
		SET		[AdditionalInformation] = 
					CASE
						WHEN [AdditionalInformation] IS NULL THEN DO.[ADPTRMDATE]
						ELSE dbo.mapMaxDate(
												CAST([AdditionalInformation] 	AS datetime),
												CAST([ADPTRMDATE] 				AS datetime)
											)
					END
		FROM	DataOutEuroC11ANIFSA AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[ADPTRMDATE] IS NOT NULL

		UPDATE	DO
		SET		[AdditionalInformation] = 
					CASE
						WHEN [AdditionalInformation] IS NULL THEN DO.[LPTRMDATE]
						ELSE dbo.mapMaxDate(
												CAST([AdditionalInformation] 	AS datetime),
												CAST([LPTRMDATE] 				AS datetime)
											)
					END
		FROM	DataOutEuroC11ANIFSA AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[LPTRMDATE] IS NOT NULL


		UPDATE	DO
		SET		[AdditionalInformation] = 
					CASE
						WHEN [AdditionalInformation] IS NULL THEN P.[TerminationDate]
						ELSE dbo.mapMaxDate(
												CAST(DO.[AdditionalInformation] 	AS datetime),
												CAST(P.[TerminationDate] 			AS datetime)
											)
					END
		FROM	DataOutEuroC11ANIFSA AS DO
				INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	DO.[mapJobsID]
											AND	P.[MapperID]	=	DO.[MapperID]
											AND	P.[TerminationDate]	IS NOT NULL
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL


		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutEuroC11ANIFSA AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[AdditionalInformation] IS NOT NULL
		AND		DATEDIFF(d, CAST(ISNULL([AdditionalInformation], '') AS datetime), GETDATE()) > 60
		

		--	this interface should only pull data from location 12 "TYEE MCM"
		UPDATE	DO
		SET		[ErrorFlag] = 2
		FROM	DataOutEuroC11ANIFSA AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[DEPTLABL] != 'TYEE MCM'
		
		
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'FSATRMDATE',	112
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DCATERMDATE',	112
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'CORETRMDATE',	112
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'VISTRMDATE',	112
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DENTRMDATE',	112
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'IOITRMDATE',	112
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'ADPTRMDATE',	112
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'LPTRMDATE',	112
	END
	

/*************************************************************************
		Euro-C11 ANI FSA: Old addresses sent on terminations
*************************************************************************/
UPDATE	DO
SET		[EMPSSN]		=	P.[SSN],
		[LAST]			=	P.[LastName],
		[FIRST]			=	P.[FirstName],
		[ADDR_1]		=	P.[Address],
		[ADDR_2]		=	P.[Address2],
		[CITY]			=	P.[City],
		[STATE]			=	P.[State],
		[ZIP]			=	P.[Zip],
		[PHONE]			=	P.[HomePhone],
		[EMPSEX]		=	P.[eeGenderID],
		[FILESTAT]		=	P.[eeMaritalStatusID],
		[DEPTLABL]		=	EL.[EmployerKey],
		[EMP_STAT]		=	P.[eePersonStatusID],
		[DateOfBirth]	=	P.[DateOfBirth],
		[DateOfHire]	=	P.[HireDate]
FROM	DataOutEuroC11ANIFSA AS DO
		INNER JOIN Persons50 AS P				ON	P.[mapJobsID]				=	DO.[mapJobsID]
												AND	P.[MapperID]				=	DO.[MapperID]
		INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
												AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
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
Business Rules
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'EMPSSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DateOfBirth',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DateOfHire',	112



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