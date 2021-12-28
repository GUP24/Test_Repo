create procedure stage.sp_DATAOUT_USANA_C04_COBRA_Payflex (	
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

Authors	:	Thuy Bui				09/27/2004

History:	Thuy Bui				09/27/2004

			Richard W Collins		12/28/2004
			Added Divorce to eeEvents selected when populating
			dependent table with data from COBRA table per TD #2643

			Thuy Bui				02/11/2005	Added additional events as specified in the ISD
												Event ID =  
												11	Divorce
												36	Termination
												37	Death
												16	Inelig dep
												49	Severance
												22  Reduced hours
			Thuy Bui				09/14/2005	Added additional events as specified in the ISD
												67  Reduced hours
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
	
	SET @intEmployersID 		= 64
	SET @intJobsID 				= 566
	SET @intFileLoadLogID 		= -1
*/

SET NOCOUNT ON


/************************************************************
		Purge old data from table(s)
************************************************************/
DELETE
FROM	DataOutUSANAC04COBRAPayflex
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate Participant table with data from COBRA table
			Certain coverage(s)
			DependentsID from the COBRA table will be null
			We need to store additionnal information such as:
				ProductsID
				TableRecordID
				CoverageEndDate
			for each product in the DataOut table
		for certain eeEventsID only (?)
		like (Class Change [22], Termination [36], Death [37])
		Dead employees most likely will not be on the feed. Err them out.
************************************************************/
INSERT	INTO DataOutUSANAC04COBRAPayflex(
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
		[Employer_Name],
		[Department_or_Division],
		[Employee_SSN],
		[Employee_Alternative_ID],
		[Employee_Hire_Date],
		[Employee_Status],
		[Relation],
		[Last_Name],
		[First_Name],
		[Middle_Name],
		[Address_1],
		[Address_2],
		[City],
		[State],
		[Zip_Codes],
		[Date_of_Birth],
		[Gender],
		[Dependent_SSN],
		[Department_Alternative_ID],
		[Event_Type],
		[Event_Date],
		[Plan_Type],
		[Carrier_or_Plan_Sponsor],
		[Benefit_or_Plan_Code],
		[Level_of_Coverage],
		[Original_Benefit_Eff_Date],
		[Last_Day_of_Coverage],
		[Section_125_Amount],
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
				@intEmployersID,                                                -- [mapEmployersID]
				@intJobsID,                                                     -- [mapJobsID]
				@intFileLoadLogID,                                      	    -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				1,                                                 				-- [IsSubscriber]
				P.[MapperID],                                   	           	-- [PersonsMapperID]
				NULL,                                           				-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				EL.[Name],                                                		-- [Employer_Name]
				NULL,                                       					-- [Department_or_Division]
				P.[SSN],                                                 		-- [Employee_SSN]
				NULL,                                      						-- [Employee_Alternative_ID]
				P.[HireDate],                                           		-- [Employee_Hire_Date]
				P.[eePersonStatusID],                                           -- [Employee_Status]
				-1,                                                     		-- [Relation]
				P.[LastName],                                                   -- [Last_Name]
				P.[FirstName],                                                  -- [First_Name]
				P.[MiddleName],                                                	-- [Middle_Name]
				P.[Address],                                                    -- [Address_1]
				P.[Address2],                                                   -- [Address_2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                    	-- [Zip_Codes]
				P.[DateOfBirth],                                                -- [Date_of_Birth]
				P.[eeGenderID],                                                 -- [Gender]
				NULL,                                                			-- [Dependent_SSN]
				NULL,                                    						-- [Department_Alternative_ID]
				PDCC.[eeEventsID],                                              -- [Event_Type]
				PDCC.[EventDate],                                               -- [Event_Date]
				PROD.[EmployerKey],                                             -- [Plan_Type]
				PROD.[EmployerKey],                                      		-- [Carrier_or_Plan_Sponsor]
				OPT.[EmployerKey],                                         		-- [Benefit_or_Plan_Code]
				PDCC.[eeCoverageLevelsID],                                      -- [Level_of_Coverage]
				PERCOV.[CoverageBeginDate],                                    	-- [Original_Benefit_Eff_Date]
				PDCC.[CoverageEndDate],                                         -- [Last_Day_of_Coverage]
				PERCOV.[GoalAmount],                                           	-- [Section_125_Amount]
				PROD.[EmployerKey],                                             -- [ProductBAFFCode]
				OPT.[EmployerKey],                                              -- [OptionBAFFCode]
				PDCC.[eeCoverageLevelsID],                                      -- [CoverageLevelBAFFCode]
				CAST(PDCC.[TableRecordID] AS varchar),                          -- [AdditionalInformation]
				PERCOV.[ProductsID],                                            -- [CampusProductsID]
				PERCOV.[OptionsID],                                             -- [CampusOptionsID]
				PERCOV.[eeCoverageLevelsID],                              		-- [CampuseeCoverageLevelsID]
				NULL,                                                 			-- [ProcessOrder]
				1,                                                				-- [IncludeInFile]
				1,                                                  			-- [ArchiveData]
				NULL,                                                          	-- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                              -- [ActionFlag]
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
		Populate Dependent table with data from COBRA table
			Certain coverage(s)
			DependentsID from the COBRA table will not be null
			We need to store additionnal information such as:
				ProductsID
				TableRecordID
				CoverageEndDate
			for each product in the DataOut table
		for certain eeEventsID only (?)
		like (Termination [36] or other customize event [69])
************************************************************/
INSERT	INTO DataOutUSANAC04COBRAPayflex(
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
		[Employer_Name],
		[Department_or_Division],
		[Employee_SSN],
		[Employee_Alternative_ID],
		[Employee_Hire_Date],
		[Employee_Status],
		[Relation],
		[Last_Name],
		[First_Name],
		[Middle_Name],
		[Address_1],
		[Address_2],
		[City],
		[State],
		[Zip_Codes],
		[Date_of_Birth],
		[Gender],
		[Dependent_SSN],
		[Department_Alternative_ID],
		[Event_Type],
		[Event_Date],
		[Plan_Type],
		[Carrier_or_Plan_Sponsor],
		[Benefit_or_Plan_Code],
		[Level_of_Coverage],
		[Original_Benefit_Eff_Date],
		[Last_Day_of_Coverage],
		[Section_125_Amount],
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
				@intEmployersID,                                                -- [mapEmployersID]
				@intJobsID,                                                     -- [mapJobsID]
				@intFileLoadLogID,                                      	    -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				0,                                                 				-- [IsSubscriber]
				P.[MapperID],                                   	           	-- [PersonsMapperID]
				D.[MapperID],                                           		-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				EL.[Name],                     		-- [Employer_Name]
				NULL,                                       					-- [Department_or_Division]
				P.[SSN],                                                 		-- [Employee_SSN]
				NULL,                                      						-- [Employee_Alternative_ID]
				P.[HireDate],                                           		-- [Employee_Hire_Date]
				P.[eePersonStatusID],                                           -- [Employee_Status]
				D.[eeDependentRelationID],                                      -- [Relation]
				D.[LastName],                                                   -- [Last_Name]
				D.[FirstName],                                                  -- [First_Name]
				D.[MiddleName],                                                	-- [Middle_Name]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address]
					ELSE D.[Address]
				END,                                                    		-- [Address_1]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address2]
					ELSE D.[Address2]
				END,                                                    		-- [Address_2]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[City]
					ELSE D.[City]
				END,                                                    		-- [City]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[State]
					ELSE D.[State]
				END,                                                    		-- [State]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
					ELSE D.[Zip]
				END,                                                    		-- [Zip_Codes]
				D.[DateOfBirth],                                                -- [Date_of_Birth]
				D.[eeGenderID],                                                 -- [Gender]
				D.[SSN],                                                		-- [Dependent_SSN]
				NULL,                                    						-- [Department_Alternative_ID]
				PDCC.[eeEventsID],                                              -- [Event_Type]
				PDCC.[EventDate],                                               -- [Event_Date]
				PROD.[EmployerKey],                                             -- [Plan_Type]
				PROD.[EmployerKey],                                      		-- [Carrier_or_Plan_Sponsor]
				OPT.[EmployerKey],                                         		-- [Benefit_or_Plan_Code]
				PDCC.[eeCoverageLevelsID],                                      -- [Level_of_Coverage]
				DC.[CoverageBeginDate],                                    		-- [Original_Benefit_Eff_Date]
				PDCC.[CoverageEndDate],                                         -- [Last_Day_of_Coverage]
				PERCOV.[GoalAmount],                                           	-- [Section_125_Amount]
				PROD.[EmployerKey],                                             -- [ProductBAFFCode]
				OPT.[EmployerKey],                                              -- [OptionBAFFCode]
				PDCC.[eeCoverageLevelsID],                                      -- [CoverageLevelBAFFCode]
				CAST(PDCC.[TableRecordID] AS varchar),                          -- [AdditionalInformation]
				PERCOV.[ProductsID],                                            -- [CampusProductsID]
				PERCOV.[OptionsID],                                             -- [CampusOptionsID]
				PERCOV.[eeCoverageLevelsID],                              -- [CampuseeCoverageLevelsID]
				NULL,                                                 			-- [ProcessOrder]
				1,                                                				-- [IncludeInFile]
				1,                                                  			-- [ArchiveData]
				NULL,                                                          	-- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                              -- [ActionFlag]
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
		AND		PDCC.[eeEventsID] 		IN 	(11, 16, 22, 36, 37, 49, 67)		-- 	36	== Status to Termination
																				--	11	== Divorce (Added by RWC per TD #2643)
																				--	37	Death
																				--	16	Inelig dep
																				--	49	Severance
																				--	22  Reduced hours
																				--	67  Reduced hours
		AND		DC.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate Dependent table with data not from COBRA table
			Certain coverage(s)
			DependentsID from the COBRA table will not be null
			We need to store additionnal information such as:
				ProductsID
				TableRecordID
				CoverageEndDate
			for each product
		for certain eeEventsID only (?) 
		like (Termination [36] or other customize event [69])
		but they were not populated previously
************************************************************/
INSERT	INTO DataOutUSANAC04COBRAPayflex(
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
		[Employer_Name],
		[Department_or_Division],
		[Employee_SSN],
		[Employee_Alternative_ID],
		[Employee_Hire_Date],
		[Employee_Status],
		[Relation],
		[Last_Name],
		[First_Name],
		[Middle_Name],
		[Address_1],
		[Address_2],
		[City],
		[State],
		[Zip_Codes],
		[Date_of_Birth],
		[Gender],
		[Dependent_SSN],
		[Department_Alternative_ID],
		[Event_Type],
		[Event_Date],
		[Plan_Type],
		[Carrier_or_Plan_Sponsor],
		[Benefit_or_Plan_Code],
		[Level_of_Coverage],
		[Original_Benefit_Eff_Date],
		[Last_Day_of_Coverage],
		[Section_125_Amount],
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
				@intEmployersID,                                                -- [mapEmployersID]
				@intJobsID,                                                     -- [mapJobsID]
				@intFileLoadLogID,                                      	    -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				0,                                                 				-- [IsSubscriber]
				P.[MapperID],                                   	           	-- [PersonsMapperID]
				D.[MapperID],                                           		-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				EL.[Name],                                                		-- [Employer_Name]
				NULL,                                       					-- [Department_or_Division]
				P.[SSN],                                                 		-- [Employee_SSN]
				NULL,                                      						-- [Employee_Alternative_ID]
				P.[HireDate],                                           		-- [Employee_Hire_Date]
				P.[eePersonStatusID],                                           -- [Employee_Status]
				D.[eeDependentRelationID],                                      -- [Relation]
				D.[LastName],                                                   -- [Last_Name]
				D.[FirstName],                                                  -- [First_Name]
				D.[MiddleName],                                                	-- [Middle_Name]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address]
					ELSE D.[Address]
				END,                                                    		-- [Address_1]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address2]
					ELSE D.[Address2]
				END,                                                    		-- [Address_2]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[City]
					ELSE D.[City]
				END,                                                    		-- [City]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[State]
					ELSE D.[State]
				END,                                                    		-- [State]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
					ELSE D.[Zip]
				END,                                                    		-- [Zip_Codes]
				D.[DateOfBirth],                                                -- [Date_of_Birth]
				D.[eeGenderID],                                                 -- [Gender]
				D.[SSN],                                                		-- [Dependent_SSN]
				NULL,                                    						-- [Department_Alternative_ID]
				PDCC.[eeEventsID],                                              -- [Event_Type]
				PDCC.[EventDate],                                               -- [Event_Date]
				PROD.[EmployerKey],                                             -- [Plan_Type]
				PROD.[EmployerKey],                                      		-- [Carrier_or_Plan_Sponsor]
				OPT.[EmployerKey],                                         		-- [Benefit_or_Plan_Code]
				PDCC.[eeCoverageLevelsID],                                      -- [Level_of_Coverage]
				DC.[CoverageBeginDate],                                    		-- [Original_Benefit_Eff_Date]
				PDCC.[CoverageEndDate],                                         -- [Last_Day_of_Coverage]
				PERCOV.[GoalAmount],                                           	-- [Section_125_Amount]
				PROD.[EmployerKey],              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                              -- [OptionBAFFCode]
				PDCC.[eeCoverageLevelsID],                                      -- [CoverageLevelBAFFCode]
				CAST(PDCC.[TableRecordID] AS varchar),                          -- [AdditionalInformation]
				PERCOV.[ProductsID],                                            -- [CampusProductsID]
				PERCOV.[OptionsID],                                             -- [CampusOptionsID]
				PERCOV.[eeCoverageLevelsID],                              		-- [CampuseeCoverageLevelsID]
				NULL,                                                 			-- [ProcessOrder]
				1,                                                				-- [IncludeInFile]
				1,                                                  			-- [ArchiveData]
				NULL,                                                          	-- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                              -- [ActionFlag]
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
		AND		DC.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
		AND		D.[MapperID] NOT IN 
				(
					SELECT	DISTINCT [DependentsMapperID]
					FROM   	DataOutUSANAC04COBRAPayflex
					WHERE  	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS NOT NULL
				)
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 14
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Deleting data from DataOutBelcanCeridianCobraParticipant.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraParticipant (Termination).'
			WHEN 3 	THEN 'Error There was a Problem Deleting data from DataOutBelcanCeridianCobraDependent.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraDependent (Termination).'
			WHEN 5 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraParticipant (Non Term).'
			WHEN 6 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraParticipant.(InEligible)'
			WHEN 7 	THEN 'Error There was a Problem Inserting data into  DataOutBelcanCeridianCobraParticipant (Entitlement to Medicare).'
			WHEN 8 	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (Medical).'
			WHEN 9 	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (Dental).'
			WHEN 10	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (FSA).'
			WHEN 11 THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraDependent (Medical).'
			WHEN 12	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraDependent (Dental).'
			WHEN 13	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (Death Dependent).'
			WHEN 14	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraDependent (Termination Dependent).'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
