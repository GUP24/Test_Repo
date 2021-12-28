SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_ICW_C05_Unum_Life_v2    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_ICW_C05_Unum_Life_v2]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_ICW_C05_Unum_Life_v2]
GO



CREATE PROCEDURE [dbo].[sp_DATAOUT_ICW_C05_Unum_Life_v2]
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutICWC05UnumLifeSubscriberV2 table

Inputs  :   EmployersID	@intEmployersID 
			JobID		@intJobsID 
		
Returns :   None

Authors :	Thuy Bui	Created		12/14/2004

History	:	R. Collins	Modified	08/08/2005
									Clear BenefitSelectionAmount for Spouse Grandfathered Supplement Life (Product 16, Option 2)
									Where the termination Date is not null - RWC per TD #3955, Comment by Connie Chang 5/26/2005

			Thuy Bui	Modified	03/29/2006	TD #1107
									Eric Vaughn <evaughn>, 3/28/2006:  Specs have been updated to change value 
									for column AA based on BAFF ClassID.  Also added note under Record Layout 
									that product 16 option 2 should not be sent and crossed out old note 
									regarding those records.  Please update code and pull a test file.
									
			R. Collins 	Modified	12/20/2006	TD #1900 (BAEDI) and ITG #45938
									Eric Vaughn <evaughn>, 12/18/2006:  
									Updated to change BAFF Product Codes (14=40, 16=74, 18=42) and corresponding BAFF Option Codes
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	
	SET @intEmployersID 		= 25
	SET @intJobsID 				= 278
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON


-- Delete the DataOutICWC05UnumLifeSubscriberV2 Table
DELETE
FROM	DataOutICWC05UnumLifeSubscriberV2
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutICWC05UnumLifeSubscriberV2 --
************************************************************/
INSERT	INTO DataOutICWC05UnumLifeSubscriberV2(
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
				'AAI',                                             -- [EligibilityQual1]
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
				INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
																	AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
																	AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				INNER JOIN camClasses AS CL							ON 	CL.[EmployersID] 			= 	P.[EmployersID]
																	AND	CL.[eeClassID] 				= 	P.[eeClassID]
		WHERE 	P.mapJobsID = @intJobsID
		AND		
				(
						(
						(CAST(PROD.EmployerKey AS int) 	= 	40) AND				-- 40	==	Employee Supplemental Life
						(CAST(OPT.Employerkey AS int) 	IN 	(1, 2))				-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
																				-- 2	==	Employee Supplemental Term Life for Tobacco User
																
						)
				OR		(
						(CAST(PROD.EmployerKey AS int) 	= 	74) AND				-- 74	==	Spouse Supplemental Life
						(CAST(OPT.Employerkey AS int) 	= 	10)					-- 1	==	Spouse Supplemental Term Life
						)
				OR		(
						(CAST(PROD.EmployerKey AS int) 	= 	42) AND				-- 42	==	Child(ren) Supplemental Life
						(CAST(OPT.Employerkey AS int) 	= 	1)						-- 1	==	Child(ren) Supplemental Term Life
						)
				)
		-- Richard W Collins, per TD #3955
		AND		PC.[eeElectionTypeID] != 16										-- Do not show dependency EOI records
		)			 
	

/************************************************************
 		Update OptionsID info for Products 14 = 40, 16 = 74, and 18 = 42
************************************************************/
UPDATE	DO
SET		[OptionBAFFCode14] 	= 	OPT.[EmployerKey],
		[CoverageEndDate14]	= 	PC.[CoverageEndDate]
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'40' 				-- 14	==	Employee Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID

	
UPDATE	DO
SET		[OptionBAFFCode16] 	= 	OPT.[EmployerKey],
		[CoverageEndDate16]	= 	PC.[CoverageEndDate]
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'74' 				-- 16	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID

	
UPDATE	DO
SET		[OptionBAFFCode18] = OPT.[EmployerKey],
		[CoverageEndDate18]	= 	PC.[CoverageEndDate]
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'42' 				-- 18	==	Child(ren) Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID

	
/************************************************************
 		Update MemberID with Spouse SSN	if EE has only 
 		selected Spouse Grandfathered coverage Productsid 16 
 		OptionsID 2
************************************************************/
/*
UPDATE	DO
SET		[MemberID] 		= 	D.[SSN],
		[EEFirstName] 	= 	D.[FirstName],
		[EEMiddleName] 	= 	D.[MiddleName],
		[EELastName] 	= 	D.[LastName],
		[EENameSuffix] 	= 	D.[NameSuffix],
		[Gender] 		= 	D.[eeGenderID],
		[EEDateOfBirth] = 	D.[DateOfBirth],
		[Class] 		= 	'2000'
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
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
		[EffectiveDate] = PC.[CoverageBeginDate]
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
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
*/

