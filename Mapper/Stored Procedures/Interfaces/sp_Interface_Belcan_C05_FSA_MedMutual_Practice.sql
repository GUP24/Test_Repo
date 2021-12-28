CREATE PROCEDURE [STAGE].[sp_Interface_Belcan_C05_FSA_MedMutual_Practice]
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

Authors	:	Christopher Richards	07/21/2003

History:	Christopher Richards	07/21/2003	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 26
SET		@intJobsID 		= 743

exec 	dbo.sp_Interface_Belcan_C05_FSA_MedMutual_Practice 	@intEmployersID, 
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

DECLARE	@varTableName			varchar(100)

DECLARE	@dtProductPlanStartDate19	datetime
DECLARE	@dtProductPlanStartDate20	datetime
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 26
	SET 	@intJobsID 			= 743
*/


SET NOCOUNT ON

SET @varTableName = 'DataOutBelcanC05practice'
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
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
				
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

/**************************************
	UPDATE SALARY_TYPE
**************************************/
UPDATE DO
SET [SALARY_TYPE] = PAY.[EmployerKey]
FROM 	DataOutBelcanC05practice AS DO
		INNER JOIN Persons50 AS P
			ON P.MapJobsID = DO.MapJobsID
			AND P.PersonsID = DO.PersonsID
		INNER JOIN PersonCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
		INNER JOIN camPayCycle AS Pay
			ON PAY.[PayCycleID] = P.[PayCycleID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		CAST(PROD.EmployerKey AS int) IN ('19','20')										
--AND		OPT.[OptOutFlag] = 0						
		
/************************************************************
-- Update FSA coverage data 
************************************************************/
UPDATE	DO
SET		[UNREIMBURSED_MEDICAL_FSA] = 
			CASE PROD.[TaxBasis]	
				WHEN 0 THEN CONVERT(varchar, CAST(ROUND((PC.[PayPeriodCostPost] * 100),0) as int))	-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, CAST(ROUND((PC.[PayPeriodCostPre] * 100),0) as int))	-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, CAST(ROUND((PC.[PayPeriodCostPost] * 100),0) as int))	-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, CAST(ROUND((PC.[PayPeriodCostPre] * 100),0) as INT) + 
										ROUND((PC.[PayPeriodCostPost] * 100),0))		-- [DeductionAmount] Both
			END,																	-- [DependentFSA],
		[MEDICAL_FSA_ANNUAL_GOAL_AMOUNT] = CONVERT(varchar, CAST(ROUND((PC.[GoalAmount] * 100),0) as int))
FROM 	DataOutBelcanC05practice AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.EmployerKey = '19'										-- 19	==	FSA Medical
--AND		OPT.[OptOutFlag] = 0													-- Only pull non opt out options


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Dependent FSA coverage data 
************************************************************/
UPDATE	DO
SET		[DEPENDENT_FSA] = 
			CASE PROD.[TaxBasis]	
				WHEN 0 THEN CONVERT(varchar, CAST(ROUND((PC.[PayPeriodCostPost] * 100),0) as int))	-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, CAST(ROUND((PC.[PayPeriodCostPre] * 100),0) as int))	-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, CAST(ROUND((PC.[PayPeriodCostPost] * 100),0) as int))	-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, CAST(ROUND((PC.[PayPeriodCostPre] * 100),0) as int) + 
										ROUND((PC.[PayPeriodCostPost] * 100),0))		-- [DeductionAmount] Both
			END,																	-- [DependentFSA],
		[DEPENDENT_FSA_ANNUAL_GOAL_AMOUNT] = CONVERT(varchar, CAST(ROUND((PC.[GoalAmount] * 100),0) as int))
FROM 	DataOutBelcanC05practice AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		PROD.EmployerKey = '20'										-- 20	==	Dependent FSA 
--AND		OPT.OptOutFlag = 0														-- Only pull non opt out options

