create procedure stage.sp_DATAOUT_ICW_C11_Unum_VTL
	(	
		@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int
	)

AS

/******************************************************************
Purpose :   This will Populate The DataOutICWC11UnumVTL table

Inputs  :   EmployersID	@intEmployersID 
			JobID		@intJobsID 
		
Returns :   None

Authors :	Jason Carden	Created		7/22/2005

			Thuy Bui		08/29/2005	Modified the join to only pull records for product 16 option 2
			
			Thuy Bui		03/29/2006	TD #108
										Eric Vaughn <evaughn>, 3/28/2006:  I updated column AA with values to send 
										based on BAFF ClassID.  Please make change and pull a new test file.
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	
	SET @intEmployersID 		= 25
	SET @intJobsID 				= 719
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON


-- Delete the DataOutICWC11UnumVTL Table
DELETE
FROM	DataOutICWC11UnumVTL
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the PERSON Data into  -- DataOutICWC11UnumVTL --
************************************************************/
INSERT	INTO DataOutICWC11UnumVTL(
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
		[PolicyNumber],
		[Division],
		[MemberID],
		[DateofHire],
		[Salary],
		[SalaryMode],
		[HoursWorked],
		[TerminationDate],
		[ReasonforTermination],
		[NewMemberID],
		[EEFirstName],
		[EEMiddleName],
		[EELastName],
		[EENameSuffix],
		[Gender],
		[EEDateofBirth],
		[MaritalStatus],
		[SpouseFirstName],
		[SpouseGender],
		[SpouseBirthDate],
		[TobaccoUse],
		[TobaccoChangeDate],
		[EligibilityQual1],
		[Class],
		[SignatureDate],
		[EffectiveDate],
		[SpouseCoverage],
		[ChildCoverage],
		-- [EECovered],
		-- [EEProduct],
		-- [EEBenefitEffectiveDate],
		-- [EEBenefitQualifyingDate],
		-- [EEBenefitSignatureDate],
		-- [EEBenefitTerminationDate],
		-- [EEBenefitTerminationReason],
		-- [EEBenefitSelectionAmount],
		-- [EEBenefitSelection],
		-- [OptionBAFFCode14],
		-- [OptionBAFFCode16],
		-- [OptionBAFFCode18],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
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
				'549841',                                                 -- [PolicyNumber]
				'0001',                                                     -- [Division]
				P.[SSN],                                                     -- [MemberID]
				P.[HireDate],                                                   -- [DateofHire]
				CAST(SAL.[Salary1Value] AS varchar),                                                       -- [Salary]
				'A',                                                   -- [SalaryMode]
				NULL,                                                  -- [HoursWorked]
				NULL,                                              -- [TerminationDate]
				NULL,                                         -- [ReasonforTermination]
				NULL,                                                  -- [NewMemberID]
				P.[FirstName],                                                  -- [EEFirstName]
				P.[MiddleName],                                                 -- [EEMiddleName]
				P.[LastName],                                                   -- [EELastName]
				P.[NameSuffix],                                                 -- [EENameSuffix]
				P.[eeGenderID],                                                       -- [Gender]
				P.[DateOfBirth],                                                -- [EEDateofBirth]
				CAST(P.[eeMaritalStatusID] AS varchar),            				-- [MaritalStatus]
				NULL,                                              -- [SpouseFirstName]
				NULL,                                                 -- [SpouseGender]
				NULL,                                              -- [SpouseBirthDate]
				'N',                                                   -- [TobaccoUse]
				NULL,                                            -- [TobaccoChangeDate]
				CL.[EmployerKey],                                             -- [EligibilityQual1]
				'1000',                                                        -- [Class]
				NULL,                                                -- [SignatureDate]
				NULL,                                                -- [EffectiveDate]
				'N',                                               -- [SpouseCoverage]
				'N',                                                -- [ChildCoverage]
				-- P.[EECovered],                                                -- [PersonCovered]
				-- P.[EEProduct],                                                      -- [Product]
				-- P.[EEBenefitEffectiveDate],                                         -- [BenefitEffectiveDate]
				-- P.[EEBenefitQualifyingDate],                                        -- [BenefitQualifyingDate]
				-- P.[EEBenefitSignatureDate],                                         -- [BenefitSignatureDate]
				-- P.[EEBenefitTerminationDate],                                       -- [BenefitTerminationDate]
				-- P.[EEBenefitTerminationReason],                                     -- [BenefitTerminationReason]
				-- P.[EEBenefitSelectionAmount],                                       -- [BenefitSelectionAmount]
				-- P.[EEBenefitSelection],                                             -- [BenefitSelection]
				-- P.[OptionBAFFCode14],                                             -- [OptionBAFFCode14]
				-- P.[OptionBAFFCode16],                                             -- [OptionBAFFCode16]
				-- P.[OptionBAFFCode18],                                             -- [OptionBAFFCode18]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				'4',                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS CEL				ON 	CEL.[EmployersID] 			= 	P.[EmployersID]
																	AND	CEL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	CEL.[LocationFlag]			=	0
				INNER JOIN PersonSalaryValue50 AS SAL				ON 	SAL.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	SAL.[EmployersID] 			= 	P.[EmployersID]
																	AND	SAL.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camPayCycle AS PAY						ON 	PAY.[EmployersID] 			= 	P.[EmployersID]
																	AND	PAY.[PayCycleID] 			= 	P.[PayCycleID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID] 			= 	P.[EmployersID]
																	AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
																	AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
																	AND	PROD.[EmployerKey]			=	'16'
				INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
																	AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
																	AND OPT.[OptionsID] 			= 	PC.[OptionsID]
																	AND	OPT.[OptOutFlag]			=	0
																	AND	OPT.[EmployerKey]			=	'2'
				INNER JOIN camClasses AS CL							ON 	CL.[EmployersID] 			= 	P.[EmployersID]
																	AND	CL.[eeClassID] 				= 	P.[eeClassID]
		WHERE 	P.[mapJobsID] = @intJobsID
		/*
		AND	((CAST(PROD.EmployerKey AS int) = 16) AND (CAST(OPT.Employerkey AS int) = (2)))   				
		OR	((CAST(PROD.EmployerKey AS int) = 16) AND (CAST(OPT.Employerkey AS int) = (2))
				AND ((CAST(PROD.EmployerKey AS int) = 14) AND (CAST(OPT.Employerkey AS int) IN (1, 2))))
		OR  ((CAST(PROD.EmployerKey AS int) = 16) AND (CAST(OPT.Employerkey AS int) = (2))
				AND ((CAST(PROD.EmployerKey AS int) = 18) AND (CAST(OPT.Employerkey AS int) = (1))))
		OR  ((CAST(PROD.EmployerKey AS int) = 16) AND (CAST(OPT.Employerkey AS int) = (2))
				AND ((CAST(PROD.EmployerKey AS int) = 14) AND (CAST(OPT.Employerkey AS int) IN (1, 2)))
				AND ((CAST(PROD.EmployerKey AS int) = 18) AND (CAST(OPT.Employerkey AS int) = (1))))
		*/
		
		-- 14	==	Employee Supplemental Life
			-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
			-- 2	==	Employee Supplemental Term Life for Tobacco User
			-- 3	==	?????
		-- 16	==	Spouse Supplemental Life
			-- 2	==	Grandfather Spouse Supplemental Term Life										
		-- 18	==	Child(ren) Supplemental Life
			-- 1	==	Child(ren) Supplemental Term Life
										
		)			 
	

