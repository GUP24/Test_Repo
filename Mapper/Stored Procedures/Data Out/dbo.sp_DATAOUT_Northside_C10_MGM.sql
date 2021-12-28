create procedure stage.sp_DATAOUT_Northside_C10_MGM
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutNorthsideC10MGM table

Inputs  :   EmployersID			@mapEmployersId 
			JobID				@mapJobsId 
			intFileLoadLogID	@intFileLoadLogID
		
Returns :   None

Authors :	Hung Bui				Created		10/08/2002
			Christopher Richards	Modified	4/18/2003
									Changed to use the 5.0 Tables
									and also use the OptionLevel Tables
									to concatenate the elected names
									for level 1 and level 2
			Thuy bui				Modified	02/27/2004
												6.2.1.	Benefit America will send MGM NISD employees with the status of 
												active, Leave of Absence, Long Term disability and Retiree. 
												Benefit America will not send COBRA employee. 
			Thuy Bui				Modified	03/24/2004
												Send record when DO.[BeneficiaryRelationship] = '0' also
			Gopala					Modified	7/19/2007	TD #2417
												Modified Benefit Effective Date to use max3Date
												
			Gopala					Modified	8/6/2008
												Removed EmployersID from JOINS
*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 24
	SET @intJobsID 				= 246
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON

-- Delete the DataOutNorthsideC10MGM Tables
DELETE
FROM	DataOutNorthsideC10MGM
WHERE	mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data, All records
************************************************************/
/*
INSERT	INTO DataOutNorthsideC10MGM(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[FirstName],
		[LastName],
		[SSN],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[WorkPhone],
		[DateOfBirth],
		[eeGenderID],
		[eeMaritalStatusID],
		[HireDate],
		[OccupationCode],
		[BasicAnnualEarnings],
		[eePersonStatusID],
		[NoOfHoursWorkedPerWeek],
		[OrgField1ID],
		[CoverageBeginDate],
		[CoverageEndDate],
		[BeneficiaryFirstName],
		[BeneficiaryLastName],
		[BeneficiaryRelationship],
		[BeneficiaryAge],
		[PercentAllocation],
		[Status],
		[OptionName],
		[CoverageLevelName],
		[MonthlyBenefitSelected],
		[MonthlyPremium],
		[NoOfPayCycle],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- P.[RecordID],                                                -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				Null,															-- [PersonsMapperID]
				Null,															-- [DependentsMapperID]
				Null,															-- [MapperID],
				Null,															-- [FirstName]
				Null,															-- [LastName]
				Null,															-- [SSN]
				Null,															-- [Address]
				Null,															-- [Address2]
				Null,															-- [City]
				Null,															-- [State]
				Null,															-- [Zip]
				Null,															-- [WorkPhone]
				Null,															-- [DateOfBirth]
				Null,															-- [eeGenderID]
				Null,															-- [eeMaritalStatusID]
				Null,															-- [HireDate]
				Null,															-- [OccupationCode]
				Null,															-- [BasicAnnualEarnings]
				Null,                                           				-- [eePersonStatusID]
				Null,															-- [NoOfHoursWorkedPerWeek]
				Null,															-- [OrgField1ID]
				Null,															-- [CoverageBeginDate]
				Null,															-- [CoverageEndDate]
				Null,															-- [BeneficiaryFirstName]
				Null,															-- [BeneficiaryLastName]
				CAST(BCP.[DependentsID] AS varchar),							-- [BeneficiaryRelationship]
				Null,															-- [BeneficiaryAge]
				Null,															-- [PercentAllocation],
				Null,															-- [Status],
				Null,															-- [OptionName],
				Null,															-- [CoverageLevelName],
				Null,															-- [MonthlyBenefitSelected]
				Null,			                                               	-- [MonthlyPremium]
				Null,															-- [NoOfPayCycle]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]

		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage50 AS PC
					ON PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT
					ON OPT.[ProductsID] = PC.[ProductsID]
					AND OPT.[OptionsID] = PC.[OptionsID]
				LEFT JOIN BeneficiaryCoveragePercents50 AS BCP
					ON BCP.[PersonsID] = P.[PersonsID]
					AND	BCP.[ProductsID] = PC.[ProductsID]
		WHERE 	P.[mapEmployersID] = @intEmployersID
		AND		P.[mapJobsID] = @intJobsID
		AND		CEL.[LocationFlag] = 0
		-- AND		P.[eePersonStatusID] NOT IN (3, 6, 7, 8, 9, 12)					-- Do not send COBRA or Retiree employee
		AND		CAST(PROD.[EmployerKey] AS int) = 55							-- Income Replacement
		AND		OPT.[OptOutFlag] = 0
		)
*/
/************************************************************
-- Insert new PERSON Data, All records
************************************************************/
INSERT	INTO DataOutNorthsideC10MGM(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[FirstName],
		[LastName],
		[SSN],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[WorkPhone],
		[DateOfBirth],
		[eeGenderID],
		[eeMaritalStatusID],
		[HireDate],
		[OccupationCode],
		[BasicAnnualEarnings],
		[eePersonStatusID],
		[NoOfHoursWorkedPerWeek],
		[OrgField1ID],
		[CoverageBeginDate],
		[CoverageEndDate],
		[BeneficiaryFirstName],
		[BeneficiaryLastName],
		[BeneficiaryRelationship],
		[BeneficiaryAge],
		[PercentAllocation],
		[Status],
		[OptionName],
		[CoverageLevelName],
		[MonthlyBenefitSelected],
		[MonthlyPremium],
		[NoOfPayCycle],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- P.[RecordID],                                                -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],													-- [PersonsMapperID]
				Null,															-- [DependentsMapperID]
				P.[MapperID],													-- [MapperID],
				P.[FirstName],													-- [FirstName]
				P.[LastName],													-- [LastName]
				P.[SSN],														-- [SSN]
				P.[Address],													-- [Address]
				P.[Address2],													-- [Address2]
				P.[City],														-- [City]
				P.[State],														-- [State]
				P.[Zip],														-- [Zip]
				P.[WorkPhone],													-- [WorkPhone]
				P.[DateOfBirth],												-- [DateOfBirth]
				P.[eeGenderID],													-- [eeGenderID]
				P.[eeMaritalStatusID],											-- [eeMaritalStatusID]
				P.[HireDate],													-- [HireDate]
				P.[OccupationCode],												-- [OccupationCode]
				CAST(Sal.[Salary1Value] AS varchar),							-- [BasicAnnualEarnings]
				[eePersonStatusID] = 
					CASE P.[eePersonStatusID]
						WHEN 14 THEN 'Y'
						ELSE 'N'
					END,                                           				-- [eePersonStatusID]
				Null,															-- [NoOfHoursWorkedPerWeek]
				OFV.[OrgFieldValue],											-- [OrgField1ID]
