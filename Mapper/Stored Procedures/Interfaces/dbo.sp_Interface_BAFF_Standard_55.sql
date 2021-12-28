CREATE PROCEDURE stage.sp_Interface_BAFF_Standard_55
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a standard BAFF Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		7/19/2002

History:	Hung Bui					03/24/2003

			Thuy Bui					06/14/2005	5.5

			Thuy Bui					08/05/2005	We need to use "sp_dt_Out_MapperCampusToMapper55" because
													sp_dt_Out_MapperCampusToMapper is for pre BAFF 4.0 data
													
			Richard W Collins			11/17/2005	TD #326 Added code to Override EmployerID for 
													Job Registry Key EmployerOverride
													Corrected call to sp_DATAOUT_BAFF_Standard to use sp_DATAOUT_BAFF_Standard_55
													
												
Notes:		

Sample:

exec 	sp_Interface_BAFF_Standard_55	xxx, xxx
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
DECLARE	@varStaticFileName		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= xxx
	SET 	@intJobsID 			= xxx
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

/************************************************
	Check to see if we are overriding the Employer via
	the Registry Key EmployerOverride = @intEmployerID

************************************************/
DECLARE @varEmployerOverride as varchar(10)

exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'EmployerOverride', @varEmployerOverride OUTPUT

IF 	ISNULL(@varEmployerOverride,'') != ''
	BEGIN
		SET	@intEmployersID = cast(@varEmployerOverride as int)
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
exec sp_get_BAFF_CampusConfigTables		@intEmployersID, 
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
exec sp_get_BAFF_Standard_Tables		@intEmployersID, 
										@intJobsID,
										@intLogLoadID,
										@varLSPrefix,
										@intNextYearMode,
										@intCampusEmployersID


/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
exec sp_dt_Out_MapperCampusToMapper55	@intEmployersID,
										@intJobsID,
										@intPersons 						= 1,
										@intPersonCoverage 					= 1,
										@intDependents 						= 1,
										@intDependentCoverage 				= 1,
										@intBeneficiaryCoveragePercents 	= 1,
										@intPendingPersonCoverage 			= 1,
										@intPersonDependentCobraCoverage	= 1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_BAFF_Standard_55		@intEmployersID, 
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
exec sp_Conversion_BAFF_Out			@intEmployersID, 
									@intJobsID
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_BAFF_Coverage_Options_Standard		@intEmployersID, 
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
exec sp_BAFF_Update_Trailer_50	@intEmployersID, 
								@intJobsID, 
								@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 11
		GOTO 	ERRORHANDLER
	END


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
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'StaticFileName', @varStaticFileName OUTPUT

IF 	ISNULL(@varStaticFileName,0) != 1
	BEGIN
		UPDATE 	mapFileCreator
		SET 	FileName = CONVERT(varchar,GetDate(),112)
		WHERE 	mapJobsID = @intJobsID
	END
	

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
