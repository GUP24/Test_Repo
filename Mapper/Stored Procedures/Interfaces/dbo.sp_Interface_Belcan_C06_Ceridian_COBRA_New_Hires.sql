CREATE PROCEDURE stage.sp_Interface_Belcan_C06_Ceridian_COBRA_New_Hires
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will pull new hires data for Belcan

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			08/27/2004

History:	Thuy Bui			08/27/2004		Created

			Richard W Collins	08/16/2005		Modified
			Per TD #4592 the logic for Erroring out Participant Record where Coverage level is EE + Spouse 
			when the dependent is not a spouse is bugged.  Corrected this logic. 
			
			

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 26
SET		@intJobsID 		= 523

exec 	dbo.sp_Interface_Belcan_C06_Ceridian_COBRA_New_Hires 	@intEmployersID, 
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
	SET 	@intEmployersID 	= 26
	SET 	@intJobsID 			= 523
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
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

/*

	 Map unknown Relationships in Dependents table to DEP per ISD

*/
UPDATE	DataOutBelcanCeridianCobraNewHireDependent
SET		[Relt] = 'DEP'
WHERE	[Relt] Not In ('SPO','SON','DAU')
AND		[mapJobsID] = @intJobsID


/* 

	Add Dental Coverages to Dental fields in Participant Record.

*/
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant 
SET		DentFamStat = CL.eeCoverageLevelsID
FROM 	DataOutBelcanCeridianCobraNewHireParticipant DO
		INNER JOIN Persons50 AS P 
			ON DO.PersonsMapperID = P.MapperID
		INNER JOIN camEmployersLocation AS EL
			ON EL.[EmployersLocationID] = P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL
			ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
WHERE	P.[mapJobsID] = @intJobsID 
AND 	EL.[LocationFlag] = 0
AND		PROD.[EmployerKey] = '2'
AND		OPT.[OptOutFlag] = 0


/* 

	Add FSA MonthCostPre to FSAAmount field in Participant Record.

*/
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant 
SET		FSAAmount = PC.MonthlyCostPre
FROM 	DataOutBelcanCeridianCobraNewHireParticipant DO
		INNER JOIN Persons50 AS P 
			ON DO.PersonsMapperID = P.MapperID
		INNER JOIN camEmployersLocation AS EL
			ON EL.[EmployersLocationID] = P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL
			ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
WHERE	P.[mapJobsID] = @intJobsID 
AND 	EL.[LocationFlag] = 0
AND		PROD.[EmployerKey] = '2'
AND		OPT.[OptOutFlag] = 0


/* 

	Conversions for MedFamStat

*/
-- Update for Individual And Spouse (#9)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		MedFamStat = '9'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all Spouse Only PersonsMapperIDs
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt = 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) = 1
		)
AND		MedFamStat ='15'
AND		mapJobsID = @intJobsID


-- Update for Individual And Child (#14)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		MedFamStat = '14'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all PersonsMapperIDs which are non-spouse (i.e. single child or single dependent)
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt <> 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) = 1
		)
AND		MedFamStat ='15'
AND		mapJobsID = @intJobsID


-- Update for Individual And Children (#15)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET	MedFamStat = '15'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all PersonsMapperIDs with 2 or more dependents (non spouse)
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt <> 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) > 1
		)
AND		MedFamStat ='5'
AND		mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intLogLoadID


-- Update for Family (#3)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		MedFamStat = '3'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	MedFamStat = '5'
AND		mapJobsID = @intJobsID


/* 

	Conversions for DentFamStat

*/
-- Update for Individual And Spouse (#9)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		DentFamStat = '9'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all Spouse Only PersonsMapperIDs
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt = 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) = 1
		)
AND		DentFamStat ='15'
AND		mapJobsID = @intJobsID


-- Update for Individual And Child (#14)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		DentFamStat = '14'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all PersonsMapperIDs which are non-spouse (i.e. single child or single dependent)
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt <> 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) = 1
		)
AND		DentFamStat ='15'
AND		mapJobsID = @intJobsID


-- Update for Individual And Children (#15)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		DentFamStat = '15'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all PersonsMapperIDs with 2 or more dependents (non spouse)
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt <> 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) > 1
		)
AND		DentFamStat ='5'
AND		mapJobsID = @intJobsID


