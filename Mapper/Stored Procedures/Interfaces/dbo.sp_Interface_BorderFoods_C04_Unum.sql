CREATE PROCEDURE stage.sp_Interface_BorderFoods_C04_Unum
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Sapient P02 Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		08/20/2002

History:	Hung Bui		08/20/2002	Created
			Hung Bui		04/23/2003	Modified
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 29
SET	@intJobsID 		= 341

exec 	sp_Interface_BorderFoods_C04_Unum @intEmployersID, @intJobsID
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
	SET 	@intEmployersID 	= 29
	SET 	@intJobsID 			= 341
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
/*
exec sp_get_Mapper45_Tables			@intEmployersID,
									@intJobsID
*/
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
exec sp_DATAOUT_BorderFoods_C04_Unum	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife'

UPDATE	DO
SET		TobaccoChangeDate = NULL
FROM	DataOutBorderFoodsC04UNUMLife DO
		LEFT JOIN ArchiveDataOutBorderFoodsC04UNUMLife ADO ON DO.MapperID = ADO.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.TobaccoUse = ISNULL(ADO.TobaccoUse, DO.TobaccoUse)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'Salary'

/*
EXEC sp_br_Roundto2ImpliedDecimal 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitSectionAmount_1'
EXEC sp_br_Roundto2ImpliedDecimal 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitSelectionAmount_2'
EXEC sp_br_Roundto2ImpliedDecimal 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitSelectionAmount_3'
*/

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitSectionAmount_1'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitSelectionAmount_2'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitSelectionAmount_3'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'DateOfHire', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'TerminationDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'EEBirthDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'SpouseBirthDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'TobaccoChangeDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'SignatureDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'EffectiveDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitEffectiveDate_1', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitQualifyingDate_1', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitSignatureDate_1', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitTerminationDate_1', 112

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitEffectiveDate_2', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitQualifyingDate_2', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitSignatureDate_2', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitTerminationDate_2', 112

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitEffectiveDate_3', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitQualifyingDate_3', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitSignatureDate_3', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC04UNUMLife', 'BenefitTerminationDate_3', 112

/*****************************
Clear same dates out
*****************************/
UPDATE	DO
SET		BenefitEffectiveDate_3 = NULL
FROM	DataOutBorderFoodsC04UNUMLife DO
WHERE	BenefitEffectiveDate_3 = EffectiveDate

UPDATE	DO
SET		BenefitEffectiveDate_2 = NULL
FROM	DataOutBorderFoodsC04UNUMLife DO
WHERE	BenefitEffectiveDate_2 = EffectiveDate


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_BorderFoods_C04_Unum	@intEmployersID, 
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

/************************************************************
--Insert an Empty Row
************************************************************/
INSERT	INTO DataOutBorderFoodsC04UNUMLife(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID])
VALUES
	(@intEmployersID,
	@intJobsID,
	@intLogLoadID)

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

/*
--UPDATE FILENAME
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
