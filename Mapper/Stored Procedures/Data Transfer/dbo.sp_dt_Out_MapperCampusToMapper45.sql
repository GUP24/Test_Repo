CREATE PROCEDURE stage.sp_dt_Out_MapperCampusToMapper45
									(	
									@intEmployersID 					int,
			     					@intJobsID 							int,
			     					@intPersons 						int = 0,
			     					@intPersonCoverage 					int = 0,
			     					@intDependents 						int = 0,
			     					@intDependentCoverage 				int = 0,
			     					@intBeneficiaryCoveragePercents 	int = 0,
			     					@intPendingPersonCoverage 			int = 0,
			     					@intPersonDependentCobraCoverage	int = 0
			     					)


AS


/******************************************************************
Purpose :   This will move All the data from the PersonsCampus to Persons,
			PersonCoverageCampus to PersonCoverage, DependentCampus
			to Dependent, DependentCoverageCampus to DependentCoverage
			It will
			1.  Deletes the Table that is going to be loaded
			2.  Load the Info from the Campus Tables based on EmployersID
		
Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		7/18/2002

History:	Christopher Ricahrds		4/16/2003	Changed the Left Join populating the Dependents Table from 
													the DependentsAdditionInfo50 to the DependentsAdditionInfoCampus

			Thuy Bui					06/13/2005	6.6
			
			Richard W Collins			06/23/2005	Added Error Handling Block
			
			Richard W Collins			08/23/2005	Removed TRUNC. and Replaced with DELETE FROM
			
Notes:		
				
*******************************************************************/
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

set nocount on



/*Delete the old records first */

DELETE
FROM	Persons45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


DELETE
FROM	PersonCoverage45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END
	

DELETE
FROM	Dependents45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END
	
DELETE
FROM	DependentCoverage45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END

DELETE
FROM	BeneficiaryCoveragePercents45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END
	
DELETE
FROM	PendingPersCoverage45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END
	
DELETE
FROM	PersonDependentCobraCoverage45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END
	
DELETE
FROM	DependentsAdditionalInfo45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END
	
DELETE
FROM	PersonCOBCoverage45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END
	

DELETE
FROM	PersonInfoValue45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END
	
DELETE
FROM	PersonOrgDateValue45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END
	
DELETE
FROM	PersonOrgValue45


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END
	
DELETE FROM	PersonSalaryIllustration45

IF @@ERROR != 0 
	BEGIN
		SET @intError = 13

		GOTO ERRORHANDLER
	END
	
DELETE FROM	PersonSalaryValue45

IF @@ERROR != 0 
	BEGIN
		SET @intError = 14

		GOTO ERRORHANDLER
	END


