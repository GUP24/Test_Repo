CREATE PROCEDURE stage.sp_Interface_FBO_World_Class_C11_UHC_Medical
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				11/05/2004

History:	Thuy Bui				11/05/2004	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 27
SET		@intJobsID 		= 572

exec 	sp_Interface_FBO_World_Class_C11_UHC_Medical 	@intEmployersID, 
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

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 27
	SET 	@intJobsID 			= 572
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
		SET		@intError = 1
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
		SET		@intError = 2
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
		SET		@intError = 3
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
		SET		@intError = 4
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
		SET		@intError = 5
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

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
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
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		PBAElectionEffectiveDate
		Set to EnrollmentDate on the first feed
*************************************************************************/
DECLARE	@vcFirstFeed	varchar(50)

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'SameAsEnrollmentDate',  	@vcFirstFeed OUTPUT

SET	@vcFirstFeed = ISNULL(@vcFirstFeed, '0')


IF CAST(@vcFirstFeed AS int) != 0
	BEGIN
		UPDATE	DO
		SET		[PBAElectionEffectiveDate]	=	DO.[EnrollmentDate]
		FROM	DataOutFBOWorldClassC11UHCDetail AS DO
		WHERE	[mapJobsID]	= @intJobsID
	END
	

/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		PBAElectionAmount
*************************************************************************/
/*
DECLARE @dtProductPlanStartDate	AS	datetime

SELECT	@dtProductPlanStartDate = CAST([ProductPlanStartDate] AS datetime)
FROM	camProducts AS PROD
		INNER JOIN camEmployers AS 	E	ON	E.[EmployerKey] 	= 	CAST(@intEmployersID AS varchar)
										AND	E.[EmployersID]		=	PROD.[EmployersID]
WHERE	PROD.[EmployerKey] = '1'		-- Medical
*/


-- Get the number of months elapsed
UPDATE	DO
SET		[AdditionalInformation] = 
			CASE
				WHEN DATEDIFF(m, CAST([PlanEffectiveDate] AS datetime), CAST([PBAElectionEffectiveDate] AS datetime)) > 0 THEN DATEDIFF(m, CAST([PlanEffectiveDate] AS datetime), CAST([PBAElectionEffectiveDate] AS datetime))
				ELSE '0'
			END
FROM	DataOutFBOWorldClassC11UHCDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL


-- Get the number of days elapsed. If the remainder of number of days elapsed / 30 is not zero then count it as 1 month.
UPDATE	DO
SET		[AdditionalInformation] = 
			CASE
				WHEN DATEDIFF(d, CAST([PlanEffectiveDate] AS datetime), CAST([PBAElectionEffectiveDate] AS datetime)) > 0 THEN 
					CASE
						WHEN DATEDIFF(d, CAST([PlanEffectiveDate] AS datetime), CAST([PBAElectionEffectiveDate] AS datetime)) % 30 > 0 THEN CAST([AdditionalInformation] AS int) + 1
						ELSE [AdditionalInformation]
					END
				ELSE [AdditionalInformation]
			END
FROM	DataOutFBOWorldClassC11UHCDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL


UPDATE	DO
SET		[PBAElectionAmount] = 
			CASE [CoverageLevelBAFFCode]
				WHEN 	'0' THEN 	'0'
				WHEN	'1' THEN 	CAST( (CAST(500 AS decimal(18, 2)) 		* ( 12 - CAST( [AdditionalInformation] AS int ) ) / 12) AS decimal(18, 2) )
				ELSE 				CAST( (CAST(1000 AS decimal(18, 2)) 	* ( 12 - CAST( [AdditionalInformation] AS int ) ) / 12) AS decimal(18, 2) )
			END
FROM	DataOutFBOWorldClassC11UHCDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutFBOWorldClassC11UHCDetail', 'SSN'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutFBOWorldClassC11UHCDetail', 'EmployeeZip'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFBOWorldClassC11UHCDetail', 'DateofBirth',					112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFBOWorldClassC11UHCDetail', 'PlanEffectiveDate',					112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFBOWorldClassC11UHCDetail', 'EnrollmentDate',				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFBOWorldClassC11UHCDetail', 'PBATerminationDate',			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFBOWorldClassC11UHCDetail', 'PBAElectionEffectiveDate',	112


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutFBOWorldClassC11UHCDetail',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'PBATerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutFBOWorldClassC11UHCDetail',
									@vcColumnName	= 'PBATerminationDate',
									@intTimeOrDays	= 30
	END
	

/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END

/*************************************************************************
		HEADER / TRAILER
*************************************************************************/
-- Set up data for [Cycle] and [TypeofFeed] fields
DECLARE @cCycle			AS	char(3)
DECLARE @cTypeOfFeed	AS	char(4)