/************************************************************
		Update Signature Date with CoverageBeginDate and Effective Date with Coverage Change Date for Supp. Life
************************************************************/
UPDATE	DO
SET		[SignatureDate] = PC.[AssignmentDate],
		[EffectiveDate] = PC.[CoverageBeginDate]
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'40' 				-- 40	==	Employee Supplemental Life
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
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	P.[MapperID] 			= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PC.[EmployersID] 		= 	P.[EmployersID]
															AND	PC.[PersonsID] 			= 	P.[PersonsID]
															AND	PC.[CoverageEndDate] 	IS 	NOT NULL
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'40' 				-- 40	==	Employee Supplemental Life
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
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	P.[MapperID] 			= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PC.[EmployersID] 		= 	P.[EmployersID]
															AND	PC.[PersonsID] 			= 	P.[PersonsID]
															AND	PC.[CoverageEndDate] 	IS 	NOT NULL
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'74' 				-- 74	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
															AND OPT.[OptionsID] 		= 	PC.[OptionsID]
															--AND	OPT.[EmployerKey] 		IN	('10', '15')
															AND	OPT.[EmployerKey] 		=	'10'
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
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	P.[MapperID] 			= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PC.[EmployersID] 		= 	P.[EmployersID]
															AND	PC.[PersonsID] 			= 	P.[PersonsID]
															AND	PC.[CoverageEndDate] 	IS 	NOT NULL
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'42' 				-- 18	==	Child(ren) Supplemental Life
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
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	P.[MapperID] 			= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PC.[EmployersID] 		= 	P.[EmployersID]
															AND	PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'40' 				-- 14	==	Employee Supplemental Life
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
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
															AND	P.[MapperID] 			= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PC.[EmployersID] 		= 	P.[EmployersID]
															AND	PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 		= 	'74' 				-- 16	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 		= 	PC.[ProductsID]
															AND OPT.[OptionsID] 		= 	PC.[OptionsID]
															-- AND	OPT.[EmployerKey] 		IN	('1', '2')
															AND	OPT.[EmployerKey] 		=	'10'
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
				ELSE [ChildCoverage]
			END
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'


