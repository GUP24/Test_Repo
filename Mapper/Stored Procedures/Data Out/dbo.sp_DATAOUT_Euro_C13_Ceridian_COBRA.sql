CREATE PROCEDURE stage.sp_DATAOUT_Euro_C13_Ceridian_COBRA 
	(
		@intEmployersID 	as int,
		@intJobsID 			as int,
		@intFileLoadLogID	as int
	)

AS

/******************************************************************
Purpose :   This Proc will Extract the COBRA Information and
			put it into the Client COBRA Tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		08/12/2005

History:	Thuy Bui		08/12/2005	Created from a copy of FBO Holman C07

			Thuy Bui		10/06/2005	only pull the employee who is in location 7,8,9,10,11,12, and 14

			Thuy Bui		10/10/2005	Nuchada Prypriroonrojn <nprypiroonrojn>, 10/7/2005: 
										Regarding depedent coverage, I will update the ISD by removing (Coverage End Date 
										is Null or greater than the COBRA event date.) If the dependent coverage is 
										inserted into Cobra table, we should include the coverage on the file. Since we 
										do not report the coverage end date for the dependent on this interface, I think 
										we are ok with this.

Notes:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID as int
	DECLARE	@intJobsID 		as int
	
	SET @intEmployersID 	= 45
	SET @intJobsID 			= 735
*/

SET NOCOUNT ON