-- TD #	2417			
--				CAST(PC.[CoverageBeginDate] AS varchar),						-- [CoverageBeginDate]
				CAST(dbo.mapMax3Date(PC.CoverageCostChangeDate, PC.CoverageChangeDate, PC.CoverageBeginDate) as varchar),
--
				CAST(PC.[CoverageEndDate] AS varchar),							-- [CoverageEndDate]
				P.[FirstName],													-- [BeneficiaryFirstName]
				P.[LastName],													-- [BeneficiaryLastName]
				'SELF',															-- [BeneficiaryRelationship]
				CAST(DATEDIFF(yyyy, P.[DateOfBirth], GETDATE()) AS varchar),	-- [BeneficiaryAge]
				Null,															-- [PercentAllocation],
				Null,															-- [Status],
				Null,															-- [OptionName],
				CL.[CoverageLevelDescription],									-- [CoverageLevelName],
				CAST(PC.[Volume] AS varchar),									-- [MonthlyBenefitSelected]
				[MonthlyPremium] = 
					CASE PC.[TaxFlag]	
						WHEN 0 THEN CONVERT(varchar, PC.[MonthlyCostPost])				-- [DeductionAmount] Post tax
						WHEN 1 THEN CONVERT(varchar, PC.[MonthlyCostPre])				-- [DeductionAmount] Pre  tax
						WHEN 2 THEN CONVERT(varchar, PC.[MonthlyCostPost])				-- [DeductionAmount] Post tax
						ELSE CONVERT(varchar, PC.[MonthlyCostPre] + PC.[MonthlyCostPost])	-- [DeductionAmount] Both
					END,                                               			-- [MonthlyPremium]
				CYC.[EmployerKey],												-- [NoOfPayCycle]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]

		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS CEL	
														ON CEL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND	CEL.[LocationFlag] = 0
				INNER JOIN PersonCoverage50 AS PC		
														ON	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			
														ON	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	PROD.[EmployerKey]  		= 	'55'				-- Income Replacement
				INNER JOIN camOptions AS OPT			
														ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
														AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN cameeMaritalStatus AS MS		ON 	MS.[eeMaritalStatusID] 		= 	P.[eeMaritalStatusID]
				INNER JOIN PersonSalaryValue50 AS Sal	
														ON	Sal.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN PersonOrgValue50 AS OV		
														ON	OV.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS OFV	
														ON	OFV.[OrgFieldID] 			= 	OV.[OrgField1ID]
				INNER JOIN cameeCoverageLevels AS CL	ON 	CL.[eeCoverageLevelsID] 	= 	PC.[eeCoverageLevelsID]
				INNER JOIN camPayCycle AS CYC			
														ON	CYC.PayCycleID 				= 	P.PayCycleID
		WHERE 	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update PERSON Data, Employee Without Beneficiary record
