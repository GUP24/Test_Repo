create procedure stage.sp_DATAOUT_Activision_C07_ADP_COBRA 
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

Authors	:	Thuy Bui				11/01/2005

History:	Thuy Bui				01/30/2006	If EE State equals a US State or Territory, then populate with ‘USA’.

			Thuy Bui				04/07/2006	TD #335, Latest comments
			
			Thuy Bui				04/28/2006	Document Revision # 2006.11
												Created By: Eric Vaughn
												On: 4/27/2006
												Details: Updated field # 4 in the Dependent record and field #4 in 
												the Participant record to leave blank when dependent does not have 
												an SSN.  The old logic used to create an SSN based on the 
												Subscriber’s SSN and a sequence number should not be used and is 
												marked out now.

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


/*
	DECLARE @intEmployersID 	as int
	DECLARE	@intJobsID 			as int
	DECLARE	@intFileLoadLogID	as int
	
	SET @intEmployersID 		= 957
	SET @intJobsID 				= 778
	SET @intFileLoadLogID 		= -1
*/

SET NOCOUNT ON


/************************************************************
		Purge old data from table(s)
************************************************************/
DELETE
FROM	DataOutActivisionC07ADPCOBRABen
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Employee Data into  -- DataOutActivisionC07ADPCOBRABen --
************************************************************/
INSERT	INTO DataOutActivisionC07ADPCOBRABen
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
		[RecordType],
		[SSN],
		[ServiceCode],
		[EmployerID],
		[EmployeeSSN],
		[EmployerKey],
		[QBSSN],
		[FirstName],
		[LastName],
		[MiddleInitial],
		[Address1],
		[Address2],
		[City],
		[State],
		[Zip],
		[Country],
		[HomePhone],
		[BusinessPhone],
		[Email],
		[DateofBirth],
		[Gender],
		[MaritalStatus],
		[RelationshiptoEmployee],
		[FullTimeStudent],
		[MedicareFlag],
		[BeneficiaryType],
		[COBRAQualifyingEventDate],
		[DirectBillEventDate],
		[QualifyingEventReason],
		[BillDate],
		[COBRAorDirectBillEndDate],
		[GraceDate],
		[Groupedby1],
		[Groupedby2],
		[Groupedby3],
		[HireDateCoverageStartDate],
		[AnnualSalary],
		[EmployeeClass],
		[Status],
		[SeveranceBeginDate],
		[SeveranceEndDate],
		[SubsidyTransferFlag],
		[COBRAEndDateOverride],
		[MiscellaneousField1],
		[MiscellaneousField2],
		[MiscellaneousField3],
		[MiscellaneousField4],
		[MiscellaneousField5],
		[ReasonIdForInitialRights],
		[IncludeSpouseonInitialRights],
		[Padding],
		[EndofRecord],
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
				--RecordID,                    -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'B',                                                   -- [RecordType]
				P.[SSN],                                                          -- [SSN]
				'BC',                                                  -- [ServiceCode]
				'21710',                                                   -- [EmployerID]
				P.[SSN],                                                  -- [EmployeeSSN]
				NULL,                                                  -- [EmployerKey]
				P.[SSN],                                                        -- [QBSSN]
				P.[FirstName],                                                    -- [FirstName]
				P.[LastName],                                                     -- [LastName]
				P.[MiddleName],                                                -- [MiddleInitial]
				P.[Address],                                                     -- [Address1]
				cASE
					WHEN LEN(LTRIM(RTRIM(P.[Address2]))) < 2 THEN P.[Address2] + '.'
					ELSE P.[Address2]
				END,                                                     -- [Address2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				CASE
					WHEN S.[StateID] IS NULL THEN P.[Country]
					ELSE 'USA'
				END,                                                      -- [Country]
				NULL,                                                    -- [HomePhone]
				NULL,                                                -- [BusinessPhone]
				NULL,                                                        -- [Email]
				P.[DateofBirth],                                                  -- [DateofBirth]
				P.[eeGenderID],                                                       -- [Gender]
				P.[eeMaritalStatusID],                                                -- [MaritalStatus]
				'E',                                       -- [RelationshiptoEmployee]
				NULL,                                              -- [FullTimeStudent]
				'N',                                                 -- [MedicareFlag]
				'001',                                              -- [BeneficiaryType]
				PDCC.[Eventdate],                                     -- [COBRAQualifyingEventDate]
				NULL,                                          -- [DirectBillEventDate]
				PDCC.[eeEventsID],                                        -- [QualifyingEventReason]
				NULL,                                                     -- [BillDate]
				NULL,                                     -- [COBRAorDirectBillEndDate]
				NULL,                                                    -- [GraceDate]
				NULL,                                                   -- [Groupedby1]
				NULL,                                                   -- [Groupedby2]
				NULL,                                                   -- [Groupedby3]
				NULL,                                    -- [HireDateCoverageStartDate]
				NULL,                                                 -- [AnnualSalary]
				NULL,                                                -- [EmployeeClass]
				'N',                                                       -- [Status]
				NULL,                                           -- [SeveranceBeginDate]
				NULL,                                             -- [SeveranceEndDate]
				NULL,                                          -- [SubsidyTransferFlag]
				NULL,                                         -- [COBRAEndDateOverride]
				NULL,                      -- [MiscellaneousField1]
				NULL,                                          -- [MiscellaneousField2]
				NULL,                                          -- [MiscellaneousField3]
				NULL,                                          -- [MiscellaneousField4]
				NULL,                                          -- [MiscellaneousField5]
				NULL,                                     -- [ReasonIdForInitialRights]
				NULL,                                 -- [IncludeSpouseonInitialRights]
				NULL,                                                      -- [Padding]
				'X',                                                  -- [EndofRecord]
				1,																-- [IncludeInFile],
				1,																-- [ArchiveData],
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
																	AND	PROD.[COBRA_FLAG]			=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				LEFT JOIN State	AS S								ON	S.[StateID]					=	P.[State]
		WHERE 	P.[mapJobsID] 				= 	@intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the Dependent Data into  -- DataOutActivisionC07ADPCOBRABen --
************************************************************/
INSERT	INTO DataOutActivisionC07ADPCOBRABen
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
		[RecordType],
		[SSN],
		[ServiceCode],
		[EmployerID],
		[EmployeeSSN],
		[EmployerKey],
		[QBSSN],
		[FirstName],
		[LastName],
		[MiddleInitial],
		[Address1],
		[Address2],
		[City],
		[State],
		[Zip],
		[Country],
		[HomePhone],
		[BusinessPhone],
		[Email],
		[DateofBirth],
		[Gender],
		[MaritalStatus],
		[RelationshiptoEmployee],
		[FullTimeStudent],
		[MedicareFlag],
		[BeneficiaryType],
		[COBRAQualifyingEventDate],
		[DirectBillEventDate],
		[QualifyingEventReason],
		[BillDate],
		[COBRAorDirectBillEndDate],
		[GraceDate],
		[Groupedby1],
		[Groupedby2],
		[Groupedby3],
		[HireDateCoverageStartDate],
		[AnnualSalary],
		[EmployeeClass],
		[Status],
		[SeveranceBeginDate],
		[SeveranceEndDate],
		[SubsidyTransferFlag],
		[COBRAEndDateOverride],
		[MiscellaneousField1],
		[MiscellaneousField2],
		[MiscellaneousField3],
		[MiscellaneousField4],
		[MiscellaneousField5],
		[ReasonIdForInitialRights],
		[IncludeSpouseonInitialRights],
		[Padding],
		[EndofRecord],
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
				'B',                                                   -- [RecordType]
				ISNULL(D.[SSN], 'D' + CAST(D.[DependentOrder] AS varchar) + REPLACE(P.[SSN], '-', '')),     -- [SSN]
				'BC',                                                  -- [ServiceCode]
				'21710',                                                   -- [EmployerID]
				P.[SSN],                                                  -- [EmployeeSSN]
				NULL,                                                  -- [EmployerKey]
				ISNULL(D.[SSN], 'D' + CAST(D.[DependentOrder] AS varchar) + REPLACE(P.[SSN], '-', '')),     -- [QBSSN]
				D.[FirstName],                                                    -- [FirstName]
				D.[LastName],                                                     -- [LastName]
				D.[MiddleName],                                                -- [MiddleInitial]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Address]
					WHEN 0 THEN D.[Address]
				END,                                                     -- [Address1]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN 
						CASE
							WHEN LEN(LTRIM(RTRIM(P.[Address2]))) < 2 THEN P.[Address2] + '.'
							ELSE P.[Address2]
						END
					WHEN 0 THEN 
						CASE
							WHEN LEN(LTRIM(RTRIM(D.[Address2]))) < 2 THEN D.[Address2] + '.'
							ELSE D.[Address2]
						END
				END,                                                     -- [Address2]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[City]
					WHEN 0 THEN D.[City]
				END,                                                         -- [City]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[State]
					WHEN 0 THEN D.[State]
				END,                                                        -- [State]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Zip]
					WHEN 0 THEN D.[Zip]
				END,                                                          -- [Zip]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN 
						CASE 
							WHEN S.[StateID] IS NULL THEN P.[country]
							ELSE 'USA'
						END
					WHEN 0 THEN 
						CASE 
							WHEN SD.[StateID] IS NULL THEN D.[country]
							ELSE 'USA'
						END
				END,                                                      -- [Country]
				NULL,                                                    -- [HomePhone]
				NULL,                                                -- [BusinessPhone]
				NULL,                                                        -- [Email]
				D.[DateofBirth],                                                  -- [DateofBirth]
				D.[eeGenderID],                                                       -- [Gender]
				D.[eeMaritalStatusID],                                                -- [MaritalStatus]
				D.[eeDependentRelationID],                                       -- [RelationshiptoEmployee]
				NULL,                                              -- [FullTimeStudent]
				'N',                                                 -- [MedicareFlag]
				'001',                                              -- [BeneficiaryType]
				PDCC.[Eventdate],                                     -- [COBRAQualifyingEventDate]
				NULL,                                          -- [DirectBillEventDate]
				PDCC.[eeEventsID],                                        -- [QualifyingEventReason]
				NULL,                     -- [BillDate]
				NULL,                                     -- [COBRAorDirectBillEndDate]
				NULL,                                                    -- [GraceDate]
				NULL,                                                   -- [Groupedby1]
				NULL,                                                   -- [Groupedby2]
				NULL,                                                   -- [Groupedby3]
				NULL,                                    -- [HireDateCoverageStartDate]
				NULL,                                                 -- [AnnualSalary]
				NULL,                                                -- [EmployeeClass]
				'N',                                                       -- [Status]
				NULL,                                           -- [SeveranceBeginDate]
				NULL,                                             -- [SeveranceEndDate]
				NULL,                                          -- [SubsidyTransferFlag]
				NULL,                                         -- [COBRAEndDateOverride]
				NULL,                                          -- [MiscellaneousField1]
				NULL,                                          -- [MiscellaneousField2]
				NULL,                                          -- [MiscellaneousField3]
				NULL,                                          -- [MiscellaneousField4]
				NULL,                                          -- [MiscellaneousField5]
				NULL,                                     -- [ReasonIdForInitialRights]
				NULL,                                 -- [IncludeSpouseonInitialRights]
				NULL,                                                      -- [Padding]
				'X',                                                  -- [EndofRecord]
				1,																-- [IncludeInFile],
				1,																-- [ArchiveData],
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
																	AND	PROD.[COBRA_FLAG]			=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND D.[DependentsID] 			= 	PDCC.[DependentsID]
																	-- AND	D.[eeDependentRelationID]	IN	(2, 8)								-- Spouse & Domestic Partner Only?
				INNER JOIN DependentCoverage50 	AS DC 				ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				LEFT JOIN State AS S								ON	S.[StateID]					=	P.[State]
				LEFT JOIN State AS SD								ON	SD.[StateID]				=	D.[State]
		WHERE 	P.[mapJobsID] 				= 	@intJobsID
		AND		P.[MapperID] NOT IN
				(
					SELECT	PersonsMapperID
					FROM	DataOutActivisionC07ADPCOBRABen
					WHERE	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS NULL
				)
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Event ID IN (11, 15, 16)

		If there are more than 1 beneficiary and 1 is a spouse
		or domestic partner, err out the children