--Purge the data for the load
DELETE
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutFBOHolmanC07CeridianCOBRAParticipant --
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRAParticipant(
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
		[DependentsID],
		[RecordSource],
		[AcctNum],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Gender],
		[SSN],
		[DOB],
		[ESSN],
		[Relt],
		[Marital],
		[CountryCode],
		[QECode],
		[QEDate],
		[EventType],
		[HireDate],
		[AdditionalInformation],
		[EventDate],
		[eeClassID],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				Null,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				Null,                                                 -- [DependentsID]
				'P',                                                 -- [RecordSource]
				EL.[EmployerKey],                                                      -- [AcctNum]
				P.[LastName],                                                        -- [LName]
				P.[FirstName],                                                        -- [FName]
				P.[MiddleName],                                                           -- [MI]
				P.[Address],                                                      -- [Street1]
				P.[Address2],                      -- [Street2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[HomePhone],                                                        -- [Phone]
				P.[eeGenderID],                                                       -- [Gender]
				P.[SSN],                                                          -- [SSN]
				P.[DateOfBirth],                                                          -- [DOB]
				P.[SSN],                                                         -- [ESSN]
				'-1',                                                         -- [Relt]
				P.[eeMaritalStatusID],                                                      -- [Marital]
				P.[Country],                                                  -- [CountryCode]
				PDCC.[eeEventsID],                                                       -- [QECode]
				PDCC.[EventDate],                                        			-- [QEDate]
				[EventType] = 
					CASE
						WHEN PDCC.[eeEventsID] IN (1, 34) THEN 'H'
						ELSE 'N'
					END,                                                    -- [EventType]
				P.[HireDate],                                                     -- [HireDate]
				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
				PDCC.[EventDate],													-- [EventDate],
				CAST(CL.[EmployerKey] AS int),												-- [eeClassID],
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'CO'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NULL
																	AND	PDCC.[eeEventsID] 			!= 	15											-- 15   == Dependent Loss of Other Coverage
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND PC.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	ISNULL(PC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
																	AND	EL.[EmployerKey]			IN	('7', '8', '9', '10', '11', '12', '14')
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND	CAST(PDCC.[CoverageEndDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime) 
																	AND	CP.[COBRA_Flag] 			=	1	-- 1 	== Medical UHC
																											-- 2 	== Dental
																											-- 3 	== Vision
																											-- 19 	== HealthCare FSA
																											-- 29 	== EAP
																	AND	CAST(PDCC.[EventDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime)
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN camClasses						AS CL	ON	CL.[EmployersID]			= 	P.[EmployersID]
																	AND	CL.[eeClassID]				= 	P.[eeClassID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[DeathDate] IS NULL
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRAParticipant --
		Send dependents of Death employee as participant
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRAParticipant(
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
		[DependentsID],
		[RecordSource],
		[AcctNum],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Gender],
		[SSN],
		[DOB],
		[ESSN],
		[Relt],
		[Marital],
		[CountryCode],
		[QECode],
		[QEDate],
		[EventType],
		[HireDate],
		[AdditionalInformation],
		[EventDate],
		[eeClassID],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				D.[MapperID],                                           		-- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				'D',                                                 -- [RecordSource]
				EL.[EmployerKey],                                                      -- [AcctNum]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                         -- [City]
				D.[State],                                                        -- [State]
				D.[Zip],                                                          -- [Zip]
				D.[HomePhone],                                                        -- [Phone]
				D.[eeGenderID],                                                       -- [Gender]
				ISNULL(D.[SSN], P.[SSN]),                                                         -- [ESSN]
				D.[DateOfBirth],                                                          -- [DOB]
				P.[SSN],                                                         -- [ESSN]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeMaritalStatusID],                                                      -- [Marital]
				D.[Country],                                                  -- [CountryCode]
				PDCC.[eeEventsID],                                                       -- [QECode]
				PDCC.[EventDate],                                        			-- [QEDate]
				[EventType] = 
					CASE
						WHEN PDCC.[eeEventsID] IN (1, 34) THEN 'H'
						ELSE 'N'
					END,                   -- [EventType]
				NULL,                                                     -- [HireDate]
				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
				PDCC.[EventDate],													-- [EventDate],
				CAST(CL.[EmployerKey] AS int),												-- [eeClassID],
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'CO'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[DependentsID] NOT IN
																			(
																				SELECT	[DependentsID]
																				FROM	PersonDependentCobraCoverage45
																				WHERE	[PersonsID] = D.[PersonsID]
																				AND		[DependentsID] IS NOT NULL
																			)
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[eeEventsID] 			= 	37											-- 37	== Status To Death
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
																	AND	EL.[EmployerKey]			IN	('7', '8', '9', '10', '11', '12', '14')
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND	CP.[COBRA_Flag] 			=	1	-- 1 	== Medical UHC
																											-- 2 	== Dental
																											-- 3 	== Vision
																											-- 19 	== HealthCare FSA
																											-- 29 	== EAP
																	AND	CAST(PDCC.[CoverageEndDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime) 
																	AND	CAST(PDCC.[EventDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime)
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN camClasses						AS CL	ON	CL.[EmployersID]			= 	P.[EmployersID]
																	AND	CL.[eeClassID]				= 	P.[eeClassID]
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= 	D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRAParticipant --
		eeEventsID 11 == Divorce
		eeEventsID 16 == Dependent no longer eligible
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRAParticipant(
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
		[DependentsID],
		[RecordSource],
		[AcctNum],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Gender],
		[SSN],
		[DOB],
		[ESSN],
		[Relt],
		[Marital],
		[CountryCode],
		[QECode],
		[QEDate],
		[EventType],
		[HireDate],
		[AdditionalInformation],
		[EventDate],
		[eeClassID],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				D.[MapperID],                                           		-- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				'D',                                                 -- [RecordSource]
				EL.[EmployerKey],                                                      -- [AcctNum]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                         -- [City]
				D.[State],                                                        -- [State]
				D.[Zip],                                                          -- [Zip]
				D.[HomePhone],                                                        -- [Phone]
				D.[eeGenderID],                                                       -- [Gender]
				ISNULL(D.[SSN], P.[SSN]),                                                         -- [ESSN]
				D.[DateOfBirth],                                                          -- [DOB]
				P.[SSN],                                                         -- [ESSN]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeMaritalStatusID],                                                      -- [Marital]
				D.[Country],                                                  -- [CountryCode]
				PDCC.[eeEventsID],                                                       -- [QECode]
				PDCC.[EventDate],                                        			-- [QEDate]
				[EventType] = 
					CASE
						WHEN PDCC.[eeEventsID] IN (1, 34) THEN 'H'
						ELSE 'N'
					END,                                                    -- [EventType]
				NULL,                                                     -- [HireDate]
				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
				PDCC.[EventDate],													-- [EventDate],
				CAST(CL.[EmployerKey] AS int),												-- [eeClassID],
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                            -- [ErrorFlag]
				'CO'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NOT NULL
																	AND	PDCC.[eeEventsID] 			IN 	(11, 16)	-- 11 == Divorce
																													-- 16 == Dependent no longer eligible
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND PC.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	ISNULL(PC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
																	AND	EL.[EmployerKey]			IN	('7', '8', '9', '10', '11', '12', '14')
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND	CAST(PDCC.[CoverageEndDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime) 
																	AND	CP.[COBRA_Flag] 			=	1	-- 1 	== Medical UHC
																											-- 2 	== Dental
																											-- 3 	== Vision
																											-- 19 	== HealthCare FSA
																											-- 29 	== EAP
																	AND	CAST(PDCC.[EventDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime)
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN camClasses						AS CL	ON	CL.[EmployersID]			= 	P.[EmployersID]
																	AND	CL.[eeClassID]				= 	P.[eeClassID]
				INNER JOIN Dependents50						AS D	ON 	D.[mapJobsID] 				= 	PDCC.[mapJobsID]
																	AND	D.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	D.[DependentsID]			=	PDCC.[DependentsID]
																	AND	D.[DependentsID] NOT IN
																			(
																				SELECT	[DependentsID]
																				FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[DependentsID] IS NOT NULL
																			)
		WHERE	P.[mapJobsID] = @intJobsID
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutFBOHolmanC07CeridianCOBRAParticipant --
		New Hires
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRAParticipant(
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
		[DependentsID],
		[RecordSource],
		[AcctNum],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Gender],
		[SSN],
		[DOB],
		[ESSN],
		[Relt],
		[Marital],
		[CountryCode],
		[QECode],
		[QEDate],
		[EventType],
		[HireDate],
		[EventDate],
		[eeClassID],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,    -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				Null,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				Null,                                                 -- [DependentsID]
				'P',                                                 -- [RecordSource]
				EL.[EmployerKey],                                                      -- [AcctNum]
				P.[LastName],                                                        -- [LName]
				P.[FirstName],                                                        -- [FName]
				P.[MiddleName],                                                           -- [MI]
				P.[Address],                                                      -- [Street1]
				P.[Address2],                                                      -- [Street2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[HomePhone],                                                        -- [Phone]
				P.[eeGenderID],                                                       -- [Gender]
				P.[SSN],                                                          -- [SSN]
				P.[DateOfBirth],                                                          -- [DOB]
				P.[SSN],                                                         -- [ESSN]
				'-1',                                                         -- [Relt]
				P.[eeMaritalStatusID],                                                      -- [Marital]
				P.[Country],                                                  -- [CountryCode]
				PC.[eeEventID],                                                       -- [QECode]
				PC.[EventDate],                                        			-- [QEDate]
				[EventType] = 
					CASE
						WHEN PC.[eeEventID] IN (1, 34) THEN 'H'
						ELSE 'N'
					END,                                                    -- [EventType]
				P.[HireDate],                                                     -- [HireDate]
				PC.[EventDate],													-- [EventDate],
				CAST(CL.[EmployerKey] AS int),												-- [eeClassID],
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'NH'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PC.[ProductsID]
																	AND PC.[OptionsID] 				= 	PC.[OptionsID]
																	AND	PC.[eeEventID] 				IN 	(1, 34)										-- 1	== New Hire
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
																	AND	EL.[EmployerKey]			IN	('7', '8', '9', '10', '11', '12', '14')
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PC.[ProductsID]
																	AND	CP.[COBRA_Flag] 			= 	1 											-- 1	==	COBRA products
																	AND	(
																			PC.[CoverageEndDate] IS NULL OR
																			CAST(PC.[CoverageEndDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime) 
																		)
																	AND	CAST(PC.[EventDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime)
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN camClasses						AS CL	ON	CL.[EmployersID] 			= 	P.[EmployersID]
																	AND	CL.[EmployersID]			= 	P.[EmployersID]
																	AND	CL.[eeClassID]				= 	P.[eeClassID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[MapperID] NOT IN
				(
					SELECT	[PersonsMapperID]
					FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
					WHERE	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS NULL
				)
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update data for Medical UHC - COBRA
************************************************************/
-- Employee
UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],                                            -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[TableRecordIDMedicalUHC] = PDCC.[TableRecordID],                       -- [TableRecordIDMedicalUHC]
		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 	= DOP.[mapJobsID]
															AND	PDCC.[PersonsID] 	= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 		= DOP.[mapJobsID]
															AND	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[EmployersID] 	= PDCC.[EmployersID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 	= PDCC.[EmployersID]
															AND	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 	= PDCC.[EmployersID]
															AND	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '1'													-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


-- Dependent NON Death
UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],                                            -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[TableRecordIDMedicalUHC] = PDCC.[TableRecordID],                       -- [TableRecordIDMedicalUHC]
		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
															AND PDCC.[DependentsID] = DOP.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '1'													-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


-- Dependent Death
UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],                                            -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[TableRecordIDMedicalUHC] = PDCC.[TableRecordID],                       -- [TableRecordIDMedicalUHC]
		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 		= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 			= DOP.[PersonsID]
															AND	PC.[PersonsID] 			= PDCC.[PersonsID]
															AND PC.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 		= PDCC.[ProductsID]
															AND CO.[OptionsID] 			= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 		= DOP.[DependentsID]
															AND DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
															AND	DC.[eeEventID] 			= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 			= PDCC.[EventDate]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[AdditionalInformation] = '37'										-- 37	==	Death
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '1'													-- 1 	== 	Medical UHC
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Dental - COBRA
************************************************************/
UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         -- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         -- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              -- [DentFamStat]
		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         -- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         -- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              -- [DentFamStat]
		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
															AND PDCC.[DependentsID] = DOP.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															-- AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


-- Dependent Death
UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         -- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         -- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              -- [DentFamStat]
		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 		= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 			= DOP.[PersonsID]
															AND	PC.[PersonsID] 			= PDCC.[PersonsID]
															AND PC.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 		= PDCC.[ProductsID]
															AND CO.[OptionsID] 			= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 		= DOP.[DependentsID]
															AND DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
															AND	DC.[eeEventID] 			= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 			= PDCC.[EventDate]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[AdditionalInformation] = '37'										-- 37	==	Death
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '2'													-- 2 	== 	Dental
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Vision - COBRA
************************************************************/
-- Employee
UPDATE	DOP
SET		[VisCar] = CO.[EmployerKey],                                            -- [VisCar]
		[VisOpt] = CO.[EmployerKey],                                            -- [VisOpt]
		[VisFamStat] = PC.[eeCoverageLevelsID],                                 -- [VisFamStat]
		[TableRecordIDMedicalUHC] = PDCC.[TableRecordID],                       -- [TableRecordIDMedicalUHC]
		[ProductBAFFCode4] = CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] = CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] = PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] = PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 	= DOP.[mapJobsID]
															AND	PDCC.[PersonsID] 	= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 		= DOP.[mapJobsID]
															AND	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[EmployersID] 	= PDCC.[EmployersID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 	= PDCC.[EmployersID]
															AND	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 	= PDCC.[EmployersID]
															AND	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '3'													-- 3 	== Vision
AND		CO.[OptOutFlag] = 0


-- Dependent NON Death
UPDATE	DOP
SET		[VisCar] = CO.[EmployerKey],                                            -- [VisCar]
		[VisOpt] = CO.[EmployerKey],                                            -- [VisOpt]
		[VisFamStat] = PC.[eeCoverageLevelsID],                                 -- [VisFamStat]
		[TableRecordIDMedicalUHC] = PDCC.[TableRecordID],                       -- [TableRecordIDMedicalUHC]
		[ProductBAFFCode4] = CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] = CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] = PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] = PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 	= DOP.[mapJobsID]
															AND	PDCC.[PersonsID] 	= DOP.[PersonsID]
															AND PDCC.[DependentsID] = DOP.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 		= DOP.[mapJobsID]
															AND	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[EmployersID] 	= PDCC.[EmployersID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 	= PDCC.[EmployersID]
															AND	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 	= PDCC.[EmployersID]
															AND	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '3'													-- 3 	== Vision
AND		CO.[OptOutFlag] = 0


-- Dependent Death
UPDATE	DOP
SET		[VisCar] = CO.[EmployerKey],                                            -- [VisCar]
		[VisOpt] = CO.[EmployerKey],                                            -- [VisOpt]
		[VisFamStat] = PC.[eeCoverageLevelsID],                                 -- [VisFamStat]
		[TableRecordIDMedicalUHC] = PDCC.[TableRecordID],                       -- [TableRecordIDMedicalUHC]
		[ProductBAFFCode4] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode4] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode4] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID4] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID4] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate4] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 		= DOP.[mapJobsID]
															AND	PDCC.[PersonsID] 		= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 			= DOP.[mapJobsID]
															AND	PC.[PersonsID] 			= DOP.[PersonsID]
															AND	PC.[PersonsID] 			= PDCC.[PersonsID]
															AND PC.[EmployersID] 		= PDCC.[EmployersID]
															AND	PC.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 		= PDCC.[EmployersID]
															AND	CP.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 		= PDCC.[EmployersID]
															AND	CO.[ProductsID] 		= PDCC.[ProductsID]
															AND CO.[OptionsID] 			= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[mapJobsID] 			= DOP.[mapJobsID]
															AND	DC.[DependentsID] 		= DOP.[DependentsID]
															AND DC.[EmployersID] 		= PC.[EmployersID]
															AND	DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[AdditionalInformation] = '37'										-- 37	==	Death
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '3'													-- 3 	== 	Vision
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for FSA - COBRA
************************************************************/
UPDATE	DOP
SET		[FSAAmount] = PC.[MonthlyCostPre],                       					-- [FSAAmount]
		[TableRecordIDFSA] = PDCC.[TableRecordID],                       		-- [TableRecordIDFSA]
		[ProductBAFFCode19] = CP.[EmployerKey],                                 -- [ProductBAFFCode19]
		[OptionBAFFCode19] = CO.[EmployerKey],                                  -- [OptionBAFFCode19]
		[CoverageLevelBAFFCode19] = PC.[eeCoverageLevelsID],                    -- [CoverageLevelBAFFCode19]
		[CampusProductsID19] = PC.[ProductsID],                                 -- [CampusProductsID19]
		[CampusOptionsID19] = PC.[OptionsID],                                   -- [CampusOptionsID19]
		[CampuseeCoverageLevelsID19] = PC.[eeCoverageLevelsID],                 -- [CoverageLevelBAFFCode19]
		[CoverageEndDate19] = PDCC.[CoverageEndDate]                            -- [CoverageEndDate19]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 	= DOP.[mapJobsID]
															AND	PDCC.[PersonsID] 	= DOP.[PersonsID]
															AND PDCC.[DependentsID] = DOP.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 		= DOP.[mapJobsID]
															AND	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[EmployersID] 	= PDCC.[EmployersID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 	= PDCC.[EmployersID]
															AND	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 	= PDCC.[EmployersID]
															AND	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '19'													-- 19 	== FSA
AND		CO.[OptOutFlag] = 0


UPDATE	DOP
SET		[FSAAmount] = PC.[MonthlyCostPre],                       					-- [FSAAmount]
		[TableRecordIDFSA] = PDCC.[TableRecordID],                       		-- [TableRecordIDFSA]
		[ProductBAFFCode19] = CP.[EmployerKey],                                 -- [ProductBAFFCode19]
		[OptionBAFFCode19] = CO.[EmployerKey],                                  -- [OptionBAFFCode19]
		[CoverageLevelBAFFCode19] = PC.[eeCoverageLevelsID],                    -- [CoverageLevelBAFFCode19]
		[CampusProductsID19] = PC.[ProductsID],                                 -- [CampusProductsID19]
		[CampusOptionsID19] = PC.[OptionsID],                                   -- [CampusOptionsID19]
		[CampuseeCoverageLevelsID19] = PC.[eeCoverageLevelsID],                 -- [CoverageLevelBAFFCode19]
		[CoverageEndDate19] = PDCC.[CoverageEndDate]                            -- [CoverageEndDate19]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 	= DOP.[mapJobsID]
															AND	PDCC.[PersonsID] 	= DOP.[PersonsID]
															AND PDCC.[DependentsID] = DOP.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 		= DOP.[mapJobsID]
															AND	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[EmployersID] 	= PDCC.[EmployersID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 	= PDCC.[EmployersID]
															AND	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 	= PDCC.[EmployersID]
															AND	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '19'													-- 19	== FSA
AND		CO.[OptOutFlag] = 0


-- Dependent Death
UPDATE	DOP
SET		[FSAAmount] = PC.[MonthlyCostPre],                       					-- [FSAAmount]
		[TableRecordIDFSA] = PDCC.[TableRecordID],                       		-- [TableRecordIDFSA]
		[ProductBAFFCode19] = CP.[EmployerKey],                                 -- [ProductBAFFCode19]
		[OptionBAFFCode19] = CO.[EmployerKey],                                  -- [OptionBAFFCode19]
		[CoverageLevelBAFFCode19] = PC.[eeCoverageLevelsID],                    -- [CoverageLevelBAFFCode19]
		[CampusProductsID19] = PC.[ProductsID],                                 -- [CampusProductsID19]
		[CampusOptionsID19] = PC.[OptionsID],                                   -- [CampusOptionsID19]
		[CampuseeCoverageLevelsID19] = PC.[eeCoverageLevelsID],                 -- [CoverageLevelBAFFCode19]
		[CoverageEndDate19] = PDCC.[CoverageEndDate]                            -- [CoverageEndDate19]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 		= DOP.[mapJobsID]
															AND	PDCC.[PersonsID] 		= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 			= DOP.[mapJobsID]
															AND	PC.[PersonsID] 			= DOP.[PersonsID]
															AND	PC.[PersonsID] 			= PDCC.[PersonsID]
															AND PC.[EmployersID] 		= PDCC.[EmployersID]
															AND	PC.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 		= PDCC.[EmployersID]
															AND	CP.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 		= PDCC.[EmployersID]
															AND	CO.[ProductsID] 		= PDCC.[ProductsID]
															AND CO.[OptionsID] 			= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[mapJobsID] 			= DOP.[mapJobsID]
															AND	DC.[DependentsID] 		= DOP.[DependentsID]
															AND DC.[EmployersID] 		= PC.[EmployersID]
															AND	DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[AdditionalInformation] = '37'										-- 37	==	Death
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '19'													-- 19 	== 	FSA
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Medical UHC - New Hires
************************************************************/
UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],                                            -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND PC.[ProductsID] 	= PC.[ProductsID]
															AND PC.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '1'													-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Dental - New Hires
************************************************************/
UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         	-- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         	-- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              	-- [DentFamStat]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND PC.[ProductsID] 	= PC.[ProductsID]
															AND PC.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Vision - New Hires
************************************************************/
UPDATE	DOP
SET		[VisCar] = CO.[EmployerKey],                                            -- [VisCar]
		[VisOpt] = CO.[EmployerKey],                                            -- [VisOpt]
		[VisFamStat] = PC.[eeCoverageLevelsID],                                 -- [VisFamStat]
		[ProductBAFFCode4] = CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] = CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] = PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] = PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] = PC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND PC.[ProductsID] 	= PC.[ProductsID]
															AND PC.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '3'													-- 3 	== Vision
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for FSA - New Hires
************************************************************/
UPDATE	DOP
SET		[FSAAmount] = PC.[MonthlyCostPre],                      				-- [FSAAmount]
		[ProductBAFFCode19] = CP.[EmployerKey],                                 -- [ProductBAFFCode19]
		[OptionBAFFCode19] = CO.[EmployerKey],                                  -- [OptionBAFFCode19]
		[CoverageLevelBAFFCode19] = PC.[eeCoverageLevelsID],                    -- [CoverageLevelBAFFCode19]
		[CampusProductsID19] = PC.[ProductsID],                                 -- [CampusProductsID19]
		[CampusOptionsID19] = PC.[OptionsID],                                   -- [CampusOptionsID19]
		[CampuseeCoverageLevelsID19] = PC.[eeCoverageLevelsID],                 -- [CoverageLevelBAFFCode19]
		[CoverageEndDate19] = PC.[CoverageEndDate]                            	-- [CoverageEndDate19]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND PC.[ProductsID] 	= PC.[ProductsID]
															AND PC.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '19'													-- 19 	== FSA
