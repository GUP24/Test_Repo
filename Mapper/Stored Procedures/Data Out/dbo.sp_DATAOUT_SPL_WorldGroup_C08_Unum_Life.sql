create procedure stage.sp_DATAOUT_SPL_WorldGroup_C08_Unum_Life
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutSPLWorldGroupC08UnumHeader table

Inputs  :   EmployersID	@intEmployersID 
			JobID		@intJobsID 
		
Returns :   None

Authors :	Richard W Collins	Created		01/27/2004

History :	Richard W Collins	Modified	03/02/2005
											Modified Headings and added blank column per ISD Ver. 2005.01
											and TD #3366.  
			
			Richard W Collins	Modified	03/08/2005
											Updated Column Payroll Frequency to 'M' from 'B' per TD #3430
			
			Richard W Collins	Modified	3/16/2005
											Changed Hire date to Adjusted Hire Date (field E) per TD #3522
			
			Jason V Carden	Modified		3/30/2005
											Replaced all special characters in firstname, lastname, middlename, namesuffix
											with spaces per TD #3666
			
			Thuy Bui			11/10/2005	TD #472
											SPL C08 - Unum File Domestic Partner name and DOB is not showing up on file
											Modified code to populate spouse information for product 16
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 		int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID		int
	SET 	@intEmployersID 		= 67
	SET	@intJobsID 			= 631
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON


-- Delete the DataOutSPLWorldGroupC08UnumHeader Table
DELETE
FROM	DataOutSPLWorldGroupC08UnumHeader
WHERE	mapJobsID = @intJobsID


-- Insert Header Data Row 
/*	

	Insert Data into Header (Column Headings for Excel)

*/

