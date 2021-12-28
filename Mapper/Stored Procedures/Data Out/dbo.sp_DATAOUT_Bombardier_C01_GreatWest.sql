create procedure stage.sp_DATAOUT_Bombardier_C01_GreatWest
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The Bombardier_C01_GreatWest tables

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Created		12/10/2002
			Hung Bui	Modified	01/15/2003
									Added code to reflect latest revision
			Hung Bui	Modified	01/15/2003
									Added code to reflect latest revision
									Changed date calculation for ‘Effective Date’ in Section 5.3 and 5.4, and 
									‘Product Effective Date’ in section 5.5 to include ‘OrgDate1’
			Hung Bui	Modified	06/12/2003
									ttweb #4608
			Hung Bui	Modified	06/25/2003
									Changed date calculation for ‘Effective Date’ in Section 5.3 and 5.4, and 
									‘Product Effective Date’ in section 5.5 to include max Dependents ‘DateOfBirth’
			Hung Bui	Modified	07/17/2003
									Changed date calculation for ‘Effective Date’ in Section 5.3 and 5.4, and 
									‘Product Effective Date’ in section 5.5 to include max Dependents 'CoverageBeginDate'
			Thuy Bui	Modified	06/21/2004
									Added FAST_FORWARD to cursor creation
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 28
	SET @intJobsID 				= 318
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

