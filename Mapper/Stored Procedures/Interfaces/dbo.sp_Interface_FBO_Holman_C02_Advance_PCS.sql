CREATE PROCEDURE stage.sp_Interface_FBO_Holman_C02_Advance_PCS
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the interface for FBO Holman C02 Advance PCS

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				01/13/2004

History:	Thuy Bui				10/13/2004	Created
			Thuy Bui				04/05/2005	Moved the stamping of TerminationDate value to after track changes
												so that the records will not err out because of New record w/ term date.

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 50
SET		@intJobsID 		= 463

exec 	dbo.sp_Interface_FBO_Holman_C02_Advance_PCS 	@intEmployersID, 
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

DECLARE @intBaseYear			int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 50
	SET 	@intJobsID 			= 463
*/

SET NOCOUNT ON

SET @intBaseYear = 2000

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
		Dependent
*************************************************************************/
INSERT	INTO DataOutFBOHolmanC02AdvancePCSDetail
		(
		[mapEmployersID]	,
		[mapJobsID]		  	,
		[mapFileLoadLogID]	,
		[PersonsID]		  	,
		[SubscriberMapperID],
		[IsSubscriber]	  	,
		[PersonsMapperID]	,
		[DependentsMapperID],
		[MapperID]			,
		[Group]				,
		[MemberID]			,
		[PersonCode]		,
		[Relationship]		,
		[LastName]			,
		[FirstName]			,
		[MiddleInitial]		,
		[SexCode]			,
		[DateOfBirth]		,
		[Address1]			,
		[Address2]			,
		[City]				,
		[State]				,
		[Zip1]				,
		[Zip2]				,
		[PhoneNumber]		,
		[FamilyID]			,
		[EffectiveDate]		,
		[TerminationDate]	,
		[ProductBAFFCode]	,	
		[OptionBAFFCode]	,
		[CoverageLevelBAFFCode],
		[SSN]				,
		[DependentOrderID]	,
		[CampusProductsID]	,
		[CampusOptionsID]	,
		[CampuseeCoverageLevelsID],
		[ProcessOrder]		,
		[IncludeInFile]		,
		[ArchiveData]		,
		[ErrorFlag]			,
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				@intEmployersID			,
				@intJobsID		  		,
				@intLogLoadID			,
				P.[PersonsID]		  	,
				P.[MapperID]			,
				'0'	  					,
				P.[MapperID]			,
				D.[MapperID]			,
				D.[MapperID]			,
				SUBSTRING(EL.[EmployerKey], 3, 3),
				P.[SSN]			,
				'0' + CAST(D.[DependentOrder] AS varchar),
				D.[eeDependentRelationID],
				D.[LastName]			,
				D.[FirstName]			,
				D.[MiddleName]			,
				D.[eeGenderID]			,
				D.[DateOfBirth]			,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address]
					ELSE D.[Address]
				END,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address2]
					ELSE D.[Address2]
				END,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[City]
					ELSE D.[City]
				END,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[State]
					ELSE D.[State]
				END,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
					ELSE D.[Zip]
				END,
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
					ELSE D.[Zip]
				END,
				D.[HomePhone]			,
--				D.[SSN]					,
				P.[SSN]					,
				DC.[CoverageBeginDate]	,
				DC.[CoverageEndDate]	,	
				PROD.[EmployerKey]		,	
				OPT.[EmployerKey]		,
				PC.[eeCoverageLevelsID]	,
				P.[SSN]					,
				'0' + CAST(D.[DependentOrder] AS varchar),
				PC.[ProductsID]			,
				PC.[OptionsID]			,
				PC.[eeCoverageLevelsID]	,
				NULL					,
				1						,
				1						,
				NULL					,
				NULL
		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage50 	AS PC	ON 	PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts 			AS PROD	ON 	PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions 			AS OPT	ON 	OPT.[ProductsID] = PC.[ProductsID]
														AND OPT.[OptionsID] = PC.[OptionsID]
				INNER JOIN Dependents50			AS D	ON 	D.[PersonsID] = P.[PersonsID]
				INNER JOIN DependentCoverage50	AS DC	ON 	DC.[DependentsID] = D.[DependentsID]
														AND	DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		WHERE	P.[mapJobsID] = @intJobsID 
		AND 	EL.[LocationFlag] = 0
		AND		PROD.[EmployerKey] = '4'
		AND		OPT.[OptOutFlag] = 0
		)
		
		
/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


/*************************************************************************
		Zip
*************************************************************************/
UPDATE	DO
SET		[Zip2] = Null
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([Zip2]))) < 10


UPDATE	DO
SET		[Zip2] = RIGHT([Zip2], 4)
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([Zip2]))) = 10


/*************************************************************************
		MemberID
*************************************************************************/
UPDATE	DO
SET		[MemberID] = [MemberID] + [DependentOrderID]
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		Relationship
*************************************************************************/
UPDATE	DO
SET		[Relationship] = 
			CASE
				WHEN CAST([PersonCode] AS int) < 3 THEN CAST(CAST([PersonCode] AS int) AS varchar)
				ELSE '3'
			END
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET	@varTableName = 'DataOutFBOHolmanC02AdvancePCSDetail'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth', 		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EffectiveDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDate', 	112

EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'MemberID', 	'-', ''
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'PhoneNumber', 	'-', ''
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'FamilyID', 	'-', ''


/*************************************************************************
		EffectiveDate
*************************************************************************/
UPDATE	DO
SET		[EffectiveDate] = 
			CASE 
				WHEN	CAST(YEAR(CAST([EffectiveDate] AS datetime)) AS int)	< 	@intBaseYear THEN
							'0' + 
							SUBSTRING([EffectiveDate], 3, 2) + 
							RIGHT([EffectiveDate], 4)
				ELSE	'1' + 
						SUBSTRING([EffectiveDate], 3, 2) + 
						RIGHT([EffectiveDate], 4)
			END
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		TerminationDate
*************************************************************************/
UPDATE	DO
SET		[TerminationDate] = 
			CASE 
				WHEN	CAST(YEAR(CAST([TerminationDate] AS datetime)) AS int)	< 	@intBaseYear THEN
							'0' + 
							SUBSTRING([TerminationDate], 3, 2) + 
							RIGHT([TerminationDate], 4)
				ELSE	'1' + 
						SUBSTRING([TerminationDate], 3, 2) + 
						RIGHT([TerminationDate], 4)
			END
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		(
			[TerminationDate] IS NOT NULL AND
			LEN([TerminationDate]) = 8
		)


/*************************************************************************
		Relationship
*************************************************************************/
UPDATE	DO
SET		[Relationship] = '3'
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		CAST([Relationship] AS int) > 3


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_FBO_Holman_C02_Advance_PCS	@intEmployersID, 
													@intJobsID, 
													@intTestMode, 
													@intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		TerminationDate
*************************************************************************/
UPDATE	DO
SET		[TerminationDate] = REPLICATE('9', 7)
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[TerminationDate] IS NULL


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Get the Date Of the Last Success
SET 	@dteBeginDate = GetDate()


--Purge the data for the load
DELETE
FROM	DataOutFBOHolmanC02AdvancePCSHeader
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutFBOHolmanC02AdvancePCSHeader --
************************************************************/
INSERT	INTO DataOutFBOHolmanC02AdvancePCSHeader(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[RecordType],
		[Carrier],
		[CarrierName],
		[CreationDate],
		[CreationTime],
		[DataType],
		[Version],
		[RecordLength],
		[EOR]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intLogLoadID,                                             		-- [mapFileLoadLogID]
				--RecordID,                                                    	-- [RecordID]
				'1',                                                   			-- [RecordType]
				'3077',                                                      	-- [Carrier]
				'HOLMAN ENTERPRISES',                                           -- [CarrierName]
				@dteBeginDate,                                                 	-- [CreationDate]
				@dteBeginDate,                                          	    -- [CreationTime]
				'MEM',                                                  		-- [DataType]
				'4.0',                                                  		-- [Version]
				'1000',                                                 		-- [RecordLength]
				'*'                                                          	-- [EOR]
		)
		
		
SET	@varTableName = 'DataOutFBOHolmanC02AdvancePCSHeader'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CreationDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CreationTime', 	108


EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'CreationTime', ':', ''


/*************************************************************************
		CreationDate
*************************************************************************/
UPDATE	DO
SET		[CreationDate] = 
			CASE 
				WHEN	CAST(YEAR(CAST([CreationDate] AS datetime)) AS int)		< 	@intBaseYear THEN
							'0' + 
							SUBSTRING([CreationDate], 3, 2) + 
							RIGHT([CreationDate], 4)
				ELSE	'1' + 
						SUBSTRING([CreationDate], 3, 2) + 
						RIGHT([CreationDate], 4)
			END
FROM	DataOutFBOHolmanC02AdvancePCSHeader AS DO
WHERE	[mapJobsID] = @intJobsID


/**********************
*****	Trailer  ******
**********************/
--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC02AdvancePCSDetail
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
	

--Purge the data for the load
DELETE
FROM	DataOutFBOHolmanC02AdvancePCSTrailer
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutFBOHolmanC02AdvancePCSTRAILER --
************************************************************/
INSERT	INTO DataOutFBOHolmanC02AdvancePCSTrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[RecordType],
		[Carrier],
		[TotalRecords],
		[TotalChanges],
		[EOR]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intLogLoadID,                                             		-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				'9',                                                   			-- [RecordType]
				'3077',                                                      	-- [Carrier]
				CAST(@intCountParticipant AS varchar),                          -- [TotalRecords]
				CAST(@intCountParticipant AS varchar),                          -- [TotalChanges]
				'*'                                                         	-- [EOR]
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
UPDATE 	mapFileCreator
SET 	[FileNamePrefix] = 
			CASE
				WHEN @intTestMode = 1 THEN 'HATS'
				WHEN @intTestMode = 2 THEN 'HACM'
				ELSE 'HAUT'
			END,
		[FileName] = RIGHT(CONVERT(varchar, GETDATE(), 112), 4)
WHERE 	[mapJobsID] = @intJobsID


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