SELECT	@cCycle = [Cycle]
FROM	DataOutFBOWorldClassC11UHCHeader
WHERE	mapJobsID = @intJobsID

SET	@cCycle = ISNULL(@cCycle, '000')
SET	@cCycle = 'M' + RIGHT('0' + CAST( ( CAST( RIGHT( @cCycle, 2 ) AS int ) + 1 ) AS varchar ), 2)


SELECT	@cTypeOfFeed =
			CASE
				WHEN ISNULL([TestMode], 0) = 0 THEN 'PROD'
				WHEN ISNULL([TestMode], 1) = 0 THEN 'TEST'
				WHEN ISNULL([TestMode], 2) = 0 THEN 'ENRL'
				ELSE 'TEST'
			END
FROM	mapJobsPrefs
WHERE	[mapJobsID] = @intJobsID


--Purge the data for the load
DELETE
FROM	DataOutFBOWorldClassC11UHCHeader
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the PERSON Data into  -- DataOutFBOWorldClassC11UHCHeader --
************************************************************/
INSERT	INTO DataOutFBOWorldClassC11UHCHeader(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [PersonsID],
		-- [SubscriberMapperID],
		-- [IsSubscriber],
		-- [PersonsMapperID],
		-- [DependentsMapperID],
		-- [MapperID],
		[Filler1],
		[MasterLayout],
		[SystemName],
		[SystemNumber],
		[ClientCode],
		[VersionNumber],
		[Date],
		[TaxIDNumber],
		[CustomerName],
		[Cycle],
		[PolicyNumber],
		[TypeofFeed],
		-- [Filler13],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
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
				REPLICATE ( '0' , 19 ) ,                                                      -- [Filler1]
				'6',                                                 -- [MasterLayout]
				'FSA',                                                   -- [SystemName]
				'5426',                                                 -- [SystemNumber]
				'wcauto01',                                                   -- [ClientCode]
				'001',                                                -- [VersionNumber]
				CONVERT(varchar, GETDATE(), 112),                                                         -- [Date]
				'706689111',                                                  -- [TaxIDNumber]
				'World Class Automotive',                                                 -- [CustomerName]
				@cCycle,                                                        -- [Cycle]
				'0706689',                                                 -- [PolicyNumber]
				@cTypeofFeed,                                                   -- [TypeofFeed]
				-- P.[Filler13],                                                     -- [Filler13]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)



DECLARE @iRecordCount			AS	int
DECLARE @TotalPBAElectionAmount	AS	decimal(10, 2)


SELECT	@iRecordCount = COUNT(*)
FROM	DataOutFBOWorldClassC11UHCDetail
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL


SELECT	@TotalPBAElectionAmount = SUM( CAST( [PBAElectionAmount] AS decimal(10, 2) ) )
FROM	DataOutFBOWorldClassC11UHCDetail
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL


-- Purge the data for the load
DELETE
FROM	DataOutFBOWorldClassC11UHCTrailer
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the PERSON Data into  -- DataOutFBOWorldClassC11UHCTrailer --
************************************************************/
INSERT	INTO DataOutFBOWorldClassC11UHCTrailer(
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
		[Filler1],
		[RecordCount],
		-- [TotalHealthCareContributionAmountSign],
		[TotalHealthCareContributionAmount],
		-- [Filler5],
		[TotalPBAElectionAmount],
		-- [Filler7],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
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
				REPLICATE ( '9' , 20 ),                                                      -- [Filler1]
				CAST(@iRecordCount AS varchar(6)),                                                  -- [RecordCount]
				-- P.[TotalHealthCareContributionAmountSign],                        -- [TotalHealthCareContributionAmountSign]
				REPLICATE ( '0' , 10 ),                            -- [TotalHealthCareContributionAmount]
				-- P.[Filler5],                                                      -- [Filler5]
				CAST(@TotalPBAElectionAmount AS varchar(10)),                                       -- [TotalPBAElectionAmount]
				-- P.[Filler7],                                                      -- [Filler7]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                             -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


/*************************************************************************
BUSINESS RULES
*************************************************************************/
EXEC [dbo].[sp_br_Roundto2ImpliedDecimal]	@intEmployersId = @intEmployersID,
											@intJobsId 		= @intJobsID,
											@varTableName 	= 'DataOutFBOWorldClassC11UHCDetail',
											@varFieldName 	= 'PBAElectionAmount'
								

EXEC [dbo].[sp_br_Roundto2ImpliedDecimal]	@intEmployersId = @intEmployersID,
											@intJobsId 		= @intJobsID,
											@varTableName 	= 'DataOutFBOWorldClassC11UHCTrailer',
											@varFieldName 	= 'TotalPBAElectionAmount'


--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
EXEC sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	[mapFileLoadLog ]
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	[mapFileLoadLogID] = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
