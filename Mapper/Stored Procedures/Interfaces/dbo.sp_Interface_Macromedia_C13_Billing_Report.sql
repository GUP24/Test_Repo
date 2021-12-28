CREATE PROCEDURE stage.sp_Interface_Macromedia_C13_Billing_Report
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

Authors	:	Christopher Richards	07/21/2003

History:	Christopher Richards	07/21/2003	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 62
SET		@intJobsID 		= 729

exec 	dbo.sp_Interface_Macromedia_C13_Billing_Report 	@intEmployersID, 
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
	SET 	@intEmployersID 	= 62
	SET 	@intJobsID 			= 729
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
*/


--	Purge the data for the load
DELETE
FROM	DataOutMacromediaC13Detail
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert Data into  -- DataOutMacromediaC13Detail --
************************************************************/
--	In CA Employee Only
INSERT	INTO DataOutMacromediaC13Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[OptionName],
		[CoverageName],
		[Rate],
		[CountofEmployees],
		[Dependents],
		[Premium],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'CIGNA',                                                   -- [OptionName]
				'In CA Employee only',                                                 -- [CoverageName]
				'4.40',                                                         -- [Rate]
				NULL,                                             -- [CountofEmployees]
				0,                                                   -- [Dependents]
				NULL,                                                      -- [Premium]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				PC.[ProductsID],                                             -- [CampusProductsID]
				PC.[OptionsID],                                              -- [CampusOptionsID]
				PC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				1,                                                 -- [ProcessOrder]
				0,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN camEmployersLocation AS EL 	ON 	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND	EL.[LocationFlag]			=	0
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
														AND	(
																PC.[CoverageEndDate]	IS	NULL	OR
																PC.[CoverageEndDate]	>	GETDATE()
															)
														AND	PC.[eeCoverageLevelsID]		<=	1
				INNER JOIN camProducts AS PROD 			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	PROD.[EmployerKey]			=	'1'
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
														AND	OPT.[EmployerKey]			IN	('2', '3', '4')
		WHERE	P.[mapJobsID] 	= 	@intJobsID
		AND		P.[State]		=	'CA'
		)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 13
		GOTO 	ERRORHANDLER
	END


--	In CA Employee + ?????
INSERT	INTO DataOutMacromediaC13Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[OptionName],
		[CoverageName],
		[Rate],
		[CountofEmployees],
		[Dependents],
		[Premium],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'CIGNA',                                                   -- [OptionName]
				NULL,                                                 -- [CoverageName]
				NULL,                                                         -- [Rate]
				NULL,                                             -- [CountofEmployees]
				0,                                                   -- [Dependents]
				NULL,                                                      -- [Premium]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				PC.[ProductsID],                                             -- [CampusProductsID]
				PC.[OptionsID],                                              -- [CampusOptionsID]
				PC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				2,                                                 -- [ProcessOrder]
				0,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN camEmployersLocation AS EL 	ON 	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND	EL.[LocationFlag]			=	0
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
														AND	(
																PC.[CoverageEndDate]	IS	NULL	OR
																PC.[CoverageEndDate]	>	GETDATE()
															)
														AND	PC.[eeCoverageLevelsID]		>	1
				INNER JOIN camProducts AS PROD 			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	PROD.[EmployerKey]			=	'1'
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
														AND	OPT.[EmployerKey]			IN	('2', '3', '4')
		WHERE	P.[mapJobsID] 	= 	@intJobsID
		AND		P.[State]		=	'CA'
		)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 14
		GOTO 	ERRORHANDLER
	END


--	Out of	CA Employee Only
INSERT	INTO DataOutMacromediaC13Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[OptionName],
		[CoverageName],
		[Rate],
		[CountofEmployees],
		[Dependents],
		[Premium],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'CIGNA',                                                   -- [OptionName]
				'Out of CA Employee only',                                                 -- [CoverageName]
				'1.31',                                                         -- [Rate]
				NULL,                                             -- [CountofEmployees]
				0,                                                   -- [Dependents]
				NULL,                                                      -- [Premium]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				PC.[ProductsID],                                             -- [CampusProductsID]
				PC.[OptionsID],                                              -- [CampusOptionsID]
				PC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				3,                                                 -- [ProcessOrder]
				0,                                                -- [IncludeInFile]
				1,                              -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN camEmployersLocation AS EL 	ON 	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND	EL.[LocationFlag]			=	0
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
														AND	(
																PC.[CoverageEndDate]	IS	NULL	OR
																PC.[CoverageEndDate]	>	GETDATE()
															)
														AND	PC.[eeCoverageLevelsID]		<=	1
				INNER JOIN camProducts AS PROD 			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	PROD.[EmployerKey]			=	'1'
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
														AND	OPT.[EmployerKey]			IN	('2', '3', '4')
		WHERE	P.[mapJobsID] 	= 	@intJobsID
		AND		P.[State]		!=	'CA'
		)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 15
		GOTO 	ERRORHANDLER
	END


