CREATE PROCEDURE stage.sp_Interface_Bombardier_C03_Unum
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Bombardier C01 PMHM Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		12/15/2002

History:	Hung Bui		12/15/2002	Created
			Hung Bui		06/09/2003	Modified
										Use 5.0 tables for AssignmentDate

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 28
SET	@intJobsID 			= 327

exec 	sp_Interface_Bombardier_C03_Unum @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(500)

DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @varSQL					varchar(8000)
DECLARE	@intTableRecordID		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 28
	SET 	@intJobsID 			= 327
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
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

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
exec sp_DATAOUT_Bombardier_C03_Unum	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutBombardierC03UnumSubscriber'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC03UnumSubscriber', 'DateOfHire', 				110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC03UnumSubscriber', 'TerminationDate', 			110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC03UnumSubscriber', 'EEBirthDate', 				110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC03UnumSubscriber', 'SpouseBirthDate', 			110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC03UnumSubscriber', 'SignatureDate', 			110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC03UnumSubscriber', 'EffectiveDate', 			110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC03UnumSubscriber', 'BenefitSignatureDate43', 	110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC03UnumSubscriber', 'BenefitSignatureDate45', 	110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC03UnumSubscriber', 'BenefitTerminationDate43', 	110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC03UnumSubscriber', 'BenefitTerminationDate45', 	110


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Bombardier_C03_Unum	@intEmployersID, 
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
-- Clean out old data
DELETE
FROM	DataOutBombardierC03UnumHeader
WHERE	mapJobsID = @intJobsID


-- Add a blank row to the Header table
INSERT	INTO DataOutBombardierC03UnumHeader
		(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID
		)
		(
		SELECT	@intEmployersID,
				@intJobsID,
				@intLogLoadID
		)
		

/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


-- Blank out columns with ProcessOrder = 3
UPDATE	DO
SET		PolicyNumber = Null,
		Division = Null,
		Country = Null,
		LanguagePreference = Null,
		Class = Null
FROM	DataOutBombardierC03UnumSubscriber AS DO
WHERE	mapJobsID = @intJobsID
AND		ProcessOrder = '3'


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
/*
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 101)
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
*/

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