************************************************************/
/*
UPDATE	DO
SET
		[PersonsMapperID] = P.[MapperID],                               		-- [PersonsMapperID]
		[DependentsMapperID] = Null,											-- [DependentsMapperID]
		[MapperID] = P.[MapperID],												-- [MapperID],
		[FirstName] = P.[FirstName],                       		-- [FirstName]
		[LastName] = P.[LastName],                                              -- [LastName]
		[SSN] = P.[SSN],                                                        -- [SSN]
		[Address] = P.[Address],                                                -- [Address]
		[Address2]= P.[Address2],                                               -- [Address2]
		[City] = P.[City],                                                      -- [City]
		[State] = P.[State],                                                    -- [State]
		[Zip] = P.[Zip],                                                        -- [Zip]
		[WorkPhone] = P.[WorkPhone],                                            -- [WorkPhone]
		[DateOfBirth] = CAST(P.[DateOfBirth] AS varchar),						-- [DateOfBirth]
		[eeGenderID] = CAST(P.[eeGenderID] AS varchar),                         -- [eeGenderID]
		[eeMaritalStatusID] = MS.[MaritalStatusName],                           -- [eeMaritalStatusID]
		[HireDate] = CAST(P.[HireDate] AS varchar),                             -- [HireDate]
		[OccupationCode] = P.[OccupationCode],                                  -- [OccupationCode]
		[BasicAnnualEarnings] = CAST(Sal.[Salary1Value] AS varchar),       		-- [BasicAnnualEarnings]
		[eePersonStatusID] = 
			CASE P.[eePersonStatusID]
				WHEN 14 THEN 'Y'
				ELSE 'N'
			END,                                           						-- [eePersonStatusID]
		[NoOfHoursWorkedPerWeek] = Null,										-- [NoOfHoursWorkedPerWeek]
		[OrgField1ID] = OFV.[OrgFieldValue],                                    -- [OrgField1ID]
		[CoverageBeginDate] = CAST(PC.[CoverageBeginDate] AS varchar),          -- [CoverageBeginDate]
		[CoverageEndDate] = CAST(PC.[CoverageEndDate] AS varchar),              -- [CoverageEndDate]
		[BeneficiaryFirstName] = P.[FirstName],									-- [BeneficiaryFirstName]
		[BeneficiaryLastName] = P.[LastName],									-- [BeneficiaryLastName]
		[BeneficiaryRelationship] = 'SELF',										-- [BeneficiaryRelationship]
		[BeneficiaryAge] = CAST(DATEDIFF(yyyy, P.DateOfBirth, GETDATE()) AS varchar),	-- [BeneficiaryAge]
		[PercentAllocation] = Null,												-- [PercentAllocation],
		[Status] = Null,														-- [Status],
		--[OptionName] = OPT.[OptionName],										-- [OptionName],
		[CoverageLevelName] = CL.[CoverageLevelDescription],					-- [CoverageLevelName],
		[MonthlyBenefitSelected] = PC.Volume,                                   -- [MonthlyBenefitSelected]
		[MonthlyPremium] = 
			CASE PC.[TaxFlag]	
				WHEN 0 THEN CONVERT(varchar, PC.[MonthlyCostPost])				-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, PC.[MonthlyCostPre])				-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, PC.[MonthlyCostPost])				-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, PC.[MonthlyCostPre] + PC.[MonthlyCostPost])	-- [DeductionAmount] Both
			END,                                               					-- [MonthlyPremium]
		[NoOfPayCycle] = CYC.EmployerKey,                                       -- [NoOfPayCycle]
		[ErrorFlag] = Null,														-- [ErrorFlag]
		[ActionFlag] = Null														-- [ActionFlag]

FROM 	DataOutNorthsideC10MGM AS DO
		INNER JOIN Persons50 AS P
			ON P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN cameeMaritalStatus AS MS
			ON MS.[eeMaritalStatusID] = P.[eeMaritalStatusID]
		INNER JOIN PersonSalaryValue50 AS Sal
			ON Sal.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonOrgValue50 AS OV
			ON OV.[PersonsID] = P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS OFV
			ON OFV.[OrgFieldID] = OV.[OrgField1ID]
		INNER JOIN cameeCoverageLevels AS CL
			ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
		INNER JOIN camPayCycle AS CYC
			ON CYC.PayCycleID = P.PayCycleID
WHERE 	DO.[mapJobsID] = @intJobsID
-- AND 	DO.[BeneficiaryRelationship] IS NULL
AND 	(
			DO.[BeneficiaryRelationship] IS NULL OR
			DO.[BeneficiaryRelationship] = '0'
		)
AND		CAST(PROD.[EmployerKey] AS int) = 55									-- Income Replacement
AND		OPT.[OptOutFlag] = 0
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END
*/