IF @intPersons = 1
	BEGIN
		INSERT	INTO Persons45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[EmployersID],
				[EmployersLocationID],
				[MapperID],
				[eeSalutationID],
				[FirstName],
				[MiddleName],
				[LastName],
				[NameSuffix],
				[eeGenderID],
				[SSN],
				[TaxID],
				[DateOfBirth],
				[BirthState],
				[eeMaritalStatusID],
				[Title],
				[Department],
				[Address],
				[Address2],
				[City],
				[State],
				[Zip],
				[County],
				[Country],
				[HomePhone],
				[WorkPhone],
				[CellularPhone],
				[Fax],
				[Email],
				[OccupationCode],
				[OverrideEligibilityFlag],				[OverrideZip],
				[OverrideState],
				[HandiCapStatus],
				[eeClassID],
				[PreviouseeClassID],
				[eePersonStatusID],
				[PayCycleID],
				[HoursWorkedPerWeek],
				[PayCheckFreq],
				[HireDate],
				[LocationChangeDate],
				[AddressChangeDate],
				[AdjustedHireDate],
				[TerminationDate],
				[LastTerminationDate],
				[RetirementDate],
				[LeaveofAbsenceDate],
				[LeaveofAbsenceReturnDate],
				[LTDDate],
				[LTDReturnDate],
				[DeathDate],
				[ClassDate],
				[UserName],
				[LogonID],
				[EmployerKey],
				[LeaveOfAbsenceReason],
				[TerminationReason],
				[MedicareABeginDate],
				[MedicareAEndDate],
				[MedicareBBegindate],
				[MedicareBEndDate],
				[MedicareNumber],
				[MedicareReason],
				[HCEFlag],
				[SSNFlag],
				[IVRPin],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[EmployersLocationID],                                          -- [EmployersLocationID]
						P.[MapperID],                                                     -- [MapperID]
						P.[eeSalutationID],                                               -- [eeSalutationID]
						P.[FirstName],                                                    -- [FirstName]
						P.[MiddleName],                                                   -- [MiddleName]
						P.[LastName],                                                     -- [LastName]
						P.[NameSuffix],                                                   -- [NameSuffix]
						P.[eeGenderID],                                                   -- [eeGenderID]
						P.[SSN],                                                          -- [SSN]
						P.[TaxID],                                                        -- [TaxID]
						P.[DateOfBirth],                                                  -- [DateOfBirth]
						P.[BirthState],                                                   -- [BirthState]
						P.[eeMaritalStatusID],                                            -- [eeMaritalStatusID]
						P.[Title],                                                        -- [Title]
						P.[Department],                                                   -- [Department]
						P.[Address],                                                      -- [Address]
						P.[Address2],                                                     -- [Address2]
						P.[City],                                                         -- [City]
						P.[State],                                                        -- [State]
						P.[Zip],                                                          -- [Zip]
						P.[County],                                                       -- [County]
						P.[Country],                                                      -- [Country]
						P.[HomePhone],                                                    -- [HomePhone]
						P.[WorkPhone],                                                    -- [WorkPhone]
						P.[CellularPhone],                                                -- [CellularPhone]
						P.[Fax],                                                          -- [Fax]
						P.[Email],                                                        -- [Email]
						P.[OccupationCode],                                               -- [OccupationCode]
						P.[OverrideEligibilityFlag],                                      -- [OverrideEligibilityFlag]
						P.[OverrideZip],                                                  -- [OverrideZip]
						P.[OverrideState],                                                -- [OverrideState]
						P.[HandiCapStatus],                                               -- [HandiCapStatus]
						P.[eeClassID],                                                    -- [eeClassID]
						P.[PreviouseeClassID],                                            -- [PreviouseeClassID]
						P.[eePersonStatusID],                                             -- [eePersonStatusID]
						P.[PayCycleID],                                                   -- [PayCycleID]
						P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
						P.[PayCheckFreq],                                                 -- [PayCheckFreq]
						P.[HireDate],                                                     -- [HireDate]
						P.[LocationChangeDate],                                           -- [LocationChangeDate]
						P.[AddressChangeDate],                                            -- [AddressChangeDate]
						P.[AdjustedHireDate],                                             -- [AdjustedHireDate]
						P.[TerminationDate],                                              -- [TerminationDate]
						P.[LastTerminationDate],                                          -- [LastTerminationDate]
						P.[RetirementDate],                                               -- [RetirementDate]
						P.[LeaveofAbsenceDate],                                           -- [LeaveofAbsenceDate]
						P.[LeaveofAbsenceReturnDate],                                     -- [LeaveofAbsenceReturnDate]
						P.[LTDDate],                                                      -- [LTDDate]
						P.[LTDReturnDate],                                                -- [LTDReturnDate]
						P.[DeathDate],                                                    -- [DeathDate]
						P.[ClassDate],                                                    -- [ClassDate]
						P.[UserName],                                                     -- [UserName]
						P.[LogonID],                                                      -- [LogonID]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[LeaveOfAbsenceReason],                                         -- [LeaveOfAbsenceReason]
						P.[TerminationReason],                                            -- [TerminationReason]
						P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
						P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
						P.[MedicareBBegindate],                                           -- [MedicareBBegindate]
						P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
						P.[MedicareNumber],                                               -- [MedicareNumber]
						P.[MedicareReason],                                               -- [MedicareReason]
						P.[HCEFlag],                                                      -- [HCEFlag]
						P.[SSNFlag],                                                      -- [SSNFlag]
						P.[IVRPin],                                                       -- [IVRPin]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PersonsCampus AS P
				WHERE 	P.[mapJobsID] = @intJobsID
				)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 15

		GOTO ERRORHANDLER
	END
	
	
		INSERT	INTO PersonCOBCoverage45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonCOBCoverageID],
				[CampusPersonCOBCoverageID],
				[PersonsID],
				[CampusPersonsID],
				[EmployersID],
				[PHLastName],
				[PHFirstName],
				[PHMiddleName],
				[PHSSN],
				[OICompanyName],
				[OIInsuranceType],
				[OIPlanName],
				[OIPolicyNumber],
				[OIRefQualifierID],
				[OICoverageLevel],
				[OIEffectiveDate],
				[OITerminationDate],
				[OtherEmpProdInsurance],
				[ResponsiblePayerSequence],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[PersonCOBCoverageID],                                          -- [PersonCOBCoverageID]
						P.[CampusPersonCOBCoverageID],                                    -- [CampusPersonCOBCoverageID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[PHLastName],                                                   -- [PHLastName]
						P.[PHFirstName],                                                  -- [PHFirstName]
						P.[PHMiddleName],                                                 -- [PHMiddleName]
						P.[PHSSN],                                                        -- [PHSSN]
						P.[OICompanyName],                                                -- [OICompanyName]
						P.[OIInsuranceType],                                              -- [OIInsuranceType]
						P.[OIPlanName],                                                   -- [OIPlanName]
						P.[OIPolicyNumber],                                               -- [OIPolicyNumber]
						P.[OIRefQualifierID],                                             -- [OIRefQualifierID]
						P.[OICoverageLevel],                                              -- [OICoverageLevel]
						P.[OIEffectiveDate],                                              -- [OIEffectiveDate]
						P.[OITerminationDate],                                            -- [OITerminationDate]
						P.[OtherEmpProdInsurance],                                        -- [OtherEmpProdInsurance]
						P.[ResponsiblePayerSequence],                                     -- [ResponsiblePayerSequence]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                    -- [ChangeFlag]
				FROM 	PersonCOBCoverageCampus AS P
				WHERE	mapJobsID = @intJobsID
				)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 16

		GOTO ERRORHANDLER
	END
				
		INSERT	INTO PersonInfoValue45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[EmployersID],
				[InfoField1],
				[InfoField2],
				[InfoField3],
				[InfoField4],
				[InfoField5],
				[InfoField6],
				[InfoField7],
				[InfoField8],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[InfoField1],                                                   -- [InfoField1]
						P.[InfoField2],                                                   -- [InfoField2]
						P.[InfoField3],                                                   -- [InfoField3]
						P.[InfoField4],                                                   -- [InfoField4]
						P.[InfoField5],                                                   -- [InfoField5]
						P.[InfoField6],                                                   -- [InfoField6]
						P.[InfoField7],                                                   -- [InfoField7]
						P.[InfoField8],                                                   -- [InfoField8]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PersonInfoValueCampus AS P
				WHERE	mapJobsID = @intJobsID
				)
				