INSERT	INTO DataOutSPLWorldGroupC08UnumHeader(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	[SubscriberMapperID],
	[IsSubscriber],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[eEnroll2],				-- A
	[Policy],				-- B
	[Division],				-- C
	[MemberID],				-- D
	[DOH],					-- E
	[Salary],				-- F
	[SalaryMode],			-- G
	[Hours],				-- H
	[TermDate],				-- I
	[TermReason],			-- J
	[FillerK],				-- K
	[NewMemberID],			-- L
	[FirstName],			-- M
	[MiddleName],			-- N
	[LastName],				-- O
	[Suffix],				-- P
	[Gender],				-- Q
	[DOB],					-- R
	[EEMaritalStatus],		-- S
	[SpouseFirstName],		-- T
	[SpouseGender],			-- U
	[SpouseDOB],			-- V
	[TobaccoUse],			-- W
	[TobaccoChangeDate],	-- X
	[FillerY],				-- Y
	[PayrollFrequency],		-- Z
	[PayrollDeductionStartDate],	-- AA
	[Class],						-- AB
	[SignatureDate],				-- AC
	[EffectiveDateEffectiveDateofChange],	-- AD
	[SpouseCoverage],						-- AE
	[ChildCoverage],						-- AF
	[EEBenefitID],							-- AG
	[EEPlanCode],							-- AH
	[EEBenefitEffectiveDatE],				-- AI
	[EEBenefitQualifyingDate],				-- AJ
	[EEBenefitSignatureDate],				-- AK
	[EEBenefitTermDate],					-- AL
	[EEBenefitSelectionAmount],				-- AM
	[EEBenefitSelection],					-- AN
	[SpouseBenefitID],						-- AO
	[SpousePlanCode],						-- AP
	[SpouseBenefitEffectiveDatE],			-- AQ
	[SpouseBenefitQualifyingDate], 			-- AR
	[SpouseBenefitSignatureDate],			-- AS
	[SpouseBenefitTermDate],				-- AT
	[SpouseBenefitSelectionAmount],			-- AU
	[SpouseBenefitSelection],				-- AV
	[ChildBenefitID],						-- AW
	[ChildPlanCode],						-- AX
	[ChildBenefitEffectiveDatE],			-- AY
	[ChildBenefitQualifyingDate],			-- AZ
	[ChildBenefitSignatureDate],			-- BA
	[ChildBenefitTermDate],					-- BB
	[ChildBenefitSelectionAmount],			-- BC
	[ChildBenefitSelection],				-- BD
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
	SELECT
		@intEmployersID,  --mapEmployersID
		@intJobsID,		-- mapJobsID
		@intFileLoadLogID,	--mapFileLoadLogID
		NULL,			--PersonsID
		NULL,			--SubscriberMapperID
		0,			--IsSubscriber
		NULL,			--PersonsMapperID
		NULL,			--DependentsPersonsMapperID
		NULL,			--MapperID
		'eEnroll2',			-- A
		'POLICY',			-- B
		'DIVISION',			-- C
		'MEMBER ID',		-- D
		'DOH',				-- E
		'SALARY',			-- F
		'SALARY MODE',		-- G
		'HOURS',			-- H
		'TERM DATE',		-- I
		'TERM REASON',		-- J
		NULL,				-- K
		'NEW MEMBER ID',
		'FIRST NAME',		-- M
		'MIDDLE NAME',		-- N
		'LAST NAME',		-- O
		'SUFFIX',			-- P
		'GENDER',			-- Q
		'DOB',				-- R
		'MARITAL STATUS',	-- S
		'SPOUSE FIRST NAME',-- T
		'SPOUSE GDR',		-- U
		'SPOUSE DOB',		-- V
		'TOBACCO',			-- W
		'TOBACCO CHANGE DATE', -- X
		NULL,					-- Y
		'PAYROLL FREQUENCY',	-- Z
		'PAYROLL DEDUCTION START DATE', -- AA
		'CLASS',						-- AB
		'SIGNATURE DATE',				-- AC
		'EFFECTIVE DATE',				-- AD
		'SPOUSE COVERAGE',				-- AE
		'CHILD COVERAGE',				-- AF
		'BENEFIT ID',					-- AG
		'PLAN CODE',					-- AH
		'BENEFIT EFFECTIVE DATE',		-- AI
		'BENEFIT QUALIFYING DATE',		-- AJ
		'BENEFIT SIGNATURE DATE',		-- AK
		'BENEFIT TERM DATE',			-- AL
		'BENEFIT SELECTION AMOUNT',		-- AM
		'BENEFIT SELECTION',			-- AN
		'BENEFIT ID',					-- AO
		'PLAN CODE',					-- AP
		'BENEFIT EFFECTIVE DATE',		-- AQ
		'BENEFIT QUALIFYING DATE',		-- AR
		'BENEFIT SIGNATURE DATE',		-- AS
		'BENEFIT TERM DATE',			-- AT
		'BENEFIT SELECTION AMOUNT',		-- AU
		'BENEFIT SELECTION',			-- AV
		'BENEFIT ID',					-- AW
		'PLAN CODE',					-- AX
		'BENEFIT EFFECTIVE DATE',		-- AY
		'BENEFIT QUALIFYING DATE',		-- AZ
		'BENEFIT SIGNATURE DATE',		-- BA
		'BENEFIT TERM DATE',			-- BB
		'BENEFIT SELECTION AMOUNT',		-- BC
		'BENEFIT SELECTION',			-- BD
		NULL,	-- ProductsID
		NULL,	-- OptionsID
		NULL,	-- CoverageLevelID
		NULL, -- Additional Information
		NULL,	-- Campus ProductsID
		NULL,	-- Campus OptionsID
		NULL,	-- Campus CoveragelEvelID
		1,	--Process Order
		1,	--IncludeInFile
		1,	--Archive Data
		NULL,  -- ErrorFlag
		NULL   --ActionFlag
)


