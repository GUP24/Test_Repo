CREATE PROCEDURE stage.sp_DATAOUT_Euro_C06_BeniSource_COBRA(	
																@intEmployersID 	as int,
																@intJobsID 			as int,
																@intFileLoadLogID	as int
																)
AS

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SET NOCOUNT ON

DECLARE	@cFileSendDate AS char(10)

SET @cFileSendDate = CONVERT(varchar, GETDATE(), 101)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	
	SET @intEmployersID 		= 45
	SET @intJobsID 				= 444
	SET @intFileLoadLogID		= -1
*/

-- Purge the data for the load
DELETE
FROM	DataOutEuroC06BeniSourceCOBRAPQB
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutEuroC06BeniSourceCOBRAFamilyMember
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutEuroC06BeniSourceCOBRADOL
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutEuroC06BeniSourceCOBRADOLFM
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutEuroC06BeniSourceCOBRAPQB --
		Get Employee data from the COBRA table
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRAPQB(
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
		[LocationID],
		[OrgField2ID],
		[eeEventsID],
		[SSN],
		[LAST],
		[FIRST],
		[MID],
		[COCODE],
		[SEX],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[LOSS_OF_C],
		[EVENT_DATE],
		[QUAL_EVENT],
		[ADDRESS],
		[CITY],
		[STATE],
		[ZIP],
		[NOTE_DATE],
		[QUAL_ADD2],
		[HIRE_DATE],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[AdditionalInformation],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               		-- [mapEmployersID]
				@intJobsID,                                                    		-- [mapJobsID]
				@intFileLoadLogID,                                             		-- [mapFileLoadLogID]
				--RecordID,                                                    		-- [RecordID]
				P.[PersonsID],                                                    	-- [PersonsID]
				P.[MapperID],                                           			-- [SubscriberMapperID]
				'1',                                                 				-- [IsSubscriber]
				P.[MapperID],                                              			-- [PersonsMapperID]
				Null,                   											-- [DependentsMapperID]
				P.[MapperID],                                                     	-- [MapperID]
				EL.[EmployerKey],                                                   -- [LocationID]
				Org2.[EmployerKey],                                                 -- [OrgField2ID]
				PDCC.[eeEventsID],                                                  -- [eeEventsID]
				P.[SSN],                                                          	-- [SSN]
				P.[LastName],                                                       -- [LAST]
				P.[FirstName],                                                      -- [FIRST]
				P.[MiddleName],                                                     -- [MID]
				-- TNB 20041109 CODECHANGE
--				EL.[EmployerKey],                                                  	-- [COCODE]
				Org5.[EmployerKey],                                                 -- [COCODE]
				P.[eeGenderID],                                                     -- [SEX]
				0,                                                     				-- [RELATION]
				P.[SSN],                                                     		-- [FAM_SSN]
				P.[DateOfBirth],                                                    -- [DOB]
				[LOSS_OF_C] = 
					CASE
						WHEN PDCC.[eeEventsID] IN (16, 36) 		THEN 	RIGHT('0' + CAST(MONTH(DATEADD(m, 1, PDCC.[EventDate])) AS varchar), 2) + '/01/' + CAST(YEAR(DATEADD(m, 1, PDCC.[EventDate])) AS varchar)
						WHEN PDCC.[eeEventsID] IN (11, 12, 37) 	THEN	CONVERT(varchar, DATEADD(d, 1, PDCC.[EventDate]), 101)
						ELSE Null
					END,                                                    		-- [LOSS_OF_C]
				PDCC.[CoverageEndDate],                                             -- [EVENT_DATE]
				PDCC.[eeEventsID],                                                  -- [QUAL_EVENT]
				P.[Address],                                                      	-- [ADDRESS]
				P.[City],                                                         	-- [CITY]
				P.[State],                                                        	-- [STATE]
				P.[Zip],                                                          	-- [ZIP]
				@cFileSendDate,                                                     -- [NOTE_DATE]
				P.[Address2],                                                    	-- [QUAL_ADD2]
				P.[HireDate],                                                    	-- [HIRE_DATE]
				Null,                                                 				-- [ProcessOrder]
				1,                                                					-- [IncludeInFile]
				1,                                                  				-- [ArchiveData]
				PDCC.[eeEventsID],													-- [AdditionalInformation]
				NULL,                                                           	-- [ErrorFlag]
				NULL                                                            	-- [ActionFlag]

		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS	NULL
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND PC.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	ISNULL(PC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- AND	CP.[EmployerKey] IN ('1', '2', '3', '19', '29')					-- 1 	== Medical
																																			-- 2 	== Dental
																																			-- 3 	== Vision
																																			-- 19 	== HealthCare FSA
																																			-- 29 	== EAP
																	AND	CP.[COBRA_Flag]				=	1
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN PersonOrgValue50					AS Org	ON 	Org.[EmployersID] 			= 	P.[EmployersID]
																	AND	Org.[PersonsID]				= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31				AS Org2	ON 	Org2.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org2.[OrgFieldID]			= 	Org.[OrgField2ID]
				LEFT JOIN camOrgFieldsValues31				AS Org5	ON 	Org5.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org5.[OrgFieldID]			= 	Org.[OrgField5ID]
																	-- TNB 20041109 CODECHANGE
																	-- AND 	EL.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	-- AND 	Org1.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	AND 	Org5.[EmployerKey] NOT IN ('000', '3CX', '4A7')					-- Excluding '3CX'
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[DeathDate] IS NULL
	)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutEuroC06BeniSourceCOBRAPQB --
		Only include dependent that are in "Spouse" category
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRAPQB(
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
		[LocationID],
		[OrgField2ID],
		[eeEventsID],
		[SSN],
		[LAST],
		[FIRST],
		[MID],
		[COCODE],
		[SEX],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[LOSS_OF_C],
		[EVENT_DATE],
		[QUAL_EVENT],
		[ADDRESS],
		[CITY],
		[STATE],
		[ZIP],
		[NOTE_DATE],
		[QUAL_ADD2],
		[HIRE_DATE],
		[FIELD77],
		[FIELD78],
		[FIELD79],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               		-- [mapEmployersID]
				@intJobsID,                                                    		-- [mapJobsID]
				@intFileLoadLogID,                                             		-- [mapFileLoadLogID]
				--RecordID,                                  						-- [RecordID]
				P.[PersonsID],                                                    	-- [PersonsID]
				P.[MapperID],                                           			-- [SubscriberMapperID]
				'0',                                                 				-- [IsSubscriber]
				P.[MapperID],                                              			-- [PersonsMapperID]
				D.[MapperID],                                           			-- [DependentsMapperID]
				D.[MapperID],                                                     	-- [MapperID]
				EL.[EmployerKey],                                                   -- [LocationID]
				Org2.[EmployerKey],                                                 -- [OrgField2ID]
				PDCC.[eeEventsID],                                                  -- [eeEventsID]
				-- TNB 20051031, TD #380. Use Employee SSN
				-- D.[SSN],                                                          	-- [SSN]
				P.[SSN],                                                          	-- [SSN]
				D.[LastName],                                                       -- [LAST]
				D.[FirstName],                                                      -- [FIRST]
				D.[MiddleName],                                                     -- [MID]
				-- TNB 20041109 CODECHANGE
--				EL.[EmployerKey],                                                  	-- [COCODE]
				Org5.[EmployerKey],                                                 -- [COCODE]
				D.[eeGenderID],                                                     -- [SEX]
				D.[eeDependentRelationID],                                          -- [RELATION]
				D.[SSN],                                                     	-- [FAM_SSN]
				D.[DateOfBirth],                                                    -- [DOB]
				[LOSS_OF_C] = 
					CASE
						WHEN PDCC.[eeEventsID] IN (16, 36) 		THEN 	RIGHT('0' + CAST(MONTH(DATEADD(m, 1, PDCC.[EventDate])) AS varchar), 2) + '/01/' + CAST(YEAR(DATEADD(m, 1, PDCC.[EventDate])) AS varchar)
						WHEN PDCC.[eeEventsID] IN (11, 12, 37) 	THEN	CONVERT(varchar, DATEADD(d, 1, PDCC.[EventDate]), 101)
						ELSE Null
					END,                                                    		-- [LOSS_OF_C]
				PDCC.[CoverageEndDate],                                             -- [EVENT_DATE]
				PDCC.[eeEventsID],                                                  -- [QUAL_EVENT]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Address]
					WHEN 0 THEN D.[Address]
				END,                                                      			-- [ADDRESS]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[City]
					WHEN 0 THEN D.[City]
				END,                                                      			-- [CITY]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[State]
					WHEN 0 THEN D.[State]
				END,                                                      			-- [STATE]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Zip]
					WHEN 0 THEN D.[Zip]
				END,                                                      			-- [ZIP]
				@cFileSendDate,                                                     -- [NOTE_DATE]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Address2]
					WHEN 0 THEN D.[Address2]
				END,                                                      			-- [QUAL_ADD2]
				P.[HireDate],                                                    	-- [HIRE_DATE]
				P.[LastName],                                                      	-- [FIELD77]
				P.[FirstName],                                                      -- [FIELD78]
				P.[MiddleName],                                                     -- [FIELD79]
				Null,                                                 				-- [ProcessOrder]
				1,                                                					-- [IncludeInFile]
				1,                                                  				-- [ArchiveData]
				NULL,                                                           	-- [ErrorFlag]
				NULL                                                            	-- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON 	D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[eeDependentRelationID] 	IN	(2, 8, 55, 84)
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND PDCC.[DependentsID] 		= 	D.[DependentsID]
																	--	AND		PDCC.[eeEventsID] IN (11, 16)									-- 11	== Divorce
																																					-- 16	== Dependent No Longer Eligible 
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- AND PC.[OptionsID] 		= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0																-- Excluding Test Locations
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- AND		CP.[EmployerKey] IN ('1', '2', '3', '19')						-- 1 	== Medical
																																			-- 2 	== Dental
																																			-- 3 	== Vision
																																			-- 19 	== HealthCare FSA
																																			-- 29 	== EAP
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN camClasses 						AS CC 	ON 	CC.[EmployersID] 			= 	P.[EmployersID]
																	AND CC.[eeClassID] 				= 	P.[eeClassID]
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= 	D.[eeDependentRelationID]
				INNER JOIN PersonOrgValue50					AS Org	ON 	Org.[EmployersID] 			= 	P.[EmployersID]
																	AND	Org.[PersonsID]				= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31				AS Org2	ON 	Org2.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org2.[OrgFieldID]			= 	Org.[OrgField2ID]
				LEFT JOIN camOrgFieldsValues31				AS Org5	ON 	Org5.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org5.[OrgFieldID]			= 	Org.[OrgField5ID]
																	-- TNB 20041109 CODECHANGE
																	-- AND 	EL.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	-- AND 	Org1.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	AND 	Org5.[EmployerKey] NOT IN ('000', '3CX', '4A7')					-- Excluding '3CX'
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[MapperID] NOT IN
					(
						SELECT	PersonsMapperID
						FROM	DataOutEuroC06BeniSourceCOBRAPQB
						WHERE	[mapJobsID] = @intJobsID
						AND		[DependentsMapperID] IS NULL
					)
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update data
************************************************************/
-- Medical
UPDATE	DOPQB
SET		[Field68] = CONVERT(varchar, DATEADD(d, 1, PDCC.[CoverageEndDate]), 101),
		[PLAN_1] = CP.[EmployerKey],                                            -- [PLAN_1]
		[ELIG_1] = PC.[eeCoverageLevelsID],                                    	-- [ELIG_1]
		[ProductBAFFCode1] = CP.[EmployerKey],                             		-- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],									-- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],						-- [CoverageLevelBAFFCode1]
		[TableRecordIDMedical] = PDCC.[TableRecordID]
FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOPQB.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOPQB.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
															AND	CP.[EmployerKey] 	= '1'
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOPQB.[mapJobsID] = @intJobsID


-- Dental
UPDATE	DOPQB
SET		[Field69] = CONVERT(varchar, DATEADD(d, 1, PDCC.[CoverageEndDate]), 101),
		[PLAN_2] = CP.[EmployerKey],                                            -- [PLAN_1]
		[ELIG_2] = PC.[eeCoverageLevelsID],                                    	-- [ELIG_1]
		[ProductBAFFCode2] = CP.[EmployerKey],                             		-- [ProductBAFFCode1]
		[OptionBAFFCode2] = CO.[EmployerKey],									-- [OptionBAFFCode1]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],						-- [CoverageLevelBAFFCode1]
		[TableRecordIDDental] = PDCC.[TableRecordID]
FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOPQB.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOPQB.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
															AND	CP.[EmployerKey] 	= '2'
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOPQB.[mapJobsID] = @intJobsID


-- Vision
UPDATE	DOPQB
SET		[Field70] = CONVERT(varchar, DATEADD(d, 1, PDCC.[CoverageEndDate]), 101),

		[PLAN_3] = CP.[EmployerKey],                                            -- [PLAN_1]
		[ELIG_3] = PC.[eeCoverageLevelsID],                                    	-- [ELIG_1]
		[ProductBAFFCode3] = CP.[EmployerKey],                             		-- [ProductBAFFCode1]
		[OptionBAFFCode3] = CO.[EmployerKey],									-- [OptionBAFFCode1]
		[CoverageLevelBAFFCode3] = PC.[eeCoverageLevelsID],						-- [CoverageLevelBAFFCode1]
		[TableRecordIDVision] = PDCC.[TableRecordID]
FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOPQB.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOPQB.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
															AND	CP.[EmployerKey] 	= '3'
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOPQB.[mapJobsID] = @intJobsID


-- FSA
UPDATE	DOPQB
SET		[Field71] = CONVERT(varchar, DATEADD(d, 1, PDCC.[CoverageEndDate]), 101),
		[PLAN_4] = CP.[EmployerKey],                                           	-- [PLAN_1]
		[ELIG_4] = ISNULL(PC.[eeCoverageLevelsID], 0),                                    	-- [ELIG_1]
		[FLEX] = CAST((PC.[GoalAmount] / 12) AS varchar),						-- [FLEX]
		[ProductBAFFCode19] = CP.[EmployerKey],                             	-- [ProductBAFFCode1]
		[OptionBAFFCode19] = CO.[EmployerKey],									-- [OptionBAFFCode1]
		[CoverageLevelBAFFCode19] = PC.[eeCoverageLevelsID],					-- [CoverageLevelBAFFCode1]
		[TableRecordIDFSA] = PDCC.[TableRecordID]
FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOPQB.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOPQB.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
															AND	CP.[EmployerKey] 	= '19'
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOPQB.[mapJobsID] = @intJobsID


-- EAP
UPDATE	DOPQB
SET		[Field72] = CONVERT(varchar, DATEADD(d, 1, PDCC.[CoverageEndDate]), 101),
		[PLAN_5] = CP.[EmployerKey],                                           	-- [PLAN_1]
		[ELIG_5] = ISNULL(PC.[eeCoverageLevelsID], 0),                                    	-- [ELIG_1]
		[ProductBAFFCode29] = CP.[EmployerKey],                             	-- [ProductBAFFCode1]
		[OptionBAFFCode29] = CO.[EmployerKey],									-- [OptionBAFFCode1]
		[CoverageLevelBAFFCode29] = PC.[eeCoverageLevelsID],					-- [CoverageLevelBAFFCode1]
		[TableRecordIDEAP] = PDCC.[TableRecordID]
FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOPQB.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOPQB.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
															AND	CP.[EmployerKey] 	= '29'
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOPQB.[mapJobsID] = @intJobsID


/************************************************************
6.2.6.1.	On the Primary Record PQB Record Type 1: 
			In the rare situation where an employee dies and there are under-age child 
			dependents without a dependent spouse or guardian, Campus will send over the 
			PQB records for each child, but in the RELATION field (field 10) instead of 'PQB' 
			Campus will send over an invalid code DQB.  This way the BeniSource system will 
			error out these records and will know by the invalid code what the situation is 
			and will be able to handle it manually.
************************************************************/
create table #PQBChild
	(
		PersonsID				int,
      	DependentsMapperID		uniqueidentifier,
      	eeDependentRelationID	int,
      	Total					tinyint
    )

-- The record in the DataOutEuroC06BeniSourceCOBRAPQB table is for a child
-- There should be only one record
INSERT	INTO #PQBChild
		(
			PersonsID,
			DependentsMapperID,
			eeDependentRelationID,
			Total
		)
SELECT	DISTINCT 
		D.[PersonsID], 
		D.[MapperID], 
		D.[eeDependentRelationID],
		(
			SELECT 	COUNT(*)
			FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
			WHERE	DOPQB.[mapJobsID]	=	@intJobsID
			AND		D.[PersonsID]		=	DOPQB.[PersonsID]
		)
FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
		INNER JOIN Dependents50 AS D
			ON	D.[mapJobsID]	=	DOPQB.[mapJobsID]
			AND	D.[PersonsID]	=	DOPQB.[PersonsID]
			AND	D.[MapperID]	=	DOPQB.[DependentsMapperID]
WHERE	DOPQB.[mapJobsID] = @intJobsID
AND		DOPQB.[IsSubscriber] = 0										-- 	Dependent
GROUP BY
		D.[PersonsID], 
		D.[MapperID],
		D.[eeDependentRelationID]


-- Medical
UPDATE	DOPQB
SET		[RELATION] = 'DQB'
FROM	#PQBChild AS Child
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
			ON 	DOPQB.[DependentsMapperID]	=	Child.[DependentsMapperID]
		INNER JOIN Persons50 AS P 
			ON 	P.[mapJobsID]				= 	DOPQB.[mapJobsID]
			AND	P.[MapperID] 				= 	DOPQB.[PersonsMapperID]
			AND	P.[DeathDate]				IS NOT NULL
		INNER JOIN camProducts AS PROD
			ON	PROD.[EmployerKey]			= 	DOPQB.[ProductBAFFCode1]
WHERE	DOPQB.[mapJobsID] = @intJobsID
AND		DOPQB.[IsSubscriber] = 0
AND		DOPQB.[ProductBAFFCode1] = '1'
AND		Child.[Total] = 1
-- AND		Child.[eeDependentRelationID] != 2
AND		Child.[eeDependentRelationID] = 1