-- Update for Family (#3)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		DentFamStat = '3'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	DentFamStat = '5'
AND		mapJobsID = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraNewHireParticipant', 	'DOB',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraNewHireParticipant', 	'QEDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraNewHireParticipant', 	'HireDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraNewHireDependent', 		'DOB',		112


-- Phone format
EXEC [dbo].[sp_br_FormatPhoneField_Paren] 	@intEmployersId = @intEmployersID,
											@intJobsId 		= @intJobsID,
											@varTableName 	= 'DataOutBelcanCeridianCobraNewHireParticipant',
											@varFieldName 	= 'Phone'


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
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'xxxxDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= 'xx',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutxxx', 'xxxxDate',	101
		*/

		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		/*

		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/

	END


/**********************************************************************************************	
		Err record if coverage level is employee + dependent but dependent is not a Spouse
**********************************************************************************************/
UPDATE	DOP
SET		[ErrorFlag] = 1
FROM 	[DataOutBelcanCeridianCobraNewHireParticipant] AS DOP
WHERE 	DOP.[mapJobsID] 		= 	@intJobsID
AND 	DOP.[ErrorFlag] 		IS 	NULL
AND		DOP.[ActionFlag] 		= 	'C'
AND		DOP.[MedFamStat]		!= 	'9'
AND		DOP.[PersonsMapperID] 	NOT IN
		(
			SELECT 	DISTINCT [PersonsMapperID]
			FROM 	[DataOutBelcanCeridianCobraNewHireDependent] AS DOD
			WHERE 	DOD.[mapJobsID] 	= 	@intJobsID
			AND 	DOD.[ErrorFlag] 	IS 	NULL
			AND		DOD.[ActionFlag] 	IS	NOT NULL
			AND		DOD.[Relt] 			= 	'SPO'
		)


/**********************************************************************************************	
--	Log the Changes if we are not running in Test Mode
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
DECLARE	@vcRptBegDat	varchar(20)


SELECT	@vcRptBegDat = [RptEndDat]
FROM	DataOutBelcanCeridianCobraHeader
WHERE	[mapJobsID] = @intJobsID


--Purge the data for the load
DELETE
FROM	DataOutBelcanCeridianCobraHeader
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert Data into  -- DataOutBelcanCeridianCobraHeader --
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraHeader(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDt],
		[DataType],
		[Database],
		[Reserved9],
		[CobraServFormType],
		[Reserved11],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,    -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'H',                                                      -- [RecType]
				'Belcan Corporation',                                                       -- [CoName]
				'311312684',                                                      -- [AcctNum]
				ISNULL(@vcRptBegDat, GETDATE()),                               -- [RptBegDat]
				GETDATE(),                                                    -- [RptEndDat]
				GETDATE(),                                                     -- [CreateDt]
				'QE',                                                     -- [DataType]
				'COBRA',                                                     -- [Database]
				NULL,                                                     -- [Reserved9]
				'C',                                            -- [CobraServFormType]
				NULL,                                                   -- [Reserved11]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraHeader', 	'RptBegDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraHeader', 	'RptEndDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraHeader', 	'CreateDt',		112


--Purge the data for the load
DELETE
FROM	DataOutBelcanCeridianCobraTrailer
WHERE	mapJobsID = @intJobsID


DECLARE	@iTotPart	int
DECLARE	@iTotDep	int


SELECT	@iTotPart = COUNT(*)
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL


SELECT	@iTotDep = COUNT(*)
FROM	DataOutBelcanCeridianCobraNewHireDependent
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL


/************************************************************
		Insert the Data into  -- DataOutBelcanCeridianCobraTrailer --
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraTrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDt],
		[TotRecords],
		[TotPartic],
		[TotDepend],
		[Reserved10],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'T',                                                      -- [RecType]
				'Belcan Corporation',                                                       -- [CoName]
				'311312684',                                                      -- [AcctNum]
				ISNULL(@vcRptBegDat, GETDATE()),                                                    -- [RptBegDat]
				GETDATE(),                                                    -- [RptEndDat]
				GETDATE(),                                                     -- [CreateDt]
				CAST((@iTotPart + @iTotDep) AS varchar),                                                   -- [TotRecords]
				CAST(@iTotPart AS varchar),                                                    -- [TotPartic]
				CAST(@iTotDep AS varchar),                                                    -- [TotDepend]
				NULL,                                                   -- [Reserved10]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraTrailer', 	'RptBegDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraTrailer', 	'RptEndDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraTrailer', 	'CreateDt',		112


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
