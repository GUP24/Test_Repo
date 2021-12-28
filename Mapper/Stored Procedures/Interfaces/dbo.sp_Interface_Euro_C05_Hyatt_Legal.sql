CREATE PROCEDURE stage.sp_Interface_Euro_C05_Hyatt_Legal
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the interface for Euro C05 Hyatt Legal

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				10/16/2003

History:	Thuy Bui				10/16/2003		Created

			Thuy Bui				02/23/2004		Added code for Trailer table
												
			Richard W Collins		03/01/2005		Added hyphens to SSN per ISD 2005.02
													Rewrote Trailer to match 2005.02 ISD
													
													
			Richard W Collins		03/22/2005		Added code to update the mapFileCreator Filename

			Thuy Bui				12/15/2005		TD #756, Version 2006.01, Trailer information
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 45
SET		@intJobsID 		= 423

exec 	dbo.sp_Interface_Euro_C05_Hyatt_Legal 	@intEmployersID, 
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

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 45
	SET 	@intJobsID 			= 423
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
Clean out unwanted records from each table
*************************************************************************/


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET	@varTableName = 'DataOutEuroC05HyattLegal'

--exec sp_br_ReplaceField 		@intEmployersID, @intJobsID, @varTableName, 'SocialSecurityNumber', '-', ''

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EmployeeEffectiveDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDate', 			112


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Euro_C05_Hyatt_Legal	@intEmployersID, 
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
/**********************
*****	Header  *******
**********************/


/**********************
*****	Trailer  ******
**********************/
DECLARE @intCountParticipant				int
DECLARE @intCountERWWNYParticipant			int
DECLARE @intCountERWWSFParticipant			int
DECLARE @intCountERWWHQParticipant			int
DECLARE @intCountERWW4DASLParticipant		int
DECLARE @intCountERWW4DDevonParticipant		int
DECLARE @intCountERWW4DBostonParticipant	int
DECLARE @intCountERWW4DCorporateParticipant	int
DECLARE @intCountERWW4DNYParticipant		int
DECLARE @intCountERWW4DWiltonParticipant	int
DECLARE @intCountERWW4DBRANNParticipant		int
DECLARE @intCountERWW4DMagnetParticipant	int
DECLARE @intCountERWW4DHavasParticipant		int


--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
	

--Get Counts of the Records
SELECT 	@intCountERWWNYParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW - New York, NY'
	

--Get Counts of the Records
SELECT 	@intCountERWWSFParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW - San Francisco'
	

--Get Counts of the Records
SELECT 	@intCountERWWHQParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW (HQ)'
	

--Get Counts of the Records
SELECT 	@intCountERWW4DASLParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - ASL'
	

--Get Counts of the Records
SELECT 	@intCountERWW4DDevonParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - Devon'
	

--Get Counts of the Records
SELECT 	@intCountERWW4DBostonParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - Boston (Circle)'
	
--Get Counts of the Records
SELECT 	@intCountERWW4DCorporateParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - Corporate (Circle)'

--Get Counts of the Records
SELECT 	@intCountERWW4DNYParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - New York (Circle)'

--Get Counts of the Records
SELECT 	@intCountERWW4DWiltonParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - Wilton (Circle)'

--Get Counts of the Records
SELECT 	@intCountERWW4DBRANNParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW 4D - BRANN'

--Get Counts of the Records
SELECT 	@intCountERWW4DMagnetParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'ERWW Magnet'

--Get Counts of the Records
SELECT 	@intCountERWW4DHavasParticipant = ISNULL(Count(*), 0)
FROM 	DataOutEuroC05HyattLegal
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
AND		[CompanyLocation] = 'Havas'