-- Dental
UPDATE	DOPQB
SET		[RELATION] = 'DQB'
FROM	#PQBChild AS Child
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
			ON 	DOPQB.[DependentsMapperID]	=	Child.[DependentsMapperID]
		INNER JOIN Persons50 AS P 
			ON 	P.[mapJobsID]				= 	DOPQB.[mapJobsID]
			AND	P.[MapperID] 				= 	DOPQB.[PersonsMapperID]
			AND	P.[DeathDate]				IS NOT NULL
		INNER JOIN camProducts AS PROD
			ON	PROD.[EmployerKey]			= 	DOPQB.[ProductBAFFCode2]
WHERE	DOPQB.[mapJobsID] = @intJobsID
AND		DOPQB.[IsSubscriber] = 0
AND		DOPQB.[ProductBAFFCode2] = '2'
AND		Child.[Total] = 1
-- AND		Child.[eeDependentRelationID] != 2
AND		Child.[eeDependentRelationID] = 1


-- Vision
UPDATE	DOPQB
SET		[RELATION] = 'DQB'
FROM	#PQBChild AS Child
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
			ON 	DOPQB.[DependentsMapperID]	=	Child.[DependentsMapperID]
		INNER JOIN Persons50 AS P 
			ON 	P.[mapJobsID]				= 	DOPQB.[mapJobsID]
			AND	P.[MapperID] 				= 	DOPQB.[PersonsMapperID]
			AND	P.[DeathDate]				IS NOT NULL
		INNER JOIN camProducts AS PROD
			ON	PROD.[EmployerKey]			= 	DOPQB.[ProductBAFFCode3]
WHERE	DOPQB.[mapJobsID] = @intJobsID
AND		DOPQB.[IsSubscriber] = 0
AND		DOPQB.[ProductBAFFCode3] = '3'
AND		Child.[Total] = 1
-- AND		Child.[eeDependentRelationID] != 2
AND		Child.[eeDependentRelationID] = 1


-- FSA
UPDATE	DOPQB
SET		[RELATION] = 'DQB'
FROM	#PQBChild AS Child
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
			ON 	DOPQB.[DependentsMapperID]	=	Child.[DependentsMapperID]
		INNER JOIN Persons50 AS P 
			ON 	P.[mapJobsID]				= 	DOPQB.[mapJobsID]
			AND	P.[MapperID] 				= 	DOPQB.[PersonsMapperID]
			AND	P.[DeathDate]				IS NOT NULL
		INNER JOIN camProducts AS PROD
			ON	PROD.[EmployerKey]			= 	DOPQB.[ProductBAFFCode19]
WHERE	DOPQB.[mapJobsID] = @intJobsID
AND		DOPQB.[IsSubscriber] = 0
AND		DOPQB.[ProductBAFFCode19] = '19'
AND		Child.[Total] = 1
-- AND		Child.[eeDependentRelationID] != 2
AND		Child.[eeDependentRelationID] = 1


-- EAP
UPDATE	DOPQB
SET		[RELATION] = 'DQB'
FROM	#PQBChild AS Child
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
			ON 	DOPQB.[DependentsMapperID]	=	Child.[DependentsMapperID]
		INNER JOIN Persons50 AS P 
			ON 	P.[mapJobsID]				= 	DOPQB.[mapJobsID]
			AND	P.[MapperID] 				= 	DOPQB.[PersonsMapperID]
			AND	P.[DeathDate]				IS NOT NULL
		INNER JOIN camProducts AS PROD
			ON	PROD.[EmployerKey]			= 	DOPQB.[ProductBAFFCode29]
WHERE	DOPQB.[mapJobsID] = @intJobsID
AND		DOPQB.[IsSubscriber] = 0
AND		DOPQB.[ProductBAFFCode29] = '29'
AND		Child.[Total] = 1
-- AND		Child.[eeDependentRelationID] != 2
AND		Child.[eeDependentRelationID] = 1


