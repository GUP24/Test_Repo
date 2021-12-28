create procedure stage.sp_DATAOUT_Marakon_C05_COBRA_FlexAmerica_NEW 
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

Authors	:	Richard W Collins			11/29/2004

History:	Richard W Collins			11/29/2004

			Thuy Bui					04/12/2006	TD #1231
													Dawn Caldwell <dcaldwell>, 4/12/2006: 
													Thuy - Per the carrier, coverage end date + one day is correct, 
													not event date + 1 day. Please update the interface. Thanks. 
			
			Thuy Bui					07/25/2006	TD #1536, Marakon C05 - Mapping missing for coverage level id

			Thuy Bui					08/03/2005	Added eeEventsID = 67
			
			Richard W Collins			05/03/2006	Per TD #1166 (BAEDI) and ITG #37427

													ISD 2006.02 Changes

													Updated dental product in file format.  In 2005 medical and dental were bundled. 
													In 2006, they were unbundled Subsequently, dental cobra records now need to be sent independent of the medical records

			Thuy Bui					08/16/2006	TD #1536
													Marakon C05 - Mapping missing for coverage level id
													Increase # of dependents to 20
													
Notes:		Richard's notes:
			1) Passes used to populate data:
				a) First pass: get all COBRA information for participant store in DataOutMarakonC05FlexAmericaCOBRA table.
					DependentsID would be null.  This will be for Events 22 (Class Change) and 36 (Termination) and 
					the employee is the primary insured, with all dependents listed in the family fields.

				b) Second pass: 
					1.  Get all COBRA information for dependent Spouses and store in DataOutMarakonC05FlexAmericaCOBRA table.
						DependentsID would not be null.  This is for Cobra Events 11 (Divorce),15 (Dep. Loss of Elig) and 
						37 (Death) where the spouse is the primary and all children are listed in Family fields.

					2.  Get all COBRA information for dependent childrens and store in DataOutMarakonC05FlexAmericaCOBRA table.
						DependentsID would not be null.  This is for Death Event (37) where there is no Spouse
						and all children are listed as the primary insured with no data in the family fields. 

				c) Third pass: get all COBRA information for dependent of people that eligible for COBRA due to certain
					events like Death, Termination, Class Change, ... that we have not reported already. Certain client
					will request that we report these dependent as participant.
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL 		varchar(1000)

/*
	DECLARE @intEmployersID 	as int
	DECLARE	@intJobsID 		as int
	DECLARE	@intFileLoadLogID	as int
	
	SET @intEmployersID 		= 66
	SET @intJobsID			= 624
	SET @intFileLoadLogID 		= -1
*/

SET NOCOUNT ON


/************************************************************
		Purge old data from table(s)
************************************************************/
DELETE
FROM	DataOutMarakonC05FlexAmericaCOBRA
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
	PASS A.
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
		Product = 1 (Medical / Dental), Product 19 = FSA
************************************************************/
INSERT	INTO DataOutMarakonC05FlexAmericaCOBRA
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
		[PrimaryInsuredsSSN],
		[CompanyName],
		[BranchCode],
		[PrimaryInsuredLastName],
		[PrimaryInsuredFirstName],
		[PrimaryInsuredMiddleName],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleName],
		[PrimaryInsuredGender],
		[Filler11],
		[PrimaryInsuredDateofBirth],
		[FirstDayafterLossCoverage],
		[QualifyingEventDate],
		[QualifyingEventNumber],
		[EventNotificationDate],
		[Address1],
		[Address2],
		[City],
		[State],
		[Zip],
		[Phone],
		[EmployeeID],
		[EmployeeDateofHire],
		[HealthCareFlexibleSpendingAccountAmount],
	--	[ProductBAFFCode],
	--	[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
	--	[CampusProductsID],
	--	[CampusOptionsID],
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
				P.[SSN],                                           -- [PrimaryInsuredsSSN]
				'Marakon Associates',                                                  -- [CompanyName]
				NULL,                                                   -- [BranchCode]
				P.[LastName],                                                     -- [LastName]
				P.[FirstName],                                                    -- [FirstName]
				P.[MiddleName],                                                   -- [MiddleName]
				NULL,                                                      -- [Filler7]
				NULL,                                                      -- [Filler8]
				NULL,                                                      -- [Filler9]
				P.[eeGenderID],                                                       -- [Gender]
				NULL,                                                     -- [Filler11]
				P.[DateofBirth],                                                  -- [DateofBirth]
				-- DateAdd(day, 1, PDCC.[EventDate]),                                    -- [FirstDayafterLossCoverage] (EventDate + 1)
				DATEADD(day, 1, PDCC.[CoverageEndDate]),                                    -- [FirstDayafterLossCoverage] (EventDate + 1)
				PDCC.[EventDate],                                          -- [QualifyingEventDate]
				PDCC.[eeEventsID],                                        -- [QualifyingEventNumber]
				GetDate(),                                        -- [EventNotificationDate]
				P.[Address],                                                     -- [Address1]
				P.[Address2],                                                     -- [Address2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[HomePhone],          -- [Phone]
				NULL,                                                   -- [EmployeeID]
				P.[HireDate],                                           -- [EmployeeDateofHire]
				NULL,	--	PC.[GoalAmount], 	                     -- [HealthCareFlexibleSpendingAccountAmount]
			--	PROD.[EmployerKey],                                              -- [ProductBAFFCode]
			--	OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				NULL,                                        -- [CoverageLevelBAFFCode]
				'PASS A', --NULL,                                        -- [AdditionalInformation]
			--	NULL,                                             -- [CampusProductsID]
			--	NULL,                                              -- [CampusOptionsID]
				NULL,                                     -- [CampuseeCoverageLevelsID]
				1,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 		= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]		= 	P.[EmployersID]
																	AND	PDCC.[PersonsID] 		= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 	IS 	NULL			--	Employee
		WHERE 	P.[mapJobsID] 	= 	@intJobsID
)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
	PASS B part 1 and 2
		Populate Dependent table with data from COBRA table
			Certain coverage(s)
			DependentsID from the COBRA table will not be null
			We need to store additionnal information such as:
				ProductsID
				TableRecordID
				CoverageEndDate
			for each product in the DataOut table
		We will error out children who have spouse as the primary Ins. later
