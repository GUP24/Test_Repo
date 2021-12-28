CREATE PROCEDURE stage.sp_Interface_RelatedPartners_C01_Oxford
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Related Partners C01 Oxford Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		02/03/2003

History:	Hung Bui		02/03/2003	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 35
SET	@intJobsID 			= 348

exec 	sp_Interface_RelatedPartners_C01_Oxford @intEmployersID, @intJobsID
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
DECLARE @intRowCount			int

DECLARE	@varFileType			varchar(4)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 35
	SET 	@intJobsID 			= 348
*/

SET NOCOUNT ON

SET	@varTableName = 'DataOutRelatedPartnersC01OxfordSubscriber'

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
exec sp_DATAOUT_RelatedPartners_C01_Oxford	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, @varTableName


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'SubscriberSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'DependentSSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'FileDate',								112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SubscriberDateofBirth',				112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SubscriberDateofHire',					112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SubscriberDateofMarriage',				112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SubscriberEffectiveDate',				112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SubscriberCOBRAQualifyingDate',		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DependentDateofBirth',					112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DependentEffectiveDate',				112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'COBEffectiveStartDate',				112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'COBEffectiveTermDate',					112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SubscriberPriorEffectiveStartDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SubscriberPriorEffectiveTermDate',		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'OBGYNDate',							112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'ContractSpecificCodeDate',				112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'BillingGroupCodeDate',					112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SubscriberTerminationDate',			112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DependentTerminationDate',				112

exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'HomePhoneNumber', 		'-', ''
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'BusinessPhoneNumber', 	'-', ''


IF @intTrackChanges = 1 
	exec sp_TrackChanges_RelatedPartners_C01_Oxford	@intEmployersID, 
													@intJobsID, 
													@intTestMode, 
													@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		BillingGroupCodeDate
*************************************************************************/
UPDATE	DO
SET		[BillingGroupCodeDate] = [dbo].[mapMaxDate](
														CAST([BillingGroupCodeDate] AS datetime),
														CAST('01/01/2004' AS datetime)
													)
FROM	DataOutRelatedPartnersC01OxfordSubscriber AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[BillingGroupCode] IN ('BG07', 'BG08')


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'BillingGroupCodeDate',					112


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
SELECT	@varFileType =
			CASE
				WHEN @intTestMode = 0 THEN 'PROD'
				ELSE 'TEST'
			END
			
			
--Purge the data for the load
DELETE
FROM	DataOutRelatedPartnersC01OxfordHeader
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutRelatedPartnersC01OxfordHeader --
************************************************************/
INSERT	INTO DataOutRelatedPartnersC01OxfordHeader(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [PersonsID],
		-- [PersonsMapperID],
		-- [DependentsMapperID],
		-- [MapperID],
		[FileDate],
		[ClientName],
		[FileType],
		[FileSpecificationVersion],
		-- [PeriodBeginDate],
		-- [PeriodEndDate],
		-- [Filler1],
		[RecordGroupIndicator],
		-- [Filler2],
		[ErrorFlag],
		[ActionFlag]

		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                            -- [mapEmployersID]
				@intJobsID,                                                 -- [mapJobsID]
				@intLogLoadID,                                          	-- [mapFileLoadLogID]
				-- RecordID,                                                  -- [RecordID]
				-- PersonsID,                                                 -- [PersonsID]
				-- PersonsMapperID,                                           -- [PersonsMapperID]
				-- DependentsMapperID,                                        -- [DependentsMapperID]
				-- MapperID,                                                  -- [MapperID]
				GETDATE(),                                                  -- [FileDate]
				'Related Partners',                                         -- [ClientName]
				@varFileType,                                               -- [FileType]
				'PULSE2V3.0',                                     			-- [FileSpecificationVersion]
				-- PeriodBeginDate,                                            -- [PeriodBeginDate]
				-- PeriodEndDate,                                              -- [PeriodEndDate]
				-- Filler1,                                                    -- [Filler1]
				'H',                                       					-- [RecordGroupIndicator]
				-- Filler2,                                                    -- [Filler2]
				NULL,                                                       -- [ErrorFlag]
				NULL                                                        -- [ActionFlag]
		)


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRelatedPartnersC01OxfordHeader', 'FileDate',								112


--Purge the data for the load
DELETE
FROM	DataOutRelatedPartnersC01OxfordTrailer
WHERE	mapJobsID = @intJobsID


SELECT	@intRowCount = COUNT(PersonsID)
FROM	DataOutRelatedPartnersC01OxfordSubscriber
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL


/************************************************************
--Insert the PERSON Data into  -- DataOutRelatedPartnersC01OxfordTrailer --
************************************************************/
INSERT	INTO DataOutRelatedPartnersC01OxfordTrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [PersonsID],
		-- [PersonsMapperID],
		-- [DependentsMapperID],
		-- [MapperID],
		[FileDate],
		[TotalNumberOfRecordsOnFile],
		-- [TotalNumberOfSubscribers],
		-- [TotalNumberOfDependents],
		-- [TotalNumberOfAdditions],
		-- [TotalNumberOfTerminations],
		-- [TotalNumberOfChanges],
		-- [TotalNumberOfNoChange],
		-- [Filler1],
		[RecordGroupIndicator],
		-- [Filler2],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                            -- [mapEmployersID]
				@intJobsID,                                                 -- [mapJobsID]
				@intLogLoadID,                                          	-- [mapFileLoadLogID]
				-- RecordID,                                                     -- [RecordID]
				-- PersonsID,                                                    -- [PersonsID]
				-- PersonsMapperID,                                              -- [PersonsMapperID]
				-- DependentsMapperID,                                           -- [DependentsMapperID]
				-- MapperID,                                                     -- [MapperID]
				GETDATE(),                                                  -- [FileDate]
				@intRowCount,                                   			-- [TotalNumberOfRecordsOnFile]
				-- TotalNumberOfSubscribers,                                   -- [TotalNumberOfSubscribers]
				-- TotalNumberOfDependents,                                    -- [TotalNumberOfDependents]
				-- TotalNumberOfAdditions,                                     -- [TotalNumberOfAdditions]
				-- TotalNumberOfTerminations,                                  -- [TotalNumberOfTerminations]
				-- TotalNumberOfChanges,                                       -- [TotalNumberOfChanges]
				-- TotalNumberOfNoChange,                                      -- [TotalNumberOfNoChange]
				-- Filler1,                                                    -- [Filler1]
				'T',                                       					-- [RecordGroupIndicator]
				-- Filler2,                                                    -- [Filler2]
				NULL,                                                       -- [ErrorFlag]
				NULL                                                        -- [ActionFlag]
		)
	

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRelatedPartnersC01OxfordTrailer', 'FileDate',								112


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
			ELSE 'Unknown error occured!!!!!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