-- Delete the DataOutSPLWorldGroupC08UnumHeader Table
DELETE
FROM	DataOutSPLWorldGroupC08UnumDetail
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutSPLWorldGroupC08UnumDetail --
************************************************************/
INSERT	INTO DataOutSPLWorldGroupC08UnumDetail(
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
	[eEnroll2],
	[PolicyNum],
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
	[PayrollFrequency],
	[PayrollDeductionStartDate],
	[Class],
	[SignatureDate],
	[EffectiveDate],
	[SpouseCoverage],
	[ChildCoverage],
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
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	--RecordID,                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[MapperID],                     -- [SubscriberMapperID]
	1,                                                 -- [IsSubscriber]
	P.[MapperID],                                              -- [PersonsMapperID]
	NULL,                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	NULL,                                                     -- [eEnroll2]
	'201887',                                                    -- [PolicyNum]
	'0001',                                                     -- [Division]
	P.[SSN],                                                     -- [MemberID]
	P.[AdjustedHireDate],                                                   -- [DateofHire]
	PSV.[Salary1Value],                                                       -- [Salary]
	'A',                                                   -- [SalaryMode]
	NULL,                                                  -- [HoursWorked]
	NULL,                                              -- [TerminationDate]
	CASE P.[eePersonStatusID]
		WHEN 1 THEN 'TE'
		ELSE NULL
	END,                                   -- [ReasonforTermination]
	NULL,                                                  -- [NewMemberID]
	REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (P.[FirstName], '''', ' '), '-', ' '), ',', ' '), '.', ' '), '`', ' '),	-- [EEFirstName]
	REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (P.[MiddleName], '''', ' '), '-', ' '), ',', ' '), '.', ' '), '`', ' '),	-- [EEMiddleName]
	REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (P.[LastName], '''', ' '), '-', ' '), ',', ' '), '.', ' '), '`', ' '),	-- [EELastName]
	REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (P.[NameSuffix], '''', ' '), '-', ' '), ',', ' '), '.', ' '), '`', ' '),	-- [EENameSuffix]
	P.[eeGenderID],                   			                       -- [Gender]    
	P.[DateofBirth],                                                -- [EEDateofBirth]
	P.[eeMaritalStatusID],                                                -- [MaritalStatus]
	NULL,                                              -- [SpouseFirstName]
	NULL,                                                 -- [SpouseGender]
	NULL,                                              -- [SpouseBirthDate]
	'N',                                                   -- [TobaccoUse]
	NULL,                                            -- [TobaccoChangeDate]
	'M',                                             -- [PayrollFrequency]
	NULL, --PC.[CoverageChangeDate],                        -- [PayrollDeductionStartDate]
	'1000',                                                        -- [Class]
	NULL,                                                -- [SignatureDate]
	PSV.[DataChangeDate],                                -- [EffectiveDate]
	NULL,                                               -- [SpouseCoverage]
	NULL,                                                -- [ChildCoverage]
	NULL,                                              -- [ProductBAFFCode]
	NULL,                                               -- [OptionBAFFCode]
	NULL,                                        -- [CoverageLevelBAFFCode]
	NULL,                                        -- [AdditionalInformation]
	NULL,                                             -- [CampusProductsID]
	NULL,                                              -- [CampusOptionsID]
	NULL,                                     -- [CampuseeCoverageLevelsID]
	1,                                                 -- [ProcessOrder]
	1,                                                -- [IncludeInFile]
	1,                                                  -- [ArchiveData]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]                                                           -- [ActionFlag]

	FROM 	Persons50 P 
	INNER JOIN camEmployersLocation AS EL 	ON 	EL.[EmployersID] = P.[EmployersID]
						AND	EL.[EmployersLocationID] = P.[EmployersLocationID]
	INNER JOIN PersonSalaryValue50	AS PSV	ON	P.[PersonsID] = PSV.[PersonsID]		
						AND	P.[mapJobsID]= PSV.[mapJobsID]
	INNER JOIN ConsolidatedPendingPersCoverage50 	AS PC	ON 	PC.[EmployersID] = P.[EmployersID]
						AND	PC.[PersonsID] = P.[PersonsID]
						AND	PC.[mapJobsID] = P.[mapJobsID]
	INNER JOIN camProducts 		AS PROD ON 	PROD.[EmployersID] = PC.[EmployersID]
						AND	PROD.[ProductsID] = PC.[ProductsID]
	INNER JOIN camOptions 		AS OPT	ON 	OPT.[EmployersID] = PC.[EmployersID]	
						AND 	OPT.[ProductsID] = PC.[ProductsID]
						AND 	OPT.[OptionsID] = PC.[OptionsID]

	WHERE 	P.mapJobsID = @intJobsID
	AND		
		(
				(
				(CAST(PROD.EmployerKey AS int) = 14) AND				-- 14	==	Employee Supplemental Life
				(CAST(OPT.Employerkey AS int) IN (1, 2))				-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
													-- 2	==	Employee Supplemental Term Life for Tobacco User

				)
		OR		(
				(CAST(PROD.EmployerKey AS int) = 16) AND				-- 16	==	Spouse Supplemental Life
				(CAST(OPT.Employerkey AS int) IN (1))					-- 1	==	Spouse Supplemental Term Life
				)
		OR		(
				(CAST(PROD.EmployerKey AS int) = 18) AND				-- 18	==	Child(ren) Supplemental Life
				(CAST(OPT.Employerkey AS int) = 1)					-- 1	==	Child(ren) Supplemental Term Life
				)
		)
	)			 
	
/************************************************************
-- 		Update OptionsID info for Products 14, 16, and 18
************************************************************/
UPDATE	DO
SET	[OptionBAFFCode14] = OPT.[EmployerKey]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 14) 								-- 14	==	Employee Supplemental Life

	
UPDATE	DO
SET	[OptionBAFFCode16] = OPT.[EmployerKey]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 16) 								-- 16	==	Spouse Supplemental Life

	
UPDATE	DO
SET	[OptionBAFFCode18] = OPT.[EmployerKey]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 18) 								-- 18	==	Child(ren) Supplemental Life

	
/************************************************************
 		Update MemberID with Spouse SSN	if EE has only 
 		selected Spouse Grandfathered coverage Productsid 16 
 		OptionsID 2
************************************************************/
/*
UPDATE	DO
SET		[MemberID] = D.[SSN],
		[EEFirstName] = D.[FirstName],
		[EEMiddleName] = D.[MiddleName],
		[EELastName] = D.[LastName],
		[EENameSuffix] = D.[NameSuffix],
		[Gender] = D.[eeGenderID],
		[EEDateOfBirth] = D.[DateOfBirth],
		[Class] = '2000'
FROM	DataOutSPLWorldGroupC08UnumHeader AS DO
		INNER JOIN Dependents50 AS D
			ON D.[PersonsID] = DO.[PersonsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(
		(DO.[OptionsID14] = '99') 	AND
		(DO.[OptionsID16] = '2')	AND
		(DO.[OptionsID18] = '99')
		)
AND		D.[eeDependentRelationID] = 2									-- 2	== 	Spouse


UPDATE	DO
SET		[SignatureDate] = PC.[AssignmentDate],
		[EffectiveDate] = PC.[CoverageChangeDate]
FROM	DataOutSPLWorldGroupC08UnumHeader AS DO
--		INNER JOIN PersonCoverage50 AS PC
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(
		(DO.[OptionsID14] = '99') 	AND
		(DO.[OptionsID16] = '2')	AND
		(DO.[OptionsID18] = '99')
		)
AND		PROD.[EmployerKey] = '16'
AND		OPT.[EmployerKey] = '2'

*/

/************************************************************
-- 	Update Signature Date with Maximum of AssignmentDate from Products 14,16 and 18 not 
	including waivers
************************************************************/
UPDATE	DO
SET	[SignatureDate] = dbo.mapMax3Date(PC14.[AssignmentDate],PC16.[AssignmentDate],PC18.[AssignmentDate])
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC14
			ON PC14.PersonsID = DO.PersonsID
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC16
			ON PC16.PersonsID = DO.PersonsID
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC18
			ON PC18.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD14
			ON PROD14.ProductsID = PC14.ProductsID
		INNER JOIN camProducts AS PROD16
			ON PROD16.ProductsID = PC16.ProductsID
		INNER JOIN camProducts AS PROD18
			ON PROD18.ProductsID = PC18.ProductsID
		INNER JOIN camOptions AS OPT14
			ON OPT14.ProductsID = PC14.ProductsID
			AND OPT14.OptionsID = PC14.OptionsID
		INNER JOIN camOptions AS OPT16
			ON OPT16.ProductsID = PC16.ProductsID
			AND OPT16.OptionsID = PC16.OptionsID
		INNER JOIN camOptions AS OPT18
			ON OPT18.ProductsID = PC18.ProductsID
			AND OPT18.OptionsID = PC18.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	
(
	(
		(CAST(PROD14.EmployerKey AS int) = 14) AND				-- 14	==	Employee Supplemental Life
		(CAST(OPT14.Employerkey AS int) IN (1, 2))				-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
											-- 2	==	Employee Supplemental Term Life for Tobacco User
	)
	OR
	(
		(CAST(PROD16.EmployerKey AS int) = 16) AND				-- 16	==	Spouse Supplemental Life
		(CAST(OPT16.Employerkey AS int) IN (1))				-- 1	==	Spouse Supplemental Term Life

	)
	OR
	(
		(CAST(PROD18.EmployerKey AS int) = 18) AND				-- 18	==	Child(ren) Supplemental Life
		(CAST(OPT18.Employerkey AS int) IN (1))				 	-- 1	==	Child(ren) Supplemental Term Life
										
	)
)
		

/************************************************************
-- Update ReasonForTermination, Termination Date with CoverageEndDate for Supplemental Life
************************************************************/
UPDATE	DO
SET	[ReasonForTermination] 	= CASE P.[eePersonStatusID]
					WHEN 1 THEN 'TE'
					ELSE NULL
				END,                  
	[TerminationDate] 	= PC.[CoverageEndDate]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN Persons50 AS P
		ON P.MapperID = DO.PersonsMapperID
	INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(
		(CAST(PROD.EmployerKey AS int) = 14) AND				-- 14	==	Employee Supplemental Life
		(CAST(OPT.Employerkey AS int) IN (1, 2))				-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
											-- 2	==	Employee Supplemental Term Life for Tobacco User
	)
AND	DO.[OptionBAFFCode14] = OPT.[EmployerKey]
AND	PC.[CoverageEndDate] IS NOT NULL
		

UPDATE	DO
SET	[ReasonForTermination] 	= CASE P.[eePersonStatusID]
					WHEN 1 THEN 'TE'
					ELSE NULL
				END,                  
	[TerminationDate] 	= PC.[CoverageEndDate]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN Persons50 AS P
		ON P.MapperID = DO.PersonsMapperID
	INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(
		(CAST(PROD.EmployerKey AS int) = 16) AND				-- 16	==	Spouse Supplemental Life
		(CAST(OPT.Employerkey AS int) IN (1))					-- 1	==	Spouse Supplemental Term Life
	)
AND	DO.[OptionBAFFCode16] = OPT.[EmployerKey]
AND	PC.[CoverageEndDate] IS NOT NULL
		

UPDATE	DO
SET	[ReasonForTermination] 	= CASE P.[eePersonStatusID]
					WHEN 1 THEN 'TE'
					ELSE NULL
				  END,                  
	[TerminationDate]	= PC.[CoverageEndDate]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN Persons50 AS P
		ON P.MapperID = DO.PersonsMapperID
	INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(
		(CAST(PROD.EmployerKey AS int) = 18) AND				-- 18	==	Child(ren) Supplemental Life
		(CAST(OPT.Employerkey AS int) = 1)						-- 1	==	Child(ren) Supplemental Term Life
	)
AND	DO.[OptionBAFFCode18] = OPT.[EmployerKey]
AND	PC.[CoverageEndDate] IS NOT NULL
		

/************************************************************
-- Update PERSON Spouse Data 
************************************************************/
UPDATE	DO
SET		[SpouseCoverage] = 'Y',
		[SpouseFirstName]= D.[FirstName],
		[SpouseGender] = D.[eeGenderID],
		[SpouseBirthDate] = D.[DateOfBirth]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
		INNER JOIN Dependents50 AS D
			ON D.PersonsID = DO.PersonsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1))							-- 1	==	Spouse Life Insurance
-- AND		D.[DependentOrder] = 2												
AND		D.[eeDependentRelationID] IN (2, 8)										-- 2, 8	==	Spouse, Domestic Partner


/************************************************************
-- Update PERSON TobaccoUse
************************************************************/
UPDATE	DO
SET	[TobaccoUse] = 'Y'
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN Persons50 AS P
		ON P.MapperID = DO.PersonsMapperID
	INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 14)								-- 14	==	Employee Supplemental Life
AND	(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Employee Supplemental Term Life for Tobacco User


/************************************************************
-- Update PERSON Spouse Life Coverage Data 
************************************************************/
UPDATE	DO
SET		[SpouseCoverage] = 'Y',
		[SpouseFirstName] = D.[FirstName],
		[SpouseGender] = D.[eeGenderID],
		[SpouseBirthDate] = D.[DateOfBirth]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
		INNER JOIN Dependents50 AS D
			ON D.[PersonsID] = PC.[PersonsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1))							-- 1	==	Spouse Life Insurance
-- AND	D.[eeDependentRelationID] = 2										-- 2	==	Spouse
AND		D.[eeDependentRelationID] IN (2, 8)										-- 2, 8	==	Spouse, Domestic Partner


/************************************************************
-- Update PERSON ChildLife Coverage Data 
************************************************************/
UPDATE	DO
SET	[ChildCoverage] = 
		CASE OPT.EmployerKey
			WHEN '1' THEN 'Y'
			WHEN '99' THEN 'N'
			ELSE ''
		END
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN Persons50 AS P
		ON P.MapperID = DO.PersonsMapperID
	INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child(ren) Supplemental Life


/************************************************************
-- Update PERSON Supplemental Life Coverage Data 
************************************************************/
UPDATE	DO
SET	[EECovered] = 'LM',
	[EEProduct] = '5.0AN1',
	[EEBenefitEffectiveDate] = PC.[CoverageChangeDate],
	[EEBenefitSignatureDate] = PC.[AssignmentDate],
	[EEBenefitTerminationDate] = PC.[CoverageEndDate],
--	[EEBenefitTerminationReason] = DO.[ReasonForTermination],
	[EEBenefitSelectionAmount] = PC.[Volume],
	[ActionFlag] = 'EE'
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	DO.[EECovered] IS Null
AND	(CAST(PROD.EmployerKey AS int) = 14)								-- 14	==	Supplemental Life Insurance
AND	(CAST(OPT.Employerkey AS int) IN (1, 2))							-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
													-- 2	==	Employee Supplemental Term Life for Tobacco User



UPDATE	DO
SET	[EEBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
		INNER JOIN PendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 14)								-- 14	==	Supplemental Life Insurance
AND	(CAST(OPT.Employerkey AS int) IN (1, 2))							-- 1	==	Employee Supplemental Term Life for Non-Tobacco User
													-- 2	==	Employee Supplemental Term Life for Tobacco User
AND	DO.[ActionFlag] = 'EE'


/************************************************************
-- Update PERSON Spouse Life Coverage Data 
************************************************************/
UPDATE	DO
SET	[EECovered] = 'LM',
	[EEProduct] = '5.0AN1',
	[EEBenefitEffectiveDate] = PC.[CoverageChangeDate],
	[EEBenefitSignatureDate] = 
		CASE
			WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
			ELSE DO.[SignatureDate]
		END,
	[EEBenefitTerminationDate] = PC.[CoverageEndDate],
--	[EEBenefitTerminationReason] = DO.[ReasonForTermination],
	[EEBenefitSelectionAmount] = PC.[Volume],
	[ActionFlag] = 'S1'
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	DO.[EECovered] IS Null
AND	(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND	(CAST(OPT.EmployerKey AS int) IN (1))							-- 1	==	Spouse Life Insurance


UPDATE	DO
SET	[EEBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
		INNER JOIN PendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[ProcessOrder] = '4'
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1, 2))							-- 1	==	Spouse Life Insurance
																			-- 2	==	Grandfather Spouse Supplemental Term Life
AND		DO.[ActionFlag] = 'S1'


UPDATE	DO
SET	[SpouseCovered] = 'LS',
	[SpouseProduct] = '5.0AN1',
	[SpouseBenefitEffectiveDate] = PC.[CoverageChangeDate],
	[SpouseBenefitSignatureDate] = 
		CASE
			WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
			ELSE DO.[SignatureDate]
		END,
	[SpouseBenefitTerminationDate] = PC.[CoverageEndDate],
--	[SpouseBenefitTerminationReason] = DO.[ReasonForTermination],
	[SpouseBenefitSelectionAmount] = PC.[Volume],
	[ActionFlag] = 'S2'
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	DO.[EECovered] IS NOT Null
AND	DO.[ActionFlag] != 'S1'
AND	(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND	(CAST(OPT.EmployerKey AS int) IN (1))							-- 1	==	Spouse Life Insurance


UPDATE	DO
SET	[SpouseBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN PendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND	(CAST(OPT.EmployerKey AS int) IN (1, 2))							-- 1	==	Spouse Life Insurance
AND	DO.[ActionFlag] = 'S2'
																			-- 2	==	Grandfather Spouse Supplemental Term Life

/************************************************************
-- Update PERSON Child Life Coverage Data 
************************************************************/
-- Putting Child Life Insurance information into the EE section
UPDATE	DO
SET	[EECovered] = 'LM',
	[EEProduct] = '5.0AN1',
	[EEBenefitEffectiveDate] = PC.[CoverageChangeDate],
	[EEBenefitSignatureDate] = 
		CASE
			WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
			ELSE DO.[SignatureDate]
		END,
	[EEBenefitTerminationDate] = PC.[CoverageEndDate],
--	[EEBenefitTerminationReason] = DO.[ReasonForTermination],
	[EEBenefitSelectionAmount] = PC.[Volume],
	[ActionFlag] = 'C1'
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	DO.[EECovered] IS Null
AND	(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND	(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance


UPDATE	DO
SET	[EEBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN PendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND	(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance
AND	DO.[ActionFlag] = 'C1'


-- Putting Child Life Insurance information into the Spouse section
UPDATE	DO
SET	[SpouseCovered] = 'LC',
	[SpouseProduct] = '5.0AN1',
	[SpouseBenefitEffectiveDate] = PC.[CoverageChangeDate],
	[SpouseBenefitSignatureDate] = 
		CASE
			WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
			ELSE DO.[SignatureDate]
		END,
	[SpouseBenefitTerminationDate] = PC.[CoverageEndDate],
--	[SpouseBenefitTerminationReason] = DO.[ReasonForTermination],
	[SpouseBenefitSelectionAmount] = PC.[Volume],
	[ActionFlag] = 'C2'
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	DO.[EECovered] IS Not Null
AND	DO.[ActionFlag] != 'C1'
AND	DO.[ActionFlag] != 'S2'
AND	(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND	(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance


UPDATE	DO
SET	[SpouseBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN PendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND	(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance
AND	[ActionFlag] = 'C2'


UPDATE	DO
SET	[ChildCovered] = 'LC',
	[ChildProduct] = '5.0AN1',
	[ChildBenefitEffectiveDate] = PC.[CoverageChangeDate],
	[ChildBenefitSignatureDate] = 
		CASE
			WHEN CAST(ISNULL(PC.[AssignmentDate], '') AS datetime) > CAST(ISNULL(DO.[SignatureDate], '') AS datetime) THEN PC.[AssignmentDate]
			ELSE DO.[SignatureDate]
		END,
	[ChildBenefitTerminationDate] = PC.[CoverageEndDate],
--	[ChildBenefitTerminationReason] = DO.[ReasonForTermination],
	[ChildBenefitSelectionAmount] = PC.[Volume],
	[ActionFlag] = 'C3'
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	DO.[SpouseCovered] IS Not Null
AND	DO.[ActionFlag] != 'C2'
AND	(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND	(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance


UPDATE	DO
SET	[ChildBenefitSelectionAmount] = PC.[Volume]
FROM	DataOutSPLWorldGroupC08UnumDetail AS DO
	INNER JOIN PendingPersCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND	(CAST(OPT.EmployerKey AS int) = 1)									-- 1	==	Child Life Insurance
AND	DO.[ActionFlag] = 'C3'


-- Add eEnroll Count to the 1st record of the file only

DECLARE @varSSN as varchar(20)
DECLARE @intRecCount as int

SELECT 	Top 1 @varSSN = [MemberID] 
FROM 	DataOutSPLWorldGroupC08UnumDetail
WHERE	mapJobsID = @intJobsID
AND	ErrorFlag Is NULL

SELECT 	@intRecCount = Count(*)
FROM	DataOutSPLWorldGroupC08UnumDetail
WHERE	mapJobsID = @intJobsID
AND	ErrorFlag Is NULL

UPDATE	DataOutSPLWorldGroupC08UnumDetail
SET	eEnroll2 = Ltrim(RTrim(Cast(@intRecCount as varchar)))
FROM	DataOutSPLWorldGroupC08UnumDetail
WHERE	mapJobsID = @intJobsID
AND	MemberID = @varSSN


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