--	Out of CA Employee + ?????
INSERT	INTO DataOutMacromediaC13Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[OptionName],
		[CoverageName],
		[Rate],
		[CountofEmployees],
		[Dependents],
		[Premium],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'CIGNA',                                                   -- [OptionName]
				NULL,                                                 -- [CoverageName]
				NULL,                                                         -- [Rate]
				NULL,                                             -- [CountofEmployees]
				0,                                                   -- [Dependents]
				NULL,                                                      -- [Premium]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				PC.[ProductsID],                                             -- [CampusProductsID]
				PC.[OptionsID],                                              -- [CampusOptionsID]
				PC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				4,                                                 -- [ProcessOrder]
				0,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN camEmployersLocation AS EL 	ON 	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND	EL.[LocationFlag]			=	0
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
														AND	(
																PC.[CoverageEndDate]	IS	NULL	OR
																PC.[CoverageEndDate]	>	GETDATE()
															)
														AND	PC.[eeCoverageLevelsID]		>	1
				INNER JOIN camProducts AS PROD 			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	PROD.[EmployerKey]			=	'1'
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
														AND	OPT.[EmployerKey]			IN	('2', '3', '4')
		WHERE	P.[mapJobsID] 	= 	@intJobsID
		AND		P.[State]		!=	'CA'
		)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 16
		GOTO 	ERRORHANDLER
	END


-- IN CA
UPDATE	DO
SET		[Dependents] = 
			(
				SELECT	COUNT(D.[DependentsID])
				FROM	Dependents50 AS D
						INNER JOIN PersonCoverage50	AS PC		ON	PC.[mapJobsID]			=	DO.[mapJobsID]
																AND	PC.[PersonsID]			=	DO.[PersonsID]
																AND	PC.[ProductsID]			=	DO.[CampusProductsID]
						INNER JOIN DependentCoverage50 AS DC	ON	DC.[mapJobsID]			=	D.[mapJobsID]
																AND	DC.[EmployersID]		=	D.[EmployersID]
																AND	DC.[DependentsID]		=	D.[DependentsID]
																AND	DC.[PersonsCoverageID]	=	PC.[PersonsCoverageID]
				WHERE	D.[mapJobsID] = @intJobsID
				AND		D.[PersonsID] = DO.[PersonsID]
			)
FROM 	DataOutMacromediaC13Detail AS DO 
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ProcessOrder] = 2


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 17
		GOTO 	ERRORHANDLER
	END


-- Out of CA
UPDATE	DO
SET		[Dependents] = 
			(
				SELECT	COUNT(D.[DependentsID])
				FROM	Dependents50 AS D
						INNER JOIN PersonCoverage50	AS PC		ON	PC.[mapJobsID]			=	DO.[mapJobsID]
																AND	PC.[PersonsID]			=	DO.[PersonsID]
																AND	PC.[ProductsID]			=	DO.[CampusProductsID]
						INNER JOIN DependentCoverage50 AS DC	ON	DC.[mapJobsID]			=	D.[mapJobsID]
																AND	DC.[EmployersID]		=	D.[EmployersID]
																AND	DC.[DependentsID]		=	D.[DependentsID]
																AND	DC.[PersonsCoverageID]	=	PC.[PersonsCoverageID]
				WHERE	D.[mapJobsID] = @intJobsID
				AND		D.[PersonsID] = DO.[PersonsID]
			)
FROM 	DataOutMacromediaC13Detail AS DO 
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ProcessOrder] = 4


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 18
		GOTO 	ERRORHANDLER
	END