DROP TABLE #PQBChild


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutEuroC06BeniSourceCOBRAFamilyMember
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRAFamilyMember(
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
		[LAST],
		[FIRST],
		[MID],
		[SEX],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,              	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                         			-- [SubscriberMapperID]
				0,                                                 				-- [IsSubscriber]
				P.[MapperID],                                            		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				P.[SSN],                                                        -- [SSN]
				D.[LastName],                                                   -- [LAST]
				D.[FirstName],                                                  -- [FIRST]
				D.[MiddleName],                                                 -- [MID]
				D.[eeGenderID],                                                 -- [SEX]
				D.[eeDependentRelationID],                                      -- [RELATION]
				D.[SSN],                                                      	-- [FAM_SSN]
				D.[DateOfBirth],                                                -- [DOB]
				1,                                                				-- [IncludeInFile]
				1,                                                  			-- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND PDCC.[DependentsID] 		= 	D.[DependentsID]
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- AND PC.[OptionsID] 		= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND	CP.[EmployerKey] 			IN 	('1', '2', '3')								-- 1 	== Medical
																																			-- 2 	== Dental
																																			-- 3 	== Vision
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN PersonOrgValue50					AS Org	ON 	Org.[EmployersID] 			= 	P.[EmployersID]
																	AND	Org.[PersonsID]				= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31				AS Org2	ON 	Org2.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org2.[OrgFieldID]			= 	Org.[OrgField2ID]
				LEFT JOIN camOrgFieldsValues31				AS Org5	ON 	Org5.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org5.[OrgFieldID]			= 	Org.[OrgField5ID]
																	-- TNB 20041109 CODECHANGE
																	-- AND 	EL.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	-- AND 	Org1.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	AND Org5.[EmployerKey] 			NOT IN ('000', '3CX', '4A7')					-- Excluding '3CX'
		WHERE	P.[mapJobsID] = @intJobsID
	)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutEuroC06BeniSourceCOBRAFamilyMember
		This will get Dependents where the Employee has Termed
		and the dependent is not already reported on PQB record or
		he/she is not on the COBRA table
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRAFamilyMember(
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
		[LAST],
		[FIRST],
		[MID],
		[SEX],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                             	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                         			-- [SubscriberMapperID]
				0,                                                 				-- [IsSubscriber]
				P.[MapperID],                                            		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				P.[SSN],                                                        -- [SSN]
				D.[LastName],                                                   -- [LAST]
				D.[FirstName],                                                  -- [FIRST]
				D.[MiddleName],                                                 -- [MID]
				D.[eeGenderID],                                                 -- [SEX]
				D.[eeDependentRelationID],                                      -- [RELATION]
				D.[SSN],                                                      	-- [FAM_SSN]
				D.[DateOfBirth],                                                -- [DOB]
				1,                                                				-- [IncludeInFile]
				1,                                                  			-- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN
																			(
																				SELECT	DependentsMapperID
																				FROM	DataOutEuroC06BeniSourceCOBRAPQB
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[DependentsMapperID] IS NOT NULL
																			)
																	AND	D.[DependentsID] NOT IN
																			(
																				SELECT	DependentsID
																				FROM	PersonDependentCobraCoverage45 
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[PersonsID] = D.[PersonsID]
																				AND		[DependentsID] IS NOT NULL
																			)
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND PDCC.[DependentsID] 		= 	D.[DependentsID]
																	AND	PDCC.[eeEventsID] 			= 	36											-- 36	== Status To Termination
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- AND PC.[OptionsID] 		= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] = 0											-- Excluding Test Locations
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND	CP.[EmployerKey] 			IN 	('1', '2', '3')								-- 1 	== Medical
																																			-- 2 	== Dental
																																			-- 3 	== Vision
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN PersonOrgValue50					AS Org	ON 	Org.[EmployersID] 			= 	P.[EmployersID]
																	AND	Org.[PersonsID]				= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31				AS Org2	ON 	Org2.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org2.[OrgFieldID]			= 	Org.[OrgField2ID]
				LEFT JOIN camOrgFieldsValues31				AS Org5	ON 	Org5.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org5.[OrgFieldID]			= 	Org.[OrgField5ID]
																	-- TNB CODECHANGE 20041222
																	-- AND 	EL.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	-- AND 	Org1.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	AND Org5.[EmployerKey] 			NOT IN ('000', '3CX', '4A7')					-- Excluding '3CX'
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[TerminationDate] IS NOT NULL
	)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutEuroC06BeniSourceCOBRAFamilyMember
		This will get Dependents where the Employee has died
		and the dependent is not already reported on PQB record or
		he/she is not on the COBRA table
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRAFamilyMember(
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
		[LAST],
		[FIRST],
		[MID],
		[SEX],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                             	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                         			-- [SubscriberMapperID]
				0,                                                 				-- [IsSubscriber]
				P.[MapperID],                                            		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				P.[SSN],                                                        -- [SSN]
				D.[LastName],                                                   -- [LAST]
				D.[FirstName],                                                  -- [FIRST]
				D.[MiddleName],                                                 -- [MID]
				D.[eeGenderID],                                                 -- [SEX]
				D.[eeDependentRelationID],                                      -- [RELATION]
				D.[SSN],                                                      	-- [FAM_SSN]
				D.[DateOfBirth],                                                -- [DOB]
				1,                                                				-- [IncludeInFile]
				1,                                                  			-- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN
																			(
																				SELECT	DependentsMapperID
																				FROM	DataOutEuroC06BeniSourceCOBRAPQB
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[DependentsMapperID] IS NOT NULL
																			)
																	AND	D.[DependentsID] NOT IN
																			(
																				SELECT	DependentsID
																				FROM	PersonDependentCobraCoverage45 
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[PersonsID] = D.[PersonsID]
																				AND		[DependentsID] IS NOT NULL
																			)
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND PDCC.[DependentsID] 		= 	D.[DependentsID]
																	--	TNB 20051102. Does this even work if Death is not a COBRA event?
																	AND	PDCC.[eeEventsID] 			= 	37											-- 37	== Status To Death
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- AND PC.[OptionsID] 		= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND	CP.[EmployerKey] 			IN 	('1', '2', '3')								-- 1 	== Medical
																																			-- 2 	== Dental
																																			-- 3 	== Vision
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN PersonOrgValue50					AS Org	ON 	Org.[EmployersID] 			= 	P.[EmployersID]
																	AND	Org.[PersonsID]				= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31				AS Org2	ON 	Org2.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org2.[OrgFieldID]			= 	Org.[OrgField2ID]
				LEFT JOIN camOrgFieldsValues31				AS Org5	ON 	Org5.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org5.[OrgFieldID]			= 	Org.[OrgField5ID]
																	--	TNB	CODECHANGE 20041222
																	-- AND 	EL.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	-- AND 	Org1.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	AND Org5.[EmployerKey] 			NOT IN ('000', '3CX', '4A7')					-- Excluding '3CX'
		WHERE	P.[mapJobsID] = @intJobsID
	)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutEuroC06BeniSourceCOBRAFamilyMember
		This will get Dependents where the Employee has Termed but record is not
		in the COBRA table
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRAFamilyMember(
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
		[LAST],
		[FIRST],
		[MID],
		[SEX],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                             	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                         			-- [SubscriberMapperID]
				0,                                                 				-- [IsSubscriber]
				P.[MapperID],                                            		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				P.[SSN],                                                        -- [SSN]
				D.[LastName],                                                   -- [LAST]
				D.[FirstName],                                                  -- [FIRST]
				D.[MiddleName],                                                 -- [MID]
				D.[eeGenderID],                                                 -- [SEX]
				D.[eeDependentRelationID],                                      -- [RELATION]
				D.[SSN],                                                      	-- [FAM_SSN]
				D.[DateOfBirth],                                                -- [DOB]
				1,                                                				-- [IncludeInFile]
				1,                                                  			-- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN
																			(
																				SELECT	DependentsMapperID
																				FROM	DataOutEuroC06BeniSourceCOBRAPQB
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[DependentsMapperID] IS NOT NULL
																			)
																	AND	D.[DependentsID] NOT IN
																			(
																				SELECT	DependentsID
																				FROM	PersonDependentCobraCoverage45 
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[PersonsID] = D.[PersonsID]
																				AND		[DependentsID] IS NOT NULL
																			)
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[eeEventsID] 			= 	36											-- 36	== Status To Termination
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- AND PC.[OptionsID] 		= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PC.[ProductsID]
																	AND	CP.[EmployerKey] 			IN 	('1', '2', '3')								-- 1 	== Medical
																																			-- 2 	== Dental
																																			-- 3 	== Vision
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				INNER JOIN PersonOrgValue50					AS Org	ON 	Org.[EmployersID] 			= 	P.[EmployersID]
																	AND	Org.[PersonsID]				= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31				AS Org2	ON 	Org2.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org2.[OrgFieldID]			= 	Org.[OrgField2ID]
				LEFT JOIN camOrgFieldsValues31				AS Org5	ON 	Org5.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org5.[OrgFieldID]			= 	Org.[OrgField5ID]
																	--	TNB CODECHANGE 20041222
																	--	AND 	EL.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	-- AND 	Org1.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	AND Org5.[EmployerKey] 			NOT IN ('000', '3CX', '4A7')					-- Excluding '3CX'
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[TerminationDate] IS NOT NULL
	)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutEuroC06BeniSourceCOBRAFamilyMember
		This will get Dependents where the Employee has died but
		the dependent record is not in the COBRA table
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRAFamilyMember(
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
		[LAST],
		[FIRST],
		[MID],
		[SEX],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                             	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                         			-- [SubscriberMapperID]
				0,                                                 				-- [IsSubscriber]
				P.[MapperID],                                            		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				P.[SSN],                                                        -- [SSN]
				D.[LastName],                                                   -- [LAST]
				D.[FirstName],                                                  -- [FIRST]
				D.[MiddleName],                                                 -- [MID]
				D.[eeGenderID],                                                 -- [SEX]
				D.[eeDependentRelationID],                                      -- [RELATION]
				D.[SSN],                                                      	-- [FAM_SSN]
				D.[DateOfBirth],                                                -- [DOB]
				1,                                                				-- [IncludeInFile]
				1,                                                  			-- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN
																			(
																				SELECT	DependentsMapperID
																				FROM	DataOutEuroC06BeniSourceCOBRAPQB
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[DependentsMapperID] IS NOT NULL
																			)
																	AND	D.[DependentsID] NOT IN
																			(
																				SELECT	DependentsID
																				FROM	PersonDependentCobraCoverage45 
																				WHERE	[mapJobsID] = @intJobsID
																				AND		[PersonsID] = D.[PersonsID]
																				AND		[DependentsID] IS NOT NULL
																			)
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	--	TNB 20051102. Does this even work if Death is not a COBRA event?
																	AND	PDCC.[eeEventsID] 			= 	37											-- 37	== Status To Death
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[EmployersID] 			= 	PDCC.[EmployersID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- AND PC.[OptionsID] 		= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PC.[ProductsID]
																	AND	CP.[EmployerKey] 			IN 	('1', '2', '3')								-- 1 	== Medical
																																			-- 2 	== Dental
																																			-- 3 	== Vision
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PC.[CoverageEndDate], '')
				INNER JOIN PersonOrgValue50					AS Org	ON 	Org.[EmployersID] 			= 	P.[EmployersID]
																	AND	Org.[PersonsID]				= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31				AS Org2	ON 	Org2.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org2.[OrgFieldID]			= 	Org.[OrgField2ID]
				LEFT JOIN camOrgFieldsValues31				AS Org5	ON 	Org5.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org5.[OrgFieldID]			= 	Org.[OrgField5ID]
																	--	TNB CODECHANGE 20041222
																	-- AND 	EL.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	-- AND 	Org1.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	AND Org5.[EmployerKey] 			NOT IN ('000', '3CX', '4A7')					-- Excluding '3CX'
		WHERE	P.[mapJobsID] = @intJobsID
	)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END


