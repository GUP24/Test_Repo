CREATE PROCEDURE stage.sp_Interface_Euro_C17_ANI_Parking_And_Transit
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Parking and Transit pull for ANI from Euro ERWW

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W. Collins		12/29/2005

History:	Richard W. Collins		12/29/2005	Created (TD #731, BAEDI and ITG #32800)

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 45
SET		@intJobsID 		= 823

exec 	sp_Interface_Euro_C17_ANI_Parking_And_Transit 	@intEmployersID, @intJobsID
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
	SET 	@intJobsID 			= 823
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

	
						
/*************************************************************************
BUSINESS RULES
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'EMPSSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'DOB',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'DOH',	112								
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'PRKEFFDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'PRKTRMDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'TRNEFFDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'TRNTRMDATE',	112		
						



/*************************************************************************
	Product 33 - Parking
*************************************************************************/		
UPDATE	DO
SET		[PRK_PP] 				=	PC.[PayPeriodCostPre],
		[PRKEFFDATE]			= 	PC.[CoverageChangeDate],
		[PRKTRMDATE]			=	PC.[CoverageEndDate],
		[ProductBAFFCode33]		=	OPT.[EmployerKey]
FROM 	DataOutEuroC17ANIParkingAndTransit DO
		INNER JOIN Persons50 AS P				ON  P.[mapJobsID]				=	DO.[mapJobsID]
												AND	P.[PersonsID]				= 	DO.[PersonsID]
		INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
												AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID] 			= 	P.[EmployersID]
												AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
												AND	PROD.[EmployerKey]			= 	'33'												
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
												AND	OPT.[ProductsID]			= 	PC.[ProductsID]
												AND OPT.[OptionsID] 			= 	PC.[OptionsID]
												AND	OPT.[OptOutFlag] 			= 	0
WHERE	P.[mapJobsID] = @intJobsID 



/*************************************************************************
	Product 36 - Transit
*************************************************************************/		
UPDATE	DO
SET		[TRN_PP] 				= 	PC.[PayPeriodCostPre],
		[TRNEFFDATE]			= 	PC.[CoverageChangeDate],
		[TRNTRMDATE]			=	PC.[CoverageEndDate],
		[ProductBAFFCode36]		=	OPT.[EmployerKey]
FROM 	DataOutEuroC17ANIParkingAndTransit DO
		INNER JOIN Persons50 AS P				ON  P.[mapJobsID]				=	DO.[mapJobsID]
												AND	P.[PersonsID]				= 	DO.[PersonsID]
		INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
												AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID] 			= 	P.[EmployersID]
												AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
												AND	PROD.[EmployerKey]			= 	'36'												
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
												AND	OPT.[ProductsID]			= 	PC.[ProductsID]
												AND OPT.[OptionsID] 			= 	PC.[OptionsID]
												AND	OPT.[OptOutFlag] 			= 	0
WHERE	P.[mapJobsID] = @intJobsID 
	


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
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		-- Set Coverage End Date
		-- Parking Product 33
		UPDATE	DO
		SET		[PRKTRMDATE] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate])),
				[PRKEFFDATE] = ADO.[PRKEFFDATE],
				[PRK_PP] 	 = ADO.[PRK_PP],				
				[ProductBAFFCode33] = '1'
		FROM	DataOutEuroC17ANIParkingAndTransit AS DO
				INNER JOIN ArchiveDataOutEuroC17ANIParkingAndTransit ADO	ON  DO.[mapJobsID]			=	ADO.[mapJobsID]
																			AND DO.[PersonsID]			=	ADO.[PersonsID]
																			AND	ADO.[ProductBAFFCode33]	=	'1'
																			AND	ISNULL(ADO.[PRKEFFDATE],'') != ''
				INNER JOIN PersonCoverage50 AS PC							ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
																			AND	PC.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD								ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
																			AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
																			AND	PROD.[EmployerKey]		=	'33'
				INNER JOIN camOptions AS OPT								ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
																			AND	OPT.[ProductsID]		= 	PC.[ProductsID]
																			AND OPT.[OptionsID] 		= 	PC.[OptionsID]
																			AND	OPT.[OptOutFlag] 		= 	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[PRKEFFDATE] IS NULL
		
		-- Set Coverage End Date
		-- Parking Product 36
		UPDATE	DO
		SET		[TRNTRMDATE] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate])),
				[TRNEFFDATE] = ADO.[TRNEFFDATE],
				[TRN_PP] 	 = ADO.[TRN_PP],
				[ProductBAFFCode36] = '1'
		FROM	DataOutEuroC17ANIParkingAndTransit AS DO
				INNER JOIN ArchiveDataOutEuroC17ANIParkingAndTransit ADO	ON  DO.[mapJobsID]			=	ADO.[mapJobsID]
																			AND DO.[PersonsID]			=	ADO.[PersonsID]
																			AND	ADO.[ProductBAFFCode36]	=	'1'
																			AND	ISNULL(ADO.[TRNEFFDATE],'') != ''
				INNER JOIN PersonCoverage50 AS PC							ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
																			AND	PC.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD								ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
																			AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
																			AND	PROD.[EmployerKey]		=	'36'
				INNER JOIN camOptions AS OPT								ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
																			AND	OPT.[ProductsID]		= 	PC.[ProductsID]
																			AND OPT.[OptionsID] 		= 	PC.[OptionsID]
																			AND	OPT.[OptOutFlag] 		= 	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[TRNEFFDATE] IS NULL
																		 	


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
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/		
		
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutEuroC17ANIParkingAndTransit AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		(
					[PRKTRMDATE] IS NOT NULL
					AND
					[TRNTRMDATE] IS NOT NULL
				)
		AND		(
					DATEDIFF(d, CAST(ISNULL([PRKTRMDATE], '') AS datetime), GETDATE()) > 60
					AND
					DATEDIFF(d, CAST(ISNULL([TRNTRMDATE], '') AS datetime), GETDATE()) > 60
				)
		
							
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
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'DOB',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'DOH',	112								
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'PRKEFFDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'PRKTRMDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'TRNEFFDATE',	112		
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC17ANIParkingAndTransit', 'TRNTRMDATE',	112		

exec sp_br_Surround_Fields_With_Double_Quotes @intJobsID, 1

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
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID

EXEC sp_br_ChangeDateFormat @intEmployersID, @intJobsID, 'mapFileCreator', 'FileName', 997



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