/************************************************************
 		Update OptionsID info for Products 14, 16, and 18
************************************************************/
UPDATE	DO
SET		[OptionBAFFCode14] 	= 	OPT.[EmployerKey],
		[CoverageEndDate14]	= 	PC.[CoverageEndDate]
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'14' 				-- 14	==	Employee Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID

	
UPDATE	DO
SET		[OptionBAFFCode16] = OPT.[EmployerKey],
		[CoverageEndDate16]	= 	PC.[CoverageEndDate]
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'16' 				-- 16	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID

	
UPDATE	DO
SET		[OptionBAFFCode18] = OPT.[EmployerKey],
		[CoverageEndDate18]	= 	PC.[CoverageEndDate]
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'18' 				-- 18	==	Child(ren) Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID

	
/************************************************************
 		Update MemberID with Spouse SSN	if EE has only 
 		selected Spouse Grandfathered coverage Productsid 16 
 		OptionsID 2
************************************************************/
UPDATE	DO
SET		[MemberID] 		= 	D.[SSN],
		[EEFirstName] 	= 	D.[FirstName],
		[EEMiddleName] 	= 	D.[MiddleName],
		[EELastName] 	= 	D.[LastName],
		[EENameSuffix] 	= 	D.[NameSuffix],
		[Gender] 		= 	D.[eeGenderID],
		[EEDateOfBirth] = 	D.[DateOfBirth],
		[Class] 		= 	'2000'
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID]	= 	DO.[mapJobsID]
										AND	D.[PersonsID] 	= 	DO.[PersonsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(
			(DO.[OptionBAFFCode14] = '99') 	AND
			(DO.[OptionBAFFCode16] = '2')	AND
			(DO.[OptionBAFFCode18] = '99')
		)
AND		D.[eeDependentRelationID] = 2									-- 2	== 	Spouse


UPDATE	DO
SET		[SignatureDate] = PC.[AssignmentDate],
		[EffectiveDate] = PC.[CoverageChangeDate]
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'16' 				-- 16	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 	= 	'2'
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(
			(DO.[OptionBAFFCode14] = '99') 	AND
			(DO.[OptionBAFFCode16] = '2')	AND
			(DO.[OptionBAFFCode18] = '99')
		)


/************************************************************
		Update Signature Date with CoverageBeginDate and Effective Date with Coverage Change Date for Supp. Life
************************************************************/
UPDATE	DO
SET		[SignatureDate] = PC.[AssignmentDate],
		[EffectiveDate] = PC.[CoverageChangeDate]
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'14' 				-- 14	==	Employee Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 	IN	('1', '2')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ProcessOrder] = '4'
		