************************************************************/
INSERT 	INTO DataOutMarakonC05FlexAmericaCOBRA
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
		[PrimaryInsuredsSSN],
		[CompanyName],
		[BranchCode],
		[PrimaryInsuredLastName],
		[PrimaryInsuredFirstName],
		[PrimaryInsuredMiddleName],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleName],
		[PrimaryInsuredGender],
		[Filler11],
		[PrimaryInsuredDateofBirth],
		[FirstDayafterLossCoverage],
		[QualifyingEventDate],
		[QualifyingEventNumber],
		[EventNotificationDate],
		[Address1],
		[Address2],
		[City],
		[State],
		[Zip],
		[Phone],
		[EmployeeID],
		[EmployeeDateofHire],
		[HealthCareFlexibleSpendingAccountAmount],
	--	[ProductBAFFCode],
	--	[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[IsSpouse],	
	--	[CampusProductsID],
	--	[CampusOptionsID],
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
				P.[MapperID],        -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				CASE WHEN ISNULL(D.[SSN],'') = ''
					THEN	'999-99-9999'
					ELSE	D.[SSN]
				END,                                           -- [PrimaryInsuredsSSN]
				'Marakon Associates',                                                  -- [CompanyName]
				NULL,                                                   -- [BranchCode]
				D.[LastName],                                                     -- [PrimaryLastName]
				D.[FirstName],                                                    -- [PrimaryFirstName]
				D.[MiddleName],                                                   -- [PrimaryMiddleName]
				P.[LastName],                                                      -- [EmployeeLastName]
				P.[FirstName],                                                      -- [EmployeeFirstName]
				P.[MiddleName],                                                      -- [EmployeeMiddleName]
				D.[eeGenderID],                                                       -- [Gender]
				NULL,                                                     -- [Filler11]
				D.[DateofBirth],                                                  -- [DateofBirth]
				-- DateAdd(day,1, PDCC.[EventDate]),                                    -- [FirstDayafterLossCoverage] (EventDate + 1)
				DATEADD(day, 1, PDCC.[CoverageEndDate]),                                    -- [FirstDayafterLossCoverage] (EventDate + 1)
				PDCC.[EventDate],                                          -- [QualifyingEventDate]
				PDCC.[eeEventsID],                                        -- [QualifyingEventNumber]
				GetDate(),                                        -- [EventNotificationDate]
				[Address] = 
					CASE D.[SameAddressAsPerson]
								WHEN 1 THEN P.[Address]
								WHEN 0 THEN D.[Address]
					END,                                                                            -- [Address1]
				[Address2] = 
					CASE D.[SameAddressAsPerson]
								WHEN 1 THEN P.[Address2]
								WHEN 0 THEN D.[Address2]
					END,                                                                            -- [Address2]
				[City] =
					CASE D.[SameAddressAsPerson]
								WHEN 1 THEN P.[City]
								WHEN 0 THEN D.[City]
					END,                                                                            -- [City]
				[State] = 
					CASE D.[SameAddressAsPerson]
								WHEN 1 THEN P.[State]
								WHEN 0 THEN D.[State]
					END,                                                                            -- [State]
				[Zip] = 
					CASE D.[SameAddressAsPerson]
								WHEN 1 THEN P.[Zip]
								WHEN 0 THEN D.[Zip]
					END,                                                                                        -- [Zip]
				D.[HomePhone],                                                  -- [Phone]
				NULL,                                                   -- [EmployeeID]
				P.[HireDate],                                           -- [EmployeeDateofHire]
				NULL, --PC.[GoalAmount],                                 -- [HealthCareFlexibleSpendingAccountAmount]
			--	PROD.[EmployerKey],                                              -- [ProductBAFFCode]
			--	OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				NULL,                                        -- [CoverageLevelBAFFCode]
				'Pass B', --NULL,                                        -- [AdditionalInformation]
				CASE	D.[eeDependentRelationID]
					WHEN 2 	THEN	1	--Spouse
					WHEN 8 	THEN	1	--Domestic Partner
					ELSE 0
				END,							--[IsSpouse]
			--	PROD.[ProductsID],                                             -- [CampusProductsID]
			--	OPT.[OptionsID],                                              -- [CampusOptionsID]
				NULL,       -- [CampuseeCoverageLevelsID]
				1,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON 	PDCC.[mapJobsID] 	= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]	=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 	= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] IS 	NOT NULL							--	Dependent
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]		= 	P.[mapJobsID]
																	AND	D.[EmployersID]		=	P.[EmployersID]
																	AND	D.[PersonsID]		= 	P.[PersonsID]
																	AND	D.[DependentsID]	=	PDCC.[DependentsID]
		WHERE 	P.[mapJobsID] 	= 	@intJobsID
		AND		P.[MapperID] NOT IN
				(
					SELECT	
							DISTINCT
							[PersonsMapperID]
					FROM	DataOutMarakonC05FlexAmericaCOBRA AS DO
					WHERE	[mapJobsID] = @intJobsID
				)
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
PASS C - Missing dependent information from Cobra Table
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
INSERT INTO DataOutMarakonC05FlexAmericaCOBRA(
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
		[PrimaryInsuredsSSN],
		[CompanyName],
		[BranchCode],
		[PrimaryInsuredLastName],
		[PrimaryInsuredFirstName],
		[PrimaryInsuredMiddleName],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleName],
		[PrimaryInsuredGender],
		[Filler11],
		[PrimaryInsuredDateofBirth],
		[FirstDayafterLossCoverage],
		[QualifyingEventDate],
		[QualifyingEventNumber],
		[EventNotificationDate],
		[Address1],
		[Address2],
		[City],
		[State],
		[Zip],
		[Phone],
		[EmployeeID],
		[EmployeeDateofHire],
		[HealthCareFlexibleSpendingAccountAmount],
	--	[ProductBAFFCode],
	--	[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[IsSpouse],
		--	[CampusProductsID],
		--	[CampusOptionsID],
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
				CASE WHEN	ISNULL(D.[SSN],'') = ''
							THEN	'999-99-9999'
							ELSE	D.[SSN]
				END,                          -- [PrimaryInsuredsSSN]
				'Marakon Associates',                                                  -- [CompanyName]
				NULL,                                                   -- [BranchCode]
				D.[LastName],                                                     -- [PrimaryLastName]
				D.[FirstName],                                                    -- [PrimaryFirstName]
				D.[MiddleName],                                                   -- [PrimaryMiddleName]
				P.[LastName],                                                      -- [EmployeeLastName]
				P.[FirstName],                                                      -- [EmployeeFirstName]
				P.[MiddleName],                                                      -- [EmployeeMiddleName]
				D.[eeGenderID],                                                       -- [Gender]
				NULL,                                                     -- [Filler11]
				D.[DateofBirth],                                                  -- [DateofBirth]
				-- DateAdd(day,1, PDCC.[EventDate]),                                    -- [FirstDayafterLossCoverage] (EventDate + 1)
				DATEADD(day, 1, PDCC.[CoverageEndDate]),                                    -- [FirstDayafterLossCoverage] (EventDate + 1)
				PDCC.[EventDate],                                          -- [QualifyingEventDate]
				PDCC.[eeEventsID],                                        -- [QualifyingEventNumber]
				GetDate(),                                        -- [EventNotificationDate]
				[Address] = 
					CASE D.[SameAddressAsPerson]
								WHEN 1 THEN P.[Address]
								WHEN 0 THEN D.[Address]
					END,                                                                            -- [Address1]
				[Address2] = 
					CASE D.[SameAddressAsPerson]
								WHEN 1 THEN P.[Address2]
								WHEN 0 THEN D.[Address2]
					END,                                                                            -- [Address2]
				[City] =
					CASE D.[SameAddressAsPerson]
								WHEN 1 THEN P.[City]
								WHEN 0 THEN D.[City]
					END,                                                                            -- [City]
				[State] = 
					CASE D.[SameAddressAsPerson]
								WHEN 1 THEN P.[State]
								WHEN 0 THEN D.[State]
					END,                                                                            -- [State]
				[Zip] = 
					CASE D.[SameAddressAsPerson]
								WHEN 1 THEN P.[Zip]
								WHEN 0 THEN D.[Zip]
					END,                                                                                        -- [Zip]
				D.[HomePhone],                                                  -- [Phone]
				NULL,                                                   -- [EmployeeID]
				P.[HireDate],                                           -- [EmployeeDateofHire]
				NULL, --PC.[GoalAmount],                                 -- [HealthCareFlexibleSpendingAccountAmount]
			--	PROD.[EmployerKey],                                              -- [ProductBAFFCode]
			--	OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				NULL,                                        -- [CoverageLevelBAFFCode]
				'Pass C', --NULL,                                        -- [AdditionalInformation]
				CASE	D.[eeDependentRelationID]
					WHEN 2 	THEN	1	--Spouse
					WHEN 8 	THEN	1	--Domestic Partner
					ELSE 0
				END,							--[IsSpouse]
				--	PROD.[ProductsID],                                             -- [CampusProductsID]
				--	OPT.[OptionsID],                                              -- [CampusOptionsID]
				NULL,                                     -- [CampuseeCoverageLevelsID]
				1,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                      -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 		
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 	= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]	=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 	= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] IS 	NULL						--	Dependent
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]		= 	P.[mapJobsID]
																	AND	D.[EmployersID]		=	P.[EmployersID]
																	AND	D.[PersonsID]		= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN 
																		(
																			SELECT	DISTINCT 
																					[DependentsMapperID]
																			FROM   	DataOutMarakonC05FlexAmericaCOBRA
																			WHERE	[mapJobsID]				= 	@intJobsID
																			AND		[DependentsMapperID] 	IS 	NOT NULL
																		)
		WHERE 	P.[mapJobsID]	= 	@intJobsID
		AND		P.[MapperID] NOT IN 
				(
					SELECT	DISTINCT 
							[PersonsMapperID]
					FROM   	DataOutMarakonC05FlexAmericaCOBRA
					WHERE	[mapJobsID]				= 	@intJobsID
				)
		)
		

