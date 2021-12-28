CREATE PROCEDURE stage.sp_Interface_Northside_C07_CNA
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Northside C07 CNA Weekly Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		11/06/2002

History:	Hung Bui		11/06/2002	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 24
SET	@intJobsID 			= 257

exec 	sp_Interface_Northside_C07_CNA @intEmployersID, @intJobsID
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

DECLARE @intTotalRecordCount	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= 257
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
exec sp_DATAOUT_Northside_C07_CNA	@intEmployersID, 
									@intJobsID,
									@intLogLoadID
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutNorthsideC07CNA'


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC07CNA', 	'DateChange', 					999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC07CNA', 	'HireDate', 					999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC07CNA', 	'EmployeePlanEffectiveDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC07CNA', 	'DateOfBirth', 					999

-- SSN fields
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC07CNA', 	'EmployeeID'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC07CNA', 	'SSN'

-- Zip field
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutNorthsideC07CNA', 	'Zip', '-', ''


IF @intTrackChanges = 1 
	exec sp_TrackChanges_Northside_C07_CNA	@intEmployersID, 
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
DELETE
FROM	DataOutNorthsideC07CNAHeader
WHERE	mapJobsID = @intJobsID


INSERT	INTO DataOutNorthsideC07CNAHeader(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployerNbr],
		[Filler1],
		[TransType],
		[CreationDate],
		[CreationCC],
		[RecordFormat],
		[Filler2],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				@intEmployersID,	                                            -- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intLogLoadID,                                             		-- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				Null,															-- [PersonsID]
				Null,															-- [PersonsMapperID]
				Null,															-- [DependentsMapperID]
				Null,															-- [MapperID]
				Null,															-- [EmployerNbr]
				Null,															-- [Filler1]
				Null,															-- [TransType]
				GETDATE(),                                                 		-- [CreationDate]
				Null,															-- [CreationCC]
				'03',															-- [RecordFormat]
				Null,															-- [Filler2]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]

		)


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC07CNAHeader', 'CreationDate', 999


DELETE
FROM	DataOutNorthsideC07CNATrailer
WHERE	mapJobsID = @intJobsID


SELECT	@intTotalRecordCount = COUNT(*)
FROM	DataOutNorthsideC07CNA
WHERE	ErrorFlag IS NULL


INSERT	INTO DataOutNorthsideC07CNATrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployerNbr],
		[Filler1],
		[TransType],
		[TotalRecordCount],
		[TotalRemitAmt],
		[SignField],
		[Filler2],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				@intEmployersID,	                                            -- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intLogLoadID,                                             		-- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				Null,															-- [PersonsID]
				Null,															-- [PersonsMapperID]
				Null,															-- [DependentsMapperID]
				Null,															-- [MapperID]
				Null,															-- [EmployerNbr]
				Null,															-- [Filler1]
				Null,															-- [TransType]
				CAST(@intTotalRecordCount AS varchar),                          -- [TotalRecordCount]
				Null,															-- [TotalRemitAmt]
				Null,															-- [SignField]
				Null,															-- [Filler2]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]
		)

EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutNorthsideC07CNATrailer'


/*************************************************************************
BUSINESS RULES
*************************************************************************/


--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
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
			ELSE 'Unknown error occured!!!!!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
