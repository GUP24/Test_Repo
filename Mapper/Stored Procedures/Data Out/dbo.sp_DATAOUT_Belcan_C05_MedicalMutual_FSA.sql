CREATE PROCEDURE stage.sp_DATAOUT_Belcan_C05_MedicalMutual_FSA
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutBelcanC05FSAMedicalMutual table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui		Created		11/11/2002
			Thuy Bui		Modified	10/01/2003
										Version 1.5
										Added Dependent FSA Dates, Medical FSA Goal Amount, and Dependent FSA Goal Amount
			Thuy Bui		Modified	01/21/2004
										Modified
										We should populate the Coverage End Date for 19 & 20 regardless of option ID
			Richard Collins	Modified	08/24/2005	
										Replaced TRUNC. with DELETE FROM per TD #4018
										Tightened Joins 
										
			Richard Collins	Modified	12/01/2005
										Modified (TD#247, BAEDI)
										Uncommented out the OptOutFlag requirement on Updating the DependentCare and HealthCare FSA 
										Coverage Begin and End Dates
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 26
	SET @intJobsID 				= 261
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

-- Delete the DataOutBelcanC05FSAMedicalMutual Tables
DELETE FROM DataOutBelcanC05FSAMedicalMutual WHERE [mapJobsID] = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutBelcanC05FSAMedicalMutual(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordSource],
		[FSAOptionsID],
		[DepFSAOptionsID],
		[EmployeeNumber],
		[SSN],
		[SalaryType],
		[EmployerLocationName],
		[LastName],
		[FirstName],
		[MiddleName],
		[Address],
		[City],
		[State],
		[Zip],
		[eeMaritalStatusID],
		[eeGenderID],
		[DateOfBirth],
		[HireDate],
		[TaxStatus],
		[Allowances],
		[BaseRate],
		[UnReimbursedMedicalFSA],
		[DependentFSA],
		[PremiumAmount],
		[CoverageBeginDate],
		[CoverageEndDate],
		[TerminationDate],
		[ZipCodeExtension],
		[Address2],
		[DependentFSABenefitEffectiveDate],
		[DependentFSABenefitTerminationDate],
		[MedicalFSAAnnualGoalAmount],
		[DependentFSAAnnualGoalAmount],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				Null,                                           				-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				'P',                                               				-- [RecordSource]
				Null,                                           				-- [FSAOptionsID]
				Null,                                           				-- [DepFSAOptionsID]
				P.[SSN],                                             			-- [EmployeeNumber]
				P.[SSN],                                                        -- [SSN]
				Pay.[EmployerKey],                                              -- [SalaryType]
				CEL.[EmployerKey],                                       		-- [EmployerLocationName]
				P.[LastName],                                                   -- [LastName]
				P.[FirstName],                                                  -- [FirstName]
				P.[MiddleName],                                                 -- [MiddleName]
				P.[Address],                                                    -- [Address]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				Null,                                          					-- [eeMaritalStatusID]
				CAST(P.[eeGenderID] AS varchar),                                -- [eeGenderID]
				CAST(P.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				CAST(P.[HireDate] AS varchar),                                  -- [HireDate]
				CAST(P.[eeMaritalStatusID] AS varchar),                         -- [TaxStatus]
				'11',                                                 			-- [Allowances]
				'00000001',                                                   	-- [BaseRate]
				Null,                                     						-- [UnReimbursedMedicalFSA]
				Null,                                     						-- [DependentFSA]
				Null,                                     						-- [PremiumAmount]
				-- CAST(PC.[CoverageBeginDate] AS varchar),                        -- [CoverageBeginDate]
				-- CAST(PC.[CoverageEndDate] AS varchar),                          -- [CoverageEndDate]
				Null,                        									-- [CoverageBeginDate]
				Null,                          									-- [CoverageEndDate]
				CAST(P.[TerminationDate] AS varchar),                           -- [TerminationDate]
				Null,                                     						-- [ZipCodeExtension]
				Null,                                     						-- [Address2]
				Null,                                     						-- [DependentFSABenefitEffectiveDate]
				Null,                                     						-- [DependentFSABenefitTerminationDate]
				Null,                                     						-- [MedicalFSAAnnualGoalAmount]
				Null,                                     						-- [DependentFSAAnnualGoalAmount]
				Null,                                     						-- [ErrorFlag]
				Null                                     						-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				-- RWC Tightened Joins		6/23/2005  --
				INNER JOIN PersonCoverage45 AS PC
					ON  PC.[mapJobsID] 	= P.[mapJobsID]
					AND PC.PersonsID 	= P.PersonsID
				-- END RWC Mods				6/23/2005  --
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
				INNER JOIN camPayCycle AS Pay
					ON Pay.[PayCycleID] = P.[PayCycleID]
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.LocationFlag = 0
		AND		(PROD.[EmployerKey] IN ('19', '20'))							-- 19	==	FSA Medical
				 																-- 20	==	FSA Dependent
		AND		OPT.OptOutFlag = 0												-- Only pull non opt out options
	)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update coverage change date
************************************************************/
/*
UPDATE	DO
SET		[CoverageBeginDate] = 
			(
				SELECT	MAX(PC.[CoverageChangeDate])
				FROM	PersonCoverage45 AS PC
						INNER JOIN camProducts AS PROD
							ON PROD.ProductsID = PC.ProductsID
						INNER JOIN camOptions AS OPT
							ON OPT.ProductsID = PC.ProductsID
							AND OPT.OptionsID = PC.OptionsID
				WHERE	PC.[mapJobsID] = @intJobsID
				AND		PC.[PersonsID] = DO.[PersonsID]
				AND		(PROD.[EmployerKey] IN ('19', '20'))							-- 19	==	FSA Medical
																						-- 20	==	FSA Dependent
				AND		OPT.OptOutFlag = 0												-- Only pull non opt out options
			)
FROM 	DataOutBelcanC05FSAMedicalMutual AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
*/

UPDATE	DO
SET		[CoverageBeginDate] = PC.[CoverageChangeDate],
		[CoverageEndDate] = PC.[CoverageEndDate]
FROM 	DataOutBelcanC05FSAMedicalMutual AS DO
		-- RWC Tightened Joins		6/23/2005  --
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[mapJobsID] 	= DO.[mapJobsID]
			AND PC.[PersonsID] 	= DO.[PersonsID]
		-- END RWC Mods				6/23/2005  --
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '19'														-- 19	==	FSA Medical
-- TD #247, uncommented
AND		OPT.OptOutFlag = 0															-- Only pull non opt out options
-- END TD #247

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[DependentFSABenefitEffectiveDate] = PC.[CoverageChangeDate],
		[DependentFSABenefitTerminationDate] = PC.[CoverageEndDate]
FROM 	DataOutBelcanC05FSAMedicalMutual AS DO
		-- RWC Tightened Joins		6/23/2005  --
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[mapJobsID] 	= DO.[mapJobsID]
			AND PC.[PersonsID] 	= DO.[PersonsID]
		-- END RWC Mods				6/23/2005  --
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '20'														-- 20	==	FSA Dependent
-- TD #247, uncommented
AND		OPT.OptOutFlag = 0															-- Only pull non opt out options 
-- END TD #247

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update FSA coverage data 
************************************************************/
UPDATE	DO
SET		[FSAOptionsID] = PC.[OptionsID],
		[UnReimbursedMedicalFSA] = 
			CASE PROD.[TaxBasis]	
				WHEN 0 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost] * 100))	-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPre] * 100))	-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost] * 100))	-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, ABS(PC.[PayPeriodCostPre] * 100) + 
										ABS(PC.[PayPeriodCostPost] * 100))		-- [DeductionAmount] Both
			END,																-- [UnReimbursedMedicalFSA],
		[MedicalFSAAnnualGoalAmount] = CONVERT(varchar, ABS(PC.[GoalAmount] * 100))