/************************************************************
		Insert new PERSON Data, Beneficiary Only
************************************************************/
/*
UPDATE	DO
SET
		[PersonsMapperID] = P.[MapperID],                                   	-- [PersonsMapperID]
		[DependentsMapperID] = D.[MapperID],									-- [DependentsMapperID]
		[MapperID] = D.[MapperID],												-- [MapperID],
		[FirstName] = P.[FirstName],                                            -- [FirstName]
		[LastName] = P.[LastName],                                              -- [LastName]
		[SSN] = P.[SSN],                                                        -- [SSN]
		[Address] = P.[Address],                                                -- [Address]
		[Address2] = P.[Address2],                                              -- [Address2]
		[City] = P.[City],                                                      -- [City]
		[State] = P.[State],                                                    -- [State]
		[Zip] = P.[Zip],                                                        -- [Zip]
		[WorkPhone] = P.[WorkPhone],                                            -- [WorkPhone]
		[DateOfBirth] = CAST(P.[DateOfBirth] AS varchar),						-- [DateOfBirth]
		[eeGenderID] = CAST(P.[eeGenderID] AS varchar),                         -- [eeGenderID]
		[eeMaritalStatusID] = MS.[MaritalStatusName],                           -- [eeMaritalStatusID]
		[HireDate] = CAST(P.[HireDate] AS varchar),                             -- [HireDate]
		[OccupationCode] = P.[OccupationCode],                                  -- [OccupationCode]
		[BasicAnnualEarnings] = CAST(Sal.[Salary1Value] AS varchar),            -- [BasicAnnualEarnings]
		[eePersonStatusID] = 
			CASE P.[eePersonStatusID]
				WHEN 14 THEN 'Y'
				ELSE 'N'
			END,                                           						-- [eePersonStatusID]
		[NoOfHoursWorkedPerWeek] = Null,										-- [NoOfHoursWorkedPerWeek]
		[OrgField1ID] = OFV.[OrgFieldValue],                                    -- [OrgField1ID]
		[CoverageBeginDate] = CAST(PC.[CoverageBeginDate] AS varchar),          -- [CoverageBeginDate]
		[CoverageEndDate] = CAST(PC.[CoverageEndDate] AS varchar),              -- [CoverageEndDate]
		[BeneficiaryFirstName] = D.[FirstName],									-- [BeneficiaryFirstName]
		[BeneficiaryLastName] = D.[LastName],									-- [BeneficiaryLastName]
		[BeneficiaryRelationship] = DR.[RelationShipName],						-- [BeneficiaryRelationship]
		[BeneficiaryAge] = CAST(DATEDIFF(yyyy, D.DateOfBirth, GETDATE()) AS varchar),	-- [BeneficiaryAge]
		[PercentAllocation] = CAST(BCP.[Percentage] AS varchar),				-- [PercentAllocation],
		[Status] = CAST(BCP.[IsPrimary] AS varchar),							-- [Status],
		--[OptionName] = OPT.[OptionName],										-- [OptionName],
		[CoverageLevelName] = CL.[CoverageLevelDescription],					-- [CoverageLevelName],
		[MonthlyBenefitSelected] = PC.Volume,                                   -- [MonthlyBenefitSelected]
		[MonthlyPremium] = 
			CASE PC.[TaxFlag]	
				WHEN 0 THEN CONVERT(varchar, PC.[MonthlyCostPost])				-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, PC.[MonthlyCostPre])				-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, PC.[MonthlyCostPost])				-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, PC.[MonthlyCostPre] + PC.[MonthlyCostPost])	-- [DeductionAmount] Both
			END,                                               					-- [MonthlyPremium]
		[NoOfPayCycle] = CYC.EmployerKey,      -- [NoOfPayCycle]
		[ErrorFlag] = Null,														-- [ErrorFlag]
		[ActionFlag] = Null														-- [ActionFlag]

FROM 	DataOutNorthsideC10MGM AS DO
		INNER JOIN Persons50 AS P
			ON P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN cameeMaritalStatus AS MS
			ON MS.[eeMaritalStatusID] = P.[eeMaritalStatusID]
		INNER JOIN PersonSalaryValue50 AS Sal
			ON Sal.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonOrgValue50 AS OV
			ON OV.[PersonsID] = P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS OFV
			ON OFV.[OrgFieldID] = OV.[OrgField1ID]
		INNER JOIN Dependents50 AS D
			ON D.[PersonsID] = DO.[PersonsID]
			AND D.[DependentsID] = CAST(DO.[BeneficiaryRelationship] AS int)
		INNER JOIN BeneficiaryCoveragePercents50 AS BCP
			ON BCP.[PersonsID] = P.[PersonsID]
			AND BCP.[DependentsID] = D.[DependentsID]
			AND	BCP.[ProductsID] = PC.[ProductsID]
		INNER JOIN cameeDependentRelation AS DR
			ON DR.[eeDependentRelationID] = D.[eeDependentRelationID]
		INNER JOIN cameeCoverageLevels AS CL
			ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
		INNER JOIN camPayCycle AS CYC
			ON CYC.PayCycleID = P.PayCycleID
WHERE 	DO.[mapJobsID] = @intJobsID
AND 	(
		ISNUMERIC(DO.[BeneficiaryRelationship]) = 1 AND
		DO.[BeneficiaryRelationship] != '0' AND
		DO.[BeneficiaryRelationship] IS NOT NULL
		)		
AND		CAST(PROD.[EmployerKey] AS int) = 55							-- Income Replacement
AND		OPT.[OptOutFlag] = 0
*/		


