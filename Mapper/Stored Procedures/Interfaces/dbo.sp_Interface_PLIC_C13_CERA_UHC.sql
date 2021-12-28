CREATE PROCEDURE stage.sp_Interface_PLIC_C13_CERA_UHC
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the interface for CUTX P01 Payroll

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				01/12/2004

History:	Thuy Bui				01/12/2004	Created
			Thuy Bui				01/30/2004	Modified
												Added DateOfBirth field and date conversion
			Thuy Bui				02/17/2004	Modified
												Have to retrieve the cycle info before delete the header table 

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 49
SET		@intJobsID 		= 462

exec 	dbo.sp_Interface_PLIC_C13_CERA_UHC 	@intEmployersID, 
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

DECLARE	@varTableName			varchar(255)

DECLARE @dteBeginDate			smalldatetime
DECLARE @intCountParticipant	int
DECLARE @varJobType				varchar(30)
DECLARE @intTemp				int
DECLARE @varType				varchar(30)
DECLARE @varCycleInfo			char(3)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 49
	SET 	@intJobsID 			= 462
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
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
--Get the CycleInfo Of the Last Success
SELECT 	@varCycleInfo = ISNULL([CycleInfo], '00')	
FROM 	DataOutPLICC08C09UHCCERAHeader
WHERE 	mapJobsID = @intJobsID 


EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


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
									@intCampusEmployersID,
									0	--Include Pending Records from the App Table


--Move the Data from Campus to ...50 Tables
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
/*
exec sp_DATAOUT_$							@intEmployersID, 
											@intJobsID,
											@intLogLoadID
*/
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping					@intEmployersID, 
											@intJobsID, 
											@intLogLoadID, 
											1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


/*************************************************************************
		Zip
*************************************************************************/
UPDATE	DO
SET		[EmployeeZip4] = Null
FROM	DataOutPLICC13CERAUHCDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([EmployeeZip4]))) < 10


UPDATE	DO
SET		[EmployeeZip4] = RIGHT([EmployeeZip4], 4)
FROM	DataOutPLICC13CERAUHCDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([EmployeeZip4]))) = 10


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET	@varTableName = 'DataOutPLICC13CERAUHCDetail'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'PlanEffectiveDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth', 			112

EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'SSN', '-', ''


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
/*
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Euro_C08_BeniSource_FSA	@intEmployersID, 
													@intJobsID, 
													@intTestMode, 
													@intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
*/

/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
SET @varJobType = 
	CASE @intTestMode
		WHEN 0 THEN 'W'
		WHEN 1 THEN 'W'
		WHEN 2 THEN 'E01'
	END


IF @intTestMode = 0
	BEGIN
		-- use the 'CAR' Table for the PayCal
		-- SELECT 	@intTemp = DATEPART(wk, CONVERT(varchar, GETDATE(), 101))
		SELECT 	@intTemp = CAST(SUBSTRING(@varCycleInfo, 2, 2) AS int) + 1


		IF @intTemp < 10
			SET @varJobType = @varJobType + '0' + CAST(@intTemp as varchar)
		ELSE
			SET @varJobType = @varJobType + CAST(@intTemp as varchar)
	END
ELSE
	BEGIN
		SET @varJobType = @varJobType + '01'
	END

SET @varType = 
	CASE @intTestMode
		WHEN 0 THEN 'PROD'
		WHEN 1 THEN 'TEST'
		WHEN 2 THEN 'ENRL'
	END

--Delete the Old Header
DELETE 
FROM 	DataOutPLICC08C09UHCCERAHeader
WHERE 	mapJobsID = @intJobsID

	
--Insert the New Header
INSERT INTO DataOutPLICC08C09UHCCERAHeader
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[MasterLayout],
			[SystemName],
			[SystemNumber],
			[CustomerCode],
			[EffDate],
			[PolicyholderName],
			[CycleInfo],
			[TransportationPolicyNumber],
			[TypeOfFeed]
			)
VALUES
			(
			@intEmployersID,
			@intJobsID,
			@intLogLoadID,
			'T',
			'TRA',
			'5426',
			'PHOENI05',
			CONVERT(varchar, GetDate(), 112),
			'PHOENIX LIFE INS. CO.',
			@varJobType,
			'0228233',
			@varType
			)
		

/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutPLICC08C09UHCCERATrailer
WHERE 	[mapJobsID] = @intJobsID


--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutPLICC13CERAUHCDetail
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
	

--Insert the new Trailer
INSERT 	INTO [DataOutPLICC08C09UHCCERATrailer] (
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[Filler1],
		[RecordCount]
		--[TotalContributionAmountSign1],
		--[TotalPARContributionAmount],
		--[TotalContributionAmountSign2],
		--[TotalCOMContributionAmount],
		--[Filler7]
		)

VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'99999999999999999999',
		@intCountParticipant
		--
		--CAST(@monSumHC as varchar),
		--
		--CAST(@monSumDC as varchar)
		)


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
*/

--UPDATE FILENAME
/*
UPDATE 	mapFileCreator
SET 	[FileName] = CONVERT(varchar, GETDATE(), 101)
WHERE 	[mapJobsID] = @intJobsID

EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, 'mapFileCreator', 'FileName', '/', ''
*/

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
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
