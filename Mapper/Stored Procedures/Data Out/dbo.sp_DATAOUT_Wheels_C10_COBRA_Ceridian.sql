create procedure stage.sp_DATAOUT_Wheels_C10_COBRA_Ceridian 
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

Authors	:	Thuy Bui				08/11/2006

History:	

Notes:		Per my conversation with Sharon, this is a summation of what involve in a COBRA feed.
			1) Depend on carrier, we will either send participant and dependent data in separate record format,
				which means different Mapper table.
			2) There are at least 3 passes use to populate data:
				a) First pass: get all COBRA information for participant store in PersonDependentCobraCoverage table.
					DependentsID would be null.
				b) Second pass: get all COBRA information for dependent store in PersonDependentCobraCoverage table.
					DependentsID would not be null.
				c) Third pass: get all COBRA information for dependent of people that eligible for COBRA due to certain
					events like Death, Termination, Class Change, ... that we have not reported already. Certain client
					will request that we report these dependent as participant.
				d) Fourth pass: for customize event like (6x). For the customize event, we will need to do something 
					special.
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL 		varchar(1000)
DECLARE @varLogMsg		varchar(200)

/*
	DECLARE @intEmployersID 	as int
	DECLARE	@intJobsID 			as int
	DECLARE	@intFileLoadLogID	as int
	
	SET @intEmployersID 		= 22
	SET @intJobsID 				= 927
	SET @intFileLoadLogID 		= -1
*/

SET NOCOUNT ON

SELECT @varSPName = OBJECT_NAME(@@PROCID)



/************************************************************
		Purge old data from table(s)
************************************************************/
SET @varLogMsg = 'Purge old data from table(s)'

DELETE
FROM	DataOutWheelsC10COBRACeridianPart
WHERE	[mapJobsID] = @intJobsID

DELETE
FROM	DataOutWheelsC10COBRACeridianDep
WHERE	[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg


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
/************************************************************
		Insert the Data into DataOutWheelsC10COBRACeridianPart
		Employee
************************************************************/
SET @varLogMsg = 'Insert the Data into DataOutWheelsC10COBRACeridianPart - Employee'

INSERT	INTO DataOutWheelsC10COBRACeridianPart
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
		[RecType],
		[AcctNum],
		-- [DivCode],
		-- [UniCode],
		[Lname],
		[Fname],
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
		-- [Reserved19],
		[Marital],
		-- [CountryCode],
		-- [RevisionFlag],
		-- [QECode],
		-- [QEDate],
		-- [BenTermDt],
		-- [PaidThruDate],
		-- [EmplNum],
		-- [EventType],
		-- [Reserved29],
		-- [FSAAmount],
		-- [Reserved31],
		[HireDate],
		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		-- [DentCar],
		-- [DentOpt],
		-- [DentFamStat],
		-- [Filler39],
		[EmployeesLastName],
		[EmployeesFirstName],
		[EmployeesMiddleInitial],
		-- [Reserved43],
		[WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved46],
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
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'1',                                                      -- [RecType]
				'362317983',                                                      -- [AcctNum]
				-- P.[DivCode],                                                      -- [DivCode]
				-- P.[UniCode],                                                      -- [UniCode]
				P.[LastName],                                                        -- [Lname]
				P.[FirstName],                                                        -- [Fname]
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
				-- P.[Reserved19],                                                   -- [Reserved19]
				P.[eeMaritalStatusID],                                                      -- [Marital]
				-- P.[CountryCode],                                                  -- [CountryCode]
				-- P.[RevisionFlag],                                                 -- [RevisionFlag]
				-- P.[QECode],                                                       -- [QECode]
				-- P.[QEDate],                                                       -- [QEDate]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThruDate],                                                 -- [PaidThruDate]
				-- P.[EmplNum],                                                      -- [EmplNum]
				-- P.[EventType],                                                    -- [EventType]
				-- P.[Reserved29],                                                   -- [Reserved29]
				-- P.[FSAAmount],                                                    -- [FSAAmount]
				-- P.[Reserved31],                                                   -- [Reserved31]
				P.[HireDate],                                                     -- [HireDate]
				-- P.[MedCar],                                                       -- [MedCar]
				-- P.[MedOpt],                                                       -- [MedOpt]
				-- P.[MedFamStat],                                                   -- [MedFamStat]
				-- P.[DentCar],                                                      -- [DentCar]
				-- P.[DentOpt],                                                      -- [DentOpt]
				-- P.[DentFamStat],                                                  -- [DentFamStat]
				-- P.[Filler39],                                                     -- [Filler39]
				P.[LastName],                                            -- [EmployeesLastName]
				P.[FirstName],                                           -- [EmployeesFirstName]
				P.[MiddleName],                                       -- [EmployeesMiddleInitial]
				-- P.[Reserved43],                                                   -- [Reserved43]
				P.[HireDate],                                                  -- [WaitBeginDt]
				-- P.[MedCovDt],                                                     -- [MedCovDt]
				-- P.[Reserved46],                                                   -- [Reserved46]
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
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NULL								--	Employee
				INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID]			=	P.[EmployersID]
																	AND PC.[PersonsID]				= 	P.[PersonsID]
																	AND	PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PC.[OptionsID]			= 	PDCC.[OptionsID]
																	AND	PC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
																	--	Use cobra_flag if you want all products
																	AND	PROD.[COBRA_FLAG]	=	1
		WHERE 	P.[mapJobsID] 				= 	@intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg

		