/************************************************************
		Update ReasonForTermination, Termination Date with CoverageEndDate for Supplemental Life
************************************************************/
UPDATE	DO
SET		[ReasonForTermination] = 
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	NULL
			END,					
		[TerminationDate] = PC.[CoverageEndDate]
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	P.[MapperID] 			= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PC.[EmployersID] 		= 	P.[EmployersID]
															AND	PC.[PersonsID] 			= 	P.[PersonsID]
															AND	PC.[CoverageEndDate] 	IS 	NOT NULL
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'14' 				-- 14	==	Employee Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
															AND OPT.[OptionsID] 		= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 		IN	('1', '2')
															AND	OPT.[EmployerKey]		=	DO.[OptionBAFFCode14]
WHERE 	DO.[mapJobsID] 		= @intJobsID
AND		DO.[ProcessOrder] 	= '4'
		

UPDATE	DO
SET		[ReasonForTermination] 	= 	
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	NULL
			END,					
		[TerminationDate] 		= 	PC.[CoverageEndDate]
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	P.[MapperID] 			= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PC.[EmployersID] 		= 	P.[EmployersID]
															AND	PC.[PersonsID] 			= 	P.[PersonsID]
															AND	PC.[CoverageEndDate] 	IS 	NOT NULL
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'16' 				-- 16	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
															AND OPT.[OptionsID] 		= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 		IN	('2')
															AND	OPT.[EmployerKey]		=	DO.[OptionBAFFCode16]
WHERE 	DO.[mapJobsID] 		= @intJobsID
AND		DO.[ProcessOrder] 	= '4'
		

UPDATE	DO
SET		[ReasonForTermination] 	= 	
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	NULL
			END,					
		[TerminationDate] 		= 	PC.[CoverageEndDate]
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	P.[MapperID] 			= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PC.[EmployersID] 		= 	P.[EmployersID]
															AND	PC.[PersonsID] 			= 	P.[PersonsID]
															AND	PC.[CoverageEndDate] 	IS 	NOT NULL
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'18' 				-- 18	==	Child(ren) Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
															AND OPT.[OptionsID] 		= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 		=	'1'
															AND	OPT.[EmployerKey]		=	DO.[OptionBAFFCode18]
WHERE 	DO.[mapJobsID] 		= @intJobsID
AND		DO.[ProcessOrder] 	= '4'
		

/************************************************************
		Update PERSON TobaccoUse
************************************************************/
UPDATE	DO
SET		[TobaccoUse] = 'Y'
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	P.[MapperID] 			= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PC.[EmployersID] 		= 	P.[EmployersID]
															AND	PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'14' 				-- 14	==	Employee Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
															AND OPT.[OptionsID] 		= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 		=	'2'					-- 2	==	Employee Supplemental Term Life for Tobacco User
															AND	OPT.[EmployerKey]		=	DO.[OptionBAFFCode14]
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'


/************************************************************
		Update PERSON Spouse Data 
************************************************************/
UPDATE	DO
SET		[SpouseCoverage] 	= 	'Y',
		[SpouseFirstName] 	= 	D.[FirstName],
		[SpouseGender] 		= 	D.[eeGenderID],
		[SpouseBirthDate] 	= 	D.[DateOfBirth]
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	P.[MapperID] 			= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PC.[EmployersID] 		= 	P.[EmployersID]
															AND	PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'16' 				-- 16	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
															AND OPT.[OptionsID] 		= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 		IN	('2')
															AND	OPT.[EmployerKey]		=	DO.[OptionBAFFCode16]
		INNER JOIN Dependents50 AS D						ON 	D.[mapJobsID] 			= 	P.[mapJobsID]
															AND	D.[EmployersID] 		= 	P.[EmployersID]
															AND	D.[PersonsID] 			= 	P.[PersonsID]
															AND	D.[DependentOrder] 		= 	2					-- 2	== 	Spouse
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'


