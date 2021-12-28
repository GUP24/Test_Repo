CREATE PROCEDURE stage.sp_Interface_Euro_C04_FSA_Mediplan
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the interface for CUTX P01 Payroll

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				10/17/2003

History:	Thuy Bui				10/17/2003	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 45
SET		@intJobsID 		= 424

exec 	dbo.sp_Interface_Euro_C04_FSA_Mediplan 	@intEmployersID, 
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

DECLARE	@varTableName			varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 45
	SET 	@intJobsID 			= 424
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
		SET		@intError = 2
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
		SET		@intError = 3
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
		SET		@intError = 4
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
		SET		@intError = 5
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
		SET		@intError = 6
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
									@intCampusEmployersID,
									0	--Include Pending Records from the App Table


--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
/*
exec sp_DATAOUT_$							@intEmployersID, 
											@intJobsID,
											@intLogLoadID
*/
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping					@intEmployersID, 
											@intJobsID, 
											@intLogLoadID, 
											1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Update Option BAFF code
*************************************************************************/
-- Dependent Care FSA
UPDATE	DO
SET		[OptionBAFFCodeDC] = OPT.[EmployerKey]
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN PersonCoverage50 AS PC	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON PROD.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 		AS OPT	ON OPT.[OptionsID] 		= PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '20'


-- Health Care FSA
UPDATE	DO
SET		[OptionBAFFCodeHC] = OPT.[EmployerKey]
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN PersonCoverage50 AS PC	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON PROD.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 		AS OPT	ON OPT.[OptionsID] 		= PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '19'


/*************************************************************************
		Update Effective Date of Coverage
*************************************************************************/
-- Dependent Care FSA
UPDATE	DO
SET		[EffectiveDateOfCoverageDC] = PC.[CoverageBeginDate]
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN PersonCoverage50 AS PC	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON PROD.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 		AS OPT	ON OPT.[OptionsID] 		= PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '20'
AND		OPT.[EmployerKey] = '1'


-- Health Care FSA
UPDATE	DO
SET		[EffectiveDateOfCoverageHC] = PC.[CoverageBeginDate]
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN PersonCoverage50 AS PC	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON PROD.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 		AS OPT	ON OPT.[OptionsID] 		= PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '19'
AND		OPT.[EmployerKey] = '1'


/*************************************************************************
		Update Termination Date of Coverage
*************************************************************************/
-- Dependent Care FSA
UPDATE	DO
SET		[TerminationDateOfCoverageDC] = PC.[CoverageEndDate]
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN PersonCoverage50 AS PC	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON PROD.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 		AS OPT	ON OPT.[OptionsID] 		= PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '20'
AND		OPT.[EmployerKey] = '1'


-- Health Care FSA
UPDATE	DO
SET		[TerminationDateOfCoverageHC] = PC.[CoverageEndDate]
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN PersonCoverage50 AS PC	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON PROD.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 		AS OPT	ON OPT.[OptionsID] 		= PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '19'
AND		OPT.[EmployerKey] = '1'


/*************************************************************************
		Update Coverage
*************************************************************************/
UPDATE	DO
SET		[Coverage] = 'FSA'
FROM	DataOutEuroC04FSAMediplan AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		(
			[OptionBAFFCodeDC] = '1' OR
			[OptionBAFFCodeHC] = '1'
		)


/*************************************************************************
		Update Pledged Amount
*************************************************************************/
-- Dependent Care FSA
UPDATE	DO
SET		[DependentCarePledgedAmount] = PC.[GoalAmount]
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN PersonCoverage50 AS PC	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON PROD.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 		AS OPT	ON OPT.[OptionsID] 		= PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '20'
AND		OPT.[EmployerKey] = '1'


-- Health Care FSA
UPDATE	DO
SET		[HealthCarePledgedAmount] = PC.[GoalAmount]
FROM	DataOutEuroC04FSAMediplan AS DO
		INNER JOIN PersonCoverage50 AS PC	ON PC.[PersonsID] 		= DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON PROD.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 		AS OPT	ON OPT.[OptionsID] 		= PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '19'
AND		OPT.[EmployerKey] = '1'


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET	@varTableName = 'DataOutEuroC04FSAMediplan'

exec sp_br_ReplaceField 		@intEmployersID, @intJobsID, @varTableName, 'SocialSecurityNumber', '-', ''

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth', 					999

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EffectiveDateOfCoverageDC', 	999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EffectiveDateOfCoverageHC', 	999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDateOfCoverageDC', 	999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDateOfCoverageHC', 	999

exec sp_br_RoundTo2Decimal 		@intEmployersID, @intJobsID, @varTableName, 'DependentCarePledgedAmount', 	15, 0
exec sp_br_RoundTo2Decimal 		@intEmployersID, @intJobsID, @varTableName, 'HealthCarePledgedAmount', 		15, 0


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Euro_C04_FSA_Mediplan	@intEmployersID, 
												@intJobsID, 
												@intTestMode, 
												@intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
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

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	[FileName] = CONVERT(varchar, GETDATE(), 112)
WHERE 	[mapJobsID] = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	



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