UPDATE	DO
SET		[OptionName] = OL.[LevelName]										-- [OptionName],
FROM 	DataOutNorthsideC10MGM AS DO
		INNER JOIN Persons50 AS P					ON 	P.[PersonsID] 				= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC			
													ON	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD				
													ON	PROD.[ProductsID] 			= 	PC.[ProductsID]
													AND	PROD.[EmployerKey]  		= 	'55'				-- Income Replacement
		INNER JOIN camOptions AS OPT				
													ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
													AND OPT.[OptionsID] 			= 	PC.[OptionsID]
													AND	OPT.[OptOutFlag] 			= 	0
		INNER JOIN PersonsLevelCoverage50 AS PLC	
													ON	PLC.[PersonsCoverageID] 	= 	PC.[PersonsCoverageID]
		INNER JOIN camOptionsLevels AS OL 			
													ON	OL.[OptionsLevelsID] 		= 	PLC.[OptionsLevelsID]
													AND	OL.[LevelFlag] 				= 	1
WHERE 	DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET
		[OptionName] = DO.[OptionName] + ' / ' + OL.[LevelName]					-- [OptionName]
FROM 	DataOutNorthsideC10MGM AS DO
		INNER JOIN Persons50 AS P					ON 	P.[PersonsID] 				= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC			
													ON	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD				
													ON	PROD.[ProductsID] 			= 	PC.[ProductsID]
													AND	PROD.[EmployerKey]  		= 	'55'				-- Income Replacement
		INNER JOIN camOptions AS OPT				
													ON	OPT.[ProductsID] 			= 	PC.[ProductsID]
													AND OPT.[OptionsID] 			= 	PC.[OptionsID]
													AND	OPT.[OptOutFlag] 			= 	0
		INNER JOIN PersonsLevelCoverage50 AS PLC	
													ON	PLC.[PersonsCoverageID] 	= 	PC.[PersonsCoverageID]
		INNER JOIN camOptionsLevels AS OL 			
													ON	OL.[OptionsLevelsID] 		= 	PLC.[OptionsLevelsID]
													AND	OL.[LevelFlag] 				= 	2
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/*
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutNorthsideC10MGM AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		[PersonsMapperID] IS NULL
*/


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutNorthsideC02Cigna Employees Extract All'
			WHEN 2 THEN 'Error There was a Problem performing the DataOutNorthsideC02Cigna Employees With Beneficiary'
			WHEN 3 THEN 'Error There was a Problem performing the DataOutNorthsideC02Cigna Employees Without Beneficiary'
			WHEN 4 THEN 'Error There was a Problem performing the DataOutNorthsideC02Cigna Dependents'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
