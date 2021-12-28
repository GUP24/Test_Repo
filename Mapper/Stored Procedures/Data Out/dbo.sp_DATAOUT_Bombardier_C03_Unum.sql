create procedure stage.sp_DATAOUT_Bombardier_C03_Unum 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :	This Proc will extract the Belcan P01 Payroll data


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			12/15/2002

History:	Hung Bui			12/15/2002		Created
			Hung Bui			02/27/2003		Modified
												Added code to pull from Pending Coverage table also
			Hung Bui			06/06/2003		Modified
												Version 1.3

Notes:		

Sample:

exec 	sp_DATAOUT_Bombardier_C03_Unum 28, 327, -1
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 28
	SET @intJobsID 				= 327
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE 	
FROM	DataOutBombardierC03UnumSubscriber
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new PERSON Data from Person Coverage
************************************************************/
INSERT	INTO DataOutBombardierC03UnumSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProcessOrder],													-- [ProcessOrder],
		-- [ACF2IDCurrentUser],
		-- [EmailAddressCurrentUser],
		[PolicyNumber],
		[Division],
		[MemberID],
		[AddressLine1],
		[AddressLine2],
		[City],
		[State],
		[Country],
		[PostalCode],
		-- [EmailAddressOfMember],
		-- [Filler1],
		-- [DivisionQualifier1],
		-- [DivisionQualifier2],
		-- [DivisionQualifier3],
		-- [DivisionQualifier4],
		-- [DivisionQualifier5],
		-- [PriorDivisionQualifier1],
		-- [PriorDivisionQualifier2],
		-- [PriorDivisionQualifier3],
		-- [PriorDivisionQualifier4],
		-- [PriorDivisionQualifier5],
		-- [PriorDivision],
		-- [Filler2],
		[DateOfHire],
		-- [Salary],
		-- [SalaryMode],
		-- [HoursWorked],
		-- [TerminationDate],
		-- [TerminationReason],
		-- [Filler3],
		-- [NewMemberID],
		[EEFirstName],
		[EEMiddleName],
		[EELastName],
		[EENameSuffix],
		[EEGender],
		[EEBirthDate],
		-- [EEMaritalStatus],
		-- [SpouseFirstName],
		-- [SpouseGender],
		-- [SpouseBirthDate],
		-- [SpouseSSN],
		-- [TobaccoUse],
		-- [TobaccoChangeDate],
		[LanguagePreference],
		-- [TaxExemptCode],
		-- [Filler4],
		-- [PayrollQualifier1],
		-- [PayrollQualifier2],
		-- [PayrollQualifier3],
		-- [PayrollQualifier4],
		-- [PayrollQualifier5],
		-- [PayrollFrequency],
		-- [PayrollDeductionStartDate],
		-- [PayrollCoverageStartDate],
		-- [Filler5],
		-- [EligibilityGroupQualifier1],
		-- [EligibilityGroupQualifier2],
		-- [EligibilityGroupQualifier3],
		-- [EligibilityGroupQualifier4],
		-- [EligibilityGroupQualifier5],
		[Class],
		-- [SignatureDate],
		-- [EffectiveDate],
		-- [SpouseCoverage],
		-- [ChildCoverage],
		-- [Filler6],
		-- [BenefitQualifier143],
		-- [BenefitQualifier243],
		-- [BenefitQualifier343],
		-- [BenefitQualifier443],
		-- [BenefitQualifier543],
		-- [BenefitEffectiveDate43],
		-- [BenefitQualifyingDate43],
		-- [BenefitSignatureDate43],
		-- [BenefitTerminationDate43],
		-- [BenefitTerminationReason43],
		-- [BenefitSelectionAmount43],
		-- [BenefitSelection43],
		-- [Filler7],
		-- [BenefitQualifier145],
		-- [BenefitQualifier245],
		-- [BenefitQualifier345],
		-- [BenefitQualifier445],
		-- [BenefitQualifier545],
		-- [BenefitEffectiveDate45],
		-- [BenefitQualifyingDate45],
		-- [BenefitSignatureDate45],
		-- [BenefitTerminationDate45],
		-- [BenefitTerminationReason45],
		-- [BenefitSelectionAmount45],
		-- [BenefitSelection45],
		-- [CoverageEndDate43],
		-- [CoverageEndDate45],
		-- [AssignmentDate43],
		-- [AssignmentDate45],
		[RecordSource],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				'4',															-- [ProcessOrder],
				-- P.[ACF2IDCurrentUser],                                          -- [ACF2IDCurrentUser]
				-- P.[EmailAddressCurrentUser],                                    -- [EmailAddressCurrentUser]
				'573386',                                               		-- [PolicyNumber]
				EL.[EmployerKey],                                               -- [Division]
				P.[SSN],                                                   		-- [MemberID]
				P.[Address],                                               		-- [AddressLine1]
				P.[Address2],                                               	-- [AddressLine2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				'USA',                                                    		-- [Country]
				P.[Zip],                                                 		-- [PostalCode]
				-- P.[EmailAddressOfMember],                                       -- [EmailAddressOfMember]
				-- P.[Filler1],                                                    -- [Filler1]
				-- P.[DivisionQualifier1],                                         -- [DivisionQualifier1]
				-- P.[DivisionQualifier2],                                         -- [DivisionQualifier2]
				-- P.[DivisionQualifier3],                                         -- [DivisionQualifier3]
				-- P.[DivisionQualifier4],                                         -- [DivisionQualifier4]
				-- P.[DivisionQualifier5],                                         -- [DivisionQualifier5]
				-- P.[PriorDivisionQualifier1],                                    -- [PriorDivisionQualifier1]
				-- P.[PriorDivisionQualifier2],                                    -- [PriorDivisionQualifier2]
				-- P.[PriorDivisionQualifier3],                                    -- [PriorDivisionQualifier3]
				-- P.[PriorDivisionQualifier4],                                    -- [PriorDivisionQualifier4]
				-- P.[PriorDivisionQualifier5],                                    -- [PriorDivisionQualifier5]
				-- P.[PriorDivision],                                              -- [PriorDivision]
				-- P.[Filler2],                                                    -- [Filler2]
				P.[HireDate],                                                 	-- [DateOfHire]
				-- P.[Salary],                                                     -- [Salary]
				-- P.[SalaryMode],                                                 -- [SalaryMode]
				-- P.[HoursWorked],                                                -- [HoursWorked]
				-- PC.[CoverageEndDate],                                           -- [TerminationDate]
				-- P.[TerminationReason],                                          -- [TerminationReason]
				-- P.[Filler3],                                                    -- [Filler3]
				-- P.[NewMemberID],                                                -- [NewMemberID]
				P.[FirstName],                                           	-- [EEFirstName]
				P.[MiddleName],                                               	-- [EEMiddleName]
				P.[LastName],                                                 	-- [EELastName]
				P.[NameSuffix],                                               	-- [EENameSuffix]
				P.[eeGenderID],                                               	-- [EEGender]
				P.[DateOfBirth],                                              	-- [EEBirthDate]
				-- P.[EEMaritalStatus],                                            -- [EEMaritalStatus]
				-- P.[SpouseFirstName],                                            -- [SpouseFirstName]
				-- P.[SpouseGender],                                               -- [SpouseGender]
				-- P.[SpouseBirthDate],                                            -- [SpouseBirthDate]
				-- P.[SpouseSSN],                                                  -- [SpouseSSN]
				-- P.[TobaccoUse],                                                 -- [TobaccoUse]
				-- P.[TobaccoChangeDate],                                          -- [TobaccoChangeDate]
				'English',                                         			  	-- [LanguagePreference]
				-- P.[TaxExemptCode],                                              -- [TaxExemptCode]
				-- P.[Filler4],                                                    -- [Filler4]
				-- P.[PayrollQualifier1],                                          -- [PayrollQualifier1]
				-- P.[PayrollQualifier2],                                          -- [PayrollQualifier2]
				-- P.[PayrollQualifier3],                                          -- [PayrollQualifier3]
				-- P.[PayrollQualifier4],                                          -- [PayrollQualifier4]
				-- P.[PayrollQualifier5],                                          -- [PayrollQualifier5]
				-- P.[PayrollFrequency],											-- [PayrollFrequency]
				-- P.[PayrollDeductionStartDate],                                  -- [PayrollDeductionStartDate]
				-- P.[PayrollCoverageStartDate],                                   -- [PayrollCoverageStartDate]
				-- P.[Filler5],                                                    -- [Filler5]
				-- P.[EligibilityGroupQualifier1],                                 -- [EligibilityGroupQualifier1]
				-- P.[EligibilityGroupQualifier2],                                 -- [EligibilityGroupQualifier2]
				-- P.[EligibilityGroupQualifier3],                                 -- [EligibilityGroupQualifier3]
				-- P.[EligibilityGroupQualifier4],                                 -- [EligibilityGroupQualifier4]
				-- P.[EligibilityGroupQualifier5],                                 -- [EligibilityGroupQualifier5]
				CL.[EmployerKey],                                               -- [Class]
				-- PC.[CoverageBeginDate],                                         -- [SignatureDate]
				-- PC.[CoverageChangeDate],                                        -- [EffectiveDate]
				-- P.[SpouseCoverage],                                             -- [SpouseCoverage]
				-- P.[ChildCoverage],                                              -- [ChildCoverage]
				-- P.[Filler6],                                                    -- [Filler6]
				-- P.[BenefitQualifier143],                                        -- [BenefitQualifier143]
				-- P.[BenefitQualifier243],                                        -- [BenefitQualifier243]
				-- P.[BenefitQualifier343],                                        -- [BenefitQualifier343]
				-- P.[BenefitQualifier443],                                        -- [BenefitQualifier443]
				-- P.[BenefitQualifier543],                                        -- [BenefitQualifier543]
				-- P.[BenefitEffectiveDate43],                                     -- [BenefitEffectiveDate43]
				-- P.[BenefitQualifyingDate43],                                    -- [BenefitQualifyingDate43]
				-- P.[BenefitSignatureDate43],                    -- [BenefitSignatureDate43]
				-- P.[BenefitTerminationDate43],                                   -- [BenefitTerminationDate43]
				-- P.[BenefitTerminationReason43],                                 -- [BenefitTerminationReason43]
				-- P.[BenefitSelectionAmount43],                                   -- [BenefitSelectionAmount43]
				-- P.[BenefitSelection43],                                         -- [BenefitSelection43]
				-- P.[Filler7],                                                    -- [Filler7]
				-- P.[BenefitQualifier145],                                        -- [BenefitQualifier145]
				-- P.[BenefitQualifier245],                                        -- [BenefitQualifier245]
				-- P.[BenefitQualifier345],                                        -- [BenefitQualifier345]
				-- P.[BenefitQualifier445],                                        -- [BenefitQualifier445]
				-- P.[BenefitQualifier545],                                        -- [BenefitQualifier545]
				-- P.[BenefitEffectiveDate45],                                     -- [BenefitEffectiveDate45]
				-- P.[BenefitQualifyingDate45],                                    -- [BenefitQualifyingDate45]
				-- P.[BenefitSignatureDate45],                                     -- [BenefitSignatureDate45]
				-- P.[BenefitTerminationDate45],                                   -- [BenefitTerminationDate45]
				-- P.[BenefitTerminationReason45],                                 -- [BenefitTerminationReason45]
				-- P.[BenefitSelectionAmount45],                                   -- [BenefitSelectionAmount45]
				-- P.[BenefitSelection45],                                         -- [BenefitSelection45]
				-- PC.[CoverageEndDate],                                           -- [CoverageEndDate43]
				-- PC.[CoverageEndDate],                                           -- [CoverageEndDate45]
				-- PC.[AssignmentDate],                                           -- [AssignmentDate43]
				-- PC.[AssignmentDate],                                           -- [AssignmentDate45]
				'P',                                           					-- [RecordSource]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN camEmployersLocation AS EL
					ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PendingPersCoverage50 PC	
					ON P.[PersonsID] = PC.[PersonsID]
				INNER JOIN camProducts PROD 
					ON PC.[ProductsID] = PROD.[ProductsID]
				INNER JOIN camOptions OPT 
					ON PC.[OptionsID] = OPT.[OptionsID]
					AND PC.[ProductsID] = OPT.[ProductsID]
				INNER JOIN camClasses AS CL
					ON CL.[EmployersID] = P.[EmployersID]
					AND CL.[eeClassID] = P.[eeClassID]
		WHERE 	P.[mapJobsID] = @intJobsID
		AND		EL.[LocationFlag] = 0
		AND		PROD.[EmployerKey] IN ('43', '45')
		AND		OPT.[OptOutFlag] = 0
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new PERSON Data from Pending Person Coverage
************************************************************/
INSERT	INTO DataOutBombardierC03UnumSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ProcessOrder],													-- [ProcessOrder],
		-- [ACF2IDCurrentUser],
		-- [EmailAddressCurrentUser],
		[PolicyNumber],
		[Division],
		[MemberID],
		[AddressLine1],
		[AddressLine2],
		[City],
		[State],
		[Country],
		[PostalCode],
		-- [EmailAddressOfMember],
		-- [Filler1],
		-- [DivisionQualifier1],
		-- [DivisionQualifier2],
		-- [DivisionQualifier3],
		-- [DivisionQualifier4],
		-- [DivisionQualifier5],
		-- [PriorDivisionQualifier1],
		-- [PriorDivisionQualifier2],
		-- [PriorDivisionQualifier3],
		-- [PriorDivisionQualifier4],
		-- [PriorDivisionQualifier5],
		-- [PriorDivision],
		-- [Filler2],
		[DateOfHire],
		-- [Salary],
		-- [SalaryMode],
		-- [HoursWorked],
		-- [TerminationDate],
		-- [TerminationReason],
		-- [Filler3],
		-- [NewMemberID],
		[EEFirstName],
		[EEMiddleName],
		[EELastName],
		[EENameSuffix],
		[EEGender],
		[EEBirthDate],
		-- [EEMaritalStatus],
		-- [SpouseFirstName],
		-- [SpouseGender],
		-- [SpouseBirthDate],
		-- [SpouseSSN],
		-- [TobaccoUse],
		-- [TobaccoChangeDate],
		[LanguagePreference],
		-- [TaxExemptCode],
		-- [Filler4],
		-- [PayrollQualifier1],
		-- [PayrollQualifier2],
		-- [PayrollQualifier3],
		-- [PayrollQualifier4],
		-- [PayrollQualifier5],
		-- [PayrollFrequency],
		-- [PayrollDeductionStartDate],
		-- [PayrollCoverageStartDate],
		-- [Filler5],
		-- [EligibilityGroupQualifier1],
		-- [EligibilityGroupQualifier2],
		-- [EligibilityGroupQualifier3],
		-- [EligibilityGroupQualifier4],
		-- [EligibilityGroupQualifier5],
		[Class],
		-- [SignatureDate],
		-- [EffectiveDate],
		-- [SpouseCoverage],
		-- [ChildCoverage],
		-- [Filler6],
		-- [BenefitQualifier143],
		-- [BenefitQualifier243],
		-- [BenefitQualifier343],
		-- [BenefitQualifier443],
		-- [BenefitQualifier543],
		-- [BenefitEffectiveDate43],
		-- [BenefitQualifyingDate43],
		-- [BenefitSignatureDate43],
		-- [BenefitTerminationDate43],
		-- [BenefitTerminationReason43],
		-- [BenefitSelectionAmount43],
		-- [BenefitSelection43],
		-- [Filler7],
		-- [BenefitQualifier145],
		-- [BenefitQualifier245],
		-- [BenefitQualifier345],
		-- [BenefitQualifier445],
		-- [BenefitQualifier545],
		-- [BenefitEffectiveDate45],
		-- [BenefitQualifyingDate45],
		-- [BenefitSignatureDate45],
		-- [BenefitTerminationDate45],
		-- [BenefitTerminationReason45],
		-- [BenefitSelectionAmount45],
		-- [BenefitSelection45],
		-- [CoverageEndDate43],
		-- [CoverageEndDate45],
		-- [AssignmentDate43],
		-- [AssignmentDate45],
		[RecordSource],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				'4',															-- [ProcessOrder],
				-- P.[ACF2IDCurrentUser],                                          -- [ACF2IDCurrentUser]
				-- P.[EmailAddressCurrentUser],                                    -- [EmailAddressCurrentUser]
				'573386',                                               		-- [PolicyNumber]
				EL.[EmployerKey],                                               -- [Division]
				P.[SSN],                                                   		-- [MemberID]
				P.[Address],                                               		-- [AddressLine1]
				P.[Address2],                                               	-- [AddressLine2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				'USA',                                                    		-- [Country]
				P.[Zip],                                                 		-- [PostalCode]
				-- P.[EmailAddressOfMember],                                       -- [EmailAddressOfMember]
				-- P.[Filler1],                                                    -- [Filler1]
				-- P.[DivisionQualifier1],                                         -- [DivisionQualifier1]
				-- P.[DivisionQualifier2],                                     -- [DivisionQualifier2]
				-- P.[DivisionQualifier3],                                         -- [DivisionQualifier3]
				-- P.[DivisionQualifier4],                                         -- [DivisionQualifier4]
				-- P.[DivisionQualifier5],                                         -- [DivisionQualifier5]
				-- P.[PriorDivisionQualifier1],                                    -- [PriorDivisionQualifier1]
				-- P.[PriorDivisionQualifier2],                                    -- [PriorDivisionQualifier2]
				-- P.[PriorDivisionQualifier3],                                    -- [PriorDivisionQualifier3]
				-- P.[PriorDivisionQualifier4],                                    -- [PriorDivisionQualifier4]
				-- P.[PriorDivisionQualifier5],                                    -- [PriorDivisionQualifier5]
				-- P.[PriorDivision],                                              -- [PriorDivision]
				-- P.[Filler2],                                                    -- [Filler2]
				P.[HireDate],                                                 	-- [DateOfHire]
				-- P.[Salary],                                                     -- [Salary]
				-- P.[SalaryMode],                                                 -- [SalaryMode]
				-- P.[HoursWorked],                                                -- [HoursWorked]
				-- PC.[CoverageEndDate],                                           -- [TerminationDate]
				-- P.[TerminationReason],                                          -- [TerminationReason]
				-- P.[Filler3],                                                    -- [Filler3]
				-- P.[NewMemberID],                                                -- [NewMemberID]
				P.[FirstName],                                                	-- [EEFirstName]
				P.[MiddleName],                                               	-- [EEMiddleName]
				P.[LastName],                                                 	-- [EELastName]
				P.[NameSuffix],                                               	-- [EENameSuffix]
				P.[eeGenderID],                                               	-- [EEGender]
				P.[DateOfBirth],                                              	-- [EEBirthDate]
				-- P.[EEMaritalStatus],                                            -- [EEMaritalStatus]
				-- P.[SpouseFirstName],                                            -- [SpouseFirstName]
				-- P.[SpouseGender],                                               -- [SpouseGender]
				-- P.[SpouseBirthDate],                                            -- [SpouseBirthDate]
				-- P.[SpouseSSN],                                                  -- [SpouseSSN]
				-- P.[TobaccoUse],                                                 -- [TobaccoUse]
				-- P.[TobaccoChangeDate],                                          -- [TobaccoChangeDate]
				'English',                                         			  	-- [LanguagePreference]
				-- P.[TaxExemptCode],                                              -- [TaxExemptCode]
				-- P.[Filler4],                                                    -- [Filler4]
				-- P.[PayrollQualifier1],                                          -- [PayrollQualifier1]
				-- P.[PayrollQualifier2],                                          -- [PayrollQualifier2]
				-- P.[PayrollQualifier3],                                          -- [PayrollQualifier3]
				-- P.[PayrollQualifier4],                                          -- [PayrollQualifier4]
				-- P.[PayrollQualifier5],                                          -- [PayrollQualifier5]
				-- P.[PayrollFrequency],											-- [PayrollFrequency]
				-- P.[PayrollDeductionStartDate],                                  -- [PayrollDeductionStartDate]
				-- P.[PayrollCoverageStartDate],                                   -- [PayrollCoverageStartDate]
				-- P.[Filler5],                                                    -- [Filler5]
				-- P.[EligibilityGroupQualifier1],                                 -- [EligibilityGroupQualifier1]
				-- P.[EligibilityGroupQualifier2],                                 -- [EligibilityGroupQualifier2]
				-- P.[EligibilityGroupQualifier3],                                 -- [EligibilityGroupQualifier3]
				-- P.[EligibilityGroupQualifier4],                                 -- [EligibilityGroupQualifier4]
				-- P.[EligibilityGroupQualifier5],                                 -- [EligibilityGroupQualifier5]
				CL.[EmployerKey],                                               -- [Class]
				-- PC.[CoverageBeginDate],                                         -- [SignatureDate]
				-- PC.[CoverageChangeDate],                                        -- [EffectiveDate]
				-- P.[SpouseCoverage],                                             -- [SpouseCoverage]
				-- P.[ChildCoverage],                                              -- [ChildCoverage]
				-- P.[Filler6],                                                    -- [Filler6]
				-- P.[BenefitQualifier143],                                        -- [BenefitQualifier143]
				-- P.[BenefitQualifier243],                                        -- [BenefitQualifier243]
				-- P.[BenefitQualifier343],                                        -- [BenefitQualifier343]
				-- P.[BenefitQualifier443],                                        -- [BenefitQualifier443]
				-- P.[BenefitQualifier543],                                        -- [BenefitQualifier543]
				-- P.[BenefitEffectiveDate43],                                     -- [BenefitEffectiveDate43]
				-- P.[BenefitQualifyingDate43],                                    -- [BenefitQualifyingDate43]
				-- P.[BenefitSignatureDate43],                                     -- [BenefitSignatureDate43]
				-- P.[BenefitTerminationDate43],                                   -- [BenefitTerminationDate43]
				-- P.[BenefitTerminationReason43],                                 -- [BenefitTerminationReason43]
				-- P.[BenefitSelectionAmount43],                                   -- [BenefitSelectionAmount43]
				-- P.[BenefitSelection43],                                         -- [BenefitSelection43]
				-- P.[Filler7],                                                    -- [Filler7]
				-- P.[BenefitQualifier145],                                        -- [BenefitQualifier145]
				-- P.[BenefitQualifier245],                                        -- [BenefitQualifier245]
				-- P.[BenefitQualifier345],                                        -- [BenefitQualifier345]
				-- P.[BenefitQualifier445],                                        -- [BenefitQualifier445]
				-- P.[BenefitQualifier545],                                        -- [BenefitQualifier545]
				-- P.[BenefitEffectiveDate45],                                     -- [BenefitEffectiveDate45]
				-- P.[BenefitQualifyingDate45],                                    -- [BenefitQualifyingDate45]
				-- P.[BenefitSignatureDate45],                                     -- [BenefitSignatureDate45]
				-- P.[BenefitTerminationDate45],                                   -- [BenefitTerminationDate45]
				-- P.[BenefitTerminationReason45],                                 -- [BenefitTerminationReason45]
				-- P.[BenefitSelectionAmount45],                                   -- [BenefitSelectionAmount45]
				-- P.[BenefitSelection45],                                         -- [BenefitSelection45]
				-- PC.[CoverageEndDate],                                           -- [CoverageEndDate43]
				-- PC.[CoverageEndDate],                                           -- [CoverageEndDate45]
				-- PC.[AssignmentDate],                                           -- [AssignmentDate43]
				-- PC.[AssignmentDate],                                           -- [AssignmentDate45]
				'N',                                           					-- [RecordSource]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN camEmployersLocation AS EL
					ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage50 PC	
					ON P.[PersonsID] = PC.[PersonsID]
				INNER JOIN camProducts PROD 
					ON PC.[ProductsID] = PROD.[ProductsID]
				INNER JOIN camOptions OPT 
					ON PC.[OptionsID] = OPT.[OptionsID]
					AND PC.[ProductsID] = OPT.[ProductsID]
				INNER JOIN camClasses AS CL
					ON CL.[EmployersID] = P.[EmployersID]
					AND CL.[eeClassID] = P.[eeClassID]
		WHERE 	P.[mapJobsID] = @intJobsID
		AND		EL.[LocationFlag] = 0
		AND		PROD.[EmployerKey] IN ('43', '45')
		AND		OPT.[OptOutFlag] = 0
		AND		P.[MapperID] NOT IN
		(
				SELECT	DO.[PersonsMapperID]
				FROM	DataOutBombardierC03UnumSubscriber AS DO
				WHERE 	DO.[mapJobsID] = @intJobsID
		)
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update ProductsID 45 Data
************************************************************/
UPDATE	DO
SET		[SpouseFirstName] = D.[FirstName],
		[SpouseGender] = D.[eeGenderID],
		[SpouseBirthDate] = D.[DateOfBirth],
		[SpouseSSN] = D.[SSN],
		[SpouseCoverage] = 'Y',
		[BenefitQualifier145] = 'Spouse',
		[BenefitQualifier245] = 'LTC',
		[BenefitQualifier345] = '6',
		[BenefitQualifier445] = OPT.[EmployerKey],
		[BenefitSelectionAmount45] = '3000'
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PendingPersCoverage50 PC	
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts PROD 
			ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT 
			ON PC.OptionsID = OPT.OptionsID
			AND PC.ProductsID = OPT.ProductsID
		INNER JOIN Dependents50 AS D
			ON D.[PersonsID] = DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'P'
AND		PROD.[EmployerKey] = '45'
AND		OPT.[OptOutFlag] = 0
AND		D.[eeDependentRelationID] = 2


UPDATE	DO
SET		[SpouseFirstName] = D.[FirstName],
		[SpouseGender] = D.[eeGenderID],
		[SpouseBirthDate] = D.[DateOfBirth],
		[SpouseSSN] = D.[SSN],
		[SpouseCoverage] = 'Y',
		[BenefitQualifier145] = 'Spouse',
		[BenefitQualifier245] = 'LTC',
		[BenefitQualifier345] = '6',
		[BenefitQualifier445] = OPT.[EmployerKey],
		[BenefitSelectionAmount45] = '3000'
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PersonCoverage50 PC	
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts PROD 
			ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT 
			ON PC.OptionsID = OPT.OptionsID
			AND PC.ProductsID = OPT.ProductsID
		INNER JOIN Dependents50 AS D
			ON D.[PersonsID] = DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'N'
AND		PROD.[EmployerKey] = '45'
AND		OPT.[OptOutFlag] = 0
AND		D.[eeDependentRelationID] = 2


UPDATE	DO
SET		[SpouseCoverage] = 'N'
FROM	DataOutBombardierC03UnumSubscriber AS DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.[SpouseCoverage] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update ProductsID 43 Data
************************************************************/
UPDATE	DO
SET		[BenefitQualifier143] = 'Member',
		[BenefitQualifier243] = 'LTC',
		[BenefitQualifier343] = '6',
		[BenefitQualifier443] = OPT.[EmployerKey],
		[BenefitSelectionAmount43] = '3000'
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PendingPersCoverage50 PC	
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts PROD 
			ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT 
			ON PC.OptionsID = OPT.OptionsID
			AND PC.ProductsID = OPT.ProductsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'P'
AND		PROD.[EmployerKey] = '43'
AND		OPT.[OptOutFlag] = 0


UPDATE	DO
SET		[BenefitQualifier143] = 'Member',
		[BenefitQualifier243] = 'LTC',
		[BenefitQualifier343] = '6',
		[BenefitQualifier443] = OPT.[EmployerKey],
		[BenefitSelectionAmount43] = '3000'
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PersonCoverage50 PC	
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts PROD 
			ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT 
			ON PC.OptionsID = OPT.OptionsID
			AND PC.ProductsID = OPT.ProductsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'N'
AND		PROD.[EmployerKey] = '43'
AND		OPT.[OptOutFlag] = 0


UPDATE	DO
SET		[BenefitQualifier143] = 'Member',
		[BenefitQualifier243] = 'LTC',
		[BenefitQualifier343] = '6',
		[BenefitQualifier443] = OPT.[EmployerKey],
		[BenefitSelectionAmount43] = '3000'
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PersonCoverage50 PC	
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts PROD 
			ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT 
			ON PC.OptionsID = OPT.OptionsID
			AND PC.ProductsID = OPT.ProductsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'P'
AND		PROD.[EmployerKey] = '43'
AND		OPT.[OptOutFlag] = 0
AND		DO.[BenefitQualifier143] IS NULL


UPDATE	DO
SET		[BenefitQualifier143] = 'Member',
		[BenefitQualifier243] = 'LTC',
		[BenefitQualifier343] = '6',
		[BenefitQualifier443] = OPT.[EmployerKey],
		[BenefitSelectionAmount43] = '3000'
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PendingPersCoverage50 PC	
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts PROD 
			ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT 
			ON PC.OptionsID = OPT.OptionsID
			AND PC.ProductsID = OPT.ProductsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'N'
AND		PROD.[EmployerKey] = '43'
AND		OPT.[OptOutFlag] = 0
AND		DO.[BenefitQualifier143] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update CoverageEndDate for ProductsID 43
************************************************************/
UPDATE	DO
SET		[CoverageEndDate43] = PC.[CoverageEndDate],
		[AssignmentDate43] = PC.[AssignmentDate]
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PendingPersCoverage50 PC	
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts PROD 
			ON PC.[ProductsID] = PROD.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'P'
AND		PROD.[EmployerKey] = '43'


UPDATE	DO
SET		[CoverageEndDate43] = PC.[CoverageEndDate],
		[AssignmentDate43] = PC.[AssignmentDate]
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PersonCoverage50 PC	
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts PROD 
			ON PC.[ProductsID] = PROD.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'N'
AND		PROD.[EmployerKey] = '43'


UPDATE	DO
SET		[CoverageEndDate43] = PC.[CoverageEndDate],
		[AssignmentDate43] = PC.[AssignmentDate]
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PersonCoverage50 PC	
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts PROD 
			ON PC.[ProductsID] = PROD.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'P'
AND		PROD.[EmployerKey] = '43'
AND		DO.[CoverageEndDate43] IS NULL


UPDATE	DO
SET		[CoverageEndDate43] = PC.[CoverageEndDate],
		[AssignmentDate43] = PC.[AssignmentDate]
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PendingPersCoverage50 PC	
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts PROD 
			ON PC.[ProductsID] = PROD.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'N'
AND		PROD.[EmployerKey] = '43'
AND		DO.[CoverageEndDate43] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update CoverageEndDate for ProductsID 45
************************************************************/
UPDATE	DO
SET		[CoverageEndDate45] = PC.[CoverageEndDate],
		[AssignmentDate45] = PC.[AssignmentDate]
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PendingPersCoverage50 PC	
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts PROD 
			ON PC.[ProductsID] = PROD.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'P'
AND		PROD.[EmployerKey] = '45'


UPDATE	DO
SET		[CoverageEndDate45] = PC.[CoverageEndDate],
		[AssignmentDate45] = PC.[AssignmentDate]
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN PersonCoverage50 PC	
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts PROD 
			ON PC.[ProductsID] = PROD.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[RecordSource] = 'N'
AND		PROD.[EmployerKey] = '45'


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update TerminationDate
************************************************************/
UPDATE	DO
SET		[TerminationDate] = ISNULL([CoverageEndDate43], ISNULL([CoverageEndDate45], ''))
FROM	DataOutBombardierC03UnumSubscriber AS DO
		INNER JOIN Persons50 AS P
			ON P.[PersonsID] = DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		(
			P.[eePersonStatusID] IN (1, 6, 13, 15, 16) OR 
			ISNULL([CoverageEndDate43], '') = ISNULL([CoverageEndDate45], '')
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update BenefitTerminationDate43
************************************************************/
UPDATE	DO
SET		[BenefitTerminationDate43] = [CoverageEndDate43]
FROM	DataOutBombardierC03UnumSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[TerminationDate] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update BenefitTerminationDate45
************************************************************/
UPDATE	DO
SET		[BenefitTerminationDate45] = [CoverageEndDate45]
FROM	DataOutBombardierC03UnumSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[TerminationDate] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update AssignmentDate
************************************************************/
UPDATE	DO
SET		[SignatureDate] = ISNULL([AssignmentDate43], ISNULL([AssignmentDate45], '')),
		[EffectiveDate] = ISNULL([CoverageChangeDate43], ISNULL([CoverageChangeDate45], '')),
		[BenefitSignatureDate43] = [AssignmentDate43],
		[BenefitSignatureDate45] = [AssignmentDate45]
FROM	DataOutBombardierC03UnumSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert a blank line
************************************************************/
INSERT	INTO DataOutBombardierC03UnumSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [PersonsID],
		-- [PersonsMapperID],
		-- [DependentsMapperID],
		-- [MapperID],
		[ProcessOrder]													-- [ProcessOrder],
		-- [ACF2IDCurrentUser],
		-- [EmailAddressCurrentUser],
		-- [PolicyNumber],
		-- [Division],
		-- [MemberID],
		-- [AddressLine1],
		-- [AddressLine2],
		-- [City],
		-- [State],
		-- [Country],
		-- [PostalCode],
		-- [EmailAddressOfMember],
		-- [Filler1],
		-- [DivisionQualifier1],
		-- [DivisionQualifier2],
		-- [DivisionQualifier3],
		-- [DivisionQualifier4],
		-- [DivisionQualifier5],
		-- [PriorDivisionQualifier1],
		-- [PriorDivisionQualifier2],
		-- [PriorDivisionQualifier3],
		-- [PriorDivisionQualifier4],
		-- [PriorDivisionQualifier5],
		-- [PriorDivision],
		-- [Filler2],
		-- [DateOfHire],
		-- [Salary],
		-- [SalaryMode],
		-- [HoursWorked],
		-- [TerminationDate],
		-- [TerminationReason],
		-- [Filler3],
		-- [NewMemberID],
		-- [EEFirstName],
		-- [EEMiddleName],
		-- [EELastName],
		-- [EENameSuffix],
		-- [EEGender],
		-- [EEBirthDate],
		-- [EEMaritalStatus],
		-- [SpouseFirstName],
		-- [SpouseGender],
		-- [SpouseBirthDate],
		-- [SpouseSSN],
		-- [TobaccoUse],
		-- [TobaccoChangeDate],
		-- [LanguagePreference],
		-- [TaxExemptCode],
		-- [Filler4],
		-- [PayrollQualifier1],
		-- [PayrollQualifier2],
		-- [PayrollQualifier3],
		-- [PayrollQualifier4],
		-- [PayrollQualifier5],
		-- [PayrollFrequency],
		-- [PayrollDeductionStartDate],
		-- [PayrollCoverageStartDate],
		-- [Filler5],
		-- [EligibilityGroupQualifier1],
		-- [EligibilityGroupQualifier2],
		-- [EligibilityGroupQualifier3],
		-- [EligibilityGroupQualifier4],
		-- [EligibilityGroupQualifier5],
		-- [Class],
		-- [SignatureDate],
		-- [EffectiveDate],
		-- [SpouseCoverage],
		-- [ChildCoverage],
		-- [Filler6],
		-- [BenefitQualifier143],
		-- [BenefitQualifier243],
		-- [BenefitQualifier343],
		-- [BenefitQualifier443],
		-- [BenefitQualifier543],
		-- [BenefitEffectiveDate43],
		-- [BenefitQualifyingDate43],
		-- [BenefitSignatureDate43],
		-- [BenefitTerminationDate43],
		-- [BenefitTerminationReason43],
		-- [BenefitSelectionAmount43],
		-- [BenefitSelection43],
		-- [Filler7],
		-- [BenefitQualifier145],
		-- [BenefitQualifier245],
		-- [BenefitQualifier345],
		-- [BenefitQualifier445],
		-- [BenefitQualifier545],
		-- [BenefitEffectiveDate45],
		-- [BenefitQualifyingDate45],
		-- [BenefitSignatureDate45],
		-- [BenefitTerminationDate45],
		-- [BenefitTerminationReason45],
		-- [BenefitSelectionAmount45],
		-- [BenefitSelection45],
		-- [CoverageEndDate43],
		-- [CoverageEndDate45],
		-- [AssignmentDate43],
		-- [AssignmentDate45],
		-- [RecordSource],
		-- [ErrorFlag],
		-- [ActionFlag]
		)
		(
		SELECT	
				@intEmployersID,                                             -- [mapEmployersID]
				@intJobsID,                                                  -- [mapJobsID]
				@intFileLoadLogID,                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                   -- [RecordID]
				-- P.[PersonsID],                                                  -- [PersonsID]
				-- P.[MapperID],                                              		-- [PersonsMapperID]
				-- Null,                                         					-- [DependentsMapperID]
				-- P.[MapperID],                                                   -- [MapperID]
				'3'															-- [ProcessOrder],
				-- P.[ACF2IDCurrentUser],                                          -- [ACF2IDCurrentUser]
				-- P.[EmailAddressCurrentUser],                                    -- [EmailAddressCurrentUser]
				-- '573386',                                               		-- [PolicyNumber]
				-- EL.[EmployerKey],                                               -- [Division]
				-- P.[SSN],                                                   		-- [MemberID]
				-- P.[Address],                                               		-- [AddressLine1]
				-- P.[Address2],                                               	-- [AddressLine2]
				-- P.[City],                                                       -- [City]
				-- P.[State],                                                      -- [State]
				-- 'USA',                                                    		-- [Country]
				-- P.[Zip],                                                 		-- [PostalCode]
				-- P.[EmailAddressOfMember],                                       -- [EmailAddressOfMember]
				-- P.[Filler1],                                                    -- [Filler1]
				-- P.[DivisionQualifier1],                                         -- [DivisionQualifier1]
				-- P.[DivisionQualifier2],                                         -- [DivisionQualifier2]
				-- P.[DivisionQualifier3],                                         -- [DivisionQualifier3]
				-- P.[DivisionQualifier4],                                         -- [DivisionQualifier4]
				-- P.[DivisionQualifier5],                                         -- [DivisionQualifier5]
				-- P.[PriorDivisionQualifier1],                                    -- [PriorDivisionQualifier1]
				-- P.[PriorDivisionQualifier2],                                    -- [PriorDivisionQualifier2]
				-- P.[PriorDivisionQualifier3],                                    -- [PriorDivisionQualifier3]
				-- P.[PriorDivisionQualifier4],                                    -- [PriorDivisionQualifier4]
				-- P.[PriorDivisionQualifier5],                                    -- [PriorDivisionQualifier5]
				-- P.[PriorDivision],                                              -- [PriorDivision]
				-- P.[Filler2],                                                    -- [Filler2]
				-- P.[HireDate],                                                 	-- [DateOfHire]
				-- P.[Salary],                                                     -- [Salary]
				-- P.[SalaryMode],                                                 -- [SalaryMode]
				-- P.[HoursWorked],                                                -- [HoursWorked]
				-- PC.[CoverageEndDate],                                           -- [TerminationDate]
				-- P.[TerminationReason],                                          -- [TerminationReason]
				-- P.[Filler3],                                                    -- [Filler3]
				-- P.[NewMemberID],                                                -- [NewMemberID]
				-- P.[FirstName],                                                	-- [EEFirstName]
				-- P.[MiddleName],                                               	-- [EEMiddleName]
				-- P.[LastName],                                                 	-- [EELastName]
				-- P.[NameSuffix],                                               	-- [EENameSuffix]
				-- P.[eeGenderID],                                               	-- [EEGender]
				-- P.[DateOfBirth],                                              	-- [EEBirthDate]
				-- P.[EEMaritalStatus],                                            -- [EEMaritalStatus]
				-- P.[SpouseFirstName],                                            -- [SpouseFirstName]
				-- P.[SpouseGender],                                               -- [SpouseGender]
				-- P.[SpouseBirthDate],                                            -- [SpouseBirthDate]
				-- P.[SpouseSSN],                                                  -- [SpouseSSN]
				-- P.[TobaccoUse],                                                 -- [TobaccoUse]
				-- P.[TobaccoChangeDate],                                          -- [TobaccoChangeDate]
				-- 'English',                                         			  	-- [LanguagePreference]
				-- P.[TaxExemptCode],                                              -- [TaxExemptCode]
				-- P.[Filler4],                                                    -- [Filler4]
				-- P.[PayrollQualifier1],                                          -- [PayrollQualifier1]
				-- P.[PayrollQualifier2],                                          -- [PayrollQualifier2]
				-- P.[PayrollQualifier3],                                          -- [PayrollQualifier3]
				-- P.[PayrollQualifier4],                                          -- [PayrollQualifier4]
				-- P.[PayrollQualifier5],                                          -- [PayrollQualifier5]
				-- P.[PayrollFrequency],											-- [PayrollFrequency]
				-- P.[PayrollDeductionStartDate],                                  -- [PayrollDeductionStartDate]
				-- P.[PayrollCoverageStartDate],                                   -- [PayrollCoverageStartDate]
				-- P.[Filler5],                                        -- [Filler5]
				-- P.[EligibilityGroupQualifier1],                                 -- [EligibilityGroupQualifier1]
				-- P.[EligibilityGroupQualifier2],                                 -- [EligibilityGroupQualifier2]
				-- P.[EligibilityGroupQualifier3],                                 -- [EligibilityGroupQualifier3]
				-- P.[EligibilityGroupQualifier4],                                 -- [EligibilityGroupQualifier4]
				-- P.[EligibilityGroupQualifier5],                                 -- [EligibilityGroupQualifier5]
				-- P.[eeClassID],                                                      -- [Class]
				-- PC.[CoverageBeginDate],                                         -- [SignatureDate]
				-- PC.[CoverageChangeDate],                                        -- [EffectiveDate]
				-- P.[SpouseCoverage],                                             -- [SpouseCoverage]
				-- P.[ChildCoverage],                                              -- [ChildCoverage]
				-- P.[Filler6],                                                    -- [Filler6]
				-- P.[BenefitQualifier143],                                        -- [BenefitQualifier143]
				-- P.[BenefitQualifier243],                                        -- [BenefitQualifier243]
				-- P.[BenefitQualifier343],                                        -- [BenefitQualifier343]
				-- P.[BenefitQualifier443],                                        -- [BenefitQualifier443]
				-- P.[BenefitQualifier543],                                        -- [BenefitQualifier543]
				-- P.[BenefitEffectiveDate43],                                     -- [BenefitEffectiveDate43]
				-- P.[BenefitQualifyingDate43],                                    -- [BenefitQualifyingDate43]
				-- P.[BenefitSignatureDate43],                                     -- [BenefitSignatureDate43]
				-- P.[BenefitTerminationDate43],                                   -- [BenefitTerminationDate43]
				-- P.[BenefitTerminationReason43],                                 -- [BenefitTerminationReason43]
				-- P.[BenefitSelectionAmount43],                                   -- [BenefitSelectionAmount43]
				-- P.[BenefitSelection43],                                         -- [BenefitSelection43]
				-- P.[Filler7],                                                    -- [Filler7]
				-- P.[BenefitQualifier145],                                        -- [BenefitQualifier145]
				-- P.[BenefitQualifier245],                                        -- [BenefitQualifier245]
				-- P.[BenefitQualifier345],                                        -- [BenefitQualifier345]
				-- P.[BenefitQualifier445],                                        -- [BenefitQualifier445]
				-- P.[BenefitQualifier545],                                        -- [BenefitQualifier545]
				-- P.[BenefitEffectiveDate45],                                     -- [BenefitEffectiveDate45]
				-- P.[BenefitQualifyingDate45],                                    -- [BenefitQualifyingDate45]
				-- P.[BenefitSignatureDate45],                                     -- [BenefitSignatureDate45]
				-- P.[BenefitTerminationDate45],                                   -- [BenefitTerminationDate45]
				-- P.[BenefitTerminationReason45],                                 -- [BenefitTerminationReason45]
				-- P.[BenefitSelectionAmount45],                                   -- [BenefitSelectionAmount45]
				-- P.[BenefitSelection45],                                         -- [BenefitSelection45]
				-- PC.[CoverageEndDate],                                           -- [CoverageEndDate43]
				-- PC.[CoverageEndDate],                                           -- [CoverageEndDate45]
				-- PC.[AssignmentDate],                                           -- [AssignmentDate43]
				-- PC.[AssignmentDate],                                           -- [AssignmentDate45]
				-- 'P',      					-- [RecordSource]
				-- Null,															-- [ErrorFlag]
				-- Null															-- [ActionFlag]
		)


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Purge the data for the load.'
			WHEN 2 THEN 'Error There was a Problem Insert new PERSON Data from Person Coverage.'
			WHEN 3 THEN 'Error There was a Problem Update ProductsID 45 Data.'
			WHEN 4 THEN 'Error There was a Problem Update ProductsID 43 Data.'
			WHEN 5 THEN 'Error There was a Problem Insert new PERSON Data from Pending Person Coverage.'
			WHEN 6 THEN 'Error There was a Problem Update CoverageEndDate for Products 43.'
			WHEN 7 THEN 'Error There was a Problem Update CoverageEndDate for Products 45.'
			WHEN 8 THEN 'Error There was a Problem Update TerminationDate.'
			WHEN 9 THEN 'Error There was a Problem Update BenefitTerminationDate for Products 43.'
			WHEN 10 THEN 'Error There was a Problem Update BenefitTerminationDate for Products 45.'
			WHEN 11 THEN 'Error There was a Problem Update AssignmentDate.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
