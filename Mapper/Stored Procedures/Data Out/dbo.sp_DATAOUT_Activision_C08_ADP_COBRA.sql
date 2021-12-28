create procedure stage.sp_DATAOUT_Activision_C08_ADP_COBRA (	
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
	SET @intJobsID 				= 781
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
				@intFileLoadLogID,                     -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'B',                                                   -- [RecordType]
				P.[SSN],                                                          -- [SSN]
				'BN',                                                  -- [ServiceCode]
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
					WHEN P.[State] IN ('AP', 'PR', 'MX', 'CD', 'AE', 'FC', 'XX', 'AB', 'BC') THEN P.[Country]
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
				'010',                                              -- [BeneficiaryType]
				NULL,                                     -- [COBRAQualifyingEventDate]
				NULL,                                          -- [DirectBillEventDate]
				'000',                                        -- [QualifyingEventReason]
				NULL,                                                     -- [BillDate]
				NULL,                                     -- [COBRAorDirectBillEndDate]
				NULL,                                                    -- [GraceDate]
				NULL,                                                   -- [Groupedby1]
				NULL,                                                   -- [Groupedby2]
				NULL,                                                   -- [Groupedby3]
				NULL,                                    -- [HireDateCoverageStartDate]
				NULL,                                                 -- [AnnualSalary]
				NULL,                                                -- [EmployeeClass]
				'X',                                                       -- [Status]
				NULL,                                           -- [SeveranceBeginDate]
				NULL,                                             -- [SeveranceEndDate]
				NULL,                                          -- [SubsidyTransferFlag]
				NULL,                                         -- [COBRAEndDateOverride]
				NULL,                                          -- [MiscellaneousField1]
				NULL,                                          -- [MiscellaneousField2]
				NULL,                                          -- [MiscellaneousField3]
				NULL,                                          -- [MiscellaneousField4]
				NULL,                                          -- [MiscellaneousField5]
				'1',                                     -- [ReasonIdForInitialRights]
				'1',                                 -- [IncludeSpouseonInitialRights]
				NULL,                                                      -- [Padding]
				'X',                                                  -- [EndofRecord]
				1,																-- [IncludeInFile],
				1,																-- [ArchiveData],
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID]			=	P.[EmployersID]
																	AND PC.[PersonsID]				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PC.[ProductsID]
																	AND	PROD.[COBRA_FLAG]			=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
		WHERE 	P.[mapJobsID] 				= 	@intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the Non Employee Data into  -- DataOutActivisionC07ADPCOBRABen --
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
				'BN',                                                  -- [ServiceCode]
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
						cASE
							WHEN LEN(LTRIM(RTRIM(P.[Address2]))) < 2 THEN P.[Address2] + '.'
							ELSE P.[Address2]
						END
					WHEN 0 THEN 
						cASE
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
							WHEN P.[State] IN ('AP', 'PR', 'MX', 'CD', 'AE', 'FC', 'XX', 'AB', 'BC') THEN P.[Country]
							ELSE 'USA'
						END
					WHEN 0 THEN 
						CASE
							WHEN D.[State] IN ('AP', 'PR', 'MX', 'CD', 'AE', 'FC', 'XX', 'AB', 'BC') THEN D.[Country]
							ELSE 'USA'
						END                                                      -- [Country]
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
				'010',                                              -- [BeneficiaryType]
				NULL,                                     -- [COBRAQualifyingEventDate]
				NULL,                              -- [DirectBillEventDate]
				'000',                                        -- [QualifyingEventReason]
				NULL,                                                     -- [BillDate]
				NULL,                                     -- [COBRAorDirectBillEndDate]
				NULL,                                                    -- [GraceDate]
				NULL,                                                   -- [Groupedby1]
				NULL,                                                   -- [Groupedby2]
				NULL,                                                   -- [Groupedby3]
				NULL,                                    -- [HireDateCoverageStartDate]
				NULL,                                                 -- [AnnualSalary]
				NULL,                                                -- [EmployeeClass]
				'X',                                                       -- [Status]
				NULL,                                           -- [SeveranceBeginDate]
				NULL,                                             -- [SeveranceEndDate]
				NULL,                                          -- [SubsidyTransferFlag]
				NULL,                                         -- [COBRAEndDateOverride]
				NULL,                                          -- [MiscellaneousField1]
				NULL,                                          -- [MiscellaneousField2]
				NULL,                                          -- [MiscellaneousField3]
				NULL,                                          -- [MiscellaneousField4]
				NULL,                                          -- [MiscellaneousField5]
				'1',                                     -- [ReasonIdForInitialRights]
				'1',                                 -- [IncludeSpouseonInitialRights]
				NULL,                                                      -- [Padding]
				'X',                                                  -- [EndofRecord]
				1,																-- [IncludeInFile],
				1,																-- [ArchiveData],
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID]			=	P.[EmployersID]
																	AND PC.[PersonsID]				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PC.[ProductsID]
																	AND	PROD.[COBRA_FLAG]			=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID] 				= 	P.[PersonsID]
																	AND	D.[eeDependentRelationID]	IN	(2, 8)								-- Spouse & Domestic Partner Only?
				INNER JOIN DependentCoverage50 	AS DC 				ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID] 			= 	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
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


UPDATE	DO
SET		[HireDateCoverageStartDate] = 
			(
				SELECT	MIN(PC.[CoverageBeginDate])
				FROM	PersonCoverage50 AS PC 					
						INNER JOIN camProducts AS PROD 	ON 	PROD.[EmployersID]	=	PC.[EmployersID]
														AND	PROD.[ProductsID]	= 	PC.[ProductsID]
														AND	PROD.[COBRA_FLAG]	=	1
				WHERE	PC.[mapJobsID] 	= 	DO.[mapJobsID]
				AND 	PC.[PersonsID]	= 	DO.[PersonsID]
			)
FROM 	DataOutActivisionC07ADPCOBRABen AS DO 
WHERE 	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[DependentsMapperID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[HireDateCoverageStartDate] = 
			(
				SELECT	MIN(DC.[CoverageBeginDate])
				FROM	PersonCoverage50 AS PC 					
						INNER JOIN camProducts AS PROD 			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
																AND	PROD.[ProductsID]			= 	PC.[ProductsID]
																AND	PROD.[COBRA_FLAG]			=	1
						INNER JOIN Dependents50 AS D			ON 	D.[mapJobsID] 				= 	PC.[mapJobsID]
																AND	D.[EmployersID]				=	PC.[EmployersID]
																AND	D.[PersonsID] 				= 	PC.[PersonsID]
																AND	D.[MapperID]				=	DO.[DependentsMapperID]
						INNER JOIN DependentCoverage50 	AS DC 	ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
																AND	DC.[EmployersID] 			= 	D.[EmployersID]
																AND	DC.[DependentsID] 			= 	D.[DependentsID]
																AND DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
				WHERE	PC.[mapJobsID] 	= 	DO.[mapJobsID]
				AND 	PC.[PersonsID]	= 	DO.[PersonsID]
			)
FROM 	DataOutActivisionC07ADPCOBRABen AS DO 
WHERE 	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Inserting Employee data into DataOutActivisionC07ADPCOBRABen.'
			WHEN 2 	THEN 'Error There was a Problem Inserting Dependent data into DataOutActivisionC07ADPCOBRABen.'
			WHEN 3 	THEN 'Error There was a Problem Updating Employee HireDateCoverageStartDate data.'
			WHEN 4 	THEN 'Error There was a Problem Updating Dependent HireDateCoverageStartDate data.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