--	In CA Employee Only
INSERT	INTO DataOutMacromediaC13Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[OptionName],
		[CoverageName],
		[Rate],
		[CountofEmployees],
		[Dependents],
		[Premium],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				NULL,                                                    -- [PersonsID]
				NULL,                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				NULL,                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				NULL,                                                     -- [MapperID]
				'CIGNA',                                                   -- [OptionName]
				'In CA Employee only',                                                 -- [CoverageName]
				'4.40',                                                         -- [Rate]
				(
					SELECT	COUNT(*)
					FROM	DataOutMacromediaC13Detail
					WHERE	[mapJobsID] = @intJobsID
					AND		[ErrorFlag] IS NULL
					AND		[ProcessOrder] = 1
				),                                             -- [CountofEmployees]
				'0',                                                   -- [Dependents]
				NULL,                                                      -- [Premium]
				NULL,                                              -- [ProductBAFFCode]
				NULL,                                               -- [OptionBAFFCode]
				NULL,                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                             -- [CampusProductsID]
				NULL,                                              -- [CampusOptionsID]
				NULL,                                     -- [CampuseeCoverageLevelsID]
				5,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 19
		GOTO 	ERRORHANDLER
	END


--	In CA Employee + Spouse + Child
INSERT	INTO DataOutMacromediaC13Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[OptionName],
		[CoverageName],
		[Rate],
		[CountofEmployees],
		[Dependents],
		[Premium],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				NULL,                                                    -- [PersonsID]
				NULL,                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				NULL,                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				NULL,                                                     -- [MapperID]
				'CIGNA',                                                   -- [OptionName]
				'In CA Employee + Spouse + Child',                                                 -- [CoverageName]
				'8.66',                                -- [Rate]
				(
					SELECT	COUNT(*)
					FROM	DataOutMacromediaC13Detail
					WHERE	[mapJobsID] = @intJobsID
					AND		[ErrorFlag] IS NULL
					AND		[ProcessOrder] = 2
					AND		[Dependents] = 1
				),                                             -- [CountofEmployees]
				'1',                                                   -- [Dependents]
				NULL,                                                      -- [Premium]
				NULL,                                              -- [ProductBAFFCode]
				NULL,                                               -- [OptionBAFFCode]
				NULL,                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                             -- [CampusProductsID]
				NULL,                                              -- [CampusOptionsID]
				NULL,                                     -- [CampuseeCoverageLevelsID]
				6,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 20
		GOTO 	ERRORHANDLER
	END


--	In CA Employee + Family + Children
INSERT	INTO DataOutMacromediaC13Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[OptionName],
		[CoverageName],
		[Rate],
		[CountofEmployees],
		[Dependents],
		[Premium],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				NULL,                                                    -- [PersonsID]
				NULL,                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				NULL,                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				NULL,                                                     -- [MapperID]
				'CIGNA',                                                   -- [OptionName]
				'In CA Employee + Family + Children',                                                 -- [CoverageName]
				'12.76',                                                         -- [Rate]
				(
					SELECT	COUNT(*)
					FROM	DataOutMacromediaC13Detail
					WHERE	[mapJobsID] = @intJobsID
					AND		[ErrorFlag] IS NULL
					AND		[ProcessOrder] = 2
					AND		[Dependents] > 1
				),                                             -- [CountofEmployees]
				'2 or More',                                                   -- [Dependents]
				NULL,                                                      -- [Premium]
				NULL,                                              -- [ProductBAFFCode]
				NULL,                                               -- [OptionBAFFCode]
				NULL,                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				NULL,                  -- [CampusProductsID]
				NULL,                                              -- [CampusOptionsID]
				NULL,                                     -- [CampuseeCoverageLevelsID]
				7,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 21
		GOTO 	ERRORHANDLER
	END


--	Out of CA Employee Only
INSERT	INTO DataOutMacromediaC13Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[OptionName],
		[CoverageName],
		[Rate],
		[CountofEmployees],
		[Dependents],
		[Premium],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				NULL,                                                    -- [PersonsID]
				NULL,                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				NULL,                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				NULL,                                                     -- [MapperID]
				'CIGNA',                                                   -- [OptionName]
				'Out of CA Employee only',                                                 -- [CoverageName]
				'1.31',                                                         -- [Rate]
				(
					SELECT	COUNT(*)
					FROM	DataOutMacromediaC13Detail
					WHERE	[mapJobsID] = @intJobsID
					AND		[ErrorFlag] IS NULL
					AND		[ProcessOrder] = 3
				),                                             -- [CountofEmployees]
				'0',                                                   -- [Dependents]
				NULL,                                                      -- [Premium]
				NULL,                                              -- [ProductBAFFCode]
				NULL,                                               -- [OptionBAFFCode]
				NULL,                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                             -- [CampusProductsID]
				NULL,                                              -- [CampusOptionsID]
				NULL,                                     -- [CampuseeCoverageLevelsID]
				8,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 22
		GOTO 	ERRORHANDLER
	END