-- Create Temp Table to hold Dependent Data
create table #Dependents 
	(
	PersonsID 			int,
	PersonsMapperID 	uniqueidentifier,
	DependentsID 		int,
	DependentsMapperID 	uniqueidentifier,
	DepSSN 				varchar(12),
	DepFirstName 		varchar(100),
	DepLastName 		varchar(100),
	DepMiddleName 		varchar(100),
	DepDateOfBirth 		varchar(25),
	DepRelation 		varchar(20),
	DepGender 			varchar(20),
	DepOrder 			int,
	IsSpouse 			int
	)

-- Fill the Temp Table for EE as Primary
insert into #Dependents	
	(
	PersonsID,
	PersonsMapperID,
	DependentsID,
	DependentsMapperID,
	DepSSN,
	DepFirstName,
	DepLastName,
	DepMiddleName,
	DepDateOfBirth,
	DepRelation,
	DepGender,
	IsSpouse
	)
	select 	distinct
			P.PersonsID,
			P.MapperID,
			D.DependentsID,
			D.MapperID,
			D.SSN,
			D.FirstName,
			D.LastName,
			D.MiddleName,
			convert(varchar, D.DateOfBirth, 101),
			D.eeDependentRelationID,
			D.eeGenderID,
			case eeDependentRelationID 
				when 2 then 1 
				when 8 then 1 
				else 0 
			end
	FROM	DataOutMarakonC05FlexAmericaCOBRA DO
			INNER JOIN Persons50 P			ON	P.[MapperID] 	= 	DO.[MapperID]
											AND	P.[mapJobsID] 	= 	DO.[mapJobsID]
			INNER JOIN Dependents50	AS D	ON 	D.[mapJobsID]	= 	P.[mapJobsID]
											AND	D.[EmployersID]	= 	P.[EmployersID]
											AND	D.[PersonsID]	= 	P.[PersonsID]
	WHERE 	P.[mapJobsID] 			= @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