FROM 	DataOutBelcanC05FSAMedicalMutual AS DO
		-- RWC Tightened Joins		6/23/2005  --
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[mapJobsID] 	= DO.[mapJobsID]
			AND PC.[PersonsID] 	= DO.[PersonsID]
		-- END RWC Mods				6/23/2005  --
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		CAST(PROD.EmployerKey AS int) = 19										-- 19	==	FSA Medical
AND		OPT.[OptOutFlag] = 0													-- Only pull non opt out options


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Dependent FSA coverage data 
************************************************************/
UPDATE	DO
SET		[DepFSAOptionsID] = PC.[OptionsID],
		[DependentFSA] = 
			CASE PROD.[TaxBasis]	
				WHEN 0 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost] * 100))	-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPre] * 100))	-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost] * 100))	-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, ABS(PC.[PayPeriodCostPre] * 100) + 
										ABS(PC.[PayPeriodCostPost] * 100))		-- [DeductionAmount] Both
			END,																	-- [DependentFSA],
		[DependentFSAAnnualGoalAmount] = CONVERT(varchar, ABS(PC.[GoalAmount] * 100))
FROM 	DataOutBelcanC05FSAMedicalMutual AS DO
		-- RWC Tightened Joins		6/23/2005  --
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[mapJobsID] 	= DO.[mapJobsID]
			AND PC.[PersonsID] 	= DO.[PersonsID]
		-- END RWC Mods				6/23/2005  --
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		CAST(PROD.EmployerKey AS int) = 20										-- 20	==	Dependent FSA 
AND		OPT.OptOutFlag = 0														-- Only pull non opt out options


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutBelcanC05FSAMedicalMutual Extract.'
			WHEN 2 THEN 'Error There was a Problem Update FSA coverage data.'
			WHEN 3 THEN 'Error There was a Problem Update Dependent FSA coverage data.'
			WHEN 4 THEN 'Error There was a Problem Update CoverageChangeDate.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
