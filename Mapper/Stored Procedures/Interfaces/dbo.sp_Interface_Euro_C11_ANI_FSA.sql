CREATE PROCEDURE stage.sp_Interface_Euro_C11_ANI_FSA
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)


AS


/******************************************************************
Purpose :	This Proc will do a 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		09/02/2005

History:	Thuy Bui		12/16/2005		TD #789, Euro-C11 ANI FSA: Old addresses sent on terminations

			Thuy Bui		01/24/2006		TD #1003, Euro - C11 ANI FSA - update to interface layout and inclusion

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 45
SET		@intJobsID 		= 740

exec 	[dbo].[sp_Interface_Euro_C11_ANI_FSA] 	@intEmployersID, 
												@intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= 45
	SET 	@intJobsID 			= 740
*/


SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,

									@intCampusEmployersID

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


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
BUSINESS RULE
*************************************************************************/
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
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DateOfBirth',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DateOfHire',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'AdditionalInformation',	112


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
																		OR
																		PC.[CoverageEndDate] 	IS 	NOT NULL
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
	END
	

/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory			= 1,
							@intLogErrorsToArchive 	= 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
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
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'EMPSSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DateOfBirth',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC11ANIFSA', 'DateOfHire',	112


--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


EXEC dbo.sp_br_Surround_Fields_With_Double_Quotes	@intJobsID


/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/

--	UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = REPLACE(CONVERT(varchar, GetDate(), 1), '/', '')
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