-- Fill the Temp Table for Spouse as Primary
INSERT 	INTO #Dependents	
		(
		PersonsID,
		PersonsMapperID,
		DependentsID,
		DependentsMapperID,
		DepSSN,
		DepFirstName,
		DepLastName,
		DepMiddleName,
		DepDateOfBirth,
		DepRelation,
		DepGender,
		IsSpouse
		)
		select 	distinct
				D.PersonsID,
				D.MapperID,
				D.DependentsID,
				D.MapperID,
				D.SSN,
				D.FirstName,
				D.LastName,
				D.MiddleName,
				convert(varchar, D.DateOfBirth, 101),
				D.eeDependentRelationID,
				D.eeGenderID,
				0
		FROM	DataOutMarakonC05FlexAmericaCOBRA DO
				INNER JOIN Dependents50	AS D	ON 	D.[mapJobsID]		= 	DO.[mapJobsID]
												AND	D.[mapEmployersID]	=	DO.[mapEmployersID]
												AND	D.[MapperID]		= 	DO.[DependentsMapperID]
		WHERE 	D.[mapJobsID] = @intJobsID
		AND		D.eeDependentRelationID != 2


-- Loop through records and set the Sort Order
declare @i int

set @i = 1

while @i <= 20
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Dependents t
				join 	(
							select 	t.PersonsID, 
									'MinDependentsID' = min(t.DependentsID)
							from 	#Dependents t
							where 	t.DepOrder is null
--							and		t.IsSpouse = 0
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.DependentsID 	= 	a.MinDependentsID
		set @i = @i + 1
	end


-- UPDATE the Dependent Fields with the NON-SPOUSE data in the #Dependents temp table.
UPDATE 	DO
SET	
		[FamilyMember1Relationship] 	= t1.DepRelation,
		[FamilyMember1SSN] 				= t1.DepSSN,
		[FamilyMember1LastName]			= t1.DepLastName,
		[FamilyMember1FirstName]		= t1.DepFirstName,
		[FamilyMember1MiddleName]		= t1.DepMiddleName,
		[FamilyMember1Gender]	 		= t1.DepGender,
		[FamilyMember1DateofBirth]		= t1.DepDateOfBirth,

		[FamilyMember2Relationship] 	= t2.DepRelation,
		[FamilyMember2SSN] 				= t2.DepSSN,
		[FamilyMember2LastName]			= t2.DepLastName,
		[FamilyMember2FirstName]		= t2.DepFirstName,
		[FamilyMember2MiddleName]		= t2.DepMiddleName,
		[FamilyMember2Gender]	 		= t2.DepGender,
		[FamilyMember2DateofBirth]		= t2.DepDateOfBirth,

		[FamilyMember3Relationship] 	= t3.DepRelation,
		[FamilyMember3SSN] 				= t3.DepSSN,
		[FamilyMember3LastName]			= t3.DepLastName,
		[FamilyMember3FirstName]		= t3.DepFirstName,
		[FamilyMember3MiddleName]		= t3.DepMiddleName,
		[FamilyMember3Gender]	 		= t3.DepGender,
		[FamilyMember3DateofBirth]		= t3.DepDateOfBirth,

		[FamilyMember4Relationship] 	= t4.DepRelation,
		[FamilyMember4SSN] 				= t4.DepSSN,
		[FamilyMember4LastName]			= t4.DepLastName,
		[FamilyMember4FirstName]		= t4.DepFirstName,
		[FamilyMember4MiddleName]		= t4.DepMiddleName,
		[FamilyMember4Gender]	 		= t4.DepGender,
		[FamilyMember4DateofBirth]		= t4.DepDateOfBirth,

		[FamilyMember5Relationship] 	= t5.DepRelation,
		[FamilyMember5SSN] 				= t5.DepSSN,
		[FamilyMember5LastName]			= t5.DepLastName,
		[FamilyMember5FirstName]		= t5.DepFirstName,
		[FamilyMember5MiddleName]		= t5.DepMiddleName,
		[FamilyMember5Gender]	 		= t5.DepGender,
		[FamilyMember5DateofBirth]		= t5.DepDateOfBirth,

		[FamilyMember6Relationship] 	= t6.DepRelation,
		[FamilyMember6SSN] 				= t6.DepSSN,
		[FamilyMember6LastName]			= t6.DepLastName,
		[FamilyMember6FirstName]		= t6.DepFirstName,
		[FamilyMember6MiddleName]		= t6.DepMiddleName,
		[FamilyMember6Gender]	 		= t6.DepGender,
		[FamilyMember6DateofBirth]		= t6.DepDateOfBirth,

		[FamilyMember7Relationship] 	= t7.DepRelation,
		[FamilyMember7SSN] 				= t7.DepSSN,
		[FamilyMember7LastName]			= t7.DepLastName,
		[FamilyMember7FirstName]		= t7.DepFirstName,
		[FamilyMember7MiddleName]		= t7.DepMiddleName,
		[FamilyMember7Gender]	 		= t7.DepGender,
		[FamilyMember7DateofBirth]		= t7.DepDateOfBirth,

		[FamilyMember8Relationship] 	= t8.DepRelation,
		[FamilyMember8SSN] 				= t8.DepSSN,
		[FamilyMember8LastName]			= t8.DepLastName,
		[FamilyMember8FirstName]		= t8.DepFirstName,
		[FamilyMember8MiddleName]		= t8.DepMiddleName,
		[FamilyMember8Gender]	 		= t8.DepGender,
		[FamilyMember8DateofBirth]		= t8.DepDateOfBirth,

		[FamilyMember9Relationship] 	= t9.DepRelation,
		[FamilyMember9SSN] 				= t9.DepSSN,
		[FamilyMember9LastName]			= t9.DepLastName,
		[FamilyMember9FirstName]		= t9.DepFirstName,
		[FamilyMember9MiddleName]		= t9.DepMiddleName,
		[FamilyMember9Gender]	 		= t9.DepGender,
		[FamilyMember9DateofBirth]		= t9.DepDateOfBirth,

		[FamilyMember10Relationship] 	= t10.DepRelation,
		[FamilyMember10SSN] 			= t10.DepSSN,
		[FamilyMember10LastName]		= t10.DepLastName,
		[FamilyMember10FirstName]		= t10.DepFirstName,
		[FamilyMember10MiddleName]		= t10.DepMiddleName,
		[FamilyMember10Gender]	 		= t10.DepGender,
		[FamilyMember10DateofBirth]		= t10.DepDateOfBirth

from 	DataOutMarakonC05FlexAmericaCOBRA DO
		left outer join #Dependents t1	on 	DO.PersonsID 	= t1.PersonsID
										and t1.DepOrder 	= 1
		left outer join #Dependents t2	on 	DO.PersonsID 	= t2.PersonsID
										and t2.DepOrder 	= 2
		left outer join #Dependents t3	on 	DO.PersonsID 	= t3.PersonsID
										and t3.DepOrder 	= 3
		left outer join #Dependents t4	on 	DO.PersonsID 	= t4.PersonsID
										and t4.DepOrder 	= 4
		left outer join #Dependents t5	on 	DO.PersonsID 	= t5.PersonsID
										and t5.DepOrder 	= 5
		left outer join #Dependents t6	on 	DO.PersonsID 	= t6.PersonsID
										and t6.DepOrder 	= 6
		left outer join #Dependents t7	on 	DO.PersonsID 	= t7.PersonsID
										and t7.DepOrder 	= 7
		left outer join #Dependents t8	on 	DO.PersonsID 	= t8.PersonsID
										and t8.DepOrder 	= 8
		left outer join #Dependents t9	on 	DO.PersonsID 	= t9.PersonsID
										and t9.DepOrder 	= 9
		left outer join #Dependents t10	on 	DO.PersonsID 	= t10.PersonsID
										and t10.DepOrder 	= 10


UPDATE 	DO
SET	
		[FamilyMember11Relationship] 	= t11.DepRelation,
		[FamilyMember11SSN] 			= t11.DepSSN,
		[FamilyMember11LastName]		= t11.DepLastName,
		[FamilyMember11FirstName]		= t11.DepFirstName,
		[FamilyMember11MiddleName]		= t11.DepMiddleName,
		[FamilyMember11Gender]	 		= t11.DepGender,
		[FamilyMember11DateofBirth]		= t11.DepDateOfBirth,

		[FamilyMember12Relationship] 	= t12.DepRelation,
		[FamilyMember12SSN] 			= t12.DepSSN,
		[FamilyMember12LastName]		= t12.DepLastName,
		[FamilyMember12FirstName]		= t12.DepFirstName,
		[FamilyMember12MiddleName]		= t12.DepMiddleName,
		[FamilyMember12Gender]	 		= t12.DepGender,
		[FamilyMember12DateofBirth]		= t12.DepDateOfBirth,

		[FamilyMember13Relationship] 	= t13.DepRelation,
		[FamilyMember13SSN] 			= t13.DepSSN,
		[FamilyMember13LastName]		= t13.DepLastName,
		[FamilyMember13FirstName]		= t13.DepFirstName,
		[FamilyMember13MiddleName]		= t13.DepMiddleName,
		[FamilyMember13Gender]	 		= t13.DepGender,
		[FamilyMember13DateofBirth]		= t13.DepDateOfBirth,

		[FamilyMember14Relationship] 	= t14.DepRelation,
		[FamilyMember14SSN] 			= t14.DepSSN,
		[FamilyMember14LastName]		= t14.DepLastName,
		[FamilyMember14FirstName]		= t14.DepFirstName,
		[FamilyMember14MiddleName]		= t14.DepMiddleName,
		[FamilyMember14Gender]	 		= t14.DepGender,
		[FamilyMember14DateofBirth]		= t14.DepDateOfBirth,

		[FamilyMember15Relationship] 	= t15.DepRelation,
		[FamilyMember15SSN] 			= t15.DepSSN,
		[FamilyMember15LastName]		= t15.DepLastName,
		[FamilyMember15FirstName]		= t15.DepFirstName,
		[FamilyMember15MiddleName]		= t15.DepMiddleName,
		[FamilyMember15Gender]	 		= t15.DepGender,
		[FamilyMember15DateofBirth]		= t15.DepDateOfBirth,

		[FamilyMember16Relationship] 	= t16.DepRelation,
		[FamilyMember16SSN] 			= t16.DepSSN,
		[FamilyMember16LastName]		= t16.DepLastName,
		[FamilyMember16FirstName]		= t16.DepFirstName,
		[FamilyMember16MiddleName]		= t16.DepMiddleName,
		[FamilyMember16Gender]	 		= t16.DepGender,
		[FamilyMember16DateofBirth]		= t16.DepDateOfBirth,

		[FamilyMember17Relationship] 	= t17.DepRelation,
		[FamilyMember17SSN] 			= t17.DepSSN,
		[FamilyMember17LastName]		= t17.DepLastName,
		[FamilyMember17FirstName]		= t17.DepFirstName,
		[FamilyMember17MiddleName]		= t17.DepMiddleName,
		[FamilyMember17Gender]	 		= t17.DepGender,
		[FamilyMember17DateofBirth]		= t17.DepDateOfBirth,

		[FamilyMember18Relationship] 	= t18.DepRelation,
		[FamilyMember18SSN] 			= t18.DepSSN,
		[FamilyMember18LastName]		= t18.DepLastName,
		[FamilyMember18FirstName]		= t18.DepFirstName,
		[FamilyMember18MiddleName]		= t18.DepMiddleName,
		[FamilyMember18Gender]	 		= t18.DepGender,
		[FamilyMember18DateofBirth]		= t18.DepDateOfBirth,

		[FamilyMember19Relationship] 	= t19.DepRelation,
		[FamilyMember19SSN] 			= t19.DepSSN,
		[FamilyMember19LastName]		= t19.DepLastName,
		[FamilyMember19FirstName]		= t19.DepFirstName,
		[FamilyMember19MiddleName]		= t19.DepMiddleName,
		[FamilyMember19Gender]	 		= t19.DepGender,
		[FamilyMember19DateofBirth]		= t19.DepDateOfBirth,

		[FamilyMember20Relationship] 	= t20.DepRelation,
		[FamilyMember20SSN] 			= t20.DepSSN,
		[FamilyMember20LastName]		= t20.DepLastName,
		[FamilyMember20FirstName]		= t20.DepFirstName,
		[FamilyMember20MiddleName]		= t20.DepMiddleName,
		[FamilyMember20Gender]	 		= t20.DepGender,
		[FamilyMember20DateofBirth]		= t20.DepDateOfBirth

from 	DataOutMarakonC05FlexAmericaCOBRA DO
		left outer join #Dependents t11	on 	DO.PersonsID 	= t11.PersonsID
										and t11.DepOrder 	= 11
		left outer join #Dependents t12	on 	DO.PersonsID 	= t12.PersonsID
										and t12.DepOrder 	= 12
		left outer join #Dependents t13	on 	DO.PersonsID 	= t13.PersonsID
										and t13.DepOrder 	= 13
		left outer join #Dependents t14	on 	DO.PersonsID 	= t14.PersonsID
										and t14.DepOrder 	= 14
		left outer join #Dependents t15	on 	DO.PersonsID 	= t15.PersonsID
										and t15.DepOrder 	= 15
		left outer join #Dependents t16	on 	DO.PersonsID 	= t16.PersonsID
										and t16.DepOrder 	= 16
		left outer join #Dependents t17	on 	DO.PersonsID 	= t17.PersonsID
										and t17.DepOrder 	= 17
		left outer join #Dependents t18	on 	DO.PersonsID 	= t18.PersonsID
										and t18.DepOrder 	= 18
		left outer join #Dependents t19	on 	DO.PersonsID 	= t19.PersonsID
										and t19.DepOrder 	= 19
		left outer join #Dependents t20	on 	DO.PersonsID 	= t20.PersonsID
										and t20.DepOrder 	= 20


-- clean up 
drop table #Dependents


/*
	Error out Children with spouse or EE records as Primary
	ErrorFlag = '3'	
*/

UPDATE	DataOutMarakonC05FlexAmericaCOBRA
SET		[ErrorFlag] = 3
FROM	DataOutMarakonC05FlexAmericaCOBRA DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSpouse] = '0'
AND		DO.[IsSubscriber] = 0
AND		DO.[PersonsMapperID] In
		(
			SELECT 	[PersonsMapperID]
			FROM 	DataOutMarakonC05FlexAmericaCOBRA
			WHERE 	mapJobsID = @intJobsID
			AND		[IsSpouse] = '1'
			AND		[IsSubScriber] = 0
		)