IF @@ERROR != 0 
	BEGIN
		SET @intError = 17

		GOTO ERRORHANDLER
	END

		INSERT	INTO PersonOrgDateValue45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[EmployersID],
				[OrgDate1],
				[OrgDate2],
				[OrgDate3],
				[OrgDate4],
				[OrgDate5],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[OrgDate1],                                                     -- [OrgDate1]
						P.[OrgDate2],                                                     -- [OrgDate2]
						P.[OrgDate3],                                                     -- [OrgDate3]
						P.[OrgDate4],                                                     -- [OrgDate4]
						P.[OrgDate5],                                                     -- [OrgDate5]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PersonOrgDateValueCampus AS P
				WHERE	mapJobsID = @intJobsID
				)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 18

		GOTO ERRORHANDLER
	END


		INSERT	INTO PersonOrgValue45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[EmployersID],
				[OrgField1ID],
				[OrgField2ID],
				[OrgField3ID],
				[OrgField4ID],
				[OrgField5ID],
				[OrgField6ID],
				[OrgField7ID],
				[OrgField8ID],
				[OrgField9ID],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[OrgField1ID],                                                  -- [OrgField1ID]
						P.[OrgField2ID],                                                  -- [OrgField2ID]
						P.[OrgField3ID],                                                  -- [OrgField3ID]
						P.[OrgField4ID],                                                  -- [OrgField4ID]
						P.[OrgField5ID],                                                  -- [OrgField5ID]
						P.[OrgField6ID],                                                  -- [OrgField6ID]
						P.[OrgField7ID],                                                  -- [OrgField7ID]
						P.[OrgField8ID],                                                  -- [OrgField8ID]
						P.[OrgField9ID],                                                  -- [OrgField9ID]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PersonOrgValueCampus AS P
				WHERE	mapJobsID = @intJobsID
				)
				