/************************************************************
		Update PERSON ChildLife Coverage Data 
************************************************************/
UPDATE	DO
SET		[ChildCoverage] = 
			CASE DO.[OptionBAFFCode18]
				WHEN '1' 	THEN 'Y'
				WHEN '99' 	THEN 'N'
				ELSE ''
			END
FROM	DataOutICWC11UnumVTL AS DO
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'


/************************************************************
		Update PERSON Supplemental Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[EECovered] 					= 	'Member',
		[EEProduct] 					= 	'Life',
		[EEBenefitEffectiveDate] 		= 	PC.[CoverageChangeDate],
		[EEBenefitQualifyingDate]		=
			CASE 
				WHEN	PC.[eeEventID] IN (8, 9, 10) THEN PC.[EventDate]
				ELSE	NULL
			END,
		[EEBenefitSignatureDate] 		= 	PC.[AssignmentDate],
		[EEBenefitTerminationDate] 		= 	PC.[CoverageEndDate],
		[EEBenefitTerminationReason] 	= 		
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	NULL
			END,
		[EEBenefitSelectionAmount] 		= 	PC.[Volume],
		[ActionFlag] 					= 	'EE'
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	P.[MapperID] 		= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
															AND	PC.[EmployersID] 	= 	P.[EmployersID]
															AND	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'14' 				-- 14	==	Employee Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 	IN	('1', '2')
															AND	OPT.[EmployerKey]	=	DO.[OptionBAFFCode14]
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'
AND		DO.[EECovered] 		IS 	NULL


/************************************************************
		Update PERSON Spouse Life Coverage Data 
************************************************************/
-- There is no Employee coverage but there is spouse coverage
-- Move Spouse information to Employee slot
UPDATE	DO
SET		[EECovered] 					= 	'Spouse',
		[EEProduct] 					= 	'Life',
		[EEBenefitEffectiveDate] 		= 	PC.[CoverageChangeDate],
		[EEBenefitQualifyingDate]		=
			CASE 
				WHEN	PC.[eeEventID] IN (8, 9, 10) THEN PC.[EventDate]
				ELSE	NULL
			END,
		[EEBenefitSignatureDate] 		= 
			CASE
				WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > 
						CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
				ELSE DO.[SignatureDate]
			END,
		[EEBenefitTerminationDate] 		= 	PC.[CoverageEndDate],
		[EEBenefitTerminationReason] 	= 		
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	NULL
			END,
		[EEBenefitSelectionAmount] 		= 	PC.[Volume],
		[ActionFlag] 					= 	'S1'
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	P.[MapperID] 		= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
															AND	PC.[EmployersID] 	= 	P.[EmployersID]
															AND	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'16' 				-- 16	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 	IN	('2')
															AND	OPT.[EmployerKey]	=	DO.[OptionBAFFCode16]
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'
AND		DO.[EECovered] 		IS 	NULL


-- There is Employee coverage and there is spouse coverage
-- Move Spouse information to Spouse slot
UPDATE	DO
SET		[SpouseCovered] 					= 	'Spouse',
		[SpouseProduct] 					= 	'Life',
		[SpouseBenefitEffectiveDate] 		= 	PC.[CoverageChangeDate],
		[SpouseBenefitQualifyingDate]		=
			CASE 
				WHEN	PC.[eeEventID] IN (8, 9, 10) THEN PC.[EventDate]
				ELSE	NULL
			END,
		[SpouseBenefitSignatureDate] 		= 
			CASE
				WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > 
						CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
				ELSE DO.[SignatureDate]
			END,
		[SpouseBenefitTerminationDate] 		= 	PC.[CoverageEndDate],
		[SpouseBenefitTerminationReason] 	= 		
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	NULL
			END,
		[SpouseBenefitSelectionAmount] 		= 	PC.[Volume],
		[ActionFlag] 						= 	'S2'
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	P.[MapperID] 		= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
															AND	PC.[EmployersID] 	= 	P.[EmployersID]
															AND	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'16' 				-- 16	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 	IN	('2')
															AND	OPT.[EmployerKey]	=	DO.[OptionBAFFCode16]
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'
AND		DO.[EECovered] 		IS 	NOT NULL
AND		DO.[ActionFlag] 	!= 	'S1'