/************************************************************
		Insert the Data into DataOutWheelsC10COBRACeridianPart
		Dependent
************************************************************/
SET @varLogMsg = 'Insert the Data into DataOutWheelsC10COBRACeridianPart - Dependent'

INSERT	INTO DataOutWheelsC10COBRACeridianPart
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
		[RecType],
		[AcctNum],
		-- [DivCode],
		-- [UniCode],
		[Lname],
		[Fname],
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
		-- [Reserved19],
		[Marital],
		-- [CountryCode],
		-- [RevisionFlag],
		-- [QECode],
		-- [QEDate],
		-- [BenTermDt],
		-- [PaidThruDate],
		-- [EmplNum],
		-- [EventType],
		-- [Reserved29],
		-- [FSAAmount],
		-- [Reserved31],
		[HireDate],
		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		-- [DentCar],
		-- [DentOpt],
		-- [DentFamStat],
		-- [Filler39],
		[EmployeesLastName],
		[EmployeesFirstName],
		[EmployeesMiddleInitial],
		-- [Reserved43],
		[WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved46],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		[AdditionalInformation],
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
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				'1',                                                      -- [RecType]
				'362317983',                                                      -- [AcctNum]
				-- P.[DivCode],                                                      -- [DivCode]
				-- P.[UniCode],                                                      -- [UniCode]
				D.[LastName],                                                        -- [Lname]
				D.[FirstName],                                                        -- [Fname]
				D.[MiddleName],                                                           -- [MI]
				[Street1] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address]
					END,															-- [Street1]
				[Street2] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address2]
					END,															-- [Street2]
				[City] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[City]
					END,															-- [City]
				[State] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[State]
					END,															-- [State]
				[Zip] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Zip]
					END,															-- [Zip]
				[HomePhone] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[HomePhone]
					END,															-- [Zip]
				D.[eeGenderID],                                                       -- [Gender]
				D.[SSN],                                                          -- [SSN]
				D.[DateOfBirth],                                                          -- [DOB]
				P.[SSN],                                                         -- [ESSN]
				D.[eeDependentRelationID],                                                         -- [Relt]
				-- P.[Reserved19],                                                   -- [Reserved19]
				D.[eeMaritalStatusID],                                                      -- [Marital]
				-- P.[CountryCode],                                                  -- [CountryCode]
				-- P.[RevisionFlag],                                                 -- [RevisionFlag]
				-- P.[QECode],                                                       -- [QECode]
				-- P.[QEDate],                                                       -- [QEDate]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThruDate],                                                 -- [PaidThruDate]
				-- P.[EmplNum],                                                      -- [EmplNum]
				-- P.[EventType],                                                    -- [EventType]
				-- P.[Reserved29],                                                   -- [Reserved29]
				-- P.[FSAAmount],                                                    -- [FSAAmount]
				-- P.[Reserved31],                                                   -- [Reserved31]
				P.[HireDate],                                                     -- [HireDate]
				-- P.[MedCar],                                                       -- [MedCar]
				-- P.[MedOpt],                                                       -- [MedOpt]
				-- P.[MedFamStat],                                                   -- [MedFamStat]
				-- P.[DentCar],                                                      -- [DentCar]
				-- P.[DentOpt],                                                      -- [DentOpt]
				-- P.[DentFamStat],                                                  -- [DentFamStat]
				-- P.[Filler39],                                                     -- [Filler39]
				P.[LastName],                                            -- [EmployeesLastName]
				P.[FirstName],                                           -- [EmployeesFirstName]
				P.[MiddleName],                                       -- [EmployeesMiddleInitial]
				-- P.[Reserved43],                                                   -- [Reserved43]
				P.[HireDate],                                                  -- [WaitBeginDt]
				-- P.[MedCovDt],                                                     -- [MedCovDt]
				-- P.[Reserved46],                                                   -- [Reserved46]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				D.[eeGenderID],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NOT NULL								--	Employee
				INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID]			=	P.[EmployersID]
																	AND PC.[PersonsID]				= 	P.[PersonsID]
																	AND	PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PC.[OptionsID]			= 	PDCC.[OptionsID]
																	AND	PC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
																	--	Use cobra_flag if you want all products
																	AND	PROD.[COBRA_FLAG]	=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	-- AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN Dependents50 AS D 						ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[DependentsID] 			=	PDCC.[DependentsID]
																	AND	D.[PersonsID] NOT IN
																		(
																			SELECT	DISTINCT
																					PersonsID
																			FROM	DataOutWheelsC10COBRACeridianPart
																			WHERE	[mapJobsID] = @intJobsID
																		)
		WHERE 	P.[mapJobsID] 				= 	@intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg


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
/************************************************************
		Insert the Data into DataOutWheelsC10COBRACeridianDep
************************************************************/
SET @varLogMsg = 'Insert the Data into DataOutWheelsC10COBRACeridianDep'