/************************************************************
		Update PERSON Supplemental Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[EECovered] 					= 	'LM',
		[EEProduct] 					= 	'5.0AN1',
		[EEBenefitEffectiveDate] 		= 	PC.[CoverageBeginDate],
		[EEBenefitQualifyingDate]		=
			CASE 
				WHEN	PC.[eeEventID] IN (8, 9, 10) THEN PC.[EventDate]
				ELSE	[EEBenefitQualifyingDate]
			END,
		[EEBenefitSignatureDate] 		= 	PC.[AssignmentDate],
		[EEBenefitTerminationDate] 		= 	PC.[CoverageEndDate],
		[EEBenefitTerminationReason] 	= 		
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	[EEBenefitTerminationReason]
			END,
		[EEBenefitSelectionAmount] 		= 	PC.[Volume]
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	P.[MapperID] 		= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
															AND	PC.[EmployersID] 	= 	P.[EmployersID]
															AND	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'40' 				-- 14	==	Employee Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 	IN	('1', '2')
															AND	OPT.[EmployerKey]	=	DO.[OptionBAFFCode14]
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'


/************************************************************
		Update PERSON Spouse Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[SpouseCovered] 					= 	'LS',
		[SpouseProduct] 					= 	'5.0AN1',
		[SpouseBenefitEffectiveDate] 		= 	PC.[CoverageBeginDate],
		[SpouseBenefitQualifyingDate]		=
			CASE 
				WHEN	PC.[eeEventID] IN (8, 9, 10) THEN PC.[EventDate]
				ELSE	[SpouseBenefitQualifyingDate]
			END,
		[SpouseBenefitSignatureDate] 		= 	PC.[AssignmentDate],
		[SpouseBenefitTerminationDate] 		= 	PC.[CoverageEndDate],
		[SpouseBenefitTerminationReason] 	= 		
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	[SpouseBenefitTerminationReason]
			END,
		[SpouseBenefitSelectionAmount] 		= 	PC.[Volume]
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	P.[MapperID] 		= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
															AND	PC.[EmployersID] 	= 	P.[EmployersID]
															AND	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'74' 				-- 16	==	Spouse Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
															-- AND	OPT.[EmployerKey] 	IN	('1', '2')
															AND	OPT.[EmployerKey] 	=	'10'
															AND	OPT.[EmployerKey]	=	DO.[OptionBAFFCode16]
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'
AND		PC.[eeElectionTypeID] != 16


/************************************************************
		Update PERSON Child Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[ChildCovered] 						= 	'LC',
		[ChildProduct] 						= 	'006U0M',
		[ChildBenefitEffectiveDate] 		= 	PC.[CoverageBeginDate],
		[ChildBenefitQualifyingDate]		=
			CASE 
				WHEN	PC.[eeEventID] IN (8, 9, 10) THEN PC.[EventDate]
				ELSE	[ChildBenefitQualifyingDate]
			END,
		[ChildBenefitSignatureDate] 		= 	PC.[AssignmentDate],
		[ChildBenefitTerminationDate] 		= 	PC.[CoverageEndDate],
		[ChildBenefitTerminationReason] 	= 		
			CASE
				WHEN	PC.[CoverageEndDate] IS NOT NULL THEN	CAST(P.[eePersonStatusID] AS varchar)
				ELSE 	[ChildBenefitTerminationReason]
			END,
		[ChildBenefitSelectionAmount] 		= 	PC.[Volume]
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
		INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
															AND	P.[MapperID] 		= 	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
															AND	PC.[EmployersID] 	= 	P.[EmployersID]
															AND	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'42' 				-- 18	==	Child(ren) Supplemental Life
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
															AND OPT.[OptionsID] 	= 	PC.[OptionsID]
															AND	OPT.[EmployerKey] 	=	'1'
															AND	OPT.[EmployerKey]	=	DO.[OptionBAFFCode18]
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'


/************************************************************
		Spouse Grandfathered Supplement Life (Product 16, Option 2)
************************************************************/
/*
UPDATE	DO
SET		[EECovered] 					= 	[SpouseCovered],
		[EEProduct] 					= 	'5.0NR4',
		[EEBenefitEffectiveDate] 		= 	[SpouseBenefitEffectiveDate],
		[EEBenefitQualifyingDate]		=	[SpouseBenefitQualifyingDate],
		[EEBenefitSignatureDate] 		= 	[SpouseBenefitSignatureDate],
		[EEBenefitTerminationDate] 		= 	[SpouseBenefitTerminationDate],
		[EEBenefitTerminationReason] 	= 	[SpouseBenefitTerminationReason],
		[EEBenefitSelectionAmount] 		= 	[SpouseBenefitSelectionAmount],
		[SpouseFirstName]				=	NULL,
		[SpouseGender]					=	NULL,
		[SpouseBirthDate]				=	NULL,
		[TobaccoUse]					=	'N',
		[TobaccoChangeDate]				=	NULL,
		[Class]							=	'2000',
		[SpouseCoverage]				=	NULL,
		[ChildCoverage]					=	NULL,
		[SpouseCovered] 				= 	NULL,
		[SpouseProduct] 				= 	NULL,
		[SpouseBenefitEffectiveDate] 	= 	NULL,
		[SpouseBenefitQualifyingDate]	=	NULL,
		[SpouseBenefitSignatureDate] 	= 	NULL,
		[SpouseBenefitTerminationDate] 	= 	NULL,
		[SpouseBenefitTerminationReason] = 	NULL,
		[SpouseBenefitSelectionAmount] 	= 	NULL,
		[ChildCovered] 					= 	NULL,
		[ChildProduct] 					= 	NULL,
		[ChildBenefitEffectiveDate] 	= 	NULL,
		[ChildBenefitQualifyingDate]	=	NULL,
		[ChildBenefitSignatureDate] 	= 	NULL,
		[ChildBenefitTerminationDate] 	= 	NULL,
		[ChildBenefitTerminationReason] = 	NULL,
		[ChildBenefitSelectionAmount] 	= 	NULL
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'
AND		ISNULL(DO.[OptionBAFFCode14], '')	=	'99'
AND		ISNULL(DO.[OptionBAFFCode16], '')	=	'2'
AND		ISNULL(DO.[OptionBAFFCode18], '')	=	'99'
*/


/*************************************************************
	Richard W Collins		5/27/2005
	
	Clear BenefitSelectionAmount for Spouse Grandfathered Supplement Life (Product 16, Option 2)
	Where the termination Date is not null - RWC per TD #3955, Comment by Connie Chang 5/26/2005
	
************************************************************/
/*
UPDATE	DO
SET		[EEBenefitSelectionAmount] 		= 	NULL
FROM	DataOutICWC05UnumLifeSubscriberV2 AS DO
WHERE 	DO.[mapJobsID] 		= 	@intJobsID
AND		DO.[ProcessOrder] 	= 	'4'
AND		ISNULL(DO.[OptionBAFFCode14], '')	=	'99'
AND		ISNULL(DO.[OptionBAFFCode16], '')	=	'2'
AND		ISNULL(DO.[OptionBAFFCode18], '')	=	'99'
AND		ISNULL(DO.[TerminationDate],'')		!=	''
*/


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
Blanks
*************************************************************************/
/*
INSERT INTO DataOutICWC05UnumLifeSubscriberV2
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
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 4.5 Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

