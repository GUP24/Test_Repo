create procedure stage.sp_DATAOUT_Sapient_C08_GroupDynamics_COBRA 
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

Authors	:	Thuy Bui			08/30/2004

History:	Thuy Bui			11/19/2004	Created

		Richard W Collins		11/23/2004	Modified
		Qualifying_Event_Date should be the CoverageEndDate and not the EventDate per TD #2282
		
		Richard W Collins		04/06/2005	Modified
		Corrected a bug in the TableRecordID for Dental and FSA.  TD#3733

Notes:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL 		varchar(1000)


/*
	DECLARE @intEmployersID 	as int
	DECLARE	@intJobsID 			as int
	DECLARE	@intFileLoadLogID	as int
	
	SET @intEmployersID 		= 26
	SET @intJobsID 				= 524
	SET @intFileLoadLogID 		= -1
*/

SET NOCOUNT ON


--Purge the data for the load
DELETE
FROM	DataOutSapientC08GroupDynamicsCOBRA
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutSapientC08GroupDynamicsCOBRA --
		
		Add all PERSONS into the Participant table who has a record in the Cobra Table
************************************************************/
INSERT	INTO DataOutSapientC08GroupDynamicsCOBRA(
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
		[SSN],
		[Last_Name],
		[First_Name],
		[Middle_Initial],
		[Date_of_Birth],
		[Street_Address_1],
		[Street_Address_2],
		[City],
		[State],
		[Zip],
		[Date_of_Hire],
		[Product],
		[Option],
		[Coverage_Tier],
		[Product_Begin_Date],
		[Product_End_Date],
		[Qualifying_Event],
		[Qualifying_Event_Date],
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
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[SSN],                                                          -- [SSN]
				P.[LastName],                                                    -- [Last_Name]
				P.[FirstName],                                                   -- [First_Name]
				P.[MiddleName],                                               -- [Middle_Initial]
				P.[DateOfBirth],                                                -- [Date_of_Birth]
				P.[Address],                                             -- [Street_Address_1]
				P.[Address2],                                             -- [Street_Address_2]
				P.[City],                                      -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[HireDate],                                                 -- [Date_of_Hire]
				PROD.[EmployerKey],                                                      -- [Product]
				OPT.[EmployerKey],                                                       -- [Option]
				PDCC.[eeCoverageLevelsID],                                                -- [Coverage_Tier]
				PERCOV.[CoverageBeginDate],                                           -- [Product_Begin_Date]
				PDCC.[CoverageEndDate],                                             -- [Product_End_Date]
				PDCC.[eeEventsID],                                             -- [Qualifying_Event]
				PDCC.[CoverageEndDate],                                        -- [Qualifying_Event_Date]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PDCC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				PERCOV.[ProductsID],                                             -- [CampusProductsID]
				PERCOV.[OptionsID],                                              -- [CampusOptionsID]
				PDCC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PERCOV.[EmployersID]		=	P.[EmployersID]
																	AND PERCOV.[PersonsID]			= 	P.[PersonsID]
																	AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		WHERE 	P.[mapJobsID] 				= 	@intJobsID
		AND		EL.[LocationFlag] 			= 	0									-- 	Non Test Location
		AND		PROD.[EmployerKey] 			IN 	('1', '2', '19')					--	1 == Medical, 2 == Dental, 19 == FSA
		AND		OPT.[OptOutFlag] 			= 	0
		AND		PDCC.[DependentsID] 		IS 	NULL								--	Employee
		AND		PERCOV.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new DEPENDENT Data for DataOutSapientC08GroupDynamicsCOBRA 
		
		Add all DEPENDENT into the Dependent table who has a record in the Cobra Table 
************************************************************/
INSERT	INTO DataOutSapientC08GroupDynamicsCOBRA(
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
		[SSN],
		[Last_Name],
		[First_Name],
		[Middle_Initial],
		[Date_of_Birth],
		[Street_Address_1],
		[Street_Address_2],
		[City],
		[State],
		[Zip],
		[Date_of_Hire],
		[Product],
		[Option],
		[Coverage_Tier],
		[Product_Begin_Date],
		[Product_End_Date],
		[Qualifying_Event],
		[Qualifying_Event_Date],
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
		SELECT 	DISTINCT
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
				P.[SSN],                                                          -- [SSN]
				D.[LastName],                                                    -- [Last_Name]
				D.[FirstName],                                                   -- [First_Name]
				D.[MiddleName],                                               -- [Middle_Initial]
				D.[DateOfBirth],                                                -- [Date_of_Birth]
				[Street_Address_1] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN P.[Address]
						WHEN 0 THEN D.[Address]
					END,															-- [Street_Address_1]
				[Street_Address_2] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN P.[Address2]
						WHEN 0 THEN D.[Address2]
					END,															-- [Street_Address_2]
				[City] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN P.[City]
						WHEN 0 THEN D.[City]
					END,															-- [City]
				[State] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN P.[State]
						WHEN 0 THEN D.[State]
					END,															-- [State]
				[Zip] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN P.[Zip]
						WHEN 0 THEN D.[Zip]
					END,															-- [Zip]
				NULL,                                                 -- [Date_of_Hire]
				PROD.[EmployerKey],                                                      -- [Product]
				OPT.[EmployerKey],                                                       -- [Option]
				PDCC.[eeCoverageLevelsID],                                                -- [Coverage_Tier]
				DC.[CoverageBeginDate],                                           -- [Product_Begin_Date]
				PDCC.[CoverageEndDate],                                             -- [Product_End_Date]
				PDCC.[eeEventsID],                                             -- [Qualifying_Event]
				PDCC.[CoverageEndDate],                                        -- [Qualifying_Event_Date]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PDCC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				NULL,     -- [AdditionalInformation]
				PERCOV.[ProductsID],                                             -- [CampusProductsID]
				PERCOV.[OptionsID],                                              -- [CampusOptionsID]
				PDCC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PERCOV.[EmployersID]		=	P.[EmployersID]
																	AND PERCOV.[PersonsID]			= 	P.[PersonsID]
																	AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID]				= 	P.[PersonsID]
				INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID]			=	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
																	AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
																	AND	DC.[eeEventID]				= 	PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																	AND	DC.[EventDate] 				= 	PDCC.[EventDate]
		WHERE 	P.[mapJobsID] 			= 	@intJobsID
		AND		EL.[LocationFlag] 		= 	0									-- 	Non Test Location
		AND		PROD.[EmployerKey] 		IN 	('1', '2', '19')					--	1 == Medical, 2 == Dental, 19 == FSA
		AND		OPT.[OptOutFlag] 		= 	0
		AND		PDCC.[DependentsID] 	IS 	NOT NULL							--	Dependent
		AND		DC.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new DEPENDENT Data for DataOutSapientC08GroupDynamicsCOBRA 
		
		Add all DEPENDENT of Terminated & Death employee (eeEventsID = 36, 37)
