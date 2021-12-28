create procedure stage.sp_DATAOUT_Wescom_C05_Igoe_COBRA (	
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

			Thuy Bui				12/15/2004	If the Subscriber AND Dependents lose coverage then the Subscriber is the 
												PQB (Record Type 1) and the Dependent(s) are sent in Record Type 2 with 
												coverage information in Record Type 3.  If only a Dependent loses coverage 
												(i.e. Divorce Event) then that Dependent is the PQB and their data will be 
												sent in Record Type 1 with coverage information in Record Type 3.  
												Record Types 2 and 3 cannot be sent without Record Type 1. 
			Thuy Bui				01/04/2006	Family Member - Vision,	Missing Option '3' and added joins
													AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
													AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
			Thuy Bui				01/18/2006	TD #972, Wescom C05: COBRA file sent on 01/09
												When populate TableRecordID information for FamilyMember, we need to join
												on DependentsID from the COBRA table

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
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL 		varchar(1000)


/*
	DECLARE @intEmployersID 	as int
	DECLARE	@intJobsID 			as int
	DECLARE	@intFileLoadLogID	as int
	
	SET @intEmployersID 		= 63
	SET @intJobsID 				= 607
	SET @intFileLoadLogID 		= -1
*/

SET NOCOUNT ON


/************************************************************
		Purge old data from table(s)
************************************************************/
DELETE
FROM	DataOutWescomC05IgoeCOBRA
WHERE	[mapJobsID] = @intJobsID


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
-- Employee
INSERT	INTO DataOutWescomC05IgoeCOBRA(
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
		[CONTROL],
		[LAST],
		[FIRST],
		[MID],
		[CO_CODE],
		[CO_BRCD],
		[SEX],
		[TITLE],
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
		[PHONE],
		[EMP_ID],
		[NOTE_DATE],
		[QUAL_ADD2],
		[MEDICAID],
		[HIRE_DATE],
		[EMP_LAST],
		[EMP_FIRST],
		[EMP_MID],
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
				'1',                                                      -- [CONTROL]
				P.[LastName],                                                         -- [LAST]
				P.[FirstName],                                                        -- [FIRST]
				P.[MiddleName],                                                          -- [MID]
				'WESCOM',                                                      -- [CO_CODE]
				C.[EmployerKey],                                                      -- [CO_BRCD]
				P.[eeGenderID],                                                          -- [SEX]
				S.[Description],                                                        -- [TITLE]
				-1,                                                     -- [RELATION]
				NULL,                                                      -- [FAM_SSN]
				P.[DateOfBirth],                                                          -- [DOB]
				DATEADD(d, 1, PDCC.[CoverageEndDate]),                              -- [LOSS_OF_C]
				PDCC.[EventDate],                                                   -- [EVENT_DATE]
				PDCC.[eeEventsID],                                                   -- [QUAL_EVENT]
				P.[Address],                                                      -- [ADDRESS]
				P.[City],                                                         -- [CITY]
				P.[State],                                                        -- [STATE]
				P.[Zip],                                                          -- [ZIP]
				P.[HomePhone],                                                        -- [PHONE]
				NULL,                                                       -- [EMP_ID]
				GETDATE(),                                                    -- [NOTE_DATE]
				P.[Address2],                                                    -- [QUAL_ADD2]
				NULL,                                                     -- [MEDICAID]
				P.[HireDate],                                                    -- [HIRE_DATE]
				P.[LastName],                                                     -- [EMP_LAST]
				P.[FirstName],                                                    -- [EMP_FIRST]
				P.[MiddleName],                                                      -- [EMP_MID]
				1,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NULL								--	Employee
				INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PERCOV.[EmployersID]		=	P.[EmployersID]
																	AND PERCOV.[PersonsID]			= 	P.[PersonsID]
																	AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
																	AND	PERCOV.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	PROD.[COBRA_Flag] 			= 	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN camClasses AS C							ON 	C.[EmployersID]				=	P.[EmployersID]
																	AND	C.[eeClassID] 				= 	P.[eeClassID]
				INNER JOIN cameeSalutation AS S						ON 	S.[eeSalutationID] 			= 	P.[eeSalutationID]
		WHERE 	P.[mapJobsID] 	= 	@intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- Dependent
INSERT	INTO DataOutWescomC05IgoeCOBRA(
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
		[CONTROL],
		[LAST],
		[FIRST],
		[MID],
		[CO_CODE],
		[CO_BRCD],
		[SEX],
		[TITLE],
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
		[PHONE],
		[EMP_ID],
		[NOTE_DATE],
		[QUAL_ADD2],
		[MEDICAID],
		[HIRE_DATE],
		[EMP_LAST],
		[EMP_FIRST],
		[EMP_MID],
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
				D.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				ISNULL(D.[SSN], P.[SSN]),                                                          -- [SSN]
				'1',                                                      -- [CONTROL]
				D.[LastName],                                                         -- [LAST]
				D.[FirstName],                                                        -- [FIRST]
				D.[MiddleName],                                                          -- [MID]
				'WESCOM',                                                      -- [CO_CODE]
				C.[EmployerKey],                                                      -- [CO_BRCD]
				D.[eeGenderID],                                                          -- [SEX]
				S.[Description],                                                        -- [TITLE]
				DR.[RelationShipName],                                                     -- [RELATION]
				NULL,                                                      -- [FAM_SSN]
				D.[DateOfBirth],                                                          -- [DOB]
				DATEADD(d, 1, PDCC.[CoverageEndDate]),                              -- [LOSS_OF_C]
				PDCC.[EventDate],                                                   -- [EVENT_DATE]
				PDCC.[eeEventsID],                                                   -- [QUAL_EVENT]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address]
					ELSE D.[Address]
				END,                                                      -- [ADDRESS]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[City]
					ELSE D.[City]
				END,                                                      -- [City]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[State]
					ELSE D.[State]
				END,                                                      -- [City]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
					ELSE D.[Zip]
				END,                                                      -- [Zip]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[HomePhone]
					ELSE D.[HomePhone]
				END,                                                      -- [Phone]
				NULL,                                                       -- [EMP_ID]
				GETDATE(),                                                    -- [NOTE_DATE]
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address2]
					ELSE D.[Address2]
				END,                                                      -- [QUAL_ADD2]
				NULL,                                                     -- [MEDICAID]
				P.[HireDate],                                                    -- [HIRE_DATE]
				P.[LastName],                                                     -- [EMP_LAST]
				P.[FirstName],                                                    -- [EMP_FIRST]
				P.[MiddleName],                                                      -- [EMP_MID]
				1,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NOT NULL								--	Employee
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
																	AND	PROD.[COBRA_Flag] 			= 	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN camClasses AS C							ON 	C.[EmployersID]				=	P.[EmployersID]
																	AND	C.[eeClassID] 				= 	P.[eeClassID]
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID]				= 	P.[PersonsID]
--																	AND D.[eeDependentRelationID]	IN	(2, 8)		-- Spouse & Domestic Partner
				INNER JOIN cameeSalutation AS S						ON 	S.[eeSalutationID] 			= 	D.[eeSalutationID]
				INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID]			=	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
																	AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
																	AND	DC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
				INNER JOIN camEmployerDependentRelation	AS DR		ON 	DR.[EmployersID]			=	D.[EmployersID]
																	AND	DR.[eeDependentRelationID]	= 	D.[eeDependentRelationID]		
		WHERE 	P.[mapJobsID] 			= 	@intJobsID
		AND		P.[MapperID] NOT IN 
					(
						SELECT	DISTINCT 
								[PersonsMapperID]
						FROM   	DataOutWescomC05IgoeCOBRA
						WHERE  	[mapJobsID] = @intJobsID
						AND		[DependentsMapperID] IS NULL
					)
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
INSERT	INTO DataOutWescomC05IgoeCOBRA(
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
		[CONTROL],
		[LAST],
		[FIRST],
		[MID],
		[CO_CODE],
		[CO_BRCD],
		[SEX],
		[TITLE],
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
		[PHONE],
		[EMP_ID],
		[NOTE_DATE],
		[QUAL_ADD2],
		[MEDICAID],
		[HIRE_DATE],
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
				'2',                                                      -- [CONTROL]
				D.[LastName],                             -- [LAST]
				D.[FirstName],                                                        -- [FIRST]
				D.[MiddleName],                                                          -- [MID]
				NULL,                                                      -- [CO_CODE]
				NULL,                                                      -- [CO_BRCD]
				D.[eeGenderID],                                                          -- [SEX]
				NULL,                                                        -- [TITLE]
				DR.[RelationShipName],                                                    -- [RELATION]
				D.[SSN],                                                      -- [FAM_SSN]
				D.[DateOfBirth],                                                          -- [DOB]
				NULL,                                                    -- [LOSS_OF_C]
				NULL,                                                   -- [EVENT_DATE]
				NULL,                                                   -- [QUAL_EVENT]
				NULL,                                                      -- [ADDRESS]
				NULL,                                                         -- [CITY]
				NULL,                                                        -- [STATE]
				NULL,                                                          -- [ZIP]
				NULL,                                                        -- [PHONE]
				NULL,                                                       -- [EMP_ID]
				GETDATE(),                                                    -- [NOTE_DATE]
				NULL,                                                    -- [QUAL_ADD2]
				'F',                                                     -- [MEDICAID]
				NULL,                                                    -- [HIRE_DATE]
				2,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NOT NULL							--	Dependent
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
																	AND	PROD.[COBRA_Flag] 			= 	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID]				= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN 
																			(
																				SELECT	DISTINCT 
																						[DependentsMapperID]
																				FROM   	DataOutWescomC05IgoeCOBRA
																				WHERE  	[mapJobsID] = @intJobsID
																				AND		[DependentsMapperID] IS NOT NULL
																			)
				INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID]			=	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
																	AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
																	AND	DC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
				INNER JOIN camEmployerDependentRelation	AS DR		ON 	DR.[EmployersID]			=	D.[EmployersID]
																	AND	DR.[eeDependentRelationID]	= 	D.[eeDependentRelationID]		
		WHERE 	P.[mapJobsID] 			= 	@intJobsID
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate Dependent data w/ record from record type 1
************************************************************/
INSERT	INTO DataOutWescomC05IgoeCOBRA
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
		[SSN],
		[CONTROL],
		[LAST],
		[FIRST],
		[MID],
		[CO_CODE],
		[CO_BRCD],
		[SEX],
		[TITLE],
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
		[PHONE],
		[EMP_ID],
		[NOTE_DATE],
		[QUAL_ADD2],
		[MEDICAID],
		[HIRE_DATE],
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
				DOD.[PersonsID],                                                    -- [PersonsID]
				DOD.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				DOD.[PersonsMapperID],                                              -- [PersonsMapperID]
				DOD.[DependentsMapperID],                                           -- [DependentsMapperID]
				DOD.[MapperID],                                                     -- [MapperID]
				DOD.[SSN],                                                          -- [SSN]
				'2',                                                      -- [CONTROL]
				DOD.[LAST],                                                         -- [LAST]
				DOD.[FIRST],                                                        -- [FIRST]
				DOD.[MID],                                                          -- [MID]
				NULL,                                                      -- [CO_CODE]
				NULL,                                                      -- [CO_BRCD]
				DOD.[SEX],                                                          -- [SEX]
				NULL,                                                        -- [TITLE]
				DOD.[RELATION],                                                    -- [RELATION]
				DOD.[FAM_SSN],                                                      -- [FAM_SSN]
				DOD.[DOB],                                                          -- [DOB]
				NULL,                                                    -- [LOSS_OF_C]
				NULL,                                                   -- [EVENT_DATE]
				NULL,                                                   -- [QUAL_EVENT]
				NULL,                                            -- [ADDRESS]
				NULL,                                                         -- [CITY]
				NULL,                                                        -- [STATE]
				NULL,                                                          -- [ZIP]
				NULL,                                                        -- [PHONE]
				NULL,                                                       -- [EMP_ID]
				DOD.[NOTE_DATE],                                                    -- [NOTE_DATE]
				NULL,                                                    -- [QUAL_ADD2]
				'F',                                                     -- [MEDICAID]
				NULL,                                                    -- [HIRE_DATE]
				2,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				DOD.[ActionFlag]                                  -- [ActionFlag]
		FROM 	DataOutWescomC05IgoeCOBRA AS DOS
				INNER JOIN	DataOutWescomC05IgoeCOBRA AS DOD		ON 	DOD.[mapJobsID] 			= 	DOS.[mapJobsID]
																	AND	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
																	AND	DOD.[ProcessOrder]			=	1
																	AND	DOD.[DependentsMapperID] IS NOT NULL
																	AND	DOD.[RELATION]				NOT	IN	('Spouse', 'Domestic Partner')
		WHERE 	DOS.[mapJobsID] 	= 	@intJobsID
		AND		DOS.[ProcessOrder]	=	1
		AND		DOS.[DependentsMapperID] IS NOT NULL
		AND		DOS.[RELATION]		IN	('Spouse', 'Domestic Partner')
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Err out the non spouse from record type 1 if there are
		spouse & non spouse
