CREATE PROCEDURE stage.sp_Interface_PERA_S20_Unum_New_Approval_ESO_Mailers
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do an ESO New Approval Mailer for CoPERA

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		05/09/2005

History:	Richard W Collins		05/09/2005	Created

			Richard W Collins		Removed Dynamic Mapping and added Insert / Select code directly to Stored procedure
									Added code to Update Country Code in a seperate statement.

Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 68
SET			@intJobsID 		= 689

exec 		dbo.sp_Interface_PERA_S20_Unum_New_Approval_ESO_Mailers 	@intEmployersID, @intJobsID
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
	SET 	@intEmployersID 	= 68
	SET 	@intJobsID 			= 689
*/


SET NOCOUNT ON


/*************************************************************************
	Added Truncation due to Performance issue
*************************************************************************/
TRUNCATE TABLE camClasses
TRUNCATE TABLE camClassesOptions
TRUNCATE TABLE cameeCoverageLevels
TRUNCATE TABLE cameeDependentRelation
TRUNCATE TABLE cameeElectionType
TRUNCATE TABLE cameeEvents
TRUNCATE TABLE cameeGender
TRUNCATE TABLE cameeMaritalStatus
TRUNCATE TABLE cameePersonStatus
TRUNCATE TABLE cameeSalutation
TRUNCATE TABLE camEmployerInfoLabel45
TRUNCATE TABLE camEmployerOrgDateLabel45
TRUNCATE TABLE camEmployerOrgLabel45
TRUNCATE TABLE camEmployers
TRUNCATE TABLE camEmployers45
TRUNCATE TABLE camEmployerSalaryLabel45
TRUNCATE TABLE camEmployersLocation
TRUNCATE TABLE camEmployersNegativesOptions
TRUNCATE TABLE camOptions
TRUNCATE TABLE camOptionsCoverageLevels
TRUNCATE TABLE camOrgFieldsValues31
TRUNCATE TABLE camPayCalendar
TRUNCATE TABLE camPayCycle
TRUNCATE TABLE camProducts
TRUNCATE TABLE camProductsCoverageLevels
TRUNCATE TABLE cameeDependentStatus
TRUNCATE TABLE camEmployerPersonStatus
TRUNCATE TABLE camEmployersLocationOptions
TRUNCATE TABLE camEmployerDependentRelation
TRUNCATE TABLE camOptionsLevels
TRUNCATE TABLE camNextYearPayCalendar
TRUNCATE TABLE camNextYearPayCycle
TRUNCATE TABLE camState

TRUNCATE TABLE Persons50
TRUNCATE TABLE PersonCoverage50

TRUNCATE TABLE DataOutPERAP01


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

--exec sp_br_ReplaceField	 	@intEmployersID, @intJobsID, 'DataOutPERAC05UnumESO', 'MiscField3',	'.', ''
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAC05UnumESO', 'MiscField4',	101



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
											@intAddBackTerm		= 0,
											@intAddBackChange	= 1


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


	END
	
/**********************************************************************************************	
--				Error out records with Other non-opt out Coverages
				Removed per ISD update 2005.03 during development
**********************************************************************************************/
/*
UPDATE	DO
SET		DO.[ErrorFlag] = '1'
FROM	DataOutPERAC05UnumESO DO
JOIN	Persons50 AS P	
		ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
		AND	P.[MapperID]		=	DO.[MapperID]
JOIN 	PersonCoverage50 AS PC
		ON  PC.[EmployersID] 	= 	P.[EmployersID]
		AND PC.[PersonsID] 		= 	P.[PersonsID]
JOIN 	camProducts AS PROD
		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
		AND PROD.[ProductsID] 	=	PC.[ProductsID]
		AND	PROD.[EmployerKey]	!=	'14'
JOIN 	camOptions AS OPT
		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
		AND OPT.[ProductsID] 	=	PC.[ProductsID]
		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] 			= 	@intJobsID
*/
/**********************************************************************************************	
	ISD 2005.03
	
	Include members who increase coverage on Plan #1
	 - Err out those added back from change which did not increase.
	
**********************************************************************************************/
UPDATE	DO
SET		DO.[ErrorFlag] = '2'
FROM	DataOutPERAC05UnumESO DO
JOIN	ArchiveDataOutPERAC05UnumESO ADO
		ON	DO.[MapperID]		=	ADO.[MapperID]
		AND	DO.[mapJobsID]		= 	ADO.[mapJobsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ErrorFlag],'') = ''
AND		ADO.[MiscField2] >= DO.[MiscField2]

/**********************************************************************************************	
	ISD 2005.03
	
	Error out Coverages with ProductStartDate prior to 4/1/2005
		
**********************************************************************************************/
UPDATE	DO
SET		DO.[ErrorFlag] = '3'
FROM	DataOutPERAC05UnumESO DO
JOIN	Persons50 AS P	
		ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
		AND	P.[MapperID]		=	DO.[MapperID]
JOIN 	PersonCoverage50 AS PC
		ON  PC.[EmployersID] 	= 	P.[EmployersID]
		AND PC.[PersonsID] 		= 	P.[PersonsID]
JOIN 	camProducts AS PROD
		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
		AND PROD.[ProductsID] 	=	PC.[ProductsID]
		AND	PROD.[EmployerKey]  = 	14
JOIN 	camOptions AS OPT
		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
		AND OPT.[ProductsID] 	=	PC.[ProductsID]
		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		ISNULL(DO.[ErrorFlag],'') = ''
AND		Cast(PC.[CoverageBeginDate] as datetime) <= Cast('4/1/2005' as datetime)


/**********************************************************************************************	
	TD #4013
	
	Err out terminations	
**********************************************************************************************/
UPDATE	DO
SET		DO.[ErrorFlag] = '4'
FROM	DataOutPERAC05UnumESO DO
JOIN	Persons50 AS P	
		ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
		AND	P.[MapperID]		=	DO.[MapperID]
JOIN 	PersonCoverage50 AS PC
		ON  PC.[EmployersID] 	= 	P.[EmployersID]
		AND PC.[PersonsID] 		= 	P.[PersonsID]
JOIN 	camProducts AS PROD
		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
		AND PROD.[ProductsID] 	=	PC.[ProductsID]
		AND	PROD.[EmployerKey]  = 	14
JOIN 	camOptions AS OPT
		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
		AND OPT.[ProductsID] 	=	PC.[ProductsID]
		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		ISNULL(DO.[ErrorFlag],'') = ''
AND		ISNULL(PC.[CoverageEndDate],'') <> ''



	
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

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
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