--	Out of CA Employee + Spouse + Child
INSERT	INTO DataOutMacromediaC13Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[OptionName],
		[CoverageName],
		[Rate],
		[CountofEmployees],
		[Dependents],
		[Premium],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				NULL,                                                    -- [PersonsID]
				NULL,                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				NULL,                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				NULL,                                                     -- [MapperID]
				'CIGNA',                                                   -- [OptionName]
				'Out of CA Employee + Spouse + Child',                                                 -- [CoverageName]
				'2.63',                                                         -- [Rate]
				(
					SELECT	COUNT(*)
					FROM	DataOutMacromediaC13Detail
					WHERE	[mapJobsID] = @intJobsID
					AND		[ErrorFlag] IS NULL
					AND		[ProcessOrder] = 4
					AND		[Dependents] = 1
				),                                             -- [CountofEmployees]
				'1',                                                   -- [Dependents]
				NULL,                                                      -- [Premium]
				NULL,                                              -- [ProductBAFFCode]
				NULL,                                               -- [OptionBAFFCode]
				NULL,                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                             -- [CampusProductsID]
				NULL,                                              -- [CampusOptionsID]
				NULL,                                     -- [CampuseeCoverageLevelsID]
				9,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 23
		GOTO 	ERRORHANDLER
	END


--	Out of CA Employee + Family + Children
INSERT	INTO DataOutMacromediaC13Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[OptionName],
		[CoverageName],
		[Rate],
		[CountofEmployees],
		[Dependents],
		[Premium],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,  -- [RecordID]
				NULL,                                                    -- [PersonsID]
				NULL,                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				NULL,                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				NULL,                                                     -- [MapperID]
				'CIGNA',                                                   -- [OptionName]
				'Out of CA Employee + Family + Children',                                                 -- [CoverageName]
				'3.94',                                                         -- [Rate]
				(
					SELECT	COUNT(*)
					FROM	DataOutMacromediaC13Detail
					WHERE	[mapJobsID] = @intJobsID
					AND		[ErrorFlag] IS NULL
					AND		[ProcessOrder] = 4
					AND		[Dependents] > 1
				),                                             -- [CountofEmployees]
				'2 or More',                                                   -- [Dependents]
				NULL,                                                      -- [Premium]
				NULL,                                              -- [ProductBAFFCode]
				NULL,                                               -- [OptionBAFFCode]
				NULL,                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                             -- [CampusProductsID]
				NULL,                                              -- [CampusOptionsID]
				NULL,                                     -- [CampuseeCoverageLevelsID]
				10,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 24
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[Premium] = CAST((CAST([Rate] AS decimal(18, 2)) * CAST([CountofEmployees] AS decimal(18, 2))) AS varchar)
FROM	DataOutMacromediaC13Detail AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IncludeInFile] = 1


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 25
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
/*
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END
*/


/*************************************************************************
BUSINESS RULE
*************************************************************************/
/*
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'SSN'
EXEC sp_br_Chop_Field		 @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'MiddleInitial', 1

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'OriginalHireDate',	101
*/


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
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'xxxxDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= 'xx',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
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
SET 	[FileName] = REPLACE(CONVERT(varchar, GETDATE(), 101), '/', '')
WHERE 	[mapJobsID] = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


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
			WHEN 1 	THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 	THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 	THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 	THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 	THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 	THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
			WHEN 13 THEN 'Error There was a Problem with Insert Data for In CA Employee Only.'
			WHEN 14 THEN 'Error There was a Problem with Insert Data for In CA Employee + ?????.'
			WHEN 15 THEN 'Error There was a Problem with Insert Data for Out of CA Employee Only.'
			WHEN 16 THEN 'Error There was a Problem with Insert Data for Out of CA Employee + ?????.'
			WHEN 17 THEN 'Error There was a Problem with Updating Dependents for In CA.'
			WHEN 18 THEN 'Error There was a Problem with Updating Dependents for Out of CA.'
			WHEN 19 THEN 'Error There was a Problem with Insert Data for In CA Employee Only.'
			WHEN 20 THEN 'Error There was a Problem with Insert Data for In CA Employee + Spouse + Child.'
			WHEN 21 THEN 'Error There was a Problem with Insert Data for In CA Employee + Family + Children.'
			WHEN 22 THEN 'Error There was a Problem with Insert Data for Out of CA Employee Only.'
			WHEN 23 THEN 'Error There was a Problem with Insert Data for Out of CA Employee + Spouse + Child.'
			WHEN 24 THEN 'Error There was a Problem with Insert Data for Out of CA Employee + Family + Children.'
			WHEN 25 THEN 'Error There was a Problem with Updating Premium'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