--Purge the data for the load
DELETE
FROM	DataOutEuroC05HyattLegalTrailer
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutEuroC05HyattLegalTrailer --
************************************************************/
INSERT	INTO DataOutEuroC05HyattLegalTrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		-- [PersonsID],
		-- [SubscriberMapperID],
		-- [IsSubscriber],
		-- [PersonsMapperID],
		-- [DependentsMapperID],
		-- [MapperID],
		[TotalParticipants],
		[TotalParticipantsCount],
		[TotalERWWNYParticipants],
		[TotalERWWNYParticipantsCount],
		[TotalERWWSFParticipants],
		[TotalERWWSFParticipantsCount],
		[TotalERWWHQParticipants],
		[TotalERWWHQParticipantsCount],
		[TotalERWW4DASLParticipants],
		[TotalERWW4DASLParticipantsCount],
		[TotalERWW4DDevonParticipants],
		[TotalERWW4DDevonParticipantsCount],
		[TotalERWW4DBostonParticipants],
		[TotalERWW4DBostonParticipantsCount],
		[TotalERWW4DCorporateParticipants],
		[TotalERWW4DCorporateParticipantsCount],
		[TotalERWW4DNYParticipants],
		[TotalERWW4DNYParticipantsCount],
		[TotalERWW4DWiltonParticipants],
		[TotalERWW4DWiltonParticipantsCount],
		[TotalERWW4DBRANNParticipants],
		[TotalERWW4DBRANNParticipantsCount],
		[TotalERWWMagnetParticipants],
		[TotalERWWMagnetParticipantsCount],
		[TotalERWWHavasParticipants],
		[TotalERWWHavasParticipantsCount],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		-- [IncludeInFile],
		-- [ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				-- P.[PersonsID],                                                    -- [PersonsID]
				-- P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				-- P.[IsSubscriber],                                                 -- [IsSubscriber]
				-- P.[PersonsMapperID],                                              -- [PersonsMapperID]
				-- P.[DependentsMapperID],                                           -- [DependentsMapperID]
				-- P.[MapperID],                                                     -- [MapperID]
				'Total Participants',                                            -- [TotalParticipants]
				@intCountParticipant,                                       -- [TotalParticipantsCount]
				'Total ERWW-NY',                                         -- [TotalERWWNYParticipants]
				@intCountERWWNYParticipant,                                    -- [TotalERWWNYParticipantsCount]
				'Total ERWW-SF',                                  -- [TotalERWWSFParticipants]
				@intCountERWWSFParticipant,                             -- [TotalERWWSFParticipantsCount]
				'Total ERWW (HQ)',                                    -- [TotalERWWHQParticipants]
				@intCountERWWHQParticipant,                               -- [TotalERWWHQParticipantsCount]
				'Total ERWW 4D - ASL',                                      -- [TotalERWW4DASLParticipants]
				@intCountERWW4DASLParticipant,                                 -- [TotalERWW4DASLParticipantsCount]
				'Total ERWW 4D - Devon',                                       -- [TotalERWW4DDevonParticipants]
				@intCountERWW4DDevonParticipant,                                  -- [TotalERWW4DDevonParticipantsCount]
				'Total ERWW 4D - Boston (Circle)',                                       -- [TotalERWW4DBostonParticipants]
				@intCountERWW4DBostonParticipant,                                  -- [TotalERWW4DBostonParticipantsCount]
				'Total ERWW 4D - Corporate (Circle)',                                       -- [TotalERWW4DCorporateParticipants]
				@intCountERWW4DCorporateParticipant,                                  -- [TotalERWW4DCorporateParticipantsCount]
				'Total ERWW 4D - New York (Circle)',                                       -- [TotalERWW4DNYParticipants]
				@intCountERWW4DNYParticipant,                                  -- [TotalERWW4DNYParticipantsCount]
				'Total ERWW 4D - Wilton (Circle)',                                       -- [TotalERWW4DWiltonParticipants]
				@intCountERWW4DWiltonParticipant,                                  -- [TotalERWW4DWiltonParticipantsCount]
				'Total ERWW 4D - BRANN',                                       -- [TotalERWW4DBRANNParticipants]
				@intCountERWW4DBRANNParticipant,                                  -- [TotalERWW4DBRANNParticipantsCount]
				'Total ERWW 4D - Magnet',                                       -- [TotalERWWMagnetParticipants]
				@intCountERWW4DMagnetParticipant,                                  -- [TotalERWWMagnetParticipantsCount]
				'Total ERWW 4D - Havas',                                       -- [TotalERWWHavasParticipants]
				@intCountERWW4DHavasParticipant,                                  -- [TotalERWWHavasParticipantsCount]
				
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]

				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				-- P.[IncludeInFile],                                                -- [IncludeInFile]
				-- P.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


--Purge the data for the load
DELETE
FROM	DataOutEuroC05HyattLegalTrailer3
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutEuroC05HyattLegalTrailer3 --
************************************************************/
INSERT	INTO DataOutEuroC05HyattLegalTrailer3
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[FieldName],
		[FieldValue],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'Total Participants',                                                    -- [FieldName]
				(
					SELECT 	COUNT(*)
					FROM 	DataOutEuroC05HyattLegal
					WHERE 	[mapJobsID] = @intJobsID
					AND 	[ErrorFlag] IS NULL
					AND 	[ActionFlag] IS NOT NULL
				),                                                   -- [FieldValue]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


INSERT	INTO DataOutEuroC05HyattLegalTrailer3
		(
		[FieldName],
		[FieldValue]
		)
		(
		SELECT 	DISTINCT
				CompanyLocation,                                                    -- [FieldName]
				COUNT(*)                                                   -- [FieldValue]
		FROM 	DataOutEuroC05HyattLegal
		WHERE 	[mapJobsID] = 423
		AND 	[ErrorFlag] IS NULL
		AND 	[ActionFlag] IS NOT NULL
		GROUP BY
				[CompanyLocation]                                                    -- [FieldName]
		)
		ORDER BY
				[CompanyLocation]


UPDATE	T
SET		[mapEmployersID] 	= 	@intEmployersID,
		[mapJobsID]			=	@intJobsID,
		[mapFileLoadLogID]	=	@intLogLoadID
FROM	DataOutEuroC05HyattLegalTrailer3 AS T
WHERE	[mapJobsID] IS NULL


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

UPDATE 	mapFileCreator
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	[mapJobsID] = @intJobsID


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