************************************************************/
UPDATE	DOD
SET		[ErrorFlag] = 1
FROM 	DataOutWescomC05IgoeCOBRA AS DOS
		INNER JOIN	DataOutWescomC05IgoeCOBRA AS DOD		ON 	DOD.[mapJobsID] 			= 	DOS.[mapJobsID]
															AND	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
															AND	DOD.[ProcessOrder]			=	1
															AND	DOD.[DependentsMapperID] IS NOT NULL
															AND	DOD.[RELATION]				NOT	IN	('Spouse', 'Domestic Partner')
WHERE 	DOS.[mapJobsID] 	= 	@intJobsID
AND		DOS.[ProcessOrder]	=	1
AND		DOS.[DependentsMapperID] IS NOT NULL
AND		DOS.[RELATION]		IN	('Spouse', 'Domestic Partner')

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Benefit Plan Assignment Records
************************************************************/
INSERT	INTO DataOutWescomC05IgoeCOBRA(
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
		[CONTROL],
		[RELATION],
		[MEDICAID],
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
				DO.[PersonsID],                                                    -- [PersonsID]
				DO.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				DO.[PersonsMapperID],                                              -- [PersonsMapperID]
				DO.[DependentsMapperID],                                           -- [DependentsMapperID]
				DO.[MapperID],                                                     -- [MapperID]
				DO.[SSN],                                                          -- [SSN]
				'3',                                                      -- [CONTROL]
				'COVERAGE',                                                     -- [RELATION]
				'F',                                                     -- [MEDICAID]
				3,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				DO.[ActionFlag]                                  -- [ActionFlag]
		FROM 	DataOutWescomC05IgoeCOBRA AS DO
		WHERE 	DO.[mapJobsID] 		= 	@intJobsID
		AND		DO.[ErrorFlag]		IS	NULL
		AND		DO.[IsSubscriber]	=	1
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate coverage data for DataOutWescomC05IgoeCOBRA
		Family Member - Medical
************************************************************/
UPDATE	DOD
SET		[PLAN_1] 			= 	OPT.[EmployerKey],
		[ELIG_1] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START] 		= 	DC.[CoverageBeginDate],
		[TableRecordIDMed]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NOT NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'1'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
															AND	OPT.[EmployerKey] 			NOT IN	('11', '97', '98', '99')
		INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	DOD.[mapJobsID]
															AND	D.[MapperID]				= 	DOD.[MapperID]
		INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
															AND	DC.[EmployersID]			=	D.[EmployersID]
															AND	DC.[DependentsID] 			= 	D.[DependentsID]
															AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