************************************************************/
UPDATE	DOD
SET		[ErrorFlag] = 1
FROM	DataOutActivisionC07ADPCOBRABen AS DOS
		INNER JOIN DataOutActivisionC07ADPCOBRABen AS DOD	ON	DOD.[mapJobsID]			=	DOS.[mapJobsID]
															AND	DOD.[PersonsMapperID]	=	DOS.[PersonsMapperID]
															AND	DOD.[ErrorFlag] IS NULL
															AND	DOD.[QualifyingEventReason] IN ('11', '15', '16')
															AND	DOD.[RelationshiptoEmployee] NOT IN ('2', '8')
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[ErrorFlag] IS NULL
AND		DOS.[QualifyingEventReason] IN ('11', '15', '16')
AND		DOS.[RelationshiptoEmployee] IN ('2', '8')


/************************************************************
		Purge old data from table(s)
************************************************************/
DELETE
FROM	DataOutActivisionC07ADPCOBRADep
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Dependent Data into  -- DataOutActivisionC07ADPCOBRADep --
************************************************************/
INSERT	INTO DataOutActivisionC07ADPCOBRADep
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
		[RecordType],
		[SSN],
		[EmployeeSSN],
		[DependentSSN],
		[DependentSequence],
		[FirstName],
		[LastName],
		[MiddleInitial],
		[Address1],
		[Address2],
		[City],
		[State],
		[Zip],
		[Country],
		[HomePhone],
		[BusinessPhone],
		[Email],
		[DateofBirth],
		[Gender],
		[RelationshiptoEmployee],
		[FullTimeStudentFlag],
		[MedicareFlag],
		[Padding],
		[EndofRecord],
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
				'D',                                                   -- [RecordType]
				ISNULL(D.[SSN], REPLACE(P.[SSN], '-', '')),						-- [SSN]
				P.[SSN],                                                  -- [EmployeeSSN]
				D.[SSN],													-- [DependentSSN]
				NULL,                                            				-- [DependentSequence]
				D.[FirstName],                                                    -- [FirstName]
				D.[LastName],                                                     -- [LastName]
				D.[MiddleName],                                                -- [MiddleInitial]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN NULL
					WHEN 0 THEN D.[Address]
				END,                                                     -- [Address1]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN NULL
					WHEN 0 THEN 
						CASE
							WHEN LEN(LTRIM(RTRIM(D.[Address2]))) < 2 THEN D.[Address2] + '.'
							ELSE D.[Address2]
						END
				END,                                                     -- [Address2]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN NULL
					WHEN 0 THEN D.[City]
				END,                                                         -- [City]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN NULL
					WHEN 0 THEN D.[State]
				END,                                                        -- [State]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN NULL
					WHEN 0 THEN D.[Zip]
				END,                                                          -- [Zip]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN NULL
					WHEN 0 THEN 
						CASE 
							WHEN S.[StateID] IS NULL THEN D.[Country]
							ELSE 'USA'
						END
				END,                                                      -- [Country]
				D.[HomePhone],                                                    -- [HomePhone]
				D.[WorkPhone],                                                -- [BusinessPhone]
				D.[Email],                                                        -- [Email]
				D.[DateofBirth],                                                  -- [DateofBirth]
				D.[eeGenderID],                                                       -- [Gender]
				D.[eeDependentRelationID],                                       -- [RelationshiptoEmployee]
				D.[eeDependentstatusID],                                          -- [FullTimeStudentFlag]
				'N',                                                 -- [MedicareFlag]
				NULL,                                                      -- [Padding]
				'X',                                                  -- [EndofRecord]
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
																	AND	PROD.[COBRA_FLAG]			=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[DependentsID]			=	PDCC.[DependentsID]
																	AND	D.[MapperID] NOT IN
																		(
																			SELECT	DISTINCT 
																					[DependentsMapperID]
																			FROM	DataOutActivisionC07ADPCOBRABen
																			WHERE	[mapJobsID] = @intJobsID
																			AND		[ErrorFlag]	IS NULL
																			AND		[DependentsMapperID] IS NOT NULL
																		)
				INNER JOIN DependentCoverage50 	AS DC 				ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
				LEFT JOIN State AS S								ON	S.[StateID]					=	D.[State]
		WHERE 	P.[mapJobsID] 				= 	@intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Purge old data from table(s)