-- Delete the DataOut Bombardier C01 Tables
DELETE
FROM	DataOutBombardierC01Subscriber10
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutBombardierC01Subscriber11
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutBombardierC01Subscriber20
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutBombardierC01Subscriber30
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutBombardierC01Subscriber36
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new PERSON Data into DataOutBombardierC01Subscriber10
************************************************************/
INSERT	INTO DataOutBombardierC01Subscriber10(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[PhysicalDatabaseID],
		[GroupID],
		[OrganizationID],
		[ComponentID],
		[PrimaryParticipantSSN],
		[FamilySequence#],
		[RecordType],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[BirthDate],
		[GenderIndicator],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[HomeAreaCode],
		[HomePhoneNumber],
		[WorkAreaCode],
		[WorkPhoneNumber],
		[MaritalStatusIndicator],
		[MaritalStatusEffectiveDate],
		[DeathDate],
		[SmokerIndicator],
		[AlternateSSN],
		[Filler],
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
				P.[MapperID],                                             		-- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				'GRP',                                         					-- [PhysicalDatabaseID]
				'0007063',                                         	-- [GroupID]
				CEL.[EmployerKey],                       						-- [OrganizationID]
				COFV.[OrgFieldValue],                             				-- [ComponentID]
				P.[SSN],                                      					-- [PrimaryParticipantSSN]
				'00',                                            				-- [FamilySequence#]
				'10',                                                 			-- [RecordType]
				P.[LastName],                                                   -- [LastName]
				P.[FirstName],                                                  -- [FirstName]
				P.[MiddleName],                                              	-- [MiddleInitial]
				CAST(P.[DateOfBirth] AS varchar),                               -- [BirthDate]
				CAST(P.[eeGenderID] AS varchar),                           		-- [GenderIndicator]
				P.[Address],                                                    -- [Address]
				P.[Address2],                                                   -- [Address2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				P.[HomePhone],                                               	-- [HomeAreaCode]
				P.[HomePhone],                                            		-- [HomePhoneNumber]
				P.[WorkPhone],                                               	-- [WorkAreaCode]
				P.[WorkPhone],                                            		-- [WorkPhoneNumber]
				Null,                                         					-- [MaritalStatusIndicator]
				Null,                                         					-- [MaritalStatusEffectiveDate]
				CAST(P.[DeathDate] AS varchar),                                 -- [DeathDate]
				Null,                                         					-- [SmokerIndicator]
				Null,                                         					-- [AlternateSSN]
				Null,                                         					-- [Filler]
				Null,                                         					-- [ErrorFlag]
				Null                                         					-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonOrgValue45 AS OFV
					ON OFV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COFV
					ON COFV.[OrgFieldID] = OFV.[OrgField6ID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.[LocationFlag] = 0
		AND		(CAST(PROD.EmployerKey AS int) IN (1, 19, 20))					-- 1	==	Medical/Dental/Vision/RX
		AND		(	PC.[CoverageEndDate] IS NULL OR
					PC.[CoverageEndDate] > PROD.[ProductPlanStartDate]
				)
		-- AND		OPT.[OptOutFlag] = 0											-- 0	==	Not Opt Out
	)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new PERSON Data into DataOutBombardierC01Subscriber11
************************************************************/
INSERT	INTO DataOutBombardierC01Subscriber11(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ClassDate],
		[LocationChangeDate],
		[CoverageChangeDate],
		[BlanketDate],
		[OrgDate1],
		[PhysicalDatabaseID],
		[GroupID],
		[OrganizationID],
		[ComponentID],
		[PrimaryParticipantSSN],
		[FamilySequence#],
		[RecordType],
		[HireDate],
		[ApplicationDate],
		[ClassID],
		[ClassEffectiveDate],
		[ClassTerminationDate],
		[EmploymentStatus],
		[EmploymentStatusEffectiveDate],
		[EmploymentStatusTermDate],
		[MedicalEligibilityDate],
		[MedicalEligibilityCancellationDate],
		[DentalEligibilityDate],
		[DentalEligibilityCancellationDate],
		[AnnualSalary],
		[AnnualSalaryEffectiveDate],
		[AnnualSalaryTerminationDate],
		[TerminationReasonCode],
		[IDCardRequestIndicator],
		[UserSortField],
		[MedicalCreditableCoverageDate],
		[COBRAPaidThroughDate],
		[Filler1],
		[BillDivision],
		[Filler2],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                    -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                             		-- [PersonsMapperID]
				Null,                                          					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				P.[ClassDate],                                                  -- [ClassDate]
				P.[LocationChangeDate],                                         -- [LocationChangeDate]
				Null,                                        					-- [CoverageChangeDate]
				PROD.[ProductPlanStartDate],                                    -- [BlanketDate]
				ODV.[OrgDate1],                                    				-- [OrgDate1]
				'GRP',                                         					-- [PhysicalDatabaseID]
				'0007063',                                                    	-- [GroupID]
				CEL.[EmployerKey],                       						-- [OrganizationID]
				COFV.[OrgFieldValue],                             				-- [ComponentID]
				P.[SSN],                                      					-- [PrimaryParticipantSSN]
				'00',                                            				-- [FamilySequence#]
				'11',                                                 			-- [RecordType]
				CAST(P.[HireDate] AS varchar),                                  -- [HireDate]
				CAST(P.[HireDate] AS varchar),                                  -- [ApplicationDate]
				Class.[EmployerKey],                                 			-- [ClassID]
				Null,                                         					-- [ClassEffectiveDate]
				P.[TerminationDate],                                      		-- [ClassTerminationDate]
				CAST(P.[eePersonStatusID] AS varchar),                          -- [EmploymentStatus]
				Null,                                         					-- [EmploymentStatusEffectiveDate]
				P.[TerminationDate],                                   			-- [EmploymentStatusTermDate]
				Null,                                         					-- [MedicalEligibilityDate]
				Null,                                         					-- [MedicalEligibilityCancellationDate]
				Null,                                         					-- [DentalEligibilityDate]
				Null,                                         					-- [DentalEligibilityCancellationDate]
				Null,                                         					-- [AnnualSalary]
				Null,                                         					-- [AnnualSalaryEffectiveDate]
				Null,                                         					-- [AnnualSalaryTerminationDate]
				[TerminationReasonCode] =
					CASE
						WHEN P.[eePersonStatusID] = 1 THEN '01'
						
						ELSE NULL
					END,                                         				-- [TerminationReasonCode]
				Null,                                         					-- [IDCardRequestIndicator]
				Null,                                         					-- [UserSortField]
				Null,                                         					-- [MedicalCreditableCoverageDate]
				Null,                                         					-- [COBRAPaidThroughDate]
				Null,                                     					-- [Filler1]
				Null,                                         					-- [BillDivision]
				Null,                                         					-- [Filler2]
				Null,                                         					-- [ErrorFlag]
				Null                                         					-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonOrgValue45 AS OFV
					ON OFV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COFV
					ON COFV.[OrgFieldID] = OFV.[OrgField6ID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
				INNER JOIN camClasses AS Class
					ON Class.[EmployersID] = P.[EmployersID]
					AND Class.[eeClassID] = P.[eeClassID]
				INNER JOIN PersonOrgDateValue45 AS ODV
					ON ODV.[PersonsID] = P.[PersonsID]
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.[LocationFlag] = 0
		AND		(CAST(PROD.EmployerKey AS int) IN (1, 19, 20))					-- 1	==	Medical/Dental/Vision/RX
		AND		(	PC.[CoverageEndDate] IS NULL OR
					PC.[CoverageEndDate] > PROD.[ProductPlanStartDate]
				)
		-- AND		OPT.[OptOutFlag] = 0											-- 0	==	Not Opt Out
		)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Data into DataOutBombardierC01Subscriber20
************************************************************/
INSERT	INTO DataOutBombardierC01Subscriber20(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeClassDate],
		[EmployeeLocationDate],
		[BlanketDate],
		[EmployeeHireDate],
		[CoverageBeginDate1],
		[OrgDate1],
		[PhysicalDatabaseID],
		[GroupID],
		[OrganizationID],
		[ComponentID],
		[PrimaryParticipantSSN],
		[FamilySequence#],
		[RecordType],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[BirthDate],
		[GenderIndicator],
		[SecondaryParticipantRelationship],
		[SecondaryParticipantSSN],
		[EffectiveDate],
		[TerminationDate],
		[MedicalEligibilityDate],
		[MedicalEligibilityCancellationDate],
		[DentalEligibilityDate],
		[DentalEligibilityCancellationDate],
		[DeathDate],
		[SmokerIndicator],
		[MedicalCreditableCoverageDate],
		[TerminationReasonCode],
		[Filler],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				D.[mapEmployersID],                                             -- [mapEmployersID]
				D.[mapJobsID],                                                  -- [mapJobsID]
				D.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                   -- [RecordID]
				D.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                             		-- [PersonsMapperID]
				D.[MapperID],                                          			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				P.[ClassDate],                                          		-- [EmployeeClassDate]
				P.[LocationChangeDate],                                       	-- [EmployeeLocationDate]
				PROD.[ProductPlanStartDate],                                    -- [BlanketDate]
				P.[HireDate],                                           		-- [EmployeeHireDate]
				Null,															-- [CoverageBeginDate1],
				ODV.[OrgDate1],													-- [OrgDate1],
				'GPR',                                         					-- [PhysicalDatabaseID]
				'0007063',    	-- [GroupID]
				CEL.[EmployerKey],                       						-- [OrganizationID]
				COFV.[OrgFieldValue],                             				-- [ComponentID]
				P.[SSN],                                      					-- [PrimaryParticipantSSN]
				Null,                                            				-- [FamilySequence#]
				'20',                                                 			-- [RecordType]
				D.[LastName],                                                   -- [LastName]
				D.[FirstName],                                                  -- [FirstName]
				D.[MiddleName],                                              	-- [MiddleInitial]
				CAST(D.[DateOfBirth] AS varchar),                               -- [BirthDate]
				CAST(D.[eeGenderID] AS varchar),                           		-- [GenderIndicator]
				CAST(D.[eeDependentRelationID] AS varchar),           			-- [SecondaryParticipantRelationship]
				D.[SSN],                                    					-- [SecondaryParticipantSSN]
				Null,                                              				-- [EffectiveDate]
				Null,                                            				-- [TerminationDate]
				/*
				[MedicalEligibilityDate] =
					CASE
						WHEN D.[eeDependentRelationID] = 2 THEN P.[HireDate]
						WHEN D.[eeDependentRelationID] = 24 THEN P.[HireDate]
						ELSE
							CASE
								WHEN D.[DateOfBirth] > P.[HireDate] THEN D.[DateOfBirth]
								ELSE P.[HireDate]
							END
					END,                                              			-- [MedicalEligibilityDate]
				*/
				Null,                                              				-- [MedicalEligibilityDate]
				Null,                                              				-- [MedicalEligibilityCancellationDate]
				/*
				[DentalEligibilityDate] =
					CASE
						WHEN D.[eeDependentRelationID] = 2 THEN P.[HireDate]
						WHEN D.[eeDependentRelationID] = 24 THEN P.[HireDate]
						ELSE
							CASE
								WHEN D.[DateOfBirth] > P.[HireDate] THEN D.[DateOfBirth]
								ELSE P.[HireDate]
							END
					END,                                              			-- [DentalEligibilityDate]
				*/
				Null,                                              				-- [DentalEligibilityDate]
				Null,                                              				-- [DentalEligibilityCancellationDate]
				Null,                                              				-- [DeathDate]
				Null,                                              				-- [SmokerIndicator]
				Null,                                              				-- [MedicalCreditableCoverageDate]
				Null,                                              				-- [TerminationReasonCode]
				Null,                                              				-- [Filler]
				Null,                                              				-- [ErrorFlag]
				Null                                              				-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonOrgValue45 AS OFV
					ON OFV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COFV
					ON COFV.[OrgFieldID] = OFV.[OrgField6ID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
				INNER JOIN Dependents45 AS D
					ON D.[PersonsID] = P.[PersonsID]
				INNER JOIN DependentCoverage45 AS DC
					ON DC.[DependentsID] = D.[DependentsID]
					AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
				INNER JOIN PersonOrgDateValue45 AS ODV
					ON ODV.[PersonsID] = P.[PersonsID]
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.[LocationFlag] = 0
		AND		(CAST(PROD.EmployerKey AS int) IN (1, 19, 20))					-- 1	==	Medical/Dental/Vision/RX
		AND		(	
				DC.[CoverageEndDate] IS NULL OR
				DC.[CoverageBeginDate] != DC.[CoverageEndDate]	--Make sure they have Active Coverage
				)
		AND		(	
				DC.[CoverageEndDate] IS NULL OR
				DC.[CoverageEndDate] > PROD.[ProductPlanStartDate]
				)
		-- AND		OPT.[OptOutFlag] = 0											-- 0	==	Not Opt Out
		)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		SecondaryParticipantSSN = NULL
FROM	DataOutBombardierC01Subscriber20 DO
WHERE	mapJobsID = @intJobsID
AND		ISNULL(SecondaryParticipantSSN, '') != ISNULL(PrimaryParticipantSSN, '')


/************************************************************
-- Insert new PERSON Data into DataOutBombardierC01Subscriber30
************************************************************/
INSERT	INTO DataOutBombardierC01Subscriber30(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[LocationChangeDate],
		[CoverageChangeDate],
		[BlanketDate],
		[ProductsID],
		[OptionsID],
		[LocationsID],
		[DateOfBirth],
		[ClassDate],
		[OrgDate1],
		[PhysicalDatabaseID],
		[GroupID],
		[OrganizationID],
		[ComponentID],
		[PrimaryParticipantSSN],
		[FamilySequence#],
		[RecordType],
		[GroupProductID],
		[LifeBenefitAmount],
		[CoveredPayrollAmount],
		[ProductEffectiveDate],
		[ProductTerminationDate],
		[LateApplicantIndicator],
		[Filler],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				P.[LocationChangeDate],                                         -- [LocationChangeDate]
				PC.[CoverageChangeDate],                                        -- [CoverageChangeDate]
				PROD.[ProductPlanStartDate],                                    -- [BlanketDate]
				PROD.[EmployerKey],                                             -- [ProductsID]
				OPT.[EmployerKey],                                              -- [OptionsID]
				CEL.[EmployerKey],                       						-- [LocationsID]
				P.[DateOfBirth],												-- [DateOfBirth],
				P.[ClassDate],													-- [ClassDate],
				ODV.[OrgDate1],													-- [OrgDate1],
				'GPR',                                         					-- [PhysicalDatabaseID]
				'0007063',                                                    	-- [GroupID]
				CEL.[EmployerKey],                       						-- [OrganizationID]
				COFV.[OrgFieldValue],                             				-- [ComponentID]
				P.[SSN],                                      					-- [PrimaryParticipantSSN]
				'00',                                            				-- [FamilySequence#]
				'30',                                                 			-- [RecordType]
				Null,                                            				-- [GroupProductID]
				Null,                                            				-- [LifeBenefitAmount]
				Null,                                            				-- [CoveredPayrollAmount]
				Null,                                            				-- [ProductEffectiveDate]
				PC.[CoverageEndDate],                                     		-- [ProductTerminationDate]
				Null,                                            				-- [LateApplicantIndicator]
				Null,                                            				-- [Filler]
				Null,                                            				-- [ErrorFlag]
				Null                                            				-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonOrgValue45 AS OFV
					ON OFV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COFV
					ON COFV.[OrgFieldID] = OFV.[OrgField6ID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.PersonsID = P.PersonsID
					AND PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
				INNER JOIN PersonOrgDateValue45 AS ODV
					ON ODV.[PersonsID] = P.[PersonsID]
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.[LocationFlag] = 0
		AND		(
					(CAST(PROD.EmployerKey AS int) = 1)								-- 1	==	Medical/Dental/Vision/RX
				OR	(
						(CAST(PROD.EmployerKey AS int) IN (19, 20)) AND				-- 19	==	Medical FSA
																					-- 20	==	Medical FSA
						(OPT.[OptOutFlag] = 0)										-- 0	==	Not Opt Out
					)
				)
		AND		(	PC.[CoverageEndDate] IS NULL
				OR	PC.[CoverageEndDate] > PROD.[ProductPlanStartDate]
				)
		)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Data into DataOutBombardierC01Subscriber30
************************************************************/
INSERT	INTO DataOutBombardierC01Subscriber30(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[LocationChangeDate],
		[CoverageChangeDate],
		[BlanketDate],
		[ProductsID],
		[OptionsID],
		[LocationsID],
		[DateOfBirth],
		[PhysicalDatabaseID],
		[GroupID],
		[OrganizationID],
		[ComponentID],
		[PrimaryParticipantSSN],
		[FamilySequence#],
		[RecordType],
		[GroupProductID],
		[LifeBenefitAmount],
		[CoveredPayrollAmount],
		[ProductEffectiveDate],
		[ProductTerminationDate],
		[LateApplicantIndicator],
		[Filler],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				D.[mapEmployersID],                                             -- [mapEmployersID]
				D.[mapJobsID],                                                  -- [mapJobsID]
				D.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				P.[LocationChangeDate],                                         -- [LocationChangeDate]
				DC.[CoverageChangeDate],                                        -- [CoverageChangeDate]
				PROD.[ProductPlanStartDate],                                    -- [BlanketDate]
				PROD.[EmployerKey],                                             -- [ProductsID]
				OPT.[EmployerKey],                                              -- [OptionsID]
				CEL.[EmployerKey],                       						-- [LocationsID]
				D.[DateOfBirth],												-- [DateOfBirth],
				'GPR',                                         					-- [PhysicalDatabaseID]
				'0007063',                                                    	-- [GroupID]
				CEL.[EmployerKey],                       						-- [OrganizationID]
				COFV.[OrgFieldValue],                             				-- [ComponentID]
				P.[SSN],                                      					-- [PrimaryParticipantSSN]
				Null,                                            				-- [FamilySequence#]
				'30',                                                 			-- [RecordType]
				Null,                                            				-- [GroupProductID]
				Null,                                            				-- [LifeBenefitAmount]
				Null,                                            				-- [CoveredPayrollAmount]
				Null,                                            				-- [ProductEffectiveDate]
				DC.[CoverageEndDate],                                     		-- [ProductTerminationDate]
				Null,                                            				-- [LateApplicantIndicator]
				Null,                                            				-- [Filler]
				Null,                                            				-- [ErrorFlag]
				Null                                            				-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonOrgValue45 AS OFV
					ON OFV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COFV
					ON COFV.[OrgFieldID] = OFV.[OrgField6ID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
				INNER JOIN Dependents45 AS D
					ON D.[PersonsID] = P.[PersonsID]
				INNER JOIN DependentCoverage45 AS DC
					ON DC.[DependentsID] = D.[DependentsID]
					AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.[LocationFlag] = 0
		AND		(
					(CAST(PROD.EmployerKey AS int) = 1)							-- 1	==	Medical/Dental/Vision/RX
				OR	(
						(CAST(PROD.EmployerKey AS int) IN (19, 20)) AND			-- 19	==	Medical FSA
																				-- 20	==	Medical FSA
						(OPT.[OptOutFlag] = 0)									-- 0	==	Not Opt Out
					)
				)
		AND		(	DC.[CoverageEndDate] IS NULL		
				OR	DC.[CoverageBeginDate] != DC.[CoverageEndDate]					--Make sure they have Active Coverage
				)
		AND		(	DC.[CoverageEndDate] IS NULL
				OR	DC.[CoverageEndDate] > PROD.[ProductPlanStartDate]
				)
		)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new PERSON Data into DataOutBombardierC01Subscriber36
************************************************************/
INSERT	INTO DataOutBombardierC01Subscriber36(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[CoverageChangeDate],
		[BlanketDate],
		[ProductsID],
		[OptionsID],
		[PhysicalDatabaseID],
		[GroupID],
		[OrganizationID],
		[ComponentID],
		[PrimaryParticipantSSN],
		[FamilySequence#],
		[RecordType],
		[GroupProductID],
		[FSAAccountType],
		[FSAElectionAmountEffectiveDate],
		[FSAAnnualElectionAmount],
		[PayrollDeductionAmount],
		[PayrollCycleCode],
		[AutomaticReimbursementIndicator],
		[Filler1],
		[NegativeIndicator],
		[Filler2],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				PC.[CoverageChangeDate],                                        -- [CoverageChangeDate]
				PROD.[ProductPlanStartDate],                                    -- [BlanketDate]
				PROD.[EmployerKey],                                             -- [ProductsID]
				OPT.[EmployerKey],                                              -- [OptionsID]
				'GPR',                                         					-- [PhysicalDatabaseID]
				'0007063',                                                    	-- [GroupID]
				CEL.[EmployerKey],                       						-- [OrganizationID]
				COFV.[OrgFieldValue],                             				-- [ComponentID]
				P.[SSN],                                      					-- [PrimaryParticipantSSN]
				'00',                                            				-- [FamilySequence#]
				'36',                                                 			-- [RecordType]
				PROD.[EmployerKey],                                            	-- [GroupProductID]
				Null,                                            				-- [FSAAccountType]
				Null,                                            				-- [FSAElectionAmountEffectiveDate]
				PC.[GoalAmount],                                    			-- [FSAAnnualElectionAmount]
				CASE PROD.[TaxBasis]	
					WHEN 0 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))	-- [PayrollDeductionAmount] Post tax
					WHEN 1 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPre]))	-- [PayrollDeductionAmount] Pre  tax
					WHEN 2 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))	-- [PayrollDeductionAmount] Post tax
					ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost])		-- [PayrollDeductionAmount] Both
				END,															-- [PayrollDeductionAmount],
				Pay.[EmployerKey],                                           	-- [PayrollCycleCode]
				'N',															-- [AutomaticReimbursementIndicator]
				Null,                                            				-- [Filler1]
				'N',															-- [NegativeIndicator]
				Null,                                            				-- [Filler2]
				Null,                                            				-- [ErrorFlag]
				Null                                            				-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonOrgValue45 AS OFV
					ON OFV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COFV
					ON COFV.[OrgFieldID] = OFV.[OrgField6ID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
				INNER JOIN camPayCycle AS Pay
					ON Pay.[EmployersID] = P.[EmployersID]
					AND	Pay.[PayCycleID] = P.[PayCycleID]
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.[LocationFlag] = 0
		AND		(CAST(PROD.EmployerKey AS int) IN (19, 20))						-- 19	==	Health Care Reimbursement Account
																				-- 20	==	Dependent Care Reimbursement Account
		AND		(	PC.[CoverageEndDate] IS NULL
				OR	PC.[CoverageEndDate] > PROD.[ProductPlanStartDate]
				)
		AND		OPT.[OptOutFlag] = 0											-- 0	==	Not Opt Out
		)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update CoverageChangeDate DataOutBombardierC01Subscriber11
************************************************************/
UPDATE	DO
SET		[CoverageChangeDate] =
		(
		SELECT	MAX(PC.[CoverageChangeDate])
		FROM	PersonCoverage45 AS PC
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
		WHERE	PC.[PersonsID] = DO.[PersonsID]
		AND		(CAST(PROD.EmployerKey AS int) IN (1, 19, 20))					-- 1	==	Medical/Dental/Vision/RX
		AND		(	
				PC.[CoverageEndDate] IS NULL OR
				PC.[CoverageEndDate] > PROD.[ProductPlanStartDate]
				)
		)
FROM	DataOutBombardierC01Subscriber11 AS DO
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 30
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update ClassEffectiveDate DataOutBombardierC01Subscriber11
************************************************************/
UPDATE	DO
SET		[ClassEffectiveDate] = [dbo].[mapMax3Date](
													[dbo].[mapMax3Date](	CAST(ISNULL([ClassDate], '') AS datetime),
																			CAST(ISNULL([LocationChangeDate], '') AS datetime),
																			CAST(ISNULL([CoverageChangeDate], '') AS datetime)
																		),
													CAST(ISNULL([OrgDate1], '') AS datetime),
													CAST(ISNULL([BlanketDate], '') AS datetime)
													)
FROM	DataOutBombardierC01Subscriber11 AS DO
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update EmploymentStatusEffectiveDate DataOutBombardierC01Subscriber11
************************************************************/
UPDATE	DO
SET		[EmploymentStatusEffectiveDate] = [ClassEffectiveDate]
FROM	DataOutBombardierC01Subscriber11 AS DO
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update MedicalEligibilityDate DataOutBombardierC01Subscriber11
************************************************************/
UPDATE	DO
SET		[MedicalEligibilityDate] =
			CASE 
				WHEN 	CAST(ISNULL([HireDate], '') AS datetime) > CAST(ISNULL([BlanketDate], '') AS datetime)
						THEN [HireDate]
				
				WHEN 	CAST(ISNULL([HireDate], '') AS datetime) < CAST(ISNULL([BlanketDate], '') AS datetime)
						THEN NULL
				
				ELSE 	[BlanketDate]
			END
FROM	DataOutBombardierC01Subscriber11 AS DO
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update DentalEligibilityDate DataOutBombardierC01Subscriber11
************************************************************/
UPDATE	DO
SET		[DentalEligibilityDate] =
			CASE 
				WHEN 	CAST(ISNULL([HireDate], '') AS datetime) > CAST(ISNULL([BlanketDate], '') AS datetime)
						THEN [HireDate]
				
				WHEN 	CAST(ISNULL([HireDate], '') AS datetime) < CAST(ISNULL([BlanketDate], '') AS datetime)
						THEN NULL
				
				ELSE 	[BlanketDate]
			END
FROM	DataOutBombardierC01Subscriber11 AS DO
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update FamilySequence# DataOutBombardierC01Subscriber20
************************************************************/
DECLARE Csr CURSOR FAST_FORWARD FOR

SELECT 	PrimaryParticipantSSN, MapperID
FROM   	DataOutBombardierC01Subscriber20 
WHERE	mapJobsID = @intJobsID
ORDER BY
		PrimaryParticipantSSN,
		CAST(BirthDate AS datetime) ASC

DECLARE
	@vcEmployeeSSN 		varchar(11),
	@vcEmpSSN 			varchar(11),
	@uiMapperID			uniqueidentifier,
	@iCount				int

SET NOCOUNT ON

SET @vcEmpSSN = ''
SET @iCount = 0

OPEN Csr

FETCH NEXT FROM Csr INTO @vcEmployeeSSN, @uiMapperID

WHILE (@@fetch_status <> -1)
BEGIN
	IF (@@FETCH_STATUS <> -2)

	BEGIN
		IF (@vcEmpSSN != @vcEmployeeSSN)
			BEGIN
				SET	@vcEmpSSN = @vcEmployeeSSN
				SET	@iCount = 1
			END


		UPDATE	DO
		SET		[FamilySequence#] = RIGHT('0' + CAST(@iCount AS varchar), 2)
		FROM	DataOutBombardierC01Subscriber20 AS DO
		WHERE	mapJobsID = @intJobsID
		AND		MapperID = @uiMapperID

		SET @iCount = @iCount + 1
	END

	FETCH NEXT FROM Csr INTO @vcEmployeeSSN, @uiMapperID
END

CLOSE Csr

DEALLOCATE Csr

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update CoverageBeginDate1 DataOutBombardierC01Subscriber20
************************************************************/
UPDATE	DO
SET		[CoverageBeginDate1] = DC.[CoverageBeginDate]
FROM	DataOutBombardierC01Subscriber20 AS DO
		INNER JOIN PersonCoverage45 AS PC
			ON PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
		INNER JOIN Dependents45 AS D
			ON D.[PersonsID] = DO.[PersonsID]
			AND D.[MapperID] = DO.[DependentsMapperID]
		INNER JOIN DependentCoverage45 AS DC
			ON DC.[DependentsID] = D.[DependentsID]
			AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
WHERE	PC.[PersonsID] = DO.[PersonsID]
AND		CAST(PROD.EmployerKey AS int) = 1					-- 1	==	Medical/Dental/Vision/RX


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 13
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update MaxCoverageBeginDate DataOutBombardierC01Subscriber20
************************************************************/
UPDATE	DO
SET		[MaxCoverageBeginDate] = 
		(
		SELECT MAX(DC.[CoverageBeginDate])
		FROM	PersonCoverage45 AS PC
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
				INNER JOIN Dependents45 AS D
					ON D.[PersonsID] = DO.[PersonsID]
					AND D.[MapperID] = DO.[DependentsMapperID]
				INNER JOIN DependentCoverage45 AS DC
					ON DC.[DependentsID] = D.[DependentsID]
					AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		WHERE	PC.[PersonsID] = DO.[PersonsID]
		AND		(CAST(PROD.EmployerKey AS int) IN (1, 19, 20))					-- 1	==	Medical/Dental/Vision/RX
		AND		(	
				PC.[CoverageEndDate] IS NULL OR
				PC.[CoverageEndDate] > PROD.[ProductPlanStartDate]
				)
		)
FROM	DataOutBombardierC01Subscriber20 AS DO
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 32
		GOTO 	ERRORHANDLER
	END


/************************************************************
	Update MaxCoverageBeginDate DataOutBombardierC01Subscriber20
************************************************************/
create table #tmp
      (
      	PersonsID			int,
      	CoverageBeginDate	datetime
      )
      

INSERT	INTO #tmp
SELECT	PersonsID,
		MAX(ISNULL(MaxCoverageBeginDate, '01/01/1900')) AS CoverageBeginDate
FROM	DataOutBombardierC01Subscriber20
GROUP BY
		PersonsID
		

UPDATE	DO
SET		[MaxCoverageBeginDate] = T.[CoverageBeginDate]
FROM	DataOutBombardierC01Subscriber20 AS DO
		INNER JOIN #tmp AS T
			ON T.[PersonsID] = DO.[PersonsID]
WHERE	[mapJobsID] = @intJobsID


DROP TABLE #tmp


/************************************************************
	Update MaxDateOfBirth DataOutBombardierC01Subscriber20
************************************************************/
create table #tmp1
      (
      	PersonsID	int,
      	DateOfBirth	datetime
      )
      

INSERT	INTO #tmp1
SELECT	PersonsID,
		MAX(BirthDate) AS DateOfBirth
FROM	DataOutBombardierC01Subscriber20
GROUP BY
		PersonsID
		

UPDATE	DO
SET		[MaxDateOfBirth] = T.[DateOfBirth]
FROM	DataOutBombardierC01Subscriber20 AS DO
		INNER JOIN #tmp1 AS T
			ON T.[PersonsID] = DO.[PersonsID]
WHERE	[mapJobsID] = @intJobsID


DROP TABLE #tmp1


/************************************************************
-- Update EffectiveDate DataOutBombardierC01Subscriber20
************************************************************/
UPDATE	DO
SET		[EffectiveDate] = [dbo].[mapMax3Date](
												[dbo].[mapMax3Date](CAST(ISNULL([EmployeeClassDate], '') AS datetime),
																	CAST(ISNULL([EmployeeLocationDate], '') AS datetime),
																	CAST(ISNULL([OrgDate1], '') AS datetime)
																		),
												[dbo].[mapMax3Date](CAST(ISNULL([CoverageBeginDate1], '') AS datetime),
																	CAST(ISNULL([BlanketDate], '') AS datetime),
																	CAST(ISNULL([MaxDateOfBirth], '') AS datetime)
																		),
												CAST(ISNULL([MaxCoverageBeginDate], '') AS datetime)
											)
FROM	DataOutBombardierC01Subscriber20 AS DO
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 13
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update MedicalEligibilityDate DataOutBombardierC01Subscriber20
************************************************************/
UPDATE	DO
SET		[MedicalEligibilityDate] =
			CASE
				WHEN 	CAST(ISNULL([CoverageBeginDate1], '') AS datetime) > CAST(ISNULL([BlanketDate], '') AS datetime)
						THEN [CoverageBeginDate1]

				WHEN 	CAST(ISNULL([CoverageBeginDate1], '') AS datetime) < CAST(ISNULL([BlanketDate], '') AS datetime)
						THEN Null

				ELSE	[BlanketDate]
			END
FROM	DataOutBombardierC01Subscriber20 DO
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 14
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update DentalEligibilityDate DataOutBombardierC01Subscriber20
************************************************************/
UPDATE	DO
SET		[DentalEligibilityDate] =
			CASE
				WHEN 	CAST(ISNULL([CoverageBeginDate1], '') AS datetime) > CAST(ISNULL([BlanketDate], '') AS datetime)
						THEN [CoverageBeginDate1]

				WHEN 	CAST(ISNULL([CoverageBeginDate1], '') AS datetime) < CAST(ISNULL([BlanketDate], '') AS datetime)
						THEN Null

				ELSE	[BlanketDate]
			END
FROM	DataOutBombardierC01Subscriber20 DO
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 15
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update TerminationDate DataOutBombardierC01Subscriber20
************************************************************/
UPDATE	DO
SET		[TerminationDate] = DC.[CoverageEndDate]
FROM	DataOutBombardierC01Subscriber20 AS DO
		INNER JOIN PersonCoverage45 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
		INNER JOIN Dependents45 AS D
			ON D.[PersonsID] = DO.[PersonsID]
			AND D.[MapperID] = DO.[DependentsMapperID]
		INNER JOIN DependentCoverage45 AS DC
			ON DC.[DependentsID] = D.[DependentsID]
			AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 1)								-- 1	==	Medical/Dental/Vision/RX

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 31
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update TerminationReasonCode DataOutBombardierC01Subscriber20
************************************************************/
UPDATE	DO
SET		[TerminationReasonCode] = '01'
FROM	DataOutBombardierC01Subscriber20 AS DO
WHERE	mapJobsID = @intJobsID
AND		[TerminationDate] IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 16
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update FamilySequence# DataOutBombardierC01Subscriber30
************************************************************/
DECLARE Csr CURSOR FAST_FORWARD FOR

SELECT 	PrimaryParticipantSSN, MapperID
FROM   	DataOutBombardierC01Subscriber30 
WHERE	mapJobsID = @intJobsID
AND		[FamilySequence#] IS NULL
ORDER BY
		PrimaryParticipantSSN,
		CAST(DateOfBirth AS datetime) ASC

SET NOCOUNT ON

SET @vcEmpSSN = ''
SET @iCount = 0

OPEN Csr

FETCH NEXT FROM Csr INTO @vcEmployeeSSN, @uiMapperID

WHILE (@@fetch_status <> -1)
BEGIN
	IF (@@FETCH_STATUS <> -2)

	BEGIN
		IF (@vcEmpSSN != @vcEmployeeSSN)
			BEGIN
				SET	@vcEmpSSN = @vcEmployeeSSN
				SET	@iCount = 1
			END


		UPDATE	DO
		SET		[FamilySequence#] = RIGHT('0' + CAST(@iCount AS varchar), 2)
		FROM	DataOutBombardierC01Subscriber30 AS DO
		WHERE	mapJobsID = @intJobsID
		AND		MapperID = @uiMapperID

		SET @iCount = @iCount + 1
	END

	FETCH NEXT FROM Csr INTO @vcEmployeeSSN, @uiMapperID
END

CLOSE Csr

DEALLOCATE Csr

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 17
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update ProductEffectiveDate DataOutBombardierC01Subscriber30
************************************************************/
UPDATE	DO
SET		[ProductEffectiveDate] = [dbo].[mapMax3Date](
													[dbo].[mapMax3Date](	CAST(ISNULL([ClassDate], '') AS datetime),
																			CAST(ISNULL([LocationChangeDate], '') AS datetime),
																			CAST(ISNULL([CoverageChangeDate], '') AS datetime)
																		),
													CAST(ISNULL([OrgDate1], '') AS datetime),
													CAST(ISNULL([BlanketDate], '') AS datetime)
													)
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 18
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update FSAElectionAmountEffectiveDate DataOutBombardierC01Subscriber36
************************************************************/
UPDATE	DO
SET		[FSAElectionAmountEffectiveDate] =
			CASE 
				WHEN 	CAST(ISNULL([CoverageChangeDate], '') AS datetime) > CAST(ISNULL([BlanketDate], '') AS datetime)
						THEN [CoverageChangeDate]

				ELSE [BlanketDate]
			END
FROM	DataOutBombardierC01Subscriber36 AS DO
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 19
		GOTO 	ERRORHANDLER
	END


/************************************************************
 	To get the Combination of the CoverageChangeDate, 
 	we need to update the 20 record if the ChangeDate > Dep DOB
************************************************************/
UPDATE	DO20
SET		[EffectiveDate] = DO11.[ClassEffectiveDate]
FROM	DataOutBombardierC01Subscriber11 AS DO11
		INNER JOIN DataOutBombardierC01Subscriber20 AS DO20
			ON	DO20.[mapJobsID] = DO11.[mapJobsID]
			AND	DO20.[PersonsID] = DO11.[PersonsID]
WHERE	DO11.[mapJobsID] = @intJobsID
AND		CAST(ISNULL(DO11.[ClassEffectiveDate], '') as datetime) > CAST(ISNULL(DO20.[EffectiveDate], '') as datetime)


/************************************************************
	Update ClassEffectiveDate DataOutBombardierC01Subscriber11
************************************************************/
UPDATE	DO11
SET		[ClassEffectiveDate] = DO20.[EffectiveDate]
FROM	DataOutBombardierC01Subscriber11 AS DO11
		INNER JOIN DataOutBombardierC01Subscriber20 AS DO20
			ON	DO20.[mapJobsID] = DO11.[mapJobsID]
			AND	DO20.[PersonsID] = DO11.[PersonsID]
WHERE	DO11.[mapJobsID] = @intJobsID
AND		ISNULL(DO11.[ClassEffectiveDate], '') != ISNULL(DO20.[EffectiveDate], '')


/************************************************************
	Update EmploymentStatusEffectiveDate DataOutBombardierC01Subscriber11
************************************************************/
UPDATE	DO11
SET		[EmploymentStatusEffectiveDate] = DO20.[EffectiveDate]
FROM	DataOutBombardierC01Subscriber11 AS DO11
		INNER JOIN DataOutBombardierC01Subscriber20 AS DO20
			ON	DO20.[mapJobsID] = DO11.[mapJobsID]
			AND	DO20.[PersonsID] = DO11.[PersonsID]
WHERE	DO11.[mapJobsID] = @intJobsID
AND		ISNULL(DO11.[EmploymentStatusEffectiveDate], '') != ISNULL(DO20.[EffectiveDate], '')


/************************************************************
-- Update ProductEffectiveDate DataOutBombardierC01Subscriber30
************************************************************/
UPDATE	DO30
SET		[ProductEffectiveDate] = DO20.[EffectiveDate]
FROM	DataOutBombardierC01Subscriber30 AS DO30
		INNER JOIN DataOutBombardierC01Subscriber20 AS DO20
			ON	DO20.[mapJobsID] = DO30.[mapJobsID]
			AND	DO20.[PersonsID] = DO30.[PersonsID]
WHERE	DO30.[mapJobsID] = @intJobsID
AND		ISNULL(DO30.[ProductEffectiveDate], '') != ISNULL(DO20.[EffectiveDate], '')


/************************************************************
-- Insert new PERSON Product Data into DataOutBombardierC01Subscriber30
-- LocationsID = 1, ProductsID = 1, OptionsID = 1
************************************************************/
UPDATE	DO
SET		[GroupProductID] = '001'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL

INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'005',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '001'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'009',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '001'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'015',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '001'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'039',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '001'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'041',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '001'
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 20
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new PERSON Product Data into DataOutBombardierC01Subscriber30
-- LocationsID = 1, ProductsID = 1, OptionsID = 2
************************************************************/
UPDATE	DO
SET		[GroupProductID] = '002'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL

INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'006',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '002'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'010',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '002'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'015',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '002'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'039',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '002'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],  
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'041',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '002'
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 21
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new PERSON Product Data into DataOutBombardierC01Subscriber30
-- LocationsID = 2 or 3, ProductsID = 1, OptionsID = 1
************************************************************/
UPDATE	DO
SET		[GroupProductID] = '003'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL

INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'007',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '003'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'011',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '003'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID], 
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'013',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '003'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'015',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '003'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'041',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '003'
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 22
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new PERSON Product Data into DataOutBombardierC01Subscriber30
-- LocationsID = 2 or 3, ProductsID = 1, OptionsID = 2
************************************************************/
UPDATE	DO
SET		[GroupProductID] = '004'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL

INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'008',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '004'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'012',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '004'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'013',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '004'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'015',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '004'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'041',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NULL
AND		DO.[GroupProductID] = '004'
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 23
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new PERSON Product Data into DataOutBombardierC01Subscriber30
-- LocationsID = 1, 2 or 3, ProductsID = 1, OptionsID = 3
************************************************************/
UPDATE	DO
SET		[GroupProductID] = '039'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('1', '2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '3'
AND		DO.[DependentsMapperID] IS NULL

UPDATE	DO
SET		[GroupProductID] = '034'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('1', '2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '99'
AND		DO.[DependentsMapperID] IS NULL

UPDATE	DO
SET		[GroupProductID] = '021'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('1', '2', '3')
AND		DO.[ProductsID] = '19'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL

UPDATE	DO
SET		[GroupProductID] = '022'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('1', '2', '3')
AND		DO.[ProductsID] = '20'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 24
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Product Data into DataOutBombardierC01Subscriber30
-- LocationsID = 1, ProductsID = 1, OptionsID = 1
************************************************************/
UPDATE	DO
SET		[GroupProductID] = '001'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL

INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                  
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'005',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '001'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'009',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '001'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'015',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '001'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'039',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '001'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'041',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '001'
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 25
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Product Data into DataOutBombardierC01Subscriber30
-- LocationsID = 1, ProductsID = 1, OptionsID = 2
************************************************************/
UPDATE	DO
SET		[GroupProductID] = '002'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL

INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'006',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '002'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'010',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '002'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'015',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '002'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'039',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '002'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'041',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] = '1'
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '002'
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 26
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Product Data into DataOutBombardierC01Subscriber30
-- LocationsID = 2 or 3, ProductsID = 1, OptionsID = 1
************************************************************/
UPDATE	DO
SET		[GroupProductID] = '003'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL

INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'007',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '003'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'011',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '003'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'013',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '003'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'015',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '003'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'041',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '003'
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 27
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new Product Data into DataOutBombardierC01Subscriber30
-- LocationsID = 2 or 3, ProductsID = 1, OptionsID = 2
************************************************************/
UPDATE	DO
SET		[GroupProductID] = '004'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL

INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'008',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '004'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'012',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '004'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'013',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '004'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'015',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '004'
		
INSERT	INTO DataOutBombardierC01Subscriber30
SELECT
		DO.[mapEmployersID],                     
		DO.[mapJobsID],                        
		DO.[mapFileLoadLogID],
		-- DO.[RecordID],                         
		DO.[PersonsID],                           
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		DO.[LocationChangeDate],
		DO.[CoverageChangeDate],                    
		DO.[BlanketDate],
		DO.[ProductsID],
		DO.[OptionsID],
		DO.[LocationsID],
		DO.[DateOfBirth],
		DO.[ClassDate],
		DO.[OrgDate1],
		DO.[PhysicalDatabaseID],
		DO.[GroupID],
		DO.[OrganizationID],
		DO.[ComponentID],
		DO.[PrimaryParticipantSSN],
		DO.[FamilySequence#],
		DO.[RecordType],
		'041',
		DO.[LifeBenefitAmount],
		DO.[CoveredPayrollAmount],
		DO.[ProductEffectiveDate],
		DO.[ProductTerminationDate],
		DO.[LateApplicantIndicator],
		DO.[Filler],
		DO.[ErrorFlag],
		DO.[ActionFlag]
FROM 	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '2'
AND		DO.[DependentsMapperID] IS NOT NULL
AND		DO.[GroupProductID] = '004'
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 28
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Product Data into DataOutBombardierC01Subscriber30
-- LocationsID = 1, 2 or 3, ProductsID = 1, OptionsID = 3
************************************************************/
UPDATE	DO
SET		[GroupProductID] = '039'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('1', '2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '3'
AND		DO.[DependentsMapperID] IS NOT NULL

UPDATE	DO
SET		[GroupProductID] = '034'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('1', '2', '3')
AND		DO.[ProductsID] = '1'
AND		DO.[OptionsID] = '99'
AND		DO.[DependentsMapperID] IS NOT NULL

UPDATE	DO
SET		[GroupProductID] = '021'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('1', '2', '3')
AND		DO.[ProductsID] = '19'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL

UPDATE	DO
SET		[GroupProductID] = '022'
FROM	DataOutBombardierC01Subscriber30 AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[LocationsID] IN ('1', '2', '3')
AND		DO.[ProductsID] = '20'
AND		DO.[OptionsID] = '1'
AND		DO.[DependentsMapperID] IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 29
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Delete the DataOutICWC08ASHPSubscriber Table.'
			WHEN 2 THEN 'Error There was a Problem Insert new PERSON Data into DataOutBombardierC01Subscriber10.'
			WHEN 3 THEN 'Error There was a Problem Insert new PERSON Data into DataOutBombardierC01Subscriber11.'
			WHEN 4 THEN 'Error There was a Problem Insert new DEPENDENT Data into DataOutBombardierC01Subscriber20.'
			WHEN 5 THEN 'Error There was a Problem Insert new PERSON Data into DataOutBombardierC01Subscriber30.'
			WHEN 6 THEN 'Error There was a Problem Insert new DEPENDENT Data into DataOutBombardierC01Subscriber30.'
			WHEN 7 THEN 'Error There was a Problem Insert new PERSON Data into DataOutBombardierC01Subscriber36.'
			WHEN 8 THEN 'Error There was a Problem Update ClassEffectiveDate DataOutBombardierC01Subscriber11.'
			WHEN 9 THEN 'Error There was a Problem Update EmploymentStatusEffectiveDate DataOutBombardierC01Subscriber11.'
			WHEN 10 THEN 'Error There was a Problem Update MedicalEligibilityDate DataOutBombardierC01Subscriber11.'
			WHEN 11 THEN 'Error There was a Problem Update DentalEligibilityDate DataOutBombardierC01Subscriber11.'
			WHEN 12 THEN 'Error There was a Problem Update FamilySequence# DataOutBombardierC01Subscriber20.'
			WHEN 13 THEN 'Error There was a Problem Update EffectiveDate DataOutBombardierC01Subscriber20.'
			WHEN 14 THEN 'Error There was a Problem Update MedicalEligibilityDate DataOutBombardierC01Subscriber20.'
			WHEN 15 THEN 'Error There was a Problem Update DentalEligibilityDate DataOutBombardierC01Subscriber20.'
			WHEN 16 THEN 'Error There was a Problem Update TerminationReasonCode DataOutBombardierC01Subscriber20.'
			WHEN 17 THEN 'Error There was a Problem Update FamilySequence# DataOutBombardierC01Subscriber30.'
			WHEN 18 THEN 'Error There was a Problem Update ProductEffectiveDate DataOutBombardierC01Subscriber30.'
			WHEN 19 THEN 'Error There was a Problem Update FSAElectionAmountEffectiveDate DataOutBombardierC01Subscriber36.'
			WHEN 20 THEN 'Error There was a Problem Insert new PERSON Product Data into DataOutBombardierC01Subscriber30 1.'
			WHEN 21 THEN 'Error There was a Problem Insert new PERSON Product Data into DataOutBombardierC01Subscriber30 2.'
			WHEN 22 THEN 'Error There was a Problem Insert new PERSON Product Data into DataOutBombardierC01Subscriber30 3.'
			WHEN 23 THEN 'Error There was a Problem Insert new PERSON Product Data into DataOutBombardierC01Subscriber30 4.'
			WHEN 24 THEN 'Error There was a Problem Insert new PERSON Product Data into DataOutBombardierC01Subscriber30 5.'
			WHEN 25 THEN 'Error There was a Problem Insert new DEPENDENT Product Data into DataOutBombardierC01Subscriber30 1.'
			WHEN 26 THEN 'Error There was a Problem Insert new DEPENDENT Product Data into DataOutBombardierC01Subscriber30 2.'
			WHEN 27 THEN 'Error There was a Problem Insert new DEPENDENT Product Data into DataOutBombardierC01Subscriber30 3.'
			WHEN 28 THEN 'Error There was a Problem Insert new DEPENDENT Product Data into DataOutBombardierC01Subscriber30 4.'
			WHEN 29 THEN 'Error There was a Problem Insert new DEPENDENT Product Data into DataOutBombardierC01Subscriber30 5.'
			WHEN 30 THEN 'Error There was a Problem Update CoverageChangeDate DataOutBombardierC01Subscriber11.'
			WHEN 31 THEN 'Error There was a Problem Update TerminationDate DataOutBombardierC01Subscriber20.'
			WHEN 32 THEN 'Error There was a Problem Update MaxCoverageBeginDate DataOutBombardierC01Subscriber20.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
