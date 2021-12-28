CREATE PROCEDURE stage.sp_Interface_Northside_C05_SBS_FSA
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

History:	Thuy Bui				11/09/2004	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 24
SET		@intJobsID 		= 573

exec 	dbo.sp_Interface_Northside_C05_SBS_FSA 	@intEmployersID, 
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
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= 573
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
/*
exec sp_DATAOUT_$							@intEmployersID, 
											@intJobsID,
											@intLogLoadID
*/
--Call the Dynamic Mapper sp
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
		Populate FSA Amounts
*************************************************************************/
UPDATE	DO
SET		[HealthCareSpendingAccount] = PC.[PayPeriodCostPre]
FROM	DataOutNorthsideC05SBSFSA AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'19'
		INNER JOIN camOptions 		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[EmployerKey]	=	'1'
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[DependentCareSpendingAccount] = PC.[PayPeriodCostPre]
FROM	DataOutNorthsideC05SBSFSA AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'20'
		INNER JOIN camOptions 		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[EmployerKey]	=	'1'
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		EffectiveDate
*************************************************************************/
UPDATE	DO
SET		[EffectiveDate] = 
			(
				SELECT	MAX(PC.[CoverageChangeDate])
				FROM 	PersonCoverage50 AS PC	
						INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
															AND	PROD.[ProductsID]	=	PC.[ProductsID]
															AND	PROD.[EmployerKey]	IN	('19', '20')
						INNER JOIN camOptions 		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
															AND	OPT.[ProductsID]	=	PC.[ProductsID]
															AND	OPT.[OptionsID]		=	PC.[OptionsID]
															AND	OPT.[EmployerKey]	=	'1'
				WHERE	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND		PC.[PersonsID]		=	DO.[PersonsID]
			)
FROM	DataOutNorthsideC05SBSFSA AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		TerminationDate
*************************************************************************/
UPDATE	DO
SET		[TerminationDate] = 
			(
				SELECT	MAX(PC.[CoverageEndDate])
				FROM 	PersonCoverage50 AS PC	
						INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
															AND	PROD.[ProductsID]	=	PC.[ProductsID]
															AND	PROD.[EmployerKey]	IN	('19', '20')
						INNER JOIN camOptions 		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
															AND	OPT.[ProductsID]	=	PC.[ProductsID]
															AND	OPT.[OptionsID]		=	PC.[OptionsID]
															AND	OPT.[EmployerKey]	=	'1'
				WHERE	PC.[mapJobsID]		=	DO.[mapJobsID]
				AND		PC.[PersonsID]		=	DO.[PersonsID]
			)
FROM	DataOutNorthsideC05SBSFSA AS DO
WHERE	DO.[mapJobsID] = @intJobsID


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
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutNorthsideC05SBSFSA', 'SSN'


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC05SBSFSA', 'BirthDate',			999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC05SBSFSA', 'EffectiveDate',		999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC05SBSFSA', 'TerminationDate',	999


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
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutNorthsideC05SBSFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutNorthsideC05SBSFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutNorthsideC05SBSFSA',
									@vcColumnName	= 'TerminationDate',
									@intTimeOrDays	= 1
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


-- UPDATE FILENAME
DECLARE	@cTodayDate	char(8)

SET 	@cTodayDate = REPLACE(CONVERT(varchar, GETDATE(), 101), '/', '')

UPDATE 	mapFileCreator
SET 	[FileName] = LEFT(@cTodayDate, 4) + RIGHT(@cTodayDate, 2)
WHERE 	[mapJobsID] = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	[CompletedDateTime] = GetDate(), 
		[LoadSuccess] = 1
WHERE 	[mapFileLoadLogID] = @intLogLoadID	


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