IF @@ERROR != 0 
	BEGIN
		SET @intError = 19

		GOTO ERRORHANDLER
	END
	
		INSERT	INTO PersonSalaryIllustration45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[EmployersID],
				[WithHoldingStateCode],
				[StateMaritalStatusID],
				[GrossAnnualPay],
				[LocalTaxPercent],
				[LocalTaxDollarAmount],
				[FederalExemptions],
				[StateExemptions],
				[OtherDeductions],
				[BenefitBankAmount],
				[FicaMedicareFlag],
				[FederalMaritalStatusID],
				[GrossPayPeriodSalary],
				[StateExceptions],
				[StateExceptions1],
				[StateExceptions2],
				[StateExceptions3],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[WithHoldingStateCode],                                         -- [WithHoldingStateCode]
						P.[StateMaritalStatusID],                                         -- [StateMaritalStatusID]
						P.[GrossAnnualPay],                                               -- [GrossAnnualPay]
						P.[LocalTaxPercent],                                              -- [LocalTaxPercent]
						P.[LocalTaxDollarAmount],                                         -- [LocalTaxDollarAmount]
						P.[FederalExemptions],                                            -- [FederalExemptions]
						P.[StateExemptions],                                              -- [StateExemptions]
						P.[OtherDeductions],                                              -- [OtherDeductions]
						P.[BenefitBankAmount],                                            -- [BenefitBankAmount]
						P.[FicaMedicareFlag],                                             -- [FicaMedicareFlag]
						P.[FederalMaritalStatusID],                                       -- [FederalMaritalStatusID]
						P.[GrossPayPeriodSalary],                                         -- [GrossPayPeriodSalary]
						P.[StateExceptions],                                              -- [StateExceptions]
						P.[StateExceptions1],           -- [StateExceptions1]
						P.[StateExceptions2],                                             -- [StateExceptions2]
						P.[StateExceptions3],                                             -- [StateExceptions3]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PersonSalaryIllustrationCampus AS P
				WHERE	mapJobsID = @intJobsID
				)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 20

		GOTO ERRORHANDLER
	END
	
		INSERT	INTO PersonSalaryValue45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[EmployersID],
				[Salary1Value],
				[Salary2Value],
				[Salary3Value],
				[Salary4Value],
				[Salary5Value],
				[Salary6Value],
				[Salary7Value],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[Salary1Value],                                                 -- [Salary1Value]
						P.[Salary2Value],                                                 -- [Salary2Value]
						P.[Salary3Value],                                                 -- [Salary3Value]
						P.[Salary4Value],                                                 -- [Salary4Value]
						P.[Salary5Value],                                                 -- [Salary5Value]
						P.[Salary6Value],                                                 -- [Salary6Value]
						P.[Salary7Value],                                                 -- [Salary7Value]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PersonSalaryValueCampus AS P
				WHERE	mapJobsID = @intJobsID
				)
	END
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 21

		GOTO ERRORHANDLER
	END
	