************************************************************/
DELETE
FROM	DataOutActivisionC07ADPCOBRACov
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Employee Coverage Data into  -- DataOutActivisionC07ADPCOBRACov --
************************************************************/
INSERT	INTO DataOutActivisionC07ADPCOBRACov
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
		[RecordType],
		[SSN],
		[EmployeeSSN],
		[PlanID],
		[PlanSequenceNumber],
		[CoverageClassID],
		[PlanBeginDate],
		[PlanEndDate],
		[BeneficiaryRate],
		[BenefitCredit],
		[PolicyAmount],
		[ClientPaidThroughDate],
		[PlanCreditDescriptionId],
		[Padding],
		[EndofRecord],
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
				Ben.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				Ben.[PersonsMapperID],                                              -- [PersonsMapperID]
				Ben.[DependentsMapperID],                                           -- [DependentsMapperID]
				Ben.[MapperID],                                                     -- [MapperID]
				'C',                                                   -- [RecordType]
				Ben.[SSN],                                                          -- [SSN]
				Ben.[EmployeeSSN],                                                  -- [EmployeeSSN]
				PDCC.[OptionsID],                                                       -- [PlanID]
				PROD.[EmployerKey],                                           -- [PlanSequenceNumber]
				CASE
					WHEN PROD.[EmployerKey] = '19' THEN '000'
					ELSE PDCC.[eeCoverageLevelsID]
				END,                                              -- [CoverageClassID]
				NULL,                                                -- [PlanBeginDate]
				NULL,                                                  -- [PlanEndDate]
				CASE
					WHEN PROD.[EmployerKey] = '19' THEN PC.[GoalAmount] / 12
					ELSE NULL
				END,                                              -- [BeneficiaryRate]
				NULL,                                                -- [BenefitCredit]
				NULL,                                                 -- [PolicyAmount]
				NULL,                                        -- [ClientPaidThroughDate]
				NULL,                                      -- [PlanCreditDescriptionId]
				NULL,                                                      -- [Padding]
				'X',                                                  -- [EndofRecord]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PDCC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				PDCC.[eeEventsID],                                        -- [AdditionalInformation]
				PDCC.[ProductsID],                                             -- [CampusProductsID]
				PDCC.[OptionsID],                                              -- [CampusOptionsID]
				PDCC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutActivisionC07ADPCOBRABen AS Ben
				INNER JOIN Persons50 AS P							ON	P.[mapJobsID] 				= 	Ben.[mapJobsID]
																	AND	P.[PersonsID] 				= 	Ben.[PersonsID]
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
																	AND	PROD.[COBRA_FLAG]			=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
		WHERE 	Ben.[mapJobsID]				= 	@intJobsID
		AND		Ben.[DependentsMapperID]	IS 	NULL								--	Employee
		AND		Ben.[ErrorFlag]				IS	NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the Dependent Coverage Data into  -- DataOutActivisionC07ADPCOBRACov --