WHERE 	DOD.[mapJobsID] 	= 	@intJobsID
AND 	DOD.[ProcessOrder] 	= 	2


/************************************************************
		Populate coverage data for DataOutWescomC05IgoeCOBRA
		Family Member - Dental
************************************************************/
UPDATE	DOD
SET		[PLAN_2] 			= 	OPT.[EmployerKey],
		[ELIG_2] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START2] 		= 	DC.[CoverageBeginDate],
		[TableRecordIDMed]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NOT NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'1'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
															AND	OPT.[EmployerKey] 			!=  '99'
		INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	DOD.[mapJobsID]
															AND	D.[MapperID]				= 	DOD.[MapperID]
		INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
															AND	DC.[EmployersID]			=	D.[EmployersID]
															AND	DC.[DependentsID] 			= 	D.[DependentsID]
															AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
															AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
WHERE 	DOD.[mapJobsID] 	= 	@intJobsID
AND 	DOD.[ProcessOrder] 	= 	2


/************************************************************
		Populate coverage data for DataOutWescomC05IgoeCOBRA
		Family Member - Vision
************************************************************/
UPDATE	DOD
SET		[PLAN_3] 			= 	OPT.[EmployerKey],
		[ELIG_3] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START3] 		= 	DC.[CoverageBeginDate],
		[TableRecordIDMed]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NOT NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'1'
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
															AND	OPT.[EmployerKey] 			NOT IN	('11', '97', '98', '99')
		INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	DOD.[mapJobsID]
															AND	D.[MapperID]				= 	DOD.[MapperID]
		INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
															AND	DC.[EmployersID]			=	D.[EmployersID]
															AND	DC.[DependentsID] 			= 	D.[DependentsID]
															AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
															AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