************************************************************/
INSERT	INTO DataOutSapientC08GroupDynamicsCOBRA(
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
		[SSN],
		[Last_Name],
		[First_Name],
		[Middle_Initial],
		[Date_of_Birth],
		[Street_Address_1],
		[Street_Address_2],
		[City],
		[State],
		[Zip],
		[Date_of_Hire],
		[Product],
		[Option],
		[Coverage_Tier],
		[Product_Begin_Date],
		[Product_End_Date],
		[Qualifying_Event],
		[Qualifying_Event_Date],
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
		SELECT 	DISTINCT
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
				P.[SSN],                                                          -- [SSN]
				D.[LastName],                                                    -- [Last_Name]
				D.[FirstName],                                                   -- [First_Name]
				D.[MiddleName],                                               -- [Middle_Initial]
				D.[DateOfBirth],                                                -- [Date_of_Birth]
				[Street_Address_1] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN P.[Address]
						WHEN 0 THEN D.[Address]
					END,															-- [Street_Address_1]
				[Street_Address_2] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN P.[Address2]
						WHEN 0 THEN D.[Address2]
					END,															-- [Street_Address_2]
				[City] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN P.[City]
						WHEN 0 THEN D.[City]
					END,															-- [City]
				[State] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN P.[State]
						WHEN 0 THEN D.[State]
					END,															-- [State]
				[Zip] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN P.[Zip]
						WHEN 0 THEN D.[Zip]
					END,															-- [Zip]
				NULL,                                                 -- [Date_of_Hire]
				PROD.[EmployerKey],                                                      -- [Product]
				OPT.[EmployerKey],                                                       -- [Option]
				PDCC.[eeCoverageLevelsID],                                                -- [Coverage_Tier]
				DC.[CoverageBeginDate],                                           -- [Product_Begin_Date]
				PDCC.[CoverageEndDate],                                             -- [Product_End_Date]
				PDCC.[eeEventsID],                                             -- [Qualifying_Event]
				PDCC.[CoverageEndDate],                                        -- [Qualifying_Event_Date]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PDCC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				PERCOV.[ProductsID],                                             -- [CampusProductsID]
				PERCOV.[OptionsID],                                              -- [CampusOptionsID]
				PDCC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                 -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PERCOV.[EmployersID]		=	P.[EmployersID]
																	AND PERCOV.[PersonsID]			= 	P.[PersonsID]
																	AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID]				= 	P.[PersonsID]
				INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID]			=	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
																	AND	DC.[eeEventID]				= 	PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																	AND	DC.[EventDate] 				= 	PDCC.[EventDate]
		WHERE 	P.[mapJobsID] 			= 	@intJobsID
		AND		EL.[LocationFlag] 		= 	0									-- 	Non Test Location
		AND		PROD.[EmployerKey] 		IN 	('1', '2', '19')					--	1 == Medical, 2 == Dental, 19 == FSA
		AND		OPT.[OptOutFlag] 		= 	0
		AND		PDCC.[DependentsID] 	IS 	NULL								--	Dependent
		AND		PDCC.[eeEventsID] 		IN 	(36, 37)							-- 	36	== Status to Termination
																				-- 	37	== Status to Death
		AND		DC.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
		AND		D.[MapperID] NOT IN 
				(
					SELECT	DISTINCT [DependentsMapperID]
					FROM   	DataOutSapientC08GroupDynamicsCOBRA
					WHERE  	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS NOT NULL
				)
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutSapientC08GroupDynamicsCOBRA --
		Where dependents exist in the DataOutSapientC08GroupDynamicsCOBRA table without a subscriber
		