************************************************************/
INSERT	INTO DataOutActivisionC07ADPCOBRACov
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
		[RecordType],
		[SSN],
		[EmployeeSSN],
		[PlanID],
		[PlanSequenceNumber],
		[CoverageClassID],
		[PlanBeginDate],
		[PlanEndDate],
		[BeneficiaryRate],
		[BenefitCredit],
		[PolicyAmount],
		[ClientPaidThroughDate],
		[PlanCreditDescriptionId],
		[Padding],
		[EndofRecord],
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
				Ben.[SubscriberMapperID], -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				Ben.[PersonsMapperID],                                              -- [PersonsMapperID]
				Ben.[DependentsMapperID],                                           -- [DependentsMapperID]
				Ben.[MapperID],                                                     -- [MapperID]
				'C',                                                   -- [RecordType]
				Ben.[SSN],                                                          -- [SSN]
				Ben.[EmployeeSSN],                                                  -- [EmployeeSSN]
				PDCC.[OptionsID],                                                       -- [PlanID]
				PROD.[EmployerKey],                                           -- [PlanSequenceNumber]
				CASE
					WHEN PROD.[EmployerKey] = '19' THEN '000'
					ELSE PDCC.[eeCoverageLevelsID]
				END,                                              -- [CoverageClassID]
				NULL,                                                -- [PlanBeginDate]
				NULL,                                                  -- [PlanEndDate]
				CASE
					WHEN PROD.[EmployerKey] = '19' THEN PC.[GoalAmount] / 12
					ELSE NULL
				END,                                              -- [BeneficiaryRate]
				NULL,                                                -- [BenefitCredit]
				NULL,                                                 -- [PolicyAmount]
				NULL,                                        -- [ClientPaidThroughDate]
				NULL,                                      -- [PlanCreditDescriptionId]
				NULL,                                                      -- [Padding]
				'X',                                                  -- [EndofRecord]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PDCC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				PDCC.[eeEventsID],                                        -- [AdditionalInformation]
				PDCC.[ProductsID],                                             -- [CampusProductsID]
				PDCC.[OptionsID],                                              -- [CampusOptionsID]
				PDCC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutActivisionC07ADPCOBRABen AS Ben
				INNER JOIN Persons50 AS P							ON	P.[mapJobsID] 				= 	Ben.[mapJobsID]
																	AND	P.[PersonsID] 				= 	Ben.[PersonsID]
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
																	AND	PROD.[COBRA_FLAG]			=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND D.[DependentsID] 			= 	PDCC.[DependentsID]
				INNER JOIN DependentCoverage50 	AS DC 				ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		WHERE 	Ben.[mapJobsID]				= 	@intJobsID
		AND		Ben.[DependentsMapperID]	IS 	NOT NULL								--	Employee
		AND		Ben.[ErrorFlag]				IS	NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Purge old data from table(s)