WHERE 	DOD.[mapJobsID] 	= 	@intJobsID
AND 	DOD.[ProcessOrder] 	= 	2


/************************************************************
		Populate coverage data for DataOutWescomC05IgoeCOBRA
		Family Member - EAP
************************************************************/
UPDATE	DOD
SET		[PLAN_4] 			= 	OPT.[EmployerKey],
		[ELIG_4] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START4] 		= 	DC.[CoverageBeginDate],
		[TableRecordIDEAP]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NOT NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'29'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
		INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	DOD.[mapJobsID]
															AND	D.[MapperID]				= 	DOD.[MapperID]
		INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
															AND	DC.[EmployersID]			=	D.[EmployersID]
															AND	DC.[DependentsID] 			= 	D.[DependentsID]
															AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
															AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
WHERE 	DOD.[mapJobsID] 	= 	@intJobsID
AND 	DOD.[ProcessOrder] 	= 	2


/************************************************************
		Populate coverage data for DataOutWescomC05IgoeCOBRA
		Benefit Plan Assignment - Medical
************************************************************/
UPDATE	DOD
SET		[PLAN_1] 			= 	OPT.[EmployerKey],
		[ELIG_1] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START] 		= 	PERCOV.[CoverageBeginDate],
		[TableRecordIDMed]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'1'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
															AND	OPT.[EmployerKey] 			NOT IN	('11', '97', '98', '99')