AND		CO.[OptOutFlag] = 0


--Purge the data for the load
DELETE
FROM	DataOutFBOHolmanC07CeridianCOBRADependent
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRADependent --
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		[DOB],
		[CountryCode],
		[AdditionalInformation],
		[EventDate],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                     -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                      -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                      -- [Zip]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                       -- [Gender]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[Country],                                                  -- [CountryCode]
				CAST(PDCC.[eeEventsID] AS varchar),                                  -- [AdditionalInformation]
				PDCC.[EventDate],													-- [EventDate],
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'CO'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND PDCC.[DependentsID] 		= 	D.[DependentsID]
																	AND	PDCC.[DependentsID] IS NOT NULL
																	AND	PDCC.[eeEventsID] 			!= 	15											-- 15   == Dependent Loss of Other Coverage
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0	-- Excluding Test Locations
																	AND	EL.[EmployerKey]			IN	('7', '8', '9', '10', '11', '12', '14')
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND	CAST(PDCC.[CoverageEndDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime) 
																	AND	CP.[COBRA_Flag] 			= 	1	-- 1 	== Medical UHC
																											-- 2 	== Dental
																											-- 3 	== Vision
																											-- 19 	== HealthCare FSA
																											-- 29 	== EAP
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= 	D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRADependent --
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		[DOB],
		[CountryCode],
		[AdditionalInformation],
		[EventDate],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                      -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                      -- [Zip]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                       -- [Gender]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[Country],                                                  -- [CountryCode]
				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
				PDCC.[EventDate],													-- [EventDate],
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'CO'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN
																			(
																				SELECT	[DependentsMapperID]
																				FROM	DataOutFBOHolmanC07CeridianCOBRADependent
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[DependentsMapperID] IS NOT NULL
																			)
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND PDCC.[DependentsID] 		= 	D.[DependentsID]
																	AND	PDCC.[eeEventsID] 			!= 	15											-- 15   == Dependent Loss of Other Coverage
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0	-- Excluding Test Locations
																	AND	EL.[EmployerKey]			IN	('7', '8', '9', '10', '11', '12', '14')
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND	CAST(PDCC.[CoverageEndDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime) 
																	AND	CP.[COBRA_Flag] 			= 	1	-- 1 	== Medical UHC
																											-- 2 	== Dental
																											-- 3 	== Vision
																											-- 19 	== HealthCare FSA
																											-- 29 	== EAP
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= 	D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND 	P.[TerminationDate] IS NULL
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRADependent --
		Where the Employee has Term'd
		There will only be a record in the table for the Employee - Not the Dep
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		[DOB],
		[CountryCode],
		[AdditionalInformation],
		[EventDate],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                           -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                      -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                      -- [Zip]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                       -- [Gender]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[Country],                                                  -- [CountryCode]
				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
				PDCC.[EventDate],													-- [EventDate],
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'COT'                                                           -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN
																			(
																				SELECT	[DependentsMapperID]
																				FROM	DataOutFBOHolmanC07CeridianCOBRADependent
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[DependentsMapperID] IS NOT NULL
																			)
																	AND	D.[DependentsID] NOT IN
																			(
																				SELECT	[DependentsID]
																				FROM	PersonDependentCobraCoverage45
																				WHERE	[PersonsID] = D.[PersonsID]
																				AND		[DependentsID] IS NOT NULL
																			)
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[eeEventsID] 			= 	36											-- 36	== Status To Termination
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 				= 	PDCC.[mapJobsID]
																	AND	PC.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0	-- Excluding Test Locations
																	AND	EL.[EmployerKey]			IN	('7', '8', '9', '10', '11', '12', '14')
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND	CAST(PDCC.[CoverageEndDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime) 
																	AND	CP.[COBRA_Flag] 			= 	1	-- 1 	== Medical UHC
																											-- 2 	== Dental
																											-- 3 	== Vision
																											-- 19 	== HealthCare FSA
																											-- 29 	== EAP
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			=	0
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	DC.[eeEventID] 				= 	PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																	AND	DC.[EventDate] 				= 	PDCC.[EventDate]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= 	D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND 	P.[TerminationDate] IS NOT NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRADependent --
		Where the Employee has died
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		[DOB],
		[CountryCode],
		[AdditionalInformation],
		[EventDate],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                               -- [Street2]
				D.[City],                                                      -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                      -- [Zip]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                       -- [Gender]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[Country],                                                  -- [CountryCode]
				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
				PDCC.[EventDate],													-- [EventDate],
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'COD'                                                           -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN
																			(
																				SELECT	[DependentsMapperID]
																				FROM	DataOutFBOHolmanC07CeridianCOBRADependent
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[DependentsMapperID] IS NOT NULL
																			)
																	AND	D.[DependentsID] NOT IN
																			(
																				SELECT	[DependentsID]
																				FROM	PersonDependentCobraCoverage45
																				WHERE	[PersonsID] = D.[PersonsID]
																				AND		[DependentsID] IS NOT NULL
																			)
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[mapJobsID] 			= 	@intJobsID
																	AND	PDCC.[eeEventsID] 			= 	37											-- 37	== Status To Death
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
																	AND	EL.[EmployerKey]			IN	('7', '8', '9', '10', '11', '12', '14')
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND	CAST(PDCC.[CoverageEndDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime) 
																	AND	CP.[COBRA_Flag] 			= 	1	-- 1 	== Medical UHC
																											-- 2 	== Dental
																											-- 3 	== Vision
																											-- 19 	== HealthCare FSA
																											-- 29 	== EAP
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND DC.[mapJobsID] 				= 	@intJobsID
																	AND	DC.[eeEventID] 				= 	PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																	AND	DC.[EventDate] 				= 	PDCC.[EventDate]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= 	D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRADependent --
		New Hires
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		[DOB],
		[CountryCode],
		[EventDate],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                      -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                      -- [Zip]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                       -- [Gender]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[Country],                                                  -- [CountryCode]
				DC.[EventDate],													-- [EventDate],
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'NH'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN
																			(
																				SELECT	[DependentsMapperID]
																				FROM	DataOutFBOHolmanC07CeridianCOBRADependent
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[DependentsMapperID] IS NOT NULL
																			)
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[eeEventID] 				IN 	(1, 34) 										-- 1	==	New Hires
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0	-- Excluding Test Locations
																	AND	EL.[EmployerKey]			IN	('7', '8', '9', '10', '11', '12', '14')
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PC.[ProductsID]
																	AND	(
																			PC.[CoverageEndDate] IS NULL OR
																			CAST(PC.[CoverageEndDate] AS datetime) >= CAST(CP.[ProductPlanStartDate] AS datetime) 
																		)
																	AND	CP.[COBRA_Flag] 			= 	1	-- 1 	== Medical UHC
																											-- 2 	== Dental
																											-- 3 	== Vision
																											-- 19 	== HealthCare FSA
																											-- 29 	== EAP
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND DC.[mapJobsID] 				= 	@intJobsID
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PC.[CoverageEndDate], '')
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= 	D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update data for Medical UHC - COBRA
************************************************************/
UPDATE	DOD
SET		[TableRecordIDMedicalUHC] = PDCC.[TableRecordID],                       -- [TableRecordIDMedicalUHC]
		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= DOD.[PersonsID]
															AND PDCC.[DependentsID] 		= D.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND PC.[ProductsID] 			= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
															AND CO.[OptionsID] 				= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '1'													-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = DC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PC.[ProductsID]
															AND CO.[OptionsID] 				= PC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] IN ('COD', 'COT')
AND		CP.[EmployerKey] = '1'													-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent 	AS DOD 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN Dependents50						AS D	ON	D.[MapperID]			= 	DOD.[DependentsMapperID]
		INNER JOIN DependentCoverage50				AS DC	ON	DC.[DependentsID]		= 	D.[DependentsID]
															AND	DC.[PersonsCoverageID]	=	PC.[PersonsCoverageID]

WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '1'											-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[MedCov] = 
			CASE
				WHEN 	
						/*
						(
							[CoverageEndDate1] IS NULL OR 
							CAST([CoverageEndDate1] AS datetime) >= CAST([EventDate] AS datetime)
						) 	AND
						*/
						(
							[OptionBAFFCode1] IS NOT NULL AND
							[OptionBAFFCode1] != '99'
						)
						THEN 'Y'
				ELSE 	'N'
			END                                            					-- [MedCov]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ProductBAFFCode1] IS NOT NULL


/************************************************************
		Update data for Dental - COBRA
************************************************************/
UPDATE	DOD
SET		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= DOD.[PersonsID]
															AND PDCC.[DependentsID] 		= D.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND PC.[ProductsID] 			= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
															AND CO.[OptionsID] 				= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate2] = DC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PC.[ProductsID]
															AND CO.[OptionsID] 				= PC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] IN ('COD', 'COT')
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN Dependents50						AS D	ON	D.[MapperID]			= 	DOD.[DependentsMapperID]
		INNER JOIN DependentCoverage50				AS DC	ON	DC.[DependentsID]		= 	D.[DependentsID]
															AND	DC.[PersonsCoverageID]	=	PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[DentCov] = 
			CASE
				WHEN 	/*
						(
							[CoverageEndDate2] IS NULL OR 
							CAST([CoverageEndDate2] AS datetime) >= CAST([EventDate] AS datetime)
						) 	AND
						*/
						(
							[OptionBAFFCode2] IS NOT NULL AND
							[OptionBAFFCode2] != '99'
						)
						THEN 'Y'
				ELSE 	'N'
			END                                            					-- [DentCov]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID


/************************************************************
		Update data for Vision - COBRA
************************************************************/
UPDATE	DOD
SET		[TableRecordIDMedicalAetna] = PDCC.[TableRecordID],                     -- [TableRecordIDMedicalAetna]
		[ProductBAFFCode4] 			= CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] 			= CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] 	= PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] 		= PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] 			= PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] 			= PDCC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= DOD.[PersonsID]
															AND PDCC.[DependentsID] 		= D.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND PC.[ProductsID] 			= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
															AND CO.[OptionsID] 				= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '3'													-- 3 	== Vision
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode4] 			= CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] 			= CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] 	= PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] 		= PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] 			= PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] 			= DC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PC.[ProductsID]
															AND CO.[OptionsID] 				= PC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] IN ('COD', 'COT')
AND		CP.[EmployerKey] = '3'													-- 3 	== Vision
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode4] 			= CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] 			= CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] 	= PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] 		= PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] 			= PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] 			= PC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent 	AS DOD 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN Dependents50						AS D	ON	D.[MapperID]			= 	DOD.[DependentsMapperID]
		INNER JOIN DependentCoverage50				AS DC	ON	DC.[DependentsID]		= 	D.[DependentsID]
															AND	DC.[PersonsCoverageID]	=	PC.[PersonsCoverageID]

WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '3'											-- 3 	== Vision
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[VisCov] = 
			CASE
				WHEN 	
						/*
						(
							[CoverageEndDate4] IS NULL OR 
							CAST([CoverageEndDate4] AS datetime) >= CAST([EventDate] AS datetime)
						) 	AND
						*/
						(
							[OptionBAFFCode4] IS NOT NULL AND
							[OptionBAFFCode4] != '99'
						)
						THEN 'Y'
				ELSE 	'N'
			END                                            					-- [VisCov]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ProductBAFFCode4] IS NOT NULL


/************************************************************
		Set BenTermDt for the rest
************************************************************/
UPDATE	DOP
SET		[BenTermDt] = [dbo].[mapMax3Date](
											[CoverageEndDate1],
											[CoverageEndDate2],
											[CoverageEndDate4]
											)
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[BenTermDt] IS NULL


/************************************************************
		Set FSAAmount for the rest
************************************************************/
UPDATE	DOP
SET		[FSAAmount] = '0.00'
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[FSAAmount] IS NULL


/************************************************************
		Set MedCov for the rest
************************************************************/
UPDATE	DOD
SET		[MedCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[MedCov] IS NULL


/************************************************************
		Set DentCov for the rest
************************************************************/
UPDATE	DOD
SET		[DentCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[DentCov] IS NULL


/************************************************************
		Set VisCov for the rest
************************************************************/
UPDATE	DOD
SET		[VisCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[VisCov] IS NULL


/************************************************************
		Set HrngCov for the rest
************************************************************/
UPDATE	DOD
SET		[HrngCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[HrngCov] IS NULL


/************************************************************
		Set PresCov for the rest
************************************************************/
UPDATE	DOD
SET		[PresCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[PresCov] IS NULL


/************************************************************
		Set OthCov for the rest
************************************************************/
UPDATE	DOD
SET		[OthCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[OthCov] IS NULL


/************************************************************
		DataOutFBOHolmanC07CeridianCOBRAParticipant
		Err Child(ren) of Death employee if Spouse is present
************************************************************/
UPDATE	DOC
SET		[ErrorFlag] = 2
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOS
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOC
			ON 	DOC.[mapJobsID]					=	DOS.[mapJobsID]
			AND	DOC.[PersonsMapperID]			=	DOS.[PersonsMapperID]
			AND	ISNULL(DOC.[AdditionalInformation], '') 	= 	ISNULL(DOS.[AdditionalInformation], '')
			AND	DOC.[Relt] = '1'					-- Child
WHERE	DOC.[mapJobsID] = @intJobsID
AND		DOC.[ErrorFlag] IS NULL
AND		ISNULL(DOC.[AdditionalInformation], '') = '37'			-- Death
AND		DOS.[Relt] = '2'							-- Spouse


/************************************************************
		DataOutFBOHolmanC07CeridianCOBRAParticipant
		Err Child(ren) of Divorce employee if Spouse is present
************************************************************/
UPDATE	DOC
SET		[ErrorFlag] = 3
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOS
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOC
			ON 	DOC.[mapJobsID]					=	DOS.[mapJobsID]
			AND	DOC.[PersonsMapperID]			=	DOS.[PersonsMapperID]
			AND	ISNULL(DOC.[AdditionalInformation], '') 	= 	ISNULL(DOS.[AdditionalInformation], '') 
			AND	DOC.[Relt] = '1'					-- Child
WHERE	DOC.[mapJobsID] = @intJobsID
-- AND		DOC.[ErrorFlag] IS NULL
AND		(
			DOC.[AdditionalInformation] IS NULL OR 
			ISNULL(DOC.[AdditionalInformation], '') = '11'			-- Divorce
		)
AND		DOS.[Relt] = '2'							-- Spouse


/************************************************************
		DataOutFBOHolmanC07CeridianCOBRADependent
		Err Spouse of Death employee if Spouse is already
		on DataOutFBOHolmanC07CeridianCOBRAParticipant
************************************************************/
UPDATE	DOD
SET		[ErrorFlag] = 4
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRADependent AS DOD
			ON 	DOD.[mapJobsID]					=	DOP.[mapJobsID]
			AND	DOD.[MapperID]					=	DOP.[MapperID]
			AND	ISNULL(DOD.[AdditionalInformation], '') 	= 	ISNULL(DOP.[AdditionalInformation], '')
			AND	DOD.[Relt] = '2'					-- Spouse
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ErrorFlag] IS NULL
AND		ISNULL(DOD.[AdditionalInformation], '') = '37'			-- Death
AND		DOP.[Relt] = '2'							-- Spouse


/************************************************************
		DataOutFBOHolmanC07CeridianCOBRADependent
		Err Spouse of Divorce employee if Spouse is already
		on DataOutFBOHolmanC07CeridianCOBRAParticipant
************************************************************/
UPDATE	DOD
SET		[ErrorFlag] = 5
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRADependent AS DOD
			ON 	DOD.[mapJobsID]					=	DOP.[mapJobsID]
			AND	DOD.[MapperID]					=	DOP.[MapperID]
			AND	ISNULL(DOD.[AdditionalInformation], '') 	= 	ISNULL(DOP.[AdditionalInformation], '')
			AND	DOD.[Relt] = '2'					-- Spouse
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ErrorFlag] IS NULL
AND		ISNULL(DOD.[AdditionalInformation], '') = '11'			-- Divorce
AND		DOP.[Relt] = '2'							-- Spouse


/************************************************************
		DataOutFBOHolmanC07CeridianCOBRADependent
		eeEventsID 16 == Dependent no longer eligible
************************************************************/
UPDATE	DOD
SET		[ErrorFlag] = 6
FROM	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ErrorFlag] IS NULL
AND		ISNULL(DOD.[AdditionalInformation], '') = '16'


/*******************************************************************************
	njohnson 7/28/2004
********************************************************************************/
-- For Dep records sent in COBRA feed as Participant records, 
-- set the SSN to the employee's SSN if the Dep SSN is not known.
UPDATE 	DOP
SET		SSN = DOP.ESSN
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant DOP
WHERE 	DOP.SSN IS NULL


-- For Dep records sent in COBRA feed as Participant records, 
-- send the employee's address as the Dep address if it 
-- is not known.
UPDATE	DOP
SET		Street1	= P.Address,
		Street2	= P.Address2,
		City 	= P.City,
		State 	= P.State,
		Zip 	= P.Zip
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant DOP
		JOIN Persons50 P
			ON 	DOP.PersonsMapperID = P.MapperID
			AND DOP.mapJobsID = P.mapJobsID
		JOIN Dependents50 D 
			ON 	P.PersonsID = D.PersonsID
			AND P.mapJobsID = D.mapJobsID
WHERE	DOP.Street1 IS NULL


/**** UPDATE MedFamStat & DentFamStat & VisFamStat ****/
-- Set eeEventsID (stored under AdditionalInformation) to '1' for New Hires.
UPDATE 	DOP
SET		AdditionalInformation = '1'
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant DOP
WHERE 	DOP.mapJobsID = @intJobsID
AND		DOP.AdditionalInformation IS NULL
AND		DOP.EventType = 'H'

-- Update MedFamStat
UPDATE 	DOP
SET 	[MedFamStat] = 
			CASE
				-- New Hire, New Hire by Admin, Termination.
				WHEN DOP.[AdditionalInformation] IN ('1', '34', '36') THEN
					CASE
						WHEN DOP.[MedFamStat] = '1' 											THEN '1'
						WHEN DOP.[MedFamStat] = '4' AND DOD.[Relt] IN ('2', '8', 'SPO', 'DEP')   	THEN '9' 
      					WHEN DOP.[MedFamStat] = '4' AND DOD.[Relt] IN ('1', 'SON', 'DAU')    		THEN '14'
						WHEN DOP.[MedFamStat] = '25' 											THEN '3'
						ELSE DOP.[MedFamStat] 
					END
			END
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
 		LEFT JOIN DataOutFBOHolmanC07CeridianCOBRADependent DOD 	ON   DOP.[mapJobsID] = DOD.[mapJobsID] 
        												           	AND  DOP.[PersonsID] = DOD.[PersonsID] 
WHERE 	DOP.[mapJobsID] = @intJobsID
AND 	DOP.[ProductBAFFCode1] = '1'
AND		DOP.[MedFamStat] IS NOT NULL


-- Update MedFamStat
UPDATE 	DOP
SET 	[MedFamStat] = 
			CASE
				-- Divorce or Dependent loses eligibility. !!!!! What about Death ('37'?
				WHEN DOP.AdditionalInformation IN ('11', '16', '37') THEN
					CASE 	
						WHEN DOP.[PersonsID] IN 
							(
								-- list of persons with 2 or more dependents being sent to COBRA.
								SELECT	[PersonsID]
								FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
								WHERE	[mapJobsID] = @intJobsID
								AND		[ProductBAFFCode1] = '1'
								AND		[ErrorFlag]	IS NULL
								GROUP BY 
										[PersonsID]
								HAVING	
										COUNT([PersonsID]) >= 2
							) 
						THEN	'3'
						ELSE	'1'
					END
				-- Class change to part-time.
				WHEN DOP.[AdditionalInformation] IN ('22', '67') THEN '1'
				ELSE DOP.[MedFamStat]
			END
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE 	DOP.[mapJobsID] = @intJobsID
AND 	DOP.[ProductBAFFCode1] = '1'
AND		DOP.[MedFamStat] IS NOT NULL


-- Update DentFamStat
UPDATE 	DOP
SET 	[DentFamStat] = 
			CASE
				-- New Hire, New Hire by Admin, Termination.
				WHEN DOP.AdditionalInformation IN ('1', '34', '36') THEN
					CASE 	
						WHEN DOP.[DentFamStat] = '1' 												THEN '1'
						WHEN DOP.[DentFamStat] = '4' AND DOD.[Relt] IN ('2', '8', 'SPO', 'DEP')   	THEN '9' 
      					WHEN DOP.[DentFamStat] = '4' AND DOD.[Relt] IN ('1', 'SON', 'DAU')    		THEN '14'
						WHEN DOP.[DentFamStat] = '25' 												THEN '3'
						ELSE DOP.[DentFamStat]
					END	
			END
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
 		LEFT JOIN DataOutFBOHolmanC07CeridianCOBRADependent DOD 	ON   DOP.[mapJobsID] = DOD.[mapJobsID] 
        												           	AND  DOP.[PersonsID] = DOD.[PersonsID] 
WHERE 	DOP.mapJobsID = @intJobsID
AND 	DOP.ProductBAFFCode2 = '2'
AND		DOP.DentFamStat IS NOT NULL


-- Update DentFamStat
UPDATE 	DOP
SET 	[DentFamStat] = 
			CASE
				-- Divorce, Dependent loses eligibility, or Death of employee.
				WHEN DOP.AdditionalInformation IN ('11', '16', '37') THEN
					CASE 	
						WHEN DOP.[PersonsID] IN 
							(
								-- list of persons with 2 dependents being sent to COBRA.
								SELECT	
										DISTINCT 
										PersonsID
								FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
								WHERE	[mapJobsID] = @intJobsID
								AND		[ProductBAFFCode2] = '2'
								AND		[ErrorFlag]	IS NULL
								GROUP BY 
										PersonsID
								HAVING	
										COUNT(PersonsID) >= 2
							) 
							THEN '3'
						ELSE '1'
					END
				-- Class change to part-time.
				WHEN DOP.AdditionalInformation IN ('22', '67') THEN '1'
				ELSE DOP.[DentFamStat]
			END
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE 	DOP.mapJobsID = @intJobsID
AND 	DOP.ProductBAFFCode2 = '2'
AND		DOP.DentFamStat IS NOT NULL


-- Update VisFamStat
UPDATE 	DOP
SET 	[VisFamStat] = 
			CASE
				-- New Hire, New Hire by Admin, Termination.
				WHEN DOP.AdditionalInformation IN ('1', '34', '36') THEN
					CASE 
						WHEN DOP.[VisFamStat] = '1' 												THEN '1'
						WHEN DOP.[VisFamStat] = '4' AND DOD.[Relt] IN ('2', '8', 'SPO', 'DEP')   	THEN '9' 
      					WHEN DOP.[VisFamStat] = '4' AND DOD.[Relt] IN ('1', 'SON', 'DAU')    		THEN '14'
						WHEN DOP.[VisFamStat] = '25' 												THEN '3' 
						ELSE DOP.[VisFamStat]
					END
			END
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant DOP
 		LEFT JOIN DataOutFBOHolmanC07CeridianCOBRADependent DOD 	ON   DOP.[mapJobsID] = DOD.[mapJobsID] 
        												           	AND  DOP.[PersonsID] = DOD.[PersonsID] 
WHERE 	DOP.mapJobsID = @intJobsID
AND 	DOP.ProductBAFFCode4 = '3'
AND		DOP.VisFamStat IS NOT NULL


-- Update VisFamStat
UPDATE 	DOP
SET 	[VisFamStat] = 
			CASE
				-- Divorce, Dependent loses eligibility, or Death of employee.
				WHEN DOP.AdditionalInformation IN ('11', '16', '37') THEN
					CASE 	
						WHEN DOP.[PersonsID] IN 
							(
								-- list of persons with 2 dependents being sent to COBRA.
								SELECT	
										DISTINCT 
										PersonsID
								FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
								WHERE	[mapJobsID] = @intJobsID
								AND		[ProductBAFFCode2] = '3'
								AND		[ErrorFlag]	IS NULL
								GROUP BY 
										PersonsID
								HAVING	
										COUNT(PersonsID) >= 2
							) 
							THEN '3'
						ELSE '1'
					END
				-- Class change to part-time.
				WHEN DOP.AdditionalInformation IN ('22', '67') THEN '1'
				ELSE DOP.[VisFamStat]
			END
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant DOP
WHERE 	DOP.mapJobsID = @intJobsID
AND 	DOP.ProductBAFFCode4 = '3'
AND		DOP.VisFamStat IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem deleting DataOutFBOHolmanC07CeridianCOBRAParticipant.'
			WHEN 2 	THEN 'Error There was a Problem inserting Employee to DataOutFBOHolmanC07CeridianCOBRAParticipant.'
			WHEN 3 	THEN 'Error There was a Problem inserting Dependent to DataOutFBOHolmanC07CeridianCOBRAParticipant.'
			WHEN 4 	THEN 'Error There was a Problem deleting DataOutFBOHolmanC07CeridianCOBRADependent.'
			WHEN 5 	THEN 'Error There was a Problem inserting Dependent to DataOutFBOHolmanC07CeridianCOBRADependent.'
			WHEN 6 	THEN 'Error There was a Problem inserting Dependent to DataOutFBOHolmanC07CeridianCOBRADependent termed.'
			WHEN 7 	THEN 'Error There was a Problem inserting Termed Dental, Aetna, or FSA record to DataOutFBOHolmanC07CeridianCOBRAParticipant.'
			WHEN 8 	THEN 'Error There was a Problem setting data for termed UHC record.'
			WHEN 9 	THEN 'Error There was a Problem setting BenTermDt for non termed UHC record.'
			WHEN 10	THEN 'Error There was a Problem setting BenTermDt for the rest.'
			WHEN 11	THEN 'User-defined procedure exit.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 

go
dba.stagetodbo
go