************************************************************/
DELETE
FROM	DataOutActivisionC07ADPCOBRAPart
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Employee Data into  -- DataOutActivisionC07ADPCOBRAPart --
************************************************************/
INSERT	INTO DataOutActivisionC07ADPCOBRAPart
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
		[RecordType],
		[SSN],
		[EmployeeSSN],
		[ParticipantSSN],
		[DependentSequence],
		[PlanID],
		[PlanSequenceNumber],
		[HIPAAWaitPeriodStartDate],
		[HIPAACoverageStartDate],
		[HIPAACoverageEndDate],
		[Padding],
		[EndofRecord],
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
		[TableRecordIDMed],
		[TableRecordIDDent],
		[TableRecordIDVis],
		[TableRecordIDFSA],
		[TableRecordIDEAP],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				Ben.[PersonsID],                                                    -- [PersonsID]
				Ben.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				Ben.[PersonsMapperID],                                              -- [PersonsMapperID]
				Ben.[DependentsMapperID],                                           -- [DependentsMapperID]
				Ben.[MapperID],                                                     -- [MapperID]
				'P',                                                   -- [RecordType]
				Ben.[SSN],                                                          -- [SSN]
				Ben.[EmployeeSSN],                                                  -- [EmployeeSSN]
				Ben.[SSN],                                               -- [ParticipantSSN]
				NULL,                                            -- [DependentSequence]
				PDCC.[OptionsID],                                                       -- [PlanID]
				PROD.[EmployerKey],                                           -- [PlanSequenceNumber]
				P.[HireDate],                                     -- [HIPAAWaitPeriodStartDate]
				PC.[CoverageBeginDate],                                       -- [HIPAACoverageStartDate]
				PC.[CoverageEndDate],                                         -- [HIPAACoverageEndDate]
				NULL,                                                      -- [Padding]
				'X',                                                  -- [EndofRecord]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				PDCC.[eeEventsID],                                        -- [AdditionalInformation]
				PDCC.[ProductsID],                                             -- [CampusProductsID]
				PDCC.[OptionsID],                                              -- [CampusOptionsID]
				PDCC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                    -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                             -- [TableRecordIDMed]
				NULL,                                            -- [TableRecordIDDent]
				NULL,                                             -- [TableRecordIDVis]
				NULL,                                             -- [TableRecordIDFSA]
				NULL,                                             -- [TableRecordIDEAP]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutActivisionC07ADPCOBRABen AS Ben
				INNER JOIN Persons50 AS P							ON	P.[mapJobsID] 				= 	Ben.[mapJobsID]
																	AND	P.[PersonsID] 				= 	Ben.[PersonsID]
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
																	AND	PROD.[COBRA_FLAG]			=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
		WHERE 	Ben.[mapJobsID]				= 	@intJobsID
		AND		Ben.[DependentsMapperID]	IS 	NULL								--	Employee
		AND		Ben.[ErrorFlag]				IS	NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the Dependent Data into  -- DataOutActivisionC07ADPCOBRAPart --
************************************************************/
INSERT	INTO DataOutActivisionC07ADPCOBRAPart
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
		[RecordType],
		[SSN],
		[EmployeeSSN],
		[ParticipantSSN],
		[DependentSequence],
		[PlanID],
		[PlanSequenceNumber],
		[HIPAAWaitPeriodStartDate],
		[HIPAACoverageStartDate],
		[HIPAACoverageEndDate],
		[Padding],
		[EndofRecord],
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
		[TableRecordIDMed],
		[TableRecordIDDent],
		[TableRecordIDVis],
		[TableRecordIDFSA],
		[TableRecordIDEAP],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                       -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				Ben.[PersonsID],                                                    -- [PersonsID]
				Ben.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				Ben.[PersonsMapperID],                                              -- [PersonsMapperID]
				Ben.[DependentsMapperID],                                           -- [DependentsMapperID]
				Ben.[MapperID],                                                     -- [MapperID]
				'P',                                                   -- [RecordType]
				Ben.[SSN],                                                          -- [SSN]
				Ben.[EmployeeSSN],                                                  -- [EmployeeSSN]
				Ben.[SSN],                                               -- [ParticipantSSN]
				NULL,                                            -- [DependentSequence]
				PDCC.[OptionsID],                                                       -- [PlanID]
				PROD.[EmployerKey],                                           -- [PlanSequenceNumber]
				P.[HireDate],                                     -- [HIPAAWaitPeriodStartDate]
				DC.[CoverageBeginDate],                                       -- [HIPAACoverageStartDate]
				DC.[CoverageEndDate],                                         -- [HIPAACoverageEndDate]
				NULL,                                                      -- [Padding]
				'X',                                                  -- [EndofRecord]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				PDCC.[eeEventsID],                                        -- [AdditionalInformation]
				PDCC.[ProductsID],                                             -- [CampusProductsID]
				PDCC.[OptionsID],                                              -- [CampusOptionsID]
				PDCC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                             -- [TableRecordIDMed]
				NULL,                                            -- [TableRecordIDDent]
				NULL,                                             -- [TableRecordIDVis]
				NULL,                                             -- [TableRecordIDFSA]
				NULL,                                             -- [TableRecordIDEAP]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutActivisionC07ADPCOBRABen AS Ben
				INNER JOIN Persons50 AS P							ON	P.[mapJobsID] 				= 	Ben.[mapJobsID]
																	AND	P.[PersonsID] 				= 	Ben.[PersonsID]
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NOT NULL								--	Dependent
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
																	AND	PROD.[COBRA_FLAG]			=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND D.[DependentsID] 			= 	PDCC.[DependentsID]
				INNER JOIN DependentCoverage50 	AS DC 				ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		WHERE 	Ben.[mapJobsID]				= 	@intJobsID
		AND		Ben.[DependentsMapperID]	IS 	NOT NULL								--	Dependent
		AND		Ben.[ErrorFlag]				IS	NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the Dependent Data into  -- DataOutActivisionC07ADPCOBRAPart --