************************************************************/
INSERT	INTO DataOutSapientC08GroupDynamicsCOBRA(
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
		[SSN],
		[Last_Name],
		[First_Name],
		[Middle_Initial],
		[Date_of_Birth],
		[Street_Address_1],
		[Street_Address_2],
		[City],
		[State],
		[Zip],
		[Date_of_Hire],
		[Product],
		[Option],
		[Coverage_Tier],
		[Product_Begin_Date],
		[Product_End_Date],
		[Qualifying_Event],
		[Qualifying_Event_Date],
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
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[SSN],                                                          -- [SSN]
				P.[LastName],                                                    -- [Last_Name]
				P.[FirstName],                                                   -- [First_Name]
				P.[MiddleName],                                               -- [Middle_Initial]
				P.[DateOfBirth],                                                -- [Date_of_Birth]
				P.[Address],                                             -- [Street_Address_1]
				P.[Address2],                                             -- [Street_Address_2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[HireDate],                                                 -- [Date_of_Hire]
				DO.[Product],                                                      -- [Product]
				DO.[Option],                                                       -- [Option]
				DO.[Coverage_Tier],                                                -- [Coverage_Tier]
				DO.[Product_Begin_Date],                                           -- [Product_Begin_Date]
				DO.[Product_End_Date],                                             -- [Product_End_Date]
				DO.[Qualifying_Event],                                             -- [Qualifying_Event]
				DO.[Qualifying_Event_Date],                                        -- [Qualifying_Event_Date]
				DO.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				DO.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				DO.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				DO.[CampusProductsID],                                             -- [CampusProductsID]
				DO.[CampusOptionsID],                                              -- [CampusOptionsID]
				DO.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				DO.[ActionFlag]                                  -- [ActionFlag]
				FROM 	Dependents50 D 
				INNER JOIN DataOutSapientC08GroupDynamicsCOBRA 	DO	ON 	DO.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DO.[mapEmployersID] 		=	D.[mapEmployersID]
																	AND	DO.[DependentsMapperID]		= 	D.[MapperID]
				INNER JOIN Persons50							P	ON	P.[PersonsID]				= 	D.[PersonsID]
																	AND	P.[EmployersID]				= 	D.[EmployersID]
																	AND	P.[mapJobsID]				= 	D.[mapJobsID]

				WHERE 	P.[mapJobsID] 				= 	599
				AND		P.[MapperID]	NOT IN
				(
					SELECT	SubscriberMapperID
					FROM	DataOutSapientC08GroupDynamicsCOBRA
					WHERE	mapJobsID = 599
					AND	IsSubscriber = 1
				)
				
				
		)
	
	
	
/************************************************************
		Populate TableRecordID for Medical
************************************************************/

UPDATE	DataOutSapientC08GroupDynamicsCOBRA
SET	[TableRecordIDMed]=PDCC.[TableRecordID]
FROM	DataOutSapientC08GroupDynamicsCOBRA AS DO
	INNER JOIN PersonDependentCobraCoverage45  	AS PDCC	ON  PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
								AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
	INNER JOIN PersonCoverage50 			AS PC 	ON  PC.[mapJobsID]	= 	PDCC.[mapJobsID]
								AND PC.[EmployersID]	= 	PDCC.[EmployersID]
								AND PC.[PersonsID] 	= 	PDCC.[PersonsID]
								AND PC.[ProductsID]	= 	PDCC.[ProductsID]
	INNER JOIN camProducts 				AS PROD	ON  PROD.[EmployersID] 	= 	PDCC.[EmployersID]
								AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
								AND PROD.[EmployerKey] 	= 	'1'	-- 1 == Medical
	INNER JOIN camOptions 				AS OPT 	ON  OPT.[EmployersID] 	= 	PDCC.[EmployersID]
								AND OPT.[ProductsID] 	= 	PDCC.[ProductsID]
								AND OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID

/************************************************************
		Populate TableRecordID for Dental
************************************************************/

UPDATE	DataOutSapientC08GroupDynamicsCOBRA
SET	[TableRecordIDDent]=PDCC.[TableRecordID]
FROM	DataOutSapientC08GroupDynamicsCOBRA AS DO
	INNER JOIN PersonDependentCobraCoverage45  	AS PDCC	ON  PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
								AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
	INNER JOIN PersonCoverage50 			AS PC 	ON  PC.[mapJobsID]	= 	PDCC.[mapJobsID]
								AND PC.[EmployersID]	= 	PDCC.[EmployersID]
								AND PC.[PersonsID] 	= 	PDCC.[PersonsID]
								AND PC.[ProductsID]	= 	PDCC.[ProductsID]
	INNER JOIN camProducts 				AS PROD	ON  PROD.[EmployersID] 	= 	PDCC.[EmployersID]
								AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
								AND PROD.[EmployerKey] 	= 	'2'	-- 2 == Dental
	INNER JOIN camOptions 				AS OPT 	ON  OPT.[EmployersID] 	= 	PDCC.[EmployersID]
								AND OPT.[ProductsID] 	= 	PDCC.[ProductsID]
								AND OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


/************************************************************
		Populate TableRecordID for FSA
************************************************************/

UPDATE	DataOutSapientC08GroupDynamicsCOBRA
SET	[TableRecordIDFSA]=PDCC.[TableRecordID]
FROM	DataOutSapientC08GroupDynamicsCOBRA AS DO
	INNER JOIN PersonDependentCobraCoverage45  	AS PDCC	ON  PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
								AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
	INNER JOIN PersonCoverage50 			AS PC 	ON  PC.[mapJobsID]	= 	PDCC.[mapJobsID]
								AND PC.[EmployersID]	= 	PDCC.[EmployersID]
								AND PC.[PersonsID] 	= 	PDCC.[PersonsID]
								AND PC.[ProductsID]	= 	PDCC.[ProductsID]
	INNER JOIN camProducts 				AS PROD	ON  PROD.[EmployersID] 	= 	PDCC.[EmployersID]
								AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
								AND PROD.[EmployerKey] 	= 	'19'	-- 19 == FSA
	INNER JOIN camOptions 				AS OPT 	ON  OPT.[EmployersID] 	= 	PDCC.[EmployersID]
								AND OPT.[ProductsID] 	= 	PDCC.[ProductsID]
								AND OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID





RETURN



ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Deleting data from DataOutSapientC08GroupDynamicsCOBRA.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutSapientC08GroupDynamicsCOBRA (Termination).'
			WHEN 3 	THEN 'Error There was a Problem Deleting data from DataOutSapientC08GroupDynamicsCOBRA.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutSapientC08GroupDynamicsCOBRA (Termination).'
			WHEN 5 	THEN 'Error There was a Problem Inserting data into DataOutSapientC08GroupDynamicsCOBRA (Non Term).'
			WHEN 6 	THEN 'Error There was a Problem Inserting data into DataOutSapientC08GroupDynamicsCOBRA.(InEligible)'
			WHEN 7 	THEN 'Error There was a Problem Inserting data into  DataOutSapientC08GroupDynamicsCOBRA (Entitlement to Medicare).'
			WHEN 8 	THEN 'Error There was a Problem Populating data into DataOutSapientC08GroupDynamicsCOBRA (Medical).'
			WHEN 9 	THEN 'Error There was a Problem Populating data into DataOutSapientC08GroupDynamicsCOBRA (Dental).'
			WHEN 10	THEN 'Error There was a Problem Populating data into DataOutSapientC08GroupDynamicsCOBRA (FSA).'
			WHEN 11 THEN 'Error There was a Problem Populating data into DataOutSapientC08GroupDynamicsCOBRA (Medical).'
			WHEN 12	THEN 'Error There was a Problem Populating data into DataOutSapientC08GroupDynamicsCOBRA (Dental).'
			WHEN 13	THEN 'Error There was a Problem Populating data into DataOutSapientC08GroupDynamicsCOBRA (Death Dependent).'
			WHEN 14	THEN 'Error There was a Problem Populating data into DataOutSapientC08GroupDynamicsCOBRA (Termination Dependent).'
			WHEN 15	THEN 'Error There was a Problem Populating data into DataOutSapientC08GroupDynamicsCOBRA (65 - Reduction in hours).'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