WHERE 	DOD.[mapJobsID] 			= 	@intJobsID
AND		DOD.[DependentsMapperID]	IS NULL
AND 	DOD.[ProcessOrder] 			= 	3


UPDATE	DOD
SET		[PLAN_1] 			= 	OPT.[EmployerKey],
		[ELIG_1] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START] 		= 	DC.[CoverageBeginDate],
		[TableRecordIDMed]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NOT NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'1'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
															AND	OPT.[EmployerKey] 			NOT IN	('11', '97', '98', '99')
		INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	DOD.[mapJobsID]
															AND	D.[MapperID]				= 	DOD.[MapperID]
															AND D.[DependentsID]			= 	PDCC.[DependentsID]
		INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
															AND	DC.[EmployersID]			=	D.[EmployersID]
															AND	DC.[DependentsID] 			= 	D.[DependentsID]
															AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
															AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
WHERE 	DOD.[mapJobsID] 			= 	@intJobsID
AND		DOD.[DependentsMapperID]	IS NOT NULL
AND 	DOD.[ProcessOrder] 			= 	3


/************************************************************
		Populate coverage data for DataOutWescomC05IgoeCOBRA
		Benefit Plan Assignment - Dental
************************************************************/
UPDATE	DOD
SET		[PLAN_2] 			= 	OPT.[EmployerKey],
		[ELIG_2] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START2] 		= 	PERCOV.[CoverageBeginDate],
		[TableRecordIDMed]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'1'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
															AND	OPT.[EmployerKey] 			!=  '99'