/************************************************************
	Add an Employee record if there is not one for a matching
	Dependent record
	TNB 20051102 TD #380. Removed the code below because a spouse
	could be a PQB w/o an Employee for certain QLE events.
************************************************************/
/*
create table #Temp
      (PersonsID	int)


INSERT	INTO #Temp

SELECT	DISTINCT DOD.[PersonsID]
FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOD
		LEFT JOIN DataOutEuroC06BeniSourceCOBRAPQB AS DOS	ON 	DOS.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	DOS.[PersonsID] 			= 	DOD.[PersonsID]
															AND	DOS.[DependentsMapperID] 	IS 	NULL
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[DependentsMapperID] IS NOT NULL
AND		DOD.[PersonsID] IS NULL
*/


/************************************************************
--Insert the PERSON Data into  -- DataOutEuroC06BeniSourceCOBRAPQB --
************************************************************/
/*
INSERT	INTO DataOutEuroC06BeniSourceCOBRAPQB(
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
		[LocationID],
		[OrgField2ID],
		[eeEventsID],
		[SSN],
		[LAST],
		[FIRST],
		[MID],
		[COCODE],
		[SEX],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[LOSS_OF_C],
		[EVENT_DATE],
		[QUAL_EVENT],
		[ADDRESS],
		[CITY],
		[STATE],
		[ZIP],
		[NOTE_DATE],
		[QUAL_ADD2],
		[HIRE_DATE],
		[FIELD68],
		[FIELD69],
		[FIELD70],
		[FIELD71],
		[FIELD72],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               		-- [mapEmployersID]
				@intJobsID,                                                    		-- [mapJobsID]
				@intFileLoadLogID,                                             		-- [mapFileLoadLogID]
				--RecordID,                                                    		-- [RecordID]
				P.[PersonsID],                                                    	-- [PersonsID]
				P.[MapperID],                                           			-- [SubscriberMapperID]
				'1',                                                 				-- [IsSubscriber]
				P.[MapperID],                                              			-- [PersonsMapperID]
				Null,                                           					-- [DependentsMapperID]
				P.[MapperID],                                                     	-- [MapperID]
				DOD.[LocationID],                                                   -- [LocationID]
				DOD.[OrgField2ID],                                                 	-- [OrgField2ID]
				DOD.[eeEventsID],                                                  	-- [eeEventsID]
				P.[SSN],                                                          	-- [SSN]
				P.[LastName],                                                       -- [LAST]
				P.[FirstName],                                                      -- [FIRST]
				P.[MiddleName],                                                     -- [MID]
				DOD.[COCODE],                                                  		-- [COCODE]
				P.[eeGenderID],                                                     -- [SEX]
				0,                                                     				-- [RELATION]
				P.[SSN],                                                     -- [FAM_SSN]
				P.[DateOfBirth],                                                    -- [DOB]
				DOD.[LOSS_OF_C],                                                    -- [LOSS_OF_C]
				DOD.[EVENT_DATE],                                                   -- [EVENT_DATE]
				DOD.[QUAL_EVENT],                                                  	-- [QUAL_EVENT]
				P.[Address],                                                    	-- [ADDRESS]
				P.[City],                                                         	-- [CITY]
				P.[State],                                                        	-- [STATE]
				P.[Zip],                                                          	-- [ZIP]
				@cFileSendDate,                                                     -- [NOTE_DATE]
				P.[Address2],                                                    	-- [QUAL_ADD2]
				P.[HireDate],                                                    	-- [HIRE_DATE]
				DOD.[FIELD68],                                                      -- [FIELD68]
				DOD.[FIELD69],                                                      -- [FIELD69]
				DOD.[FIELD70],                                                      -- [FIELD70]
				DOD.[FIELD71],                                                      -- [FIELD71]
				DOD.[FIELD72],                                                      -- [FIELD72]
				1,                                                					-- [IncludeInFile]
				1,                                                  				-- [ArchiveData]
				NULL,                         	-- [ErrorFlag]
				NULL                                                            	-- [ActionFlag]

	FROM 	DataOutEuroC06BeniSourceCOBRAPQB AS DOD
			INNER JOIN #Temp AS T		ON 	T.[PersonsID] = DOD.[PersonsID]
			INNER JOIN Persons50 AS P	ON 	P.[PersonsID] = DOD.[PersonsID]
	WHERE	DOD.[mapJobsID] = @intJobsID
	AND		DOD.[DependentsMapperID] IS NOT NULL
	)


DROP TABLE #Temp


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END
*/