INSERT	INTO DataOutWheelsC10COBRACeridianDep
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
		[RecType],
		[PartSSN],
		[SSN],
		[Lname],
		[Fname],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Relt],
		[Gender],
		-- [Reserved14],
		[DOB],
		[CountryCode],
		-- [Reserved17],
		[MedCov],
		[DentCov],
		-- [Filler20],
		-- [WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved23],
		-- [Filler24],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		[AdditionalInformation],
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
				@intFileLoadLogID,   -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				'2',                                                      -- [RecType]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [Lname]
				D.[FirstName],                                                        -- [Fname]
				D.[MiddleName],                                                           -- [MI]
				[Street1] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address]
					END,															-- [Street1]
				[Street2] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address2]
					END,															-- [Street2]
				[City] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[City]
					END,															-- [City]
				[State] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[State]
					END,															-- [State]
				[Zip] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Zip]
					END,															-- [Zip]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                       -- [Gender]
				-- P.[Reserved14],                                                   -- [Reserved14]
				D.[DateOfBirth],                                                          -- [DOB]
				[CountryCode] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN P.[Country]
						WHEN 0 THEN D.[Country]
					END,															-- [Zip]
				-- P.[Reserved17],                                                   -- [Reserved17]
				'N',                                                       -- [MedCov]
				'N',                                                      -- [DentCov]
				-- P.[Filler20],                                                     -- [Filler20]
				-- P.[WaitBeginDt],                                                  -- [WaitBeginDt]
				-- P.[MedCovDt],                                                     -- [MedCovDt]
				-- P.[Reserved23],                                                   -- [Reserved23]
				-- P.[Filler24],                                                     -- [Filler24]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				D.[eeGenderID],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NOT NULL							--	Dependent
				INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID]			=	P.[EmployersID]
																	AND PC.[PersonsID]				= 	P.[PersonsID]
																	AND	PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PC.[OptionsID]			= 	PDCC.[OptionsID]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
																	--	Use cobra_flag if you want all products
																	AND		PROD.[COBRA_FLAG]	=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	-- AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID]				= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN
																		(
																			SELECT	DISTINCT
																					[DependentsMapperID]
																			FROM	DataOutWheelsC10COBRACeridianPart
																			WHERE	[mapJobsID] = @intJobsID
																			AND		[DependentsMapperID] IS NOT NULL
																		)
				INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID]			=	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
																	AND DC.[PersonsCoverageID]		= 	PC.[PersonsCoverageID]
																	AND	DC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
		WHERE 	P.[mapJobsID] 			= 	@intJobsID
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg


/************************************************************
		Populate coverage data for DataOutWheelsC10COBRACeridianPart
		Medical - Employee
************************************************************/
SET @varLogMsg = 'Populate Medical data for DataOutWheelsC10COBRACeridianPart - Employee'

UPDATE	DO
SET		[QECode]		=	PDCC.[eeEventsID],
		[QEDate]		=	PDCC.[EventDate],
		[BenTermDt]		=	PDCC.[CoverageEndDate],
		[EventType]		=	PDCC.[eeEventsID],
		[MedCar]		=	OPT.[EmployerKey],
		[MedOpt]		=	OPT.[EmployerKey],
		[MedFamStat]	=	PDCC.[eeCoverageLevelsID],
		[MedCovDt]		=	PC.[CoverageBeginDate]
FROM	DataOutWheelsC10COBRACeridianPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NULL							--	Dependent
		INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND	PC.[EmployersID]	=	PDCC.[EmployersID]
															AND PC.[PersonsID]		= 	PDCC.[PersonsID]
															AND	PC.[ProductsID] 	= 	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'1'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]	=	PDCC.[EmployersID]
															AND OPT.[ProductsID]	=	PDCC.[ProductsID]
															AND	OPT.[OptionsID]		= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg


/************************************************************
		Populate coverage data for DataOutWheelsC10COBRACeridianPart
		Dental - Employee
************************************************************/
SET @varLogMsg = 'Populate Dental data for DataOutWheelsC10COBRACeridianPart - Employee'

UPDATE	DO
SET		[QECode]		=	PDCC.[eeEventsID],
		[QEDate]		=	PDCC.[EventDate],
		[BenTermDt]		=	PDCC.[CoverageEndDate],
		[EventType]		=	PDCC.[eeEventsID],
		[DentCar]		=	OPT.[EmployerKey],
		[DentOpt]		=	OPT.[EmployerKey],
		[DentFamStat]	=	PDCC.[eeCoverageLevelsID]
FROM	DataOutWheelsC10COBRACeridianPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NULL							--	Dependent
		INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND	PC.[EmployersID]	=	PDCC.[EmployersID]
															AND PC.[PersonsID]		= 	PDCC.[PersonsID]
															AND	PC.[ProductsID] 	= 	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'2'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]	=	PDCC.[EmployersID]
															AND OPT.[ProductsID]	=	PDCC.[ProductsID]
															AND	OPT.[OptionsID]		= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg


/************************************************************
		Populate coverage data for DataOutWheelsC10COBRACeridianPart
		FSA - Employee
************************************************************/
SET @varLogMsg = 'Populate FSA data for DataOutWheelsC10COBRACeridianPart - Employee'

UPDATE	DO
SET		[FSAAmount]		=	
			CASE
				WHEN OPT.[OptOutFlag] = 0 THEN (PC.[GoalAmount] / 12)
				ELSE '0.00'
			END
FROM	DataOutWheelsC10COBRACeridianPart AS DO
		INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'19'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]	=	PC.[EmployersID]
															AND OPT.[ProductsID]	=	PC.[ProductsID]
															AND	OPT.[OptionsID]		= 	PC.[OptionsID]
															AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg


/************************************************************
		Populate coverage data for DataOutWheelsC10COBRACeridianPart
		Medical - Dependent
************************************************************/
SET @varLogMsg = 'Populate Medical data for DataOutWheelsC10COBRACeridianPart - Dependent'

UPDATE	DO
SET		[QECode]		=	PDCC.[eeEventsID],
		[QEDate]		=	PDCC.[EventDate],
		[BenTermDt]		=	PDCC.[CoverageEndDate],
		[EventType]		=	PDCC.[eeEventsID],
		[MedCar]		=	OPT.[EmployerKey],
		[MedOpt]		=	OPT.[EmployerKey],
		[MedFamStat]	=	PDCC.[eeCoverageLevelsID],
		[MedCovDt]		=	DC.[CoverageBeginDate]
FROM	DataOutWheelsC10COBRACeridianPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 		= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] 	IS 	NOT NULL							--	Dependent
		INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 			= 	PDCC.[mapJobsID]
															AND	PC.[EmployersID]		=	PDCC.[EmployersID]
															AND PC.[PersonsID]			= 	PDCC.[PersonsID]
															AND	PC.[ProductsID] 		= 	PDCC.[ProductsID]
		INNER JOIN Dependents50	AS D						ON	D.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	D.[PersonsID] 			= 	DO.[PersonsID]
															AND	D.[MapperID]			=	DO.[DependentsMapperID]
		INNER JOIN DependentCoverage50 AS DC 				ON 	DC.[mapJobsID] 			= 	PDCC.[mapJobsID]
															AND	DC.[EmployersID]		=	PDCC.[EmployersID]
															AND DC.[DependentsID]		= 	PDCC.[DependentsID]
															AND	DC.[PersonsCoverageID] 	= 	PC.[PersonsCoverageID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]		=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]		= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'1'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
															AND OPT.[ProductsID]		=	PDCC.[ProductsID]
															AND	OPT.[OptionsID]			= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg


/************************************************************
		Populate coverage data for DataOutWheelsC10COBRACeridianPart
		Dental - Dependent
************************************************************/
SET @varLogMsg = 'Populate Medical data for DataOutWheelsC10COBRACeridianPart - Dependent'

UPDATE	DO
SET		[QECode]		=	PDCC.[eeEventsID],
		[QEDate]		=	PDCC.[EventDate],
		[BenTermDt]		=	PDCC.[CoverageEndDate],
		[EventType]		=	PDCC.[eeEventsID],
		[DentCar]		=	OPT.[EmployerKey],
		[DentOpt]		=	OPT.[EmployerKey],
		[DentFamStat]	=	PDCC.[eeCoverageLevelsID]
FROM	DataOutWheelsC10COBRACeridianPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 		= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] 	IS 	NOT NULL							--	Dependent
		INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 			= 	PDCC.[mapJobsID]
															AND	PC.[EmployersID]		=	PDCC.[EmployersID]
															AND PC.[PersonsID]			= 	PDCC.[PersonsID]
															AND	PC.[ProductsID] 		= 	PDCC.[ProductsID]
		INNER JOIN Dependents50	AS D						ON	D.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	D.[PersonsID] 			= 	DO.[PersonsID]
															AND	D.[MapperID]			=	DO.[DependentsMapperID]
		INNER JOIN DependentCoverage50 AS DC 				ON 	DC.[mapJobsID] 			= 	PDCC.[mapJobsID]
															AND	DC.[EmployersID]		=	PDCC.[EmployersID]
															AND DC.[DependentsID]		= 	PDCC.[DependentsID]
															AND	DC.[PersonsCoverageID] 	= 	PC.[PersonsCoverageID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]		=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]		= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'2'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
															AND OPT.[ProductsID]		=	PDCC.[ProductsID]
															AND	OPT.[OptionsID]			= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg


/************************************************************
		Populate coverage data for DataOutWheelsC10COBRACeridianPart
		FSA - Dependent
************************************************************/
SET @varLogMsg = 'Populate FSA data for DataOutWheelsC10COBRACeridianPart - Dependent'

UPDATE	DO
SET		[FSAAmount]		=	
			CASE
				WHEN OPT.[OptOutFlag] = 0 THEN (PC.[GoalAmount] / 12)
				ELSE '0.00'
			END
FROM	DataOutWheelsC10COBRACeridianPart AS DO
		INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN Dependents50	AS D						ON	D.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	D.[PersonsID] 		= 	DO.[PersonsID]
															AND	D.[MapperID]		=	DO.[DependentsMapperID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'19'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]	=	PC.[EmployersID]
															AND OPT.[ProductsID]	=	PC.[ProductsID]
															AND	OPT.[OptionsID]		= 	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg


/************************************************************
		Populate coverage data for DataOutWheelsC10COBRACeridianDep
		Medical - Dependent
************************************************************/
SET @varLogMsg = 'Populate Medical data for DataOutWheelsC10COBRACeridianDep'

UPDATE	DO
SET		[MedCov]		=	'Y',
		[WaitBeginDt]	=	
			CASE
				WHEN DATEDIFF(d, PC.[CoverageBeginDate], DC.[CoverageBeginDate]) = 0 THEN P.[HireDate]
				ELSE DC.[CoverageBeginDate]
			END,
		[MedCovDt]		=	PDCC.[CoverageEndDate]
FROM	DataOutWheelsC10COBRACeridianDep AS DO
		INNER JOIN Persons50 AS P 							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
															AND P.[PersonsID]			= 	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 		= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] 	IS 	NOT NULL							--	Dependent
		INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 			= 	PDCC.[mapJobsID]
															AND	PC.[EmployersID]		=	PDCC.[EmployersID]
															AND PC.[PersonsID]			= 	PDCC.[PersonsID]
															AND	PC.[ProductsID] 		= 	PDCC.[ProductsID]
		INNER JOIN Dependents50	AS D						ON	D.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	D.[PersonsID] 			= 	DO.[PersonsID]
															AND	D.[MapperID]			=	DO.[DependentsMapperID]
		INNER JOIN DependentCoverage50 AS DC 				ON 	DC.[mapJobsID] 			= 	PDCC.[mapJobsID]
															AND	DC.[EmployersID]		=	PDCC.[EmployersID]
															AND DC.[DependentsID]		= 	PDCC.[DependentsID]
															AND	DC.[PersonsCoverageID] 	= 	PC.[PersonsCoverageID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]		=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]		= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'1'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
															AND OPT.[ProductsID]		=	PDCC.[ProductsID]
															AND	OPT.[OptionsID]			= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg


/************************************************************
		Populate coverage data for DataOutWheelsC10COBRACeridianDep
		Dental - Dependent
************************************************************/
SET @varLogMsg = 'Populate Dental data for DataOutWheelsC10COBRACeridianDep'

UPDATE	DO
SET		[DentCov]	=	'Y'
FROM	DataOutWheelsC10COBRACeridianDep AS DO
		INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 			= 	DO.[mapJobsID]
															AND PC.[PersonsID]			= 	DO.[PersonsID]
		INNER JOIN Dependents50	AS D						ON	D.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	D.[PersonsID] 			= 	DO.[PersonsID]
															AND	D.[MapperID]			=	DO.[DependentsMapperID]
		INNER JOIN DependentCoverage50 AS DC 				ON 	DC.[mapJobsID] 			= 	PC.[mapJobsID]
															AND	DC.[EmployersID]		=	PC.[EmployersID]
															AND DC.[DependentsID]		= 	D.[DependentsID]
															AND	DC.[PersonsCoverageID] 	= 	PC.[PersonsCoverageID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]		=	PC.[EmployersID]
															AND	PROD.[ProductsID]		= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'2'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varSPName, @varLogMsg


RETURN


ERRORHANDLER:
	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 

go
dba.stagetodbo
go