IF @intPersonCoverage = 1
	BEGIN
		INSERT	INTO PersonCoverage45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[PersonsID],
				[CampusPersonsID],
				[ProductsID],
				[OptionsID],
				[EmployersID],
				[eeCoverageLevelsID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[ProductStartDate],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
				[CoverageCostChangeDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[GoalAmount],
				[MonthlyCostPre],
				[MonthlyCostPost],
				[MonthlyPremium],
				[Volume],
				[EmployerKey],
				[Rate],
				[TaxFlag],
				[ConfirmationFlag],
				[ConfirmationDateTime],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[PersonsCoverageID],                                            -- [PersonsCoverageID]
						P.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[ProductsID],                                                   -- [ProductsID]
						P.[OptionsID],                                                    -- [OptionsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						P.[CoverageEndDate],                                              -- [CoverageEndDate]
						P.[ProductStartDate],                                             -- [ProductStartDate]
						P.[CarrierStartDate],                                             -- [CarrierStartDate]
						P.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
						P.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
						P.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
						P.[PseudoSSN],                                                    -- [PseudoSSN]
						P.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						P.[eeEventID],                                                    -- [eeEventID]
						P.[EventDate],                                                    -- [EventDate]
						P.[PCPName1],                                                     -- [PCPName1]
						P.[PCPName2],                                                     -- [PCPName2]
						P.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						P.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						P.[GoalAmount],                                                   -- [GoalAmount]
						P.[MonthlyCostPre],                                               -- [MonthlyCostPre]
						P.[MonthlyCostPost],                                              -- [MonthlyCostPost]
						P.[MonthlyPremium],                                               -- [MonthlyPremium]
						P.[Volume],                                                       -- [Volume]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[Rate],                                                         -- [Rate]
						P.[TaxFlag],                                                      -- [TaxFlag]
						P.[ConfirmationFlag],                                             -- [ConfirmationFlag]
						P.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PersonCoverageCampus AS P
				WHERE 	mapJobsID = @intJobsID
				)
	END
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 22

		GOTO ERRORHANDLER
	END
		
IF @intDependents = 1
	BEGIN
		INSERT	INTO Dependents45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[DependentsID],
				[CampusDependentsID],
				[PersonsID],
				[CampusPersonsID],
				[MapperID],
				[DependentOrder],
				[IsBeneficiary],
				[FirstName],
				[MiddleName],
				[LastName],
				[NameSuffix],
				[eeGenderID],
				[SSN],
				[TaxID],
				[DateOfBirth],
				[eeMaritalStatusID],
				[Title],
				[Email],
				[SameAddressAsPerson],
				[Address],
				[Address2],
				[City],
				[State],
				[Zip],
				[County],
				[Country],
				[HomePhone],
				[WorkPhone],
				[SchoolName],
				[MedicareABeginDate],
				[MedicareAEndDate],
				[MedicareBBeginDate],
				[MedicareBEndDate],
				[MedicareNumber],
				[MedicareReason],
				[eeDependentRelationID],
				[eeDependentStatusID],
				[eeSalutationID],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[DependentsID],                                                 -- [DependentsID]
						P.[CampusDependentsID],                                           -- [CampusDependentsID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[MapperID],                                                     -- [MapperID]
						P.[DependentOrder],                                               -- [DependentOrder]
						P.[IsBeneficiary],                                                -- [IsBeneficiary]
						P.[FirstName],                                                    -- [FirstName]
						P.[MiddleName],                                                   -- [MiddleName]
						P.[LastName],                                                     -- [LastName]
						P.[NameSuffix],                                                   -- [NameSuffix]
						P.[eeGenderID],                                                   -- [eeGenderID]
						P.[SSN],                                                          -- [SSN]
						P.[TaxID],                                                        -- [TaxID]
						P.[DateOfBirth],                                                  -- [DateOfBirth]
						P.[eeMaritalStatusID],                                            -- [eeMaritalStatusID]
						P.[Title],                                                        -- [Title]
						P.[Email],                                                        -- [Email]
						P.[SameAddressAsPerson],                                          -- [SameAddressAsPerson]
						P.[Address],                                                      -- [Address]
						P.[Address2],                                                     -- [Address2]
						P.[City],                                                         -- [City]
						P.[State],                                                        -- [State]
						P.[Zip],                                                          -- [Zip]
						P.[County],                                                       -- [County]
						P.[Country],                                                      -- [Country]
						P.[HomePhone],                                                    -- [HomePhone]
						P.[WorkPhone],                                                    -- [WorkPhone]
						DA.[SchoolName],                                                  -- [SchoolName]
						P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
						P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
						P.[MedicareBBeginDate],                                           -- [MedicareBBeginDate]
						P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
						P.[MedicareNumber],                                               -- [MedicareNumber]
						P.[MedicareReason],                                               -- [MedicareReason]
						P.[eeDependentRelationID],                                        -- [eeDependentRelationID]
						P.[eeDependentStatusID],                                          -- [eeDependentStatusID]
						P.[eeSalutationID],                                               -- [eeSalutationID]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	DependentsCampus AS P
						LEFT JOIN DependentsAdditionalInfoCampus AS DA	ON 	DA.[mapJobsID] 		= 	P.[mapJobsID]
																		AND	DA.[EmployersID] 	= 	P.[EmployersID]
																		AND	DA.[DependentsID] 	= 	P.[DependentsID]
				WHERE 	P.[mapJobsID] = @intJobsID
				)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 23

		GOTO ERRORHANDLER
	END
	
		INSERT	INTO DependentsAdditionalInfo45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[DependentsID],
				[CampusDependentsID],
				[BirthState],
				[GrossAnnualPay],
				[HoursWorkedPerWeek],
				[JobTitle],
				[HireDate],
				[EmpName],
				[EmpAddress],
				[EmpAddress1],
				[EmpCity],
				[EmpState],
				[EmpZip],
				[CurrentlyWorking],
				[OccupationCode],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[DependentsID],                                                 -- [DependentsID]
						P.[CampusDependentsID],                                           -- [CampusDependentsID]
						P.[BirthState],                                                   -- [BirthState]
						P.[GrossAnnualPay],                                               -- [GrossAnnualPay]
						P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
						P.[JobTitle],                                                     -- [JobTitle]
						P.[HireDate],                                                     -- [HireDate]
						P.[EmpName],                                                      -- [EmpName]
						P.[EmpAddress],                                                   -- [EmpAddress]
						P.[EmpAddress1],                                                  -- [EmpAddress1]
						P.[EmpCity],                                                      -- [EmpCity]
						P.[EmpState],                                                     -- [EmpState]
						P.[EmpZip],                                                       -- [EmpZip]
						P.[CurrentlyWorking],                                             -- [CurrentlyWorking]
						P.[OccupationCode],                                               -- [OccupationCode]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	DependentsAdditionalInfoCampus AS P
				WHERE 	mapJobsID = @intJobsID
				)

	END
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 24

		GOTO ERRORHANDLER
	END
	
IF @intDependentCoverage = 1
	BEGIN
		INSERT	INTO DependentCoverage45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[DependentCoveragesID],
				[CampusDependentCoveragesID],
				[DependentsID],
				[CampusDependentsID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[ProductStartDate],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[OverageCoverageFlag],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[DependentCoveragesID],                                         -- [DependentCoveragesID]
						P.[CampusDependentCoveragesID],                                   -- [CampusDependentCoveragesID]
						P.[DependentsID],                                                 -- [DependentsID]
						P.[CampusDependentsID],                                           -- [CampusDependentsID]
						P.[PersonsCoverageID],                                            -- [PersonsCoverageID]
						P.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
						P.[ProductStartDate],                                             -- [ProductStartDate]
						P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						P.[CoverageEndDate],                                              -- [CoverageEndDate]
						P.[PseudoSSN],                                                    -- [PseudoSSN]
						P.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						P.[eeEventID],                                                    -- [eeEventID]
						P.[EventDate],                                                    -- [EventDate]
						P.[PCPName1],                                                     -- [PCPName1]
						P.[PCPName2],                                                     -- [PCPName2]
						P.[OverageCoverageFlag],                                          -- [OverageCoverageFlag]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	DependentCoverageCampus AS P
				WHERE 	mapJobsID = @intJobsID
				)


	END
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 25

		GOTO ERRORHANDLER
	END
	
IF @intBeneficiaryCoveragePercents = 1
	BEGIN
		INSERT	INTO BeneficiaryCoveragePercents45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[DependentsID],
				[CampusDependentsID],
				[ProductsID],
				[IsPrimary],
				[Percentage],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[DependentsID],                                                 -- [DependentsID]
						P.[CampusDependentsID],                     -- [CampusDependentsID]
						P.[ProductsID],                                                   -- [ProductsID]
						P.[IsPrimary],                                                    -- [IsPrimary]
						P.[Percentage],                                                   -- [Percentage]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	BeneficiaryCoveragePercentsCampus AS P
				WHERE 	mapJobsID = @intJobsID
				)


	END

