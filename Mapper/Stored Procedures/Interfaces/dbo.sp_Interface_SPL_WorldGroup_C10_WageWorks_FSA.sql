CREATE PROCEDURE stage.sp_Interface_SPL_WorldGroup_C10_WageWorks_FSA
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)


AS


/******************************************************************
Purpose :	This Proc will do an FSA Pull for SPL WorldGroup to WageWorks


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W. Collins		12/08/2005		Created (TD #441, BAEDI)

History:	Richard W. Collins		12/15/2005		Modified (TD #441, BAEDI)
													Added logic for fields 22,26 to show greater of 
													CoverageBeginDate or ProductPlanStartDate

			Thuy Bui				02/28/2006		TD #1119
													SPL WorldGroup C10 - Terms not dropping off file
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 67
SET		@intJobsID 		= 814

exec 	sp_Interface_SPL_WorldGroup_C10_WageWorks_FSA 	@intEmployersID, @intJobsID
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
	
	SET 	@intEmployersID 	= 67
	SET 	@intJobsID 			= 814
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
--Call the Dynamic Mapper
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
	Health Care FSA Mapping - Product #19
*************************************************************************/
UPDATE	DO
SET		DO.[HealthCarePlanYearElectionAmount]	= PC.[GoalAmount],
		DO.[HealthCareCoverageEffectiveDate] 	= CASE WHEN Cast(PC.[CoverageBeginDate] as Datetime) > Cast(PROD.[ProductPlanStartDate] as datetime)
													THEN PC.[CoverageBeginDate]
													ELSE PROD.[ProductPlanStartDate]
												  END,	
		DO.[HealthCareCoverageEndDate] 			= PC.[CoverageEndDate],
		DO.[HealthCareEligibilityEndDate] 		= PC.[CoverageEndDate]
FROM 	DataOutSPLWorldGroupC10WageWorksFSA DO	
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]				=	P.[mapJobsID]
												AND DO.[PersonsID]				=	P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID] 			= 	P.[EmployersID]
												AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
												AND	PROD.[EmployerKey]			=	'19'
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
												AND	OPT.[ProductsID]			= 	PC.[ProductsID]
												AND OPT.[OptionsID] 			= 	PC.[OptionsID]
												AND	OPT.[EmployerKey]			=	'1'
WHERE	DO.[mapJobsID] = @intJobsID
												

/*************************************************************************
	Dependent Care FSA Mapping - Product #20
*************************************************************************/
UPDATE	DO
SET		DO.[DependentCarePlanYearElectionAmount]	= PC.[GoalAmount],
		DO.[DependentCareCoverageEffectiveDate] 	= CASE WHEN Cast(PC.[CoverageBeginDate] as Datetime) > Cast(PROD.[ProductPlanStartDate] as datetime)
														THEN PC.[CoverageBeginDate]
														ELSE PROD.[ProductPlanStartDate]
												  	  END,	
		DO.[HealthCareCoverageEndDate] 				= PC.[CoverageEndDate],
		DO.[DependentCareEligibilityEndDate] 		= PC.[CoverageEndDate]
FROM 	DataOutSPLWorldGroupC10WageWorksFSA DO	
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]				=	P.[mapJobsID]
												AND DO.[PersonsID]				=	P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID] 			= 	P.[EmployersID]
												AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
												AND	PROD.[EmployerKey]			=	'20'
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
												AND	OPT.[ProductsID]			= 	PC.[ProductsID]
												AND OPT.[OptionsID] 			= 	PC.[OptionsID]
												AND	OPT.[EmployerKey]			=	'1'
WHERE	DO.[mapJobsID] = @intJobsID	


/*************************************************************************
	Zip Code Extension
*************************************************************************/
UPDATE	DO
SET		DO.[ZipCodeExtension] = RIGHT(P.[Zip],4)
FROM 	DataOutSPLWorldGroupC10WageWorksFSA DO	
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]				=	P.[mapJobsID]
												AND DO.[PersonsID]				=	P.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(P.[ZIP]) > 5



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
BUSINESS RULE
*************************************************************************/
/*
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'SSN'
EXEC sp_br_Chop_Field		 @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'MiddleInitial', 1

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'OriginalHireDate',	101
*/

--
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'BirthDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'EmploymentHireDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'EmploymentTerminationDate',	101
--exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'HealthCareEligibilityDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'HealthCareCoverageEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'HealthCareCoverageEndDate',	101
--exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'DependentCareEligibilityDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'DependentCareCoverageEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'DependentCareCoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'HealthCareEligibilityEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'DependentCareEligibilityEndDate',	101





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
											@vcAdditionalClause	= '', --, AND A.[ProductBAFFCode]  = B.[ProductBAFFCode] ',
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
		
		-- Product 19 --
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSPLWorldGroupC10WageWorksFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareCoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSPLWorldGroupC10WageWorksFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareEligibilityEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
									
		-- Product 20
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSPLWorldGroupC10WageWorksFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DependentCareCoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSPLWorldGroupC10WageWorksFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DependentCareEligibilityEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutSPLWorldGroupC10WageWorksFSA',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		/**********************************************************************************************	
					Send Terms Once
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutSPLWorldGroupC10WageWorksFSA DO
				INNER JOIN ArchiveDataOutSPLWorldGroupC10WageWorksFSA ADO 	ON	DO.[mapJobsID] 		=	ADO.[mapJobsID]
																			AND	DO.[PersonsID]		=	ADO.[PersonsID]
																			AND	ISNULL(DO.[EmploymentTerminationDate],'') 		= ISNULL(ADO.[EmploymentTerminationDate],'') 
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EmploymentTerminationDate] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutSPLWorldGroupC10WageWorksFSA DO
				INNER JOIN ArchiveDataOutSPLWorldGroupC10WageWorksFSA ADO 	ON	DO.[mapJobsID] 		=	ADO.[mapJobsID]
																			AND	DO.[PersonsID]		=	ADO.[PersonsID]
																			AND	ISNULL(DO.[HealthCareCoverageEndDate],'') 		= ISNULL(ADO.[HealthCareCoverageEndDate],'') 
																			AND	ISNULL(DO.[DependentCareCoverageEndDate],'') 	= ISNULL(ADO.[DependentCareCoverageEndDate],'') 
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[HealthCareCoverageEndDate] IS NOT NULL
		AND		DO.[DependentCareCoverageEndDate] IS NOT NULL
	END
	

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

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/
DECLARE @varPlanYearStartDate as varchar(25)

-- SET @varPlanYearStartDate = '20060101'
select 	@varPlanYearStartDate = Convert(varchar, [ProductPlanStartDate], 112)
from 	camProducts 
where 	employerKey = '19'


--	UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	[FileName] = @varPlanYearStartDate + '.' + CONVERT(varchar, GetDate(), 112)
WHERE 	[mapJobsID] = @intJobsID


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