/************************************************************
		!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!

		Check regarding the following fields:
				[BenefitEffectiveDate],
				[QualifyingEventType],
				[QualifyingEventDate]
				
		They could be different for each product. Are we sending
		one record for each product or all on 1 record?

		If all 3 products are reported in one record, how do
		we handle the above fields?
		!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
************************************************************/


/************************************************************
		Populate coverage data for DataOutMarakonC05FlexAmericaCOBRA Medical
		Only populate FamilyMemberBenefitPlan Fields where a Dependent is Present
		FamilyMemberXBenefitPlan1 - Medical Product 1, Options 1 or 2 (UHC PPO or UHC POS)
		FamilyMemberXBenefitPlan2 - Dental Product 1, Options 1 or 2 (Metlife)
		
		Richard W Collins	05/03/2006
		TD #1166 - Removed Dental from Medical
		FamilyMemberXBenefitPlan2 - Dental Product 1, Options 1 or 2 (Metlife) done in seperate Update
		as Product 2
************************************************************/
UPDATE	DO
SET		[TableRecordIDMed]		=	PDCC.[TableRecordID],
		[BenefitPlan1]			=	OPT.[EmployerKey],
		[EligibilityCode1]		= 	PC.[eeCoverageLevelsID],
		[FamilyMember1BenefitPlan1] 	= 	
			CASE ISNULL([FamilyMember1FirstName],'')
				WHEN '' THEN ''
				ELSE OPT.[EmployerKey]
			END,
		[FamilyMember2BenefitPlan1] 	= 	CASE ISNULL([FamilyMember2FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember3BenefitPlan1] 	= 	CASE ISNULL([FamilyMember3FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember4BenefitPlan1] 	= 	CASE ISNULL([FamilyMember4FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember5BenefitPlan1] 	= 	CASE ISNULL([FamilyMember5FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember6BenefitPlan1] 	= 	CASE ISNULL([FamilyMember6FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember7BenefitPlan1] 	= 	CASE ISNULL([FamilyMember7FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember8BenefitPlan1] 	= 	CASE ISNULL([FamilyMember8FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember9BenefitPlan1] 	= 	CASE ISNULL([FamilyMember9FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END
FROM	DataOutMarakonC05FlexAmericaCOBRA DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 		= 	DO.[mapJobsID]
							AND PDCC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 			= 	PDCC.[mapJobsID]
							AND PC.[EmployersID]		= 	PDCC.[EmployersID]
							AND PC.[PersonsID] 			= 	PDCC.[PersonsID]
							AND	PC.[ProductsID]			= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						AS PROD		ON 	PROD.[EmployersID] 		= 	PDCC.[EmployersID]
							AND PROD.[ProductsID]		= 	PDCC.[ProductsID]
							AND	PROD.[EmployerKey] 		= 	'1'				-- 1 == Medical
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 		= 	PDCC.[EmployersID]
							AND	OPT.[ProductsID] 		= 	PDCC.[ProductsID]
							AND	OPT.[OptionsID] 		= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END

/************************************************************
		Richard W Collins	05/03/2006
		TD #1166 - Removed Dental from Medical
		
		Populate coverage data for DataOutMarakonC05FlexAmericaCOBRA Dental
		Only populate FamilyMemberBenefitPlan Fields where a Dependent is Present
		FamilyMemberXBenefitPlan2 - Dental Product 1, Options 1 or 2 (Metlife)
************************************************************/
UPDATE	DO
SET		[TableRecordIDDent]		=	PDCC.[TableRecordID],
		[BenefitPlan2]			=	OPT.[EmployerKey],
		[EligibilityCode2]		= 	PC.[eeCoverageLevelsID],
		[FamilyMember1BenefitPlan2] 	= 	CASE ISNULL([FamilyMember1FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember2BenefitPlan2] 	= 	CASE ISNULL([FamilyMember2FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember3BenefitPlan2] 	= 	CASE ISNULL([FamilyMember3FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember4BenefitPlan2] 	= 	CASE ISNULL([FamilyMember4FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember5BenefitPlan2] 	= 	CASE ISNULL([FamilyMember5FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember6BenefitPlan2] 	= 	CASE ISNULL([FamilyMember6FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember7BenefitPlan2] 	= 	CASE ISNULL([FamilyMember7FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember8BenefitPlan2] 	= 	CASE ISNULL([FamilyMember8FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END,
		[FamilyMember9BenefitPlan2] 	= 	CASE ISNULL([FamilyMember9FirstName],'')
								WHEN '' THEN ''
								ELSE OPT.[EmployerKey]
							END

FROM	DataOutMarakonC05FlexAmericaCOBRA DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 		= 	DO.[mapJobsID]
							AND PDCC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 			= 	PDCC.[mapJobsID]
							AND PC.[EmployersID]		= 	PDCC.[EmployersID]
							AND PC.[PersonsID] 			= 	PDCC.[PersonsID]
							AND	PC.[ProductsID]			= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						AS PROD		ON 	PROD.[EmployersID] 		= 	PDCC.[EmployersID]
							AND PROD.[ProductsID]		= 	PDCC.[ProductsID]
							AND	PROD.[EmployerKey] 		= 	'2'				--2 == Dental
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 		= 	PDCC.[EmployersID]
							AND	OPT.[ProductsID] 		= 	PDCC.[ProductsID]
							AND	OPT.[OptionsID] 		= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END
	
	
/************************************************************
		Populate coverage data for DataOutMarakonC05FlexAmericaCOBRA
		FSA
************************************************************/
UPDATE	DO
SET		[TableRecordIDFSA] 		= 	PDCC.[TableRecordID],
		[BenefitPlan3]			=	OPT.[EmployerKey],
		[HealthCareFlexibleSpendingAccountAmount] = PC.[GoalAmount]
FROM	DataOutMarakonC05FlexAmericaCOBRA DO
		INNER JOIN PersonDependentCobraCoverage45  	AS 	PDCC	ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
								AND 	PDCC.[PersonsID] 			= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 			AS 	PC	ON 	PC.[mapJobsID]		= 	PDCC.[mapJobsID]
								AND	PC.[EmployersID]			= 	PDCC.[EmployersID]
								AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
								AND	PC.[ProductsID]				= 	PDCC.[ProductsID]
		INNER JOIN camProducts 				AS 	PROD	ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
								AND 	PROD.[ProductsID]			= 	PDCC.[ProductsID]
								AND	PROD.[EmployerKey] 			= 	'19'				-- 19 == FSA
		INNER JOIN camOptions 				AS	OPT	ON	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
								AND	OPT.[ProductsID] 			= 	PDCC.[ProductsID]
								AND	OPT.[OptionsID] 			= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate Eligibility Code 1 to "Employee + Spouse" if
		Dependent Relation ID = 2 or 8 and Coverage level = 4 
************************************************************/
UPDATE	DataOutMarakonC05FlexAmericaCOBRA
SET		[EligibilityCode1] = 'Employee + Spouse'
FROM	DataOutMarakonC05FlexAmericaCOBRA 
WHERE	[mapJobsID] = @intJobsID
AND		[FamilyMember1Relationship] in ('2','8')
AND		[EligibilityCode1] = '4'


/************************************************************
		Populate Eligibility Code 1 to "Employee + Child" if
		Dependent Relation ID = 50 or 68 and Coverage level = 4 
************************************************************/
UPDATE	DataOutMarakonC05FlexAmericaCOBRA
SET		[EligibilityCode1] = 'Employee + Child'
FROM	DataOutMarakonC05FlexAmericaCOBRA 
WHERE	[mapJobsID] = @intJobsID
AND		[FamilyMember1Relationship] in ('50','68')
AND		[EligibilityCode1] = '4'


/************************************************************
		Populate Eligibility Code 2 to "Employee + Spouse" if
		Dependent Relation ID = 2 or 8 and Coverage level = 4 
************************************************************/
UPDATE	DataOutMarakonC05FlexAmericaCOBRA
SET		[EligibilityCode2] = 'Employee + Spouse'
FROM	DataOutMarakonC05FlexAmericaCOBRA 
WHERE	[mapJobsID] = @intJobsID
AND		[FamilyMember1Relationship] in ('2','8')
AND		[EligibilityCode2] = '4'


/************************************************************
		Populate Eligibility Code 2 to "Employee + Child" if
		Dependent Relation ID = 50 or 68 and Coverage level = 4 
************************************************************/
UPDATE	DataOutMarakonC05FlexAmericaCOBRA
SET		[EligibilityCode2] = 'Employee + Child'
FROM	DataOutMarakonC05FlexAmericaCOBRA 
WHERE	[mapJobsID] = @intJobsID
AND		[FamilyMember1Relationship] in ('50','68')
AND		[EligibilityCode2] = '4'

	
/************************************************************
		Err out Death employee record
		ErrorFlag = '5'
************************************************************/
/*
UPDATE	DataOutMarakonC05FlexAmericaCOBRA
SET		[ErrorFlag] = 5
FROM	DataOutMarakonC05FlexAmericaCOBRA DO
WHERE	[QualifyingEventNumber] = '37'
AND		[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 1
*/


/************************************************************
		Err out record w/ coveragelevelsid = 5
************************************************************/
UPDATE	DataOutMarakonC05FlexAmericaCOBRA
SET		[ErrorFlag] = 6
FROM	DataOutMarakonC05FlexAmericaCOBRA DO
WHERE	[mapJobsID] = @intJobsID
AND		DO.[EligibilityCode1] = '5'
OR		DO.[EligibilityCode2] = '5'


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Deleting data from DataOutMarakonC05FlexAmericaCOBRA table.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutMarakonC05FlexAmericaCOBRA.'
			WHEN 4 	THEN 'Error There was a Problem Inserting data into #Dependents.'
			WHEN 5 	THEN 'Error There was a Problem Inserting data into #Dependents 2.'
			WHEN 8 	THEN 'Error There was a Problem Populating data into DataOutMarakonC05FlexAmericaCOBRA (Medical).'
			WHEN 9 	THEN 'Error There was a Problem Populating data into DataOutMarakonC05FlexAmericaCOBRA (Dental).'
			WHEN 10	THEN 'Error There was a Problem Populating data into DataOutMarakonC05FlexAmericaCOBRA (Vision).'
			WHEN 11 THEN 'Error There was a Problem Populating data into DataOutMarakonC05FlexAmericaCOBRA (FSA).'
			WHEN 12	THEN 'Error There was a Problem Populating data into DataOutMarakonC05FlexAmericaCOBRA (EAP).'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
