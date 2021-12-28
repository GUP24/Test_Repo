CREATE PROCEDURE stage.sp_Interface_Ptek_C03_Eyemed
	(	
		@intEmployersID as int,
		@intJobsID 		as int
	)
							
AS

/******************************************************************
Purpose :   This Proc will process most of the information for Ptek Eyemed

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		3/15/2002

History:	Thuy Bui					9/21/2005	TD #170
													Deirdre Dwane <ddwane>, 9/21/2005:  
													The isd change is about "Terminations shall be sent until the term 
													date passes" not just one time.
*******************************************************************/
DECLARE @intErrorCode 		int 
DECLARE @intLogLoadID		int
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @intTrackChanges		int

DECLARE @dteForSP		smalldatetime

DECLARE @dteBeginDate		smalldatetime
DECLARE	@dteEndDate		smalldatetime
DECLARE @intCountParticipant	int
DECLARE @intCountDependent	int

DECLARE @varLSServerName	varchar(255)
DECLARE @varLSDatabaseName	varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix		varchar(255)

DECLARE @varSQL			varchar(8000)
DECLARE @varFileName		varchar(255)

DECLARE @intPersonsID		int

DECLARE @intTestMode		int
DECLARE @intCampusEmployersID	int
DECLARE @intNextYearMode	int

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	
	SET @intEmployersID 	= 1
	SET @intJobsID 			= 108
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
exec sp_DATAOUT_Ptek_C03_Eyemed		@intEmployersID, 
					@intJobsID,
					@intNextYearMode

/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail'

/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'MemberID', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'ResponsibleMemberID', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'SSN', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', '.', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', ' ', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', '(', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', ')', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', '_', NULL

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'ZipCode', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'ZipCode', ' ', NULL

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'DateOfBirth', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'BenefitEffectiveDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'BenefitTermDate', 999


-- Change Middle Name to Middle Initial --
UPDATE 	DataOutPtekC03EyemedDetail
SET 	MiddleInitial = SUBSTRING(MiddleInitial,1,1)
WHERE 	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID

--Add the Dash to the Zipcode for ones that have the Extension
/*
UPDATE	DataOutPtekC03EyemedDetail
SET	ZipCode = SUBSTRING(ZipCode,1,5) + '-' + SUBSTRING(ZipCode,6,4)
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	LEN(ZipCode) > 5
*/



/*************************************************************************
EDIT CHECKS
*************************************************************************/

/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header

/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer

--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, @intJobsID

--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'Eyemed_' + CONVERT(varchar, GetDate(),112) + '_wrn.html'
WHERE 	mapJobsID = @intJobsID

--Error the Records that are termd and we have already sent
/*************************************************************************
		Deirdre Dwane <ddwane>, 9/21/2005:  
		The isd change is about "Terminations shall be sent until the term 
		date passes" not just one time.
*************************************************************************/
/*
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutPtekC03EyemedDetail DO
		INNER JOIN ArchiveDataOutPtekC03EyemedDetail ADO ON DO.mapJobsID = ADO.mapJobsID
													AND	DO.MapperID = ADO.MapperID
													AND ISNULL(DO.BenefitTermDate,'') = ISNULL(ADO.BenefitTermDate,'')
WHERE	DO.mapJobsID = @intJobsID
AND		DO.BenefitTermDate IS NOT NULL
*/

/*
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutPtekC03EyemedDetail DO
		INNER JOIN ArchiveDataOutPtekC03EyemedDetail ADO ON DO.ResponsibleMemberID = ADO.ResponsibleMemberID
													AND DO.BenefitTermDate = ADO.BenefitTermDate
													AND DO.mapJobsID = ADO.mapJobsID
													AND	DO.DependentOrder = ADO.DependentOrder
WHERE	DO.mapJobsID = @intJobsID
AND		DO.DependentsID IS NOT NULL
*/

/**** Detect the Changes ****/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Ptek_C03_Eyemed	@intEmployersID, 
											@intJobsID, 
											@intTestMode, 
											@intLogLoadID


/*
IF		@intTestMode = 0
		BEGIN
		
		INSERT INTO ArchiveDataOutPtekC03EyemedDetail
		SELECT	*
		FROM	DataOutPtekC03EyemedDetail
		WHERE	mapJobsID = @intJobsID
		AND		BenefitTermDate IS NOT NULL
		AND		(
					ErrorFlag IS NULL
				OR	ErrorFlag = 0
				)
		
		END
*/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
	LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	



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