/************************************************************
--Insert the PERSON Data into  -- DataOutEuroC06BeniSourceCOBRADOL --
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRADOL(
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
		[LocationID],
		[OrgField2ID],
		[SSN],
		[LAST],
		[FIRST],
		[MID],
		[COCODE],
		[SEX],
		[DOB],
		[ADDRESS],
		[CITY],
		[STATE],
		[ZIP],
		[ADDRESS2],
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
				-- RecordID,                                                   -- [RecordID]
				P.[PersonsID],                                     		            -- [PersonsID]
				P.[MapperID],                                      		     		-- [SubscriberMapperID]
				1,                                                 					-- [IsSubscriber]
				P.[MapperID],                                              			-- [PersonsMapperID]
				Null,                                           					-- [DependentsMapperID]
				P.[MapperID],                                                     	-- [MapperID]
				EL.[EmployerKey],                                                   -- [LocationID]
				Org2.[EmployerKey],                                                 -- [OrgField2ID]
				P.[SSN],                                                          	-- [SSN]
				P.[LastName],                                                       -- [LAST]
				P.[FirstName],                                                      -- [FIRST]
				P.[MiddleName],                                                     -- [MID]
				-- EL.[EmployerKey],                                                   -- [COCODE]
				Org5.[EmployerKey],                                                   -- [COCODE]
				P.[eeGenderID],                                                     -- [SEX]
				P.[DateOfBirth],                                                    -- [DOB]
				P.[Address],                                                      	-- [ADDRESS]
				P.[City],                                                         	-- [CITY]
				P.[State],                                                        	-- [STATE]
				P.[Zip],                                                          	-- [ZIP]
				P.[Address2],                                                     	-- [ADDRESS2]
				1,                                                					-- [IncludeInFile]
				1,                                                  				-- [ArchiveData]
				NULL,                                                           	-- [ErrorFlag]
				NULL                                                            	-- [ActionFlag]

		FROM 	Persons50 P 
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[eeEventID] 				IN 	(1, 34)										-- 1, 34	== New Hire, New Hire by Admin
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PC.[ProductsID]
																	-- AND	CP.[EmployerKey] IN ('1', '2', '3', '19', '29')					-- 1 	== Medical
																																			-- 2 	== Dental
																																			-- 3 	== Vision
																																			-- 19 	== HealthCare FSA
																																			-- 20 	== EAP
																	AND	CP.[COBRA_Flag] 			= 	1 											-- 1	==	COBRA products
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN PersonOrgValue50					AS Org	ON	Org.[EmployersID] 			= 	P.[EmployersID]
																	AND	Org.[PersonsID]				= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31				AS Org2	ON	Org2.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org2.[OrgFieldID]			= 	Org.[OrgField2ID]
				LEFT JOIN camOrgFieldsValues31				AS Org5	ON	Org5.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org5.[OrgFieldID]			= 	Org.[OrgField5ID]
																	--	TNB	CODECHANGE 20041222
																	--	AND 	EL.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	-- AND 	Org1.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	AND Org5.[EmployerKey] 			NOT IN ('000', '3CX', '4A7')					-- Excluding '3CX'
		WHERE	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutEuroC06BeniSourceCOBRADOLFM --
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRADOLFM(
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
		[SSN],
		[LAST],
		[FIRST],
		[MID],
		[SEX],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[ADDRESS],
		[CITY],
		[STATE],
		[ZIP],
		[ADDRESS2],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               		-- [mapEmployersID]
				@intJobsID,                                                    		-- [mapJobsID]
				@intFileLoadLogID,                                             		-- [mapFileLoadLogID]
				--RecordID,                                                    	 	-- [RecordID]
				P.[PersonsID],                                                    	-- [PersonsID]
				P.[MapperID],                                           			-- [SubscriberMapperID]
				0,                                                 					-- [IsSubscriber]
				P.[MapperID],                                              			-- [PersonsMapperID]
				D.[MapperID],                                           			-- [DependentsMapperID]
				D.[MapperID],                                                     	-- [MapperID]
				P.[SSN],                                                          	-- [SSN]
				D.[LastName],                                                       -- [LAST]
				D.[FirstName],                                                      -- [FIRST]
				D.[MiddleName],                                                     -- [MID]
				D.[eeGenderID],                                                     -- [SEX]
				D.[eeDependentRelationID],                                          -- [RELATION]
				D.[SSN],                                                      		-- [FAM_SSN]
				D.[DateOfBirth],                                                    -- [DOB]
				D.[Address],                                                      	-- [ADDRESS]
				D.[City],                                                         	-- [CITY]
				D.[State],                                                        	-- [STATE]
				D.[Zip],                                                          	-- [ZIP]
				D.[Address2],                                                     	-- [ADDRESS2]
				1,                                                					-- [IncludeInFile]
				1,                         				-- [ArchiveData]
				NULL,                                                           	-- [ErrorFlag]
				NULL                                                            	-- [ActionFlag]

		FROM 	Persons50 P 
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND EL.[LocationFlag] 			= 	0											-- Excluding Test Locations
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[eeEventID] 				IN 	(1, 34)										-- 1, 34	== New Hire, New Hire by Admin
				INNER JOIN camProducts 						AS CP 	ON 	CP.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CP.[ProductsID] 			= 	PC.[ProductsID]
																	-- AND	CP.[EmployerKey] IN ('1', '2', '3', '19', '29')					-- 1 	== Medical
																																			-- 2 	== Dental
																																			-- 3 	== Vision
																																			-- 19 	== HealthCare FSA
																																			-- 20 	== EAP
																	AND	CP.[COBRA_Flag] 			= 	1 											-- 1	==	COBRA products
				INNER JOIN camOptions 						AS CO	ON 	CO.[EmployersID] 			= 	PC.[EmployersID]
																	AND	CO.[ProductsID] 			= 	PC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PC.[OptionsID]
																	AND	CO.[OptOutFlag] 			= 	0
				INNER JOIN Dependents50 					AS D	ON 	D.[EmployersID] 			= 	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN DependentCoverage50 				AS DC	ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
				INNER JOIN PersonOrgValue50					AS Org	ON	Org.[EmployersID] 			= 	P.[EmployersID]
																	AND	Org.[PersonsID]				= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31				AS Org2	ON	Org2.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org2.[OrgFieldID]			= 	Org.[OrgField2ID]
				LEFT JOIN camOrgFieldsValues31				AS Org5	ON	Org5.[EmployersID] 			= 	Org.[EmployersID]
																	AND	Org5.[OrgFieldID]			= 	Org.[OrgField5ID]
																	--	TNB CODECHANGE 20041222
																	-- AND 	EL.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	-- AND 	Org1.[EmployerKey] != '3CX'										-- Excluding '3CX'
																	AND Org5.[EmployerKey] 			NOT IN ('000', '3CX', '4A7')					-- Excluding '3CX'
		WHERE	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Per TD #380
		Err out a record in DataOutEuroC06BeniSourceCOBRAPQB
		w/ a later EVENT_DATE. That record is a EAP record.
************************************************************/
UPDATE	DOPEAP
SET 	[ErrorFlag] = 1
FROM 	DataOutEuroC06BeniSourceCOBRAPQB AS DOPCore
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQB AS DOPEAP
			ON 	DOPEAP.[mapJobsID]		= 	DOPCore.[mapJobsID]
			AND DOPEAP.[MapperID] 		= 	DOPCore.[MapperID]
			AND	DOPEAP.[IsSubscriber] 	= 	1
			AND	CAST(DOPEAP.[EVENT_DATE] AS datetime) 	> 	CAST(DOPCore.[EVENT_DATE] AS datetime)
