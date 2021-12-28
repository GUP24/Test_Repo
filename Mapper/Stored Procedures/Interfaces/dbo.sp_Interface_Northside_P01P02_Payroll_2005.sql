CREATE PROCEDURE stage.sp_Interface_Northside_P01P02_Payroll_2005
	(
	@intEmployersID as int, 
	@intJobsID 		as int
	)


AS


/******************************************************************
Purpose :	This Proc will do a NISD payroll Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Chris Richards		11/11/2002

History:	Chris Richards		11/11/2002	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 26
SET	@intJobsID 			= 261

exec 	sp_Interface_Northside_P01P02_Payroll_2005 @intEmployersID, @intJobsID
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
DECLARE	@varFirstFeed			varchar(255)
DECLARE	@varSecondFeed			varchar(255)
DECLARE	@intFirstFeed			int
DECLARE	@intSecondFeed			int

DECLARE	@varAETerminationDate	varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= 763
*/

SET NOCOUNT ON

SET	@varTableName = 'DataOutNorthsideP01P02MedicalPayroll'

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'AETerminationDate',  	@varAETerminationDate OUTPUT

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

/*****************************************************************
See if we are in the first or Second Feed
*****************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'FirstFeed', 	@varFirstFeed OUTPUT
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'SecondFeed', 	@varSecondFeed OUTPUT

IF	@varFirstFeed IS NULL
	SET	@intFirstFeed = 0
ELSE
	BEGIN
		IF DATEDIFF(d,CAST(@varFirstFeed as datetime),GetDate()) = 0
			SET	@intFirstFeed = 1
		ELSE
			SET	@intFirstFeed = 0
	END


IF	@varSecondFeed IS NULL
	SET	@intSecondFeed = 0
ELSE
	BEGIN
		IF DATEDIFF(d,CAST(@varSecondFeed as datetime),GetDate()) = 0
			SET	@intSecondFeed = 1
		ELSE
			SET	@intSecondFeed = 0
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
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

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
									@intCampusEmployersID


--Move the Data from Campus to ...45 Tables
exec sp_get_Mapper45_Tables			@intEmployersID,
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
exec sp_DATAOUT_Northside_P01P02_Payroll_2005	@intEmployersID, 
												@intJobsID,
												@intFirstFeed,
												@intSecondFeed
												
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, @varTableName

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
EXEC sp_br_SSN_To_AllNumeric		@intEmployersID, @intJobsID, @varTableName, 'DEDC_STAFF_ID'
exec sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, @varTableName,	'EFFECTIVE_DATE',112

EXEC sp_br_Roundto2ImpliedDecimal 	@intEmployersID, @intJobsID, @varTableName, 'DEDC_AMT'


IF @intTrackChanges = 1 
	exec sp_TrackChanges_Northside_P01P02_Payroll	@intEmployersID, 
													@intJobsID, 
													@intTestMode, 
													@intLogLoadID,
													@intFirstFeed,
													@intSecondFeed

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


UPDATE	DataOutNorthsideP01P02MedicalPayroll
SET		[DEDC_AMT] = '0000000'
WHERE	mapJobsID = @intJobsID
AND		[DEDC_CODE] IN ('901', '902')


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


/*****************************
--This is the First Feed
*****************************/
IF	@intFirstFeed = 1 OR @intSecondFeed = 1
	BEGIN
		-- 2) All the effective date must be 1/1/2004. 
		-- Please put in the logic, if the effective date is prior to 1/1/2004 then set to 1/1/2004.
		UPDATE	DO
		SET		[EFFECTIVE_DATE] =  @varAETerminationDate
		FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		CAST([EFFECTIVE_DATE] AS datetime) < CAST(@varAETerminationDate AS datetime)

		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName,	'EFFECTIVE_DATE',112
		
		
		-- IF DEDC-CODE = 016 AND DEDC-SEQ IS BLANK, THEN SET DEDC-CAFE TO CURRENT YEAR DEDC-CAFE 
		UPDATE	DO
		SET		[DEDC_CAFE] =  ADO.[DEDC_CAFE]
		FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
				INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll AS ADO
					ON	ADO.[mapJobsID] 			= DO.[mapJobsID]
					AND	ADO.[MapperID]				= DO.[MapperID]
					AND	ADO.[ProductEmployerKey] 	= DO.[ProductEmployerKey]
					AND	ISNULL(ADO.[DEDC_SEQ], '') 	= ISNULL(DO.[DEDC_SEQ], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[DEDC_CODE] = '016'
		AND		DO.[DEDC_SEQ] IS NULL
		

		-- IF DEDC-CODE = 016 AND DEDC-SEQ = 1, THEN SET DEDC-CAFE TO "N"
		UPDATE	DO
		SET		[DEDC_CAFE] =  'N'
		FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[DEDC_CODE] = '016'
		AND		DO.[DEDC_SEQ] = '1'
	END


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
/*
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/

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