/************************************************************
-- Update PERSON Child Life Coverage Data 
************************************************************/
-- There is only Child(ren) coverage
-- Move Child information to Employee slot
UPDATE	DO
SET		[EECovered] 					= 	'Child',
		[EEProduct] 					= 	'Life',
		[EEBenefitEffectiveDate] 		= 	PC.[CoverageChangeDate],
		[EEBenefitQualifyingDate]		=
			CASE 
				WHEN	PC.[eeEventID] IN (8, 9, 10) THEN PC.[EventDate]
				ELSE	NULL
			END,
		[EEBenefitSignatureDate] 		= 
			CASE
				WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > 
						CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
				ELSE DO.[SignatureDate]
			END,
		[EEBenefitTerminationDate] 		= 	PC.[CoverageEndDate],
		[EEBenefitTerminationReason] 	= 		
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	NULL
			END,
		[EEBenefitSelectionAmount] 		= 	PC.[Volume],
		[ActionFlag] 					= 	'C1'
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	P.[MapperID] 		= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
															AND	PC.[EmployersID] 	= 	P.[EmployersID]
															AND	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'18' 				-- 18	==	Child(ren) Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 	=	'1'
															AND	OPT.[EmployerKey]	=	DO.[OptionBAFFCode18]
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'
AND		DO.[EECovered] 		IS 	NULL


-- There is only Spouse & Child(ren) coverage
-- Move Child information to Spouse slot
UPDATE	DO
SET		[SpouseCovered] 					= 	'Child',
		[SpouseProduct] 					= 	'Life',
		[SpouseBenefitEffectiveDate] 		= 	PC.[CoverageChangeDate],
		[SpouseBenefitQualifyingDate]		=
			CASE 
				WHEN	PC.[eeEventID] IN (8, 9, 10) THEN PC.[EventDate]
				ELSE	NULL
			END,
		[SpouseBenefitSignatureDate] 		= 
			CASE
				WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > 
						CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
				ELSE DO.[SignatureDate]
			END,
		[SpouseBenefitTerminationDate] 		= 	PC.[CoverageEndDate],
		[SpouseBenefitTerminationReason] 	= 		
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	NULL
			END,
		[SpouseBenefitSelectionAmount] 		= 	PC.[Volume],
		[ActionFlag] 						= 	'C2'
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	P.[MapperID] 		= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
															AND	PC.[EmployersID] 	= 	P.[EmployersID]
															AND	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'18' 				-- 18	==	Child(ren) Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 	=	'1'
															AND	OPT.[EmployerKey]	=	DO.[OptionBAFFCode18]
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'
AND		DO.[EECovered] 		IS 	NOT NULL
AND		DO.[ActionFlag] 	NOT IN ('C1', 'S2')


-- There are Employee, Spouse, & Child(ren) coverage
-- Put Child(ren) information to Child(ren) slot
UPDATE	DO
SET		[ChildCovered] 						= 	'Child',
		[ChildProduct] 						= 	'Life',
		[ChildBenefitEffectiveDate] 		= 	PC.[CoverageChangeDate],
		[ChildBenefitQualifyingDate]		=
			CASE 
				WHEN	PC.[eeEventID] IN (8, 9, 10) THEN PC.[EventDate]
				ELSE	NULL
			END,
		[ChildBenefitSignatureDate] 		= 
			CASE
				WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > 
						CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
				ELSE DO.[SignatureDate]
			END,
		[ChildBenefitTerminationDate] 		= 	PC.[CoverageEndDate],
		[ChildBenefitTerminationReason] 	= 		
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	NULL
			END,
		[ChildBenefitSelectionAmount] 		= 	PC.[Volume],
		[ActionFlag] 						= 	'C3'
FROM	DataOutICWC11UnumVTL AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	P.[MapperID] 		= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
															AND	PC.[EmployersID] 	= 	P.[EmployersID]
															AND	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'18' 				-- 18	==	Child(ren) Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 	=	'1'
															AND	OPT.[EmployerKey]	=	DO.[OptionBAFFCode18]
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'
AND		DO.[SpouseCovered] 	IS 	NOT NULL
AND		DO.[ActionFlag] 	!=	'C2'


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
Blanks
*************************************************************************/
/*
INSERT INTO DataOutICWC11UnumVTL
	(
		[mapEmployersID],												-- [mapEmployersID],
		[mapJobsID],													-- [mapJobsID],
		[mapFileLoadLogID],												-- [mapFileLoadLogID],
		[ProcessOrder]													-- [ProcessOrder],
	)
	(
	SELECT 	DISTINCT
			@intEmployersID,										-- [mapEmployersID],
			@intJobsID,												-- [mapJobsID],
			@intFileLoadLogID,										-- [mapFileLoadLogID],
			'3'													-- [ProcessOrder],
	)	
*/


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 4.5 Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