WHERE 	DOPCore.[mapJobsID] = @intJobsID
AND 	DOPCore.[ErrorFlag] IS NULL 
AND		DOPCore.[IsSubscriber] = 1


/************************************************************
		Err out dependent record in DataOutEuroC06BeniSourceCOBRAFamilyMember
		if it is already in DataOutEuroC06BeniSourceCOBRAPQB
		Dependent cannot be its own dependent
		Connie Chang 3/18/2004
		This should err out the spouse only because a spouse
		can be on a PQB record for certain QLE event
************************************************************/
UPDATE	DOFM
SET 	[ErrorFlag] = 1
FROM 	DataOutEuroC06BeniSourceCOBRAPQB AS DOP
		INNER JOIN DataOutEuroC06BeniSourceCOBRAFamilyMember AS DOFM
			ON 	DOFM.[mapJobsID]	= 	DOP.[mapJobsID]
			AND DOFM.[MapperID] 	= 	DOP.[MapperID]
WHERE 	DOP.[mapJobsID] = @intJobsID
AND 	DOP.[ErrorFlag] IS NULL 
AND		DOP.[IsSubscriber] = 0


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem performing data cleanup.'
			WHEN 2 	THEN 'Error There was a Problem performing the DataOutEuroC06BeniSourceCOBRAPQB Person Extract'
			WHEN 3 	THEN 'Error There was a Problem performing the DataOutEuroC06BeniSourceCOBRAPQB Dependent Extract'
			WHEN 4 	THEN 'Error There was a Problem performing the DataOutEuroC06BeniSourceCOBRAFamilyMember Dependent Extract'
			WHEN 5 	THEN 'Error There was a Problem performing the DataOutEuroC06BeniSourceCOBRAFamilyMember Dependent Termed Extract'
			WHEN 6 	THEN 'Error There was a Problem performing the DataOutEuroC06BeniSourceCOBRAFamilyMember Dependent Death Extract'
			WHEN 7 	THEN 'Error There was a Problem performing the DataOutEuroC06BeniSourceCOBRAPQB unmatch Person Extract'
			WHEN 8 	THEN 'Error There was a Problem performing the DataOutEuroC06BeniSourceCOBRABenefitPlan Dependent Extract'
			WHEN 9 	THEN 'Error There was a Problem performing the DataOutEuroC06BeniSourceCOBRADOL Extract'
			WHEN 10 THEN 'Error There was a Problem performing the DataOutEuroC06BeniSourceCOBRADOLFM Extract'
			WHEN 11 THEN 'Error There was a Problem performing the DataOutEuroC06BeniSourceCOBRAPQB Dependent not in COBRA table Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 

go
dba.stagetodbo
go