************************************************************/
INSERT	INTO DataOutActivisionC07ADPCOBRAPart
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
		[RecordType],
		[SSN],
		[EmployeeSSN],
		[ParticipantSSN],
		[DependentSequence],
		[PlanID],
		[PlanSequenceNumber],
		[HIPAAWaitPeriodStartDate],
		[HIPAACoverageStartDate],
		[HIPAACoverageEndDate],
		[Padding],
		[EndofRecord],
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
		[TableRecordIDMed],
		[TableRecordIDDent],
		[TableRecordIDVis],
		[TableRecordIDFSA],
		[TableRecordIDEAP],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				Ben.[PersonsID],                                                    -- [PersonsID]
				Ben.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				Ben.[PersonsMapperID],                                              -- [PersonsMapperID]
				Ben.[DependentsMapperID],                                           -- [DependentsMapperID]
				Ben.[MapperID],                                                     -- [MapperID]
				'P',                                                   -- [RecordType]
				Ben.[SSN],                                                          -- [SSN]
				Ben.[EmployeeSSN],                                                  -- [EmployeeSSN]
				D.[SSN],                                               -- [ParticipantSSN]
				NULL,                                            -- [DependentSequence]
				PDCC.[OptionsID],                                                       -- [PlanID]
				PROD.[EmployerKey],                                           -- [PlanSequenceNumber]
				P.[HireDate],                                     -- [HIPAAWaitPeriodStartDate]
				DC.[CoverageBeginDate],                                       -- [HIPAACoverageStartDate]
				DC.[CoverageEndDate],                                         -- [HIPAACoverageEndDate]
				NULL,                                                      -- [Padding]
				'X',                                                  -- [EndofRecord]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				PDCC.[eeEventsID],                                        -- [AdditionalInformation]
				PDCC.[ProductsID],                                             -- [CampusProductsID]
				PDCC.[OptionsID],                                              -- [CampusOptionsID]
				PDCC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                             -- [TableRecordIDMed]
				NULL,                                            -- [TableRecordIDDent]
				NULL,                                             -- [TableRecordIDVis]
				NULL,                                             -- [TableRecordIDFSA]
				NULL,                                             -- [TableRecordIDEAP]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutActivisionC07ADPCOBRADep AS Ben
				INNER JOIN Persons50 AS P							ON	P.[mapJobsID] 				= 	Ben.[mapJobsID]
																	AND	P.[PersonsID] 				= 	Ben.[PersonsID]
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NOT NULL								--	Dependent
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
																	AND	PROD.[COBRA_FLAG]			=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND D.[DependentsID] 			= 	PDCC.[DependentsID]
																	AND D.[MapperID] 				= 	Ben.[DependentsMapperID]
				INNER JOIN DependentCoverage50 	AS DC 				ON 	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
																	AND	ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		WHERE 	Ben.[mapJobsID]				= 	@intJobsID
		AND		Ben.[DependentsMapperID]	IS 	NOT NULL								--	Dependent
		AND		Ben.[ErrorFlag]				IS	NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		DataOutActivisionC07ADPCOBRAPart
		Employee
*************************************************************************/
UPDATE	DO
SET		[TableRecordIDMed] = PDCC.[TableRecordID]
FROM	DataOutActivisionC07ADPCOBRAPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NULL								--	Employee
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
															AND	PROD.[EmployerKey]	=	'1'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL

UPDATE	DO
SET		[TableRecordIDDent] = PDCC.[TableRecordID]
FROM	DataOutActivisionC07ADPCOBRAPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NULL								--	Employee
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
															AND	PROD.[EmployerKey]	=	'2'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL


UPDATE	DO
SET		[TableRecordIDVis] = PDCC.[TableRecordID]
FROM	DataOutActivisionC07ADPCOBRAPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NULL								--	Employee
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
															AND	PROD.[EmployerKey]	=	'3'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL


UPDATE	DO
SET		[TableRecordIDFSA] = PDCC.[TableRecordID]
FROM	DataOutActivisionC07ADPCOBRAPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NULL								--	Employee
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
															AND	PROD.[EmployerKey]	=	'19'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL


UPDATE	DO
SET		[TableRecordIDEAP] = PDCC.[TableRecordID]
FROM	DataOutActivisionC07ADPCOBRAPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NULL								--	Employee
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
															AND	PROD.[EmployerKey]	=	'29'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL


/*************************************************************************
		DataOutActivisionC07ADPCOBRAPart
		Dependent
*************************************************************************/
UPDATE	DO
SET		[TableRecordIDMed] = PDCC.[TableRecordID]
FROM	DataOutActivisionC07ADPCOBRAPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NOT NULL								--	Employee
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
															AND	PROD.[EmployerKey]	=	'1'
		INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND	D.[EmployersID]		=	PDCC.[EmployersID]
															AND	D.[PersonsID] 		= 	PDCC.[PersonsID]
															AND D.[DependentsID] 	= 	PDCC.[DependentsID]
															AND D.[MapperID] 		= 	DO.[DependentsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL

UPDATE	DO
SET		[TableRecordIDDent] = PDCC.[TableRecordID]
FROM	DataOutActivisionC07ADPCOBRAPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NOT NULL								--	Employee
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
															AND	PROD.[EmployerKey]	=	'2'
		INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND	D.[EmployersID]		=	PDCC.[EmployersID]
															AND	D.[PersonsID] 		= 	PDCC.[PersonsID]
															AND D.[DependentsID] 	= 	PDCC.[DependentsID]
															AND D.[MapperID] 		= 	DO.[DependentsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL


UPDATE	DO
SET		[TableRecordIDVis] = PDCC.[TableRecordID]
FROM	DataOutActivisionC07ADPCOBRAPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NOT NULL								--	Employee
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
															AND	PROD.[EmployerKey]	=	'3'
		INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND	D.[EmployersID]		=	PDCC.[EmployersID]
															AND	D.[PersonsID] 		= 	PDCC.[PersonsID]
															AND D.[DependentsID] 	= 	PDCC.[DependentsID]
															AND D.[MapperID] 		= 	DO.[DependentsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL


UPDATE	DO
SET		[TableRecordIDFSA] = PDCC.[TableRecordID]
FROM	DataOutActivisionC07ADPCOBRAPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NOT NULL								--	Employee
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
															AND	PROD.[EmployerKey]	=	'19'
		INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND	D.[EmployersID]		=	PDCC.[EmployersID]
															AND	D.[PersonsID] 		= 	PDCC.[PersonsID]
															AND D.[DependentsID] 	= 	PDCC.[DependentsID]
															AND D.[MapperID] 		= 	DO.[DependentsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL


UPDATE	DO
SET		[TableRecordIDEAP] = PDCC.[TableRecordID]
FROM	DataOutActivisionC07ADPCOBRAPart AS DO
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC	ON	PDCC.[mapJobsID]	=	DO.[mapJobsID]
															AND	PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID] IS 	NOT NULL								--	Employee
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]	=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
															AND	PROD.[EmployerKey]	=	'29'
		INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND	D.[EmployersID]		=	PDCC.[EmployersID]
															AND	D.[PersonsID] 		= 	PDCC.[PersonsID]
															AND D.[DependentsID] 	= 	PDCC.[DependentsID]
															AND D.[MapperID] 		= 	DO.[DependentsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL


/*************************************************************************
		DataOutActivisionC07ADPCOBRADep - SSN (IQB)
		Beneficiary’s Social Security Number as defined in field 2 of Beneficiary record.   
		Links dependent to beneficiary.
*************************************************************************/
UPDATE	DOD
SET		[SSN] = DOB.[SSN]
FROM	DataOutActivisionC07ADPCOBRADep AS DOD
		INNER JOIN DataOutActivisionC07ADPCOBRABen AS DOB	ON	DOB.[mapJobsID] 		= 	DOD.[mapJobsID]
															AND	DOB.[PersonsMapperID]	=	DOD.[PersonsMapperID]
															AND	DOB.[ErrorFlag]			IS	NULL
															AND	DOB.[SSN]				!=	DOD.[SSN]
WHERE	DOD.[mapJobsID] = @intJobsID


UPDATE	DOC
SET		[SSN] = DOB.[SSN]
FROM	DataOutActivisionC07ADPCOBRACov AS DOC
		INNER JOIN DataOutActivisionC07ADPCOBRABen AS DOB	ON	DOB.[mapJobsID] 		= 	DOC.[mapJobsID]
															AND	DOB.[PersonsMapperID]	=	DOC.[PersonsMapperID]
															AND	DOB.[ErrorFlag]			IS	NULL
															AND	DOB.[SSN]				!=	DOC.[SSN]
WHERE	DOC.[mapJobsID] = @intJobsID


UPDATE	DOP
SET		[SSN] = DOB.[SSN]
FROM	DataOutActivisionC07ADPCOBRAPart AS DOP
		INNER JOIN DataOutActivisionC07ADPCOBRABen AS DOB	ON	DOB.[mapJobsID] 		= 	DOP.[mapJobsID]
															AND	DOB.[PersonsMapperID]	=	DOP.[PersonsMapperID]
															AND	DOB.[ErrorFlag]			IS	NULL
															AND	DOB.[SSN]				!=	DOP.[SSN]
WHERE	DOP.[mapJobsID] = @intJobsID


/*************************************************************************
		DependentSequence
*************************************************************************/
-- Create Temp Table to hold Dependent Data
create table #Dependents 
	(
		PersonsID 			int,
		PersonsMapperID 	uniqueidentifier,
		DependentsID 		int,
		DependentsMapperID 	uniqueidentifier,
		DepFirstName 		varchar(50),
		DepLastName 		varchar(50),
		DepDateOfBirth 		varchar(25),
		IsSpouse 			varchar(20),
		DepOrder 			int
	)


INSERT 	INTO #Dependents	
		(
		PersonsID,
		PersonsMapperID,
		DependentsID,
		DependentsMapperID,
		DepFirstName,
		DepLastName,
		DepDateOfBirth,
		IsSpouse
		)
SELECT 	DISTINCT
		DOD.PersonsID,
		DOD.PersonsMapperID,
		D.[DependentsID],
		DOD.DependentsMapperID,
		DOD.FirstName,
		DOD.LastName,
		CONVERT(varchar, DOD.DateOfBirth, 101),
		CASE D.[eeDependentRelationID]
			when 2 then 1 
			else 0 
		END
FROM	DataOutActivisionC07ADPCOBRADep AS DOD
		INNER JOIN Dependents50 AS D	ON	D.[mapJobsID]	=	DOD.[mapJobsID]
										AND	D.[MapperID]	=	DOD.[DependentsMapperID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[DependentsMapperID] IS NOT NULL


-- Loop through records and set the Sort Order
DECLARE @I INT

SET @I = 1

WHILE @I <= 20
	BEGIN
		UPDATE 	T
		SET 	DepOrder = @I + 1
		FROM 	#Dependents T
				INNER JOIN 	(
							SELECT 	T.PersonsID, 
									'MinDependentsID' = MIN(T.[DependentsID])
							FROM 	#Dependents AS T
							WHERE 	T.DepOrder IS NULL
							AND		T.IsSpouse = 0
							GROUP BY 
									T.PersonsID
						) AS A
					ON 	T.PersonsID 	= 	A.PersonsID
					AND T.DependentsID 	= 	A.MinDependentsID
		SET @I = @I + 1
	END


-- UPDATE the Dependent Fields with the SPOUSE data in the #Dependents temp table.
UPDATE 	DO
SET	
		[DependentSequence] 	= 	'1'
from 	DataOutActivisionC07ADPCOBRADep AS DO
		INNER JOIN #Dependents t_spouse	on 	DO.DependentsMapperID 	= 	t_spouse.DependentsMapperID
										and t_spouse.IsSpouse 		= 	1
WHERE	DO.[mapJobsID] = @intJobsID


-- UPDATE the Dependent Fields with the NON-SPOUSE data in the #Dependents temp table.
UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
										AND t1.DepOrder 			= 	2
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	3
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	4
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	5
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	6
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	7
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	8
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	9
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	10
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	11
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	12
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	13
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	14
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	15
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	16
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	17
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	18
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	19
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRADep DO
		INNER JOIN #Dependents t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	20
WHERE	DO.[mapJobsID] = @intJobsID


-- clean up 
drop table #Dependents


-- Create Temp Table to hold Dependent Data
create table #Dependents2 
	(
		PersonsID 			int,
		PersonsMapperID 	uniqueidentifier,
		DependentsID 		int,
		DependentsMapperID 	uniqueidentifier,
		DepFirstName 		varchar(50),
		DepLastName 		varchar(50),
		DepDateOfBirth 		varchar(25),
		IsSpouse 			varchar(20),
		DepOrder 			int
	)


INSERT 	INTO #Dependents2	
		(
		PersonsID,
		PersonsMapperID,
		DependentsID,
		DependentsMapperID,
		DepFirstName,
		DepLastName,
		DepDateOfBirth,
		IsSpouse
		)
SELECT 	DISTINCT
		DOD.PersonsID,
		DOD.PersonsMapperID,
		D.[DependentsID],
		DOD.DependentsMapperID,
		D.FirstName,
		D.LastName,
		CONVERT(varchar, D.DateOfBirth, 101),
		CASE D.[eeDependentRelationID]
			when 2 then 1 
			else 0 
		END
FROM	DataOutActivisionC07ADPCOBRAPart AS DOD
		INNER JOIN Dependents50 AS D	ON	D.[mapJobsID]	=	DOD.[mapJobsID]
										AND	D.[MapperID]	=	DOD.[DependentsMapperID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[DependentsMapperID] IS NOT NULL


-- Loop through records and set the Sort Order
SET @I = 1

WHILE @I <= 20
	BEGIN
		UPDATE 	T
		SET 	DepOrder = @I + 1
		FROM 	#Dependents2 T
				JOIN 	(
							SELECT 	T.PersonsID, 
									'MinDependentsID' = MIN(T.[DependentsID])
							FROM 	#Dependents2 AS T
							WHERE 	T.DepOrder IS NULL
							AND		T.IsSpouse = 0
							GROUP BY 
									T.PersonsID
						) AS A
					ON 	T.PersonsID 	= 	A.PersonsID
					AND T.DependentsID 	= 	A.MinDependentsID
		SET @I = @I + 1
	END


-- UPDATE the Dependent Fields with the SPOUSE data in the #Dependents2 temp table.
UPDATE 	DO
SET	
		[DependentSequence] 	= 	'1'
from 	DataOutActivisionC07ADPCOBRAPart AS DO
		INNER JOIN #Dependents2 t_spouse	on 	DO.DependentsMapperID 	= 	t_spouse.DependentsMapperID
										and t_spouse.IsSpouse 		= 	1
WHERE	DO.[mapJobsID] = @intJobsID


-- UPDATE the Dependent Fields with the NON-SPOUSE data in the #Dependents2 temp table.
UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
										AND t1.DepOrder 			= 	2
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	3
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	4
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	5
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	6
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	7
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	8
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	9
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	10
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	11
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	12
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	13
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	14
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	15
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	16
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	17
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	18
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	19
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE 	DO
SET		[DependentSequence] 	= 	t1.DepOrder
from 	DataOutActivisionC07ADPCOBRAPart DO
		INNER JOIN #Dependents2 t1	ON 	DO.DependentsMapperID 	= 	t1.DependentsMapperID
									AND t1.DepOrder 			= 	20
WHERE	DO.[mapJobsID] = @intJobsID


-- clean up 
drop table #Dependents2


/******************************************************************
		DataOutActivisionC07ADPCOBRADep
		If the COBRA event id = 11,15, or 16, then Coverage Class ID is dependent on the number of dependents.

		If number of dependents = 0, then set to “001”

		If number of dependents = 1, then set to “009”

		If number of dependents > 1, then set to “004”
*******************************************************************/
-- =============================================
-- Create temp table
-- =============================================
CREATE TABLE #tCovDepCount
	(
		EmployeeSSN	char(11)	NOT NULL,
		DepCount	tinyint		NOT	NULL
	)


INSERT	INTO #tCovDepCount
		(
		[EmployeeSSN],
		[DepCount]
		)
		(
		SELECT	
				[EmployeeSSN],
				COUNT(*)
		FROM	DataOutActivisionC07ADPCOBRADep
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		[AdditionalInformation] IN ('11', '15', '16')
		GROUP BY
				[EmployeeSSN]
		)
		

UPDATE	Cov
SET		[CoverageClassID]	=	
			CASE 
				WHEN ISNULL(t.[DepCount], 0) = 0 	THEN '001'
				WHEN ISNULL(t.[DepCount], 0) = 1 	THEN '009'
				WHEN ISNULL(t.[DepCount], 0) > 1 	THEN '004'
				ELSE 'XXX'
			END
FROM	DataOutActivisionC07ADPCOBRACov AS Cov
		LEFT JOIN #tCovDepCount AS t 	ON	t.[EmployeeSSN]	=	Cov.[EmployeeSSN]
WHERE	Cov.[mapJobsID] = @intJobsID
AND		Cov.[ErrorFlag] IS NULL
AND		Cov.[AdditionalInformation] IN ('11', '15', '16')


DROP TABLE #tCovDepCount


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Inserting Employee data into DataOutActivisionC07ADPCOBRABen.'
			WHEN 2 	THEN 'Error There was a Problem Inserting Dependent data into DataOutActivisionC07ADPCOBRABen.'
			WHEN 3 	THEN 'Error There was a Problem Inserting Dependent data into DataOutActivisionC07ADPCOBRADep.'
			WHEN 4 	THEN 'Error There was a Problem Inserting Employee data into DataOutActivisionC07ADPCOBRACov.'
			WHEN 5 	THEN 'Error There was a Problem Inserting Dependent data into DataOutActivisionC07ADPCOBRACov.'
			WHEN 6 	THEN 'Error There was a Problem Inserting Employee data into DataOutActivisionC07ADPCOBRAPart.'
			WHEN 7 	THEN 'Error There was a Problem Inserting Dependent data into DataOutActivisionC07ADPCOBRAPart.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