/*************************************************************************
	Update Medical FSA Benefit Effective Date and Term Date
*************************************************************************/
UPDATE	DO
SET		[MEDICAL_FSA_BENEFIT_EFFECTIVE_DATE] = PC.[CoverageChangeDate],
		[MEDICAL_FSA_BENEFIT_TERMINATION_DATE] = PC.[CoverageEndDate]
FROM 	DataOutBelcanC05practice AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.EmployerKey = '19'				--19 == Medical FSA						
--AND		OPT.[OptOutFlag] = 0					

/*************************************************************************
	Update Dependent FSA Benefit Effective Date and Term Date
*************************************************************************/
UPDATE	DO
SET		[DEPENDENT_FSA_BENEFIT_EFFECTIVE_DATE] = PC.[CoverageChangeDate],
		[DEPENDENT_FSA_BENEFIT_TERMINATION_DATE] = PC.[CoverageEndDate]
FROM 	DataOutBelcanC05practice AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.EmployerKey = '20'				--20 == Dependent FSA						
--AND		OPT.[OptOutFlag] = 0

/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutBelcanC05practice'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/***********************************************************
BUSINESS RULES
***********************************************************/
EXEC sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'EMPLOYEE_NUMBER'
EXEC sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'SSN'

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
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
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		-- Employee
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBelcanC05practice',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'MEDICAL_FSA_BENEFIT_TERMINATION_DATE',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 10	-- mm/dd/yy

		-- Dependent
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBelcanC05practice',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DEPENDENT_FSA_BENEFIT_TERMINATION_DATE',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 10

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutBelcanC05practice',
									@vcColumnName	= 'MEDICAL_FSA_BENEFIT_TERMINATION_DATE',
									@intTimeOrDays	= 60
		*/							
		UPDATE 	DO
		SET 	ErrorFlag = 98
		FROM	DataOutBelcanC05practice DO
				INNER JOIN ArchiveDataOutBelcanC05practice ADOH
					ON 	DO.[mapJobsID] 						= ADOH.[mapJobsID]
					AND DO.[MapperID] 						= ADOH.[MapperID]
					AND ISNULL(DO.[MEDICAL_FSA_BENEFIT_TERMINATION_DATE], '') = ISNULL(ADOH.[MEDICAL_FSA_BENEFIT_TERMINATION_DATE], '')
					AND ISNULL(DO.[DEPENDENT_FSA_BENEFIT_TERMINATION_DATE], '') = ISNULL(ADOH.[DEPENDENT_FSA_BENEFIT_TERMINATION_DATE], '')
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ActionFlag] = 'T'
		AND		ADOH.[ActionFlag] = 'T'
		AND		DATEDIFF(d, CAST(DO.[MEDICAL_FSA_BENEFIT_TERMINATION_DATE] AS datetime), GETDATE()) > 60
		AND		DATEDIFF(d, CAST(DO.[DEPENDENT_FSA_BENEFIT_TERMINATION_DATE] AS datetime), GETDATE()) > 60
						
		
		/**********************************************************************************************	
				Modified 9/30/2005 per TD#247: Included DependentFSABenefitTerminationDate in same query.
				Err the records where BOTH CoverageEndDate AND DependentFSABenefitTerminationDate are
				before or equal to the coverage begin date
		**********************************************************************************************/
		
		UPDATE	DO
		SET		ErrorFlag = 1
		FROM	DataOutBelcanC05practice DO
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.ErrorFlag IS NULL
		AND		(
				DATEDIFF(d, CAST(DO.[MEDICAL_FSA_BENEFIT_TERMINATION_DATE] AS datetime), CAST(DO.[MEDICAL_FSA_BENEFIT_EFFECTIVE_DATE] AS datetime)) > 0
				AND	DO.[MEDICAL_FSA_BENEFIT_EFFECTIVE_DATE] IS NOT NULL
				AND	DO.[MEDICAL_FSA_BENEFIT_TERMINATION_DATE] IS NOT NULL
				)
		AND
				(
				DATEDIFF(d, CAST(DO.[DEPENDENT_FSA_BENEFIT_TERMINATION_DATE] AS datetime), CAST(DO.[DEPENDENT_FSA_BENEFIT_EFFECTIVE_DATE] AS datetime)) > 0
				AND	DO.[DEPENDENT_FSA_BENEFIT_EFFECTIVE_DATE] IS NOT NULL
				AND	DO.[DEPENDENT_FSA_BENEFIT_TERMINATION_DATE] IS NOT NULL
				)
		
		
		/**********************************************************************************************
				Modified 9/30/2005 per TD#247: Included DependentFSABenefitTerminationDate in same query.	
				Err the records that sent as new more than once. How does that happened?
		**********************************************************************************************/
		UPDATE 	DO
		SET 	ErrorFlag = 2
		FROM	DataOutBelcanC05practice DO
				INNER JOIN ArchiveDataOutBelcanC05practiceHistory ADOH
					ON 	DO.[mapJobsID] 						= ADOH.[mapJobsID]
					AND DO.[MapperID] 						= ADOH.[MapperID]
					AND ISNULL(DO.[MEDICAL_FSA_BENEFIT_EFFECTIVE_DATE], '') 	= ISNULL(ADOH.[MEDICAL_FSA_BENEFIT_EFFECTIVE_DATE], '')
					AND ISNULL(DO.[DEPENDENT_FSA_BENEFIT_EFFECTIVE_DATE], '') 	= ISNULL(ADOH.[DEPENDENT_FSA_BENEFIT_EFFECTIVE_DATE], '')
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ActionFlag] = 'N'
		AND		ADOH.[ActionFlag] = 'N'
		
		/**********************************************************************************************	
				Modified 9/30/2005 per TD#247: Included DependentFSABenefitTerminationDate in same query.
				Err the records that were termed in 2003
		**********************************************************************************************/
		SELECT	@dtProductPlanStartDate19 = [ProductPlanStartDate]
		FROM	camProducts
		WHERE	[EmployerKey] = '19'
		
		
		SELECT	@dtProductPlanStartDate20 = [ProductPlanStartDate]
		FROM	camProducts
		WHERE	[EmployerKey] = '20'
		
		
		UPDATE 	DO
		SET 	[ErrorFlag] = 3  
		FROM	DataOutBelcanC05practice AS DO
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		CAST(DO.[MEDICAL_FSA_BENEFIT_TERMINATION_DATE] AS datetime) < @dtProductPlanStartDate19
		AND		CAST(DO.[DEPENDENT_FSA_BENEFIT_TERMINATION_DATE] AS datetime) < @dtProductPlanStartDate20
		
	END

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'BIRTH_DATE', 		10
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'HIRE_DATE',			10
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'MEDICAL_FSA_BENEFIT_EFFECTIVE_DATE',	10
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'MEDICAL_FSA_BENEFIT_TERMINATION_DATE',		10
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'EMPLOYMENT_TERMINATION_DATE',		10
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'DEPENDENT_FSA_BENEFIT_EFFECTIVE_DATE',		10
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'DEPENDENT_FSA_BENEFIT_TERMINATION_DATE',		10

EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'BIRTH_DATE', 		'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'HIRE_DATE', 			'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'MEDICAL_FSA_BENEFIT_EFFECTIVE_DATE', 	'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'MEDICAL_FSA_BENEFIT_TERMINATION_DATE', 	'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'EMPLOYMENT_TERMINATION_DATE', 	'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'DEPENDENT_FSA_BENEFIT_EFFECTIVE_DATE', 	'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBelcanC05practice', 'DEPENDENT_FSA_BENEFIT_TERMINATION_DATE', 	'-', ''

/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/


--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN







go
dba.stagetodbo
go
