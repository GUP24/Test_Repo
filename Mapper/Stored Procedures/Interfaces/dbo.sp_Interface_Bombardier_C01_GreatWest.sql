CREATE PROCEDURE stage.sp_Interface_Bombardier_C01_GreatWest
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a ICW C08 ASHP Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		12/10/2002

History:	Hung Bui		12/10/2002	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 28
SET	@intJobsID 			= 318

exec 	sp_Interface_Bombardier_C01_GreatWest @intEmployersID, @intJobsID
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
	SET 	@intJobsID 			= 318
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
exec sp_DATAOUT_Bombardier_C01_GreatWest	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber10'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber20'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber30'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber36'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber10', 'PrimaryParticipantSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11', 'PrimaryParticipantSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber20', 'PrimaryParticipantSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber20', 'SecondaryParticipantSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber30', 'PrimaryParticipantSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber36', 'PrimaryParticipantSSN'

exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber10', 'Zip', 			'-', ''
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber10', 'HomeAreaCode', 	'-', ''
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber10', 'HomePhoneNumber', '-', ''
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber10', 'WorkAreaCode', 	'-', ''
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber10', 'WorkPhoneNumber', '-', ''

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber10', 'BirthDate', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber10', 'DeathDate', 				112

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11', 'HireDate', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11', 'ApplicationDate', 		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11', 'ClassEffectiveDate',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11', 'ClassTerminationDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11', 'EmploymentStatusEffectiveDate',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11', 'EmploymentStatusTermDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11', 'MedicalEligibilityDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11', 'MedicalEligibilityCancellationDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11', 'DentalEligibilityDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber11', 'DentalEligibilityCancellationDate',	112

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber20', 'BirthDate',				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber20', 'EffectiveDate',			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber20', 'TerminationDate',			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber20', 'MedicalEligibilityDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber20', 'MedicalEligibilityCancellationDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber20', 'DentalEligibilityDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber20', 'DentalEligibilityCancellationDate',	112

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber30', 'ProductEffectiveDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber30', 'ProductTerminationDate',	112

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber36', 'FSAElectionAmountEffectiveDate',	112

EXEC sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber36', 'FSAAnnualElectionAmount'
EXEC sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber36', 'PayrollDeductionAmount'

EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber36', 'FSAAnnualElectionAmount', ' ', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber36', 'PayrollDeductionAmount', 	' ', ''

EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber36', 'FSAAnnualElectionAmount', '.', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber36', 'PayrollDeductionAmount', 	'.', ''

EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber36', 'FSAAnnualElectionAmount', ' ', '0'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutBombardierC01Subscriber36', 'PayrollDeductionAmount', 	' ', '0'


/***********************************************************
FORMAT PHONE FIELDS
***********************************************************/
UPDATE	DO
SET		[HomeAreaCode] = 
			CASE
				WHEN LEN(LTRIM(RTRIM([HomeAreaCode]))) >= 10 THEN LEFT(LTRIM(RTRIM([HomeAreaCode])), 3)
				ELSE NULL
			END
FROM	DataOutBombardierC01Subscriber10 AS DO
WHERE	mapJobsID = @intJobsID

UPDATE	DO
SET		[HomePhoneNumber] = 
			CASE
				WHEN LEN(LTRIM(RTRIM([HomePhoneNumber]))) >= 10 THEN SUBSTRING(LTRIM(RTRIM([HomePhoneNumber])), 4, 7)
				ELSE NULL
			END
FROM	DataOutBombardierC01Subscriber10 AS DO
WHERE	mapJobsID = @intJobsID

UPDATE	DO
SET		[WorkAreaCode] = 
			CASE
				WHEN LEN(LTRIM(RTRIM([WorkAreaCode]))) >= 10 THEN LEFT(LTRIM(RTRIM([WorkAreaCode])), 3)
				ELSE NULL
			END
FROM	DataOutBombardierC01Subscriber10 AS DO
WHERE	mapJobsID = @intJobsID

UPDATE	DO
SET		[WorkPhoneNumber] = 
			CASE
				WHEN LEN(LTRIM(RTRIM([WorkPhoneNumber]))) >= 10 THEN SUBSTRING(LTRIM(RTRIM([WorkPhoneNumber])), 4, 7)
				ELSE NULL
			END
FROM	DataOutBombardierC01Subscriber10 AS DO
WHERE	mapJobsID = @intJobsID


/***********************************************************
UPDATE THE FSAAccountType
***********************************************************/
UPDATE	DO
SET		[FSAAccountType] = 
			CASE
				WHEN [ProductsID] = '19' AND [OptionsID] = '1' THEN '2'
				WHEN [ProductsID] = '20' AND [OptionsID] = '1' THEN '1'
				ELSE NULL
			END
FROM	DataOutBombardierC01Subscriber36 AS DO
WHERE	mapJobsID = @intJobsID


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
/*
IF @intTrackChanges = 1 
	exec sp_TrackChanges_BAFF_Coverage_Options_Standard	@intEmployersID, 
														@intJobsID, 
														@intTestMode, 
														@intLogLoadID
*/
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