IF @@ERROR != 0 
	BEGIN
		SET @intError = 26

		GOTO ERRORHANDLER
	END

IF @intPendingPersonCoverage = 1
	BEGIN
		INSERT	INTO PendingPersCoverage45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PendingPersRecordID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[PersonsID],
				[CampusPersonsID],
				[ProductsID],
				[OptionsID],
				[EmployersID],
				[eeCoverageLevelsID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[ProductStartDate],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
				[CoverageCostChangeDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[GoalAmount],
				[MonthlyCostPre],
				[MonthlyCostPost],
				[MonthlyPremium],
				[Volume],
				[EmployerKey],
				[eeApprovalFlagID],
				[ApprovedBy],
				[ApprovalDate],
				[RejectionReason],
				[ProofDocument],
				[ProofSubmissionDate],
				[ProofRequiredDate],
				[Rate],
				[ProcessFlag],
				[TaxFlag],
				[AppPersonRecordID],
				[ConfirmationFlag],
				[ConfirmationDateTime],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[PendingPersRecordID],                                          -- [PendingPersRecordID]
						P.[PersonsCoverageID],                                            -- [PersonsCoverageID]
						P.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[ProductsID],                                                   -- [ProductsID]
						P.[OptionsID],                                                    -- [OptionsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						P.[CoverageEndDate],                                              -- [CoverageEndDate]
						P.[ProductStartDate],                                             -- [ProductStartDate]
						P.[CarrierStartDate],                                             -- [CarrierStartDate]
						P.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
						P.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
						P.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
						P.[PseudoSSN],                                                    -- [PseudoSSN]
						P.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						P.[eeEventID],                                                    -- [eeEventID]
						P.[EventDate],                                                    -- [EventDate]
						P.[PCPName1],                                                     -- [PCPName1]
						P.[PCPName2],                                                     -- [PCPName2]
						P.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						P.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						P.[GoalAmount],                                                   -- [GoalAmount]
						P.[MonthlyCostPre],                                               -- [MonthlyCostPre]
						P.[MonthlyCostPost],                                              -- [MonthlyCostPost]
						P.[MonthlyPremium],                                               -- [MonthlyPremium]
						P.[Volume],                                                       -- [Volume]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[eeApprovalFlagID],                                             -- [eeApprovalFlagID]
						P.[ApprovedBy],                                                   -- [ApprovedBy]
						P.[ApprovalDate],                                                 -- [ApprovalDate]
						P.[RejectionReason],                                              -- [RejectionReason]
						P.[ProofDocument],                                                -- [ProofDocument]
						P.[ProofSubmissionDate],                                          -- [ProofSubmissionDate]
						P.[ProofRequiredDate],                                            -- [ProofRequiredDate]
						P.[Rate],                                                         -- [Rate]
						P.[ProcessFlag],                                                  -- [ProcessFlag]
						P.[TaxFlag],                                                      -- [TaxFlag]
						P.[AppPersonRecordID],                                            -- [AppPersonRecordID]
						P.[ConfirmationFlag],                                             -- [ConfirmationFlag]
						P.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PendingPersCoverageCampus AS P
				WHERE 	mapJobsID = @intJobsID
				)


	END

IF @@ERROR != 0 
	BEGIN
		SET @intError = 27

		GOTO ERRORHANDLER
	END
	
IF @intPersonDependentCobraCoverage = 1
	BEGIN
		-- Purge the data for the load
		DELETE
		FROM	PersonDependentCobraCoverage45
		WHERE	mapJobsID = @intJobsID


		/************************************************************
				PersonDependentCobraCoverage45
		************************************************************/
		INSERT	INTO PersonDependentCobraCoverage45(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[TableRecordID],
				[PersonsID],
				[CampusPersonsID],
				[DependentsID],
				[CampusDependentsID],
				[EmployersID],
				[ProductsID],
				[OptionsID],
				[eeCoverageLevelsID],
				[CoverageEnddate],
				[eeEventsID],
				[Eventdate],
				[SendStatusFlag],
				[RecordStatusFlag],
				[SendToCobraDate],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[TableRecordID],                                                -- [TableRecordID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[DependentsID],                                                 -- [DependentsID]
						P.[CampusDependentsID],                                           -- [CampusDependentsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[ProductsID],                                                   -- [ProductsID]
						P.[OptionsID],                                                    -- [OptionsID]
						P.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						P.[CoverageEnddate],                                              -- [CoverageEnddate]
						P.[eeEventsID],                                                   -- [eeEventsID]
						P.[Eventdate],                                                    -- [Eventdate]
						P.[SendStatusFlag],                                               -- [SendStatusFlag]
						P.[RecordStatusFlag],                                             -- [RecordStatusFlag]
						P.[SendToCobraDate],                                              -- [SendToCobraDate]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PersonDependentCobraCoverageCampus AS P
				WHERE 	mapJobsID = @intJobsID
				)
	END

IF @@ERROR != 0 
	BEGIN
		SET @intError = 28

		GOTO ERRORHANDLER
	END

RETURN
	
ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was an error deleting data from the Persons45 Table.'
			WHEN 2 THEN 'Error There was an error deleting data from the PersonCoverage45 Table.'
			WHEN 3 THEN 'Error There was an error deleting data from the Dependents45 Table.'
			WHEN 4 THEN 'Error There was an error deleting data from the DependentCoverage45 Table.'
			WHEN 5 THEN 'Error There was an error deleting data from the BeneficiaryCoveragePercents45 Table.'
			WHEN 6 THEN 'Error There was an error deleting data from the PendingPersCoverage45 Table.'
			WHEN 7 THEN 'Error There was an error deleting data from the PersonDependentCobraCoverage45 Table.'
			WHEN 8 THEN 'Error There was an error deleting data from the DependentsAdditionalInfo45 Table.'
			WHEN 9 THEN 'Error There was an error deleting data from the PersonCOBCoverage45 Table.'
			WHEN 10 THEN 'Error There was an error deleting data from the PersonInfoValue45 Table.'
			WHEN 11 THEN 'Error There was an error deleting data from the PersonOrgDateValue45 Table.'
			WHEN 12 THEN 'Error There was an error deleting data from the PersonOrgValue45 Table.'
			WHEN 13 THEN 'Error There was an error deleting data from the PersonSalaryIllustration45 Table.'
			WHEN 14 THEN 'Error There was an error inserting data into the PersonSalaryValue45 Table.'
			WHEN 15 THEN 'Error There was an error inserting data into the Persons45 Table.'
			WHEN 16 THEN 'Error There was an error inserting data into the PersonCOBCoverage45 Table.'
			WHEN 17 THEN 'Error There was an error inserting data into the PersonInfoValue45 Table.'
			WHEN 18 THEN 'Error There was an error inserting data into the PersonOrgDateValue45 Table.'
			WHEN 19 THEN 'Error There was an error inserting data into the PersonOrgValue45 Table.'
			WHEN 20 THEN 'Error There was an error inserting data into the PersonSalaryIllustration45 Table.'
			WHEN 21 THEN 'Error There was an error inserting data into the PersonSalaryValue45 Table.'
			WHEN 22 THEN 'Error There was an error inserting data into the PersonCoverage45 Table.'
			WHEN 23 THEN 'Error There was an error inserting data into the Dependents45 Table.'
			WHEN 24 THEN 'Error There was an error inserting data into the DependentsAdditionalInfo45 Table.'
			WHEN 25 THEN 'Error There was an error inserting data into the DependentCoverage45 Table.'
			WHEN 26 THEN 'Error There was an error inserting data into the BeneficiaryCoveragePercents45 Table.'
			WHEN 27 THEN 'Error There was an error inserting data into the PendingPersCoverage45 Table.'
			WHEN 28 THEN 'Error There was an error inserting data into the PersonDependentCobraCoverage45 Table.'
			WHEN 99 THEN 'Error There was an error truncating the data in the xxx45 tables.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