WHERE 	DOD.[mapJobsID] 			= 	@intJobsID
AND		DOD.[DependentsMapperID]	IS 	NULL
AND 	DOD.[ProcessOrder] 			= 	3


UPDATE	DOD
SET		[PLAN_2] 			= 	OPT.[EmployerKey],
		[ELIG_2] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START2] 		= 	PERCOV.[CoverageBeginDate],
		[TableRecordIDMed]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NOT NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'1'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
															AND	OPT.[EmployerKey] 			!=  '99'
		INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	DOD.[mapJobsID]
															AND	D.[MapperID]				= 	DOD.[MapperID]
															AND D.[DependentsID]			= 	PDCC.[DependentsID]
		INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
															AND	DC.[EmployersID]			=	D.[EmployersID]
															AND	DC.[DependentsID] 			= 	D.[DependentsID]
															AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
															AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
WHERE 	DOD.[mapJobsID] 			= 	@intJobsID
AND		DOD.[DependentsMapperID]	IS 	NOT NULL
AND 	DOD.[ProcessOrder] 			= 	3


/************************************************************
		Populate coverage data for DataOutWescomC05IgoeCOBRA
		Benefit Plan Assignment - Vision
************************************************************/
UPDATE	DOD
SET		[PLAN_3] 			= 	OPT.[EmployerKey],
		[ELIG_3] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START3] 		= 	PERCOV.[CoverageBeginDate],
		[TableRecordIDMed]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'1'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
															AND	OPT.[EmployerKey] 			NOT IN	('11', '97', '98', '99')
WHERE 	DOD.[mapJobsID] 			= 	@intJobsID
AND		DOD.[DependentsMapperID]	IS 	NULL
AND 	DOD.[ProcessOrder] 			= 	3


UPDATE	DOD
SET		[PLAN_3] 			= 	OPT.[EmployerKey],
		[ELIG_3] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START3] 		= 	PERCOV.[CoverageBeginDate],
		[TableRecordIDMed]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NOT NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'1'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
															AND	OPT.[EmployerKey] 			NOT IN	('11', '97', '98', '99')
		INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	DOD.[mapJobsID]
															AND	D.[MapperID]				= 	DOD.[MapperID]
															AND D.[DependentsID]			= 	PDCC.[DependentsID]
		INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
															AND	DC.[EmployersID]			=	D.[EmployersID]
															AND	DC.[DependentsID] 			= 	D.[DependentsID]
															AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
															AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
WHERE 	DOD.[mapJobsID] 			= 	@intJobsID
AND		DOD.[DependentsMapperID]	IS 	NOT NULL
AND 	DOD.[ProcessOrder] 			= 	3


/************************************************************
		Populate coverage data for DataOutWescomC05IgoeCOBRA
		Benefit Plan Assignment - EAP
************************************************************/
UPDATE	DOD
SET		[PLAN_4] 			= 	OPT.[EmployerKey],
		[ELIG_4] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START4] 		= 	PERCOV.[CoverageBeginDate],
		[TableRecordIDEAP]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'29'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
WHERE 	DOD.[mapJobsID] 			= 	@intJobsID
AND		DOD.[DependentsMapperID]	IS 	NULL
AND 	DOD.[ProcessOrder] 			= 	3


UPDATE	DOD
SET		[PLAN_4] 			= 	OPT.[EmployerKey],
		[ELIG_4] 			= 	PDCC.[eeCoverageLevelsID],
		[ORIG_START4] 		= 	PERCOV.[CoverageBeginDate],
		[TableRecordIDEAP]	=	PDCC.[TableRecordID]
FROM 	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND	PDCC.[PersonsID] 			= 	DOD.[PersonsID]
															AND	PDCC.[DependentsID]			IS	NOT NULL
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	DOD.[mapJobsID]
															AND PERCOV.[PersonsID]			= 	DOD.[PersonsID]
															AND	PERCOV.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
															AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	PROD.[EmployerKey] 			=	'29'
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
															AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
															AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
		INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	DOD.[mapJobsID]
															AND	D.[MapperID]				= 	DOD.[MapperID]
															AND D.[DependentsID]			= 	PDCC.[DependentsID]
		INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
															AND	DC.[EmployersID]			=	D.[EmployersID]
															AND	DC.[DependentsID] 			= 	D.[DependentsID]
															AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
															AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
WHERE 	DOD.[mapJobsID] 			= 	@intJobsID
AND		DOD.[DependentsMapperID]	IS 	NOT NULL
AND 	DOD.[ProcessOrder] 			= 	3


/************************************************************
		ANDFAMILY
************************************************************/
UPDATE	DOE
SET		[ANDFAMILY] = 'T'
FROM	DataOutWescomC05IgoeCOBRA AS DOE
		INNER JOIN DataOutWescomC05IgoeCOBRA AS DOD	ON	DOD.[mapJobsID]			=	DOE.[mapJobsID]
													AND	DOD.[PersonsMapperID]	=	DOE.[PersonsMapperID]
													AND	DOD.[ProcessOrder]		=	2
													AND	DOD.[ErrorFlag]			IS	NULL
WHERE	DOE.[mapJobsID] 	= @intJobsID
AND		DOE.[ProcessOrder]	=	1


UPDATE	DOE
SET		[ANDFAMILY] = 'F'
FROM	DataOutWescomC05IgoeCOBRA AS DOE
WHERE	DOE.[mapJobsID] 	= 	@intJobsID
AND		DOE.[ProcessOrder]	=	1
AND		[ANDFAMILY] 		IS 	NULL


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Deleting data from DataOutWescomC05IgoeCOBRA.'
			WHEN 2 	THEN 'Error There was a Problem Inserting Employee data into DataOutWescomC05IgoeCOBRA.'
			WHEN 3 	THEN 'Error There was a Problem Inserting Dependent data into DataOutWescomC05IgoeCOBRA.'
			WHEN 4 	THEN 'Error There was a Problem Inserting Dependent data into DataOutWescomC05IgoeCOBRA (Non Spouse).'
			WHEN 5 	THEN 'Error There was a Problem Err Dependent data in DataOutWescomC05IgoeCOBRA (Non Spouse).'
			WHEN 6 	THEN 'Error There was a Problem Inserting data into DataOutWescomC05IgoeCOBRA.(InEligible)'
			WHEN 7 	THEN 'Error There was a Problem Inserting data into  DataOutWescomC05IgoeCOBRA (Entitlement to Medicare).'
			WHEN 8 	THEN 'Error There was a Problem Populating data into DataOutWescomC05IgoeCOBRA (Medical).'
			WHEN 9 	THEN 'Error There was a Problem Populating data into DataOutWescomC05IgoeCOBRA (Dental).'
			WHEN 10	THEN 'Error There was a Problem Populating data into DataOutWescomC05IgoeCOBRA (FSA).'
			WHEN 11 THEN 'Error There was a Problem Populating data into DataOutWescomC05IgoeCOBRA (Medical).'
			WHEN 12	THEN 'Error There was a Problem Populating data into DataOutWescomC05IgoeCOBRA (Dental).'
			WHEN 13	THEN 'Error There was a Problem Populating data into DataOutWescomC05IgoeCOBRA (Death Dependent).'
			WHEN 14	THEN 'Error There was a Problem Populating data into DataOutWescomC05IgoeCOBRA (Termination Dependent).'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
