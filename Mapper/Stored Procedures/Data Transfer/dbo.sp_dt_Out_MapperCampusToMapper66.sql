CREATE PROCEDURE stage.sp_dt_Out_MapperCampusToMapper66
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

History:	Hung Bui					03/20/2003	5.0

			Hung Bui					04/01/2003	Added PersonsLevelCoverage table
			
			Thuy Bui					10/22/2003	Added DependentCoverageProductOption50 table
			
			Thuy Bui					06/07/2005	6.6
													We should not define the columns instead of using "*"
													
			Richard W Collins			08/23/2005	Removed TRUNC. and Replaced with DELETE FROM
			
			Thuy Bui					10/31/2005	Added NextYearSalaries50
			
			Richard W Collins			03/10/2008	TD #2895 (BAEDI) and ITG #75942
													Added BAFF 6.6+ changes and implemented Persons66, Dependents66 tables.
													
			Richard W Collins			10/02/2008 	TD #3127 (BAEDI) and ITG #91060
													Added BAFF 6.6++ changes
			
Notes:		
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intErrNo				int

DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)


-- Purge the data for the load
DELETE FROM Persons66

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 1
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM PersonCOBCoverage50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 3
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM PersonInfoValue50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 5
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM PersonOrgDateValue50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 7
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM PersonOrgValue50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 9
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM PersonSalaryIllustration50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 11
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM PersonSalaryValue50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 13
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM PersonAdditionalInfo50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 15
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM PersonCoverage66

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 17
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM PersonsLevelCoverage50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 19
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM Dependents66

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 21
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM DependentsAdditionalInfo50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 23
		GOTO ERRHANDLER
	END


DELETE FROM DependentCoverage66

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 25
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM DependentCOBCoverage50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 27
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM DependentCoverageProductOption50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 29
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM BeneficiaryCoveragePercents50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 31
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM PendingPersCoverage66

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 33
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM PersonDependentCobraCoverage66

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 35
		GOTO ERRHANDLER
	END


-- Purge the data for the load
DELETE FROM NextYearSalaries50

IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo  = 38
		GOTO ERRHANDLER
	END


IF @intPersons = 1
	BEGIN
		/************************************************************
				Persons50
		************************************************************/
		INSERT	INTO Persons66
				(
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
				[OverrideEligibilityFlag],
				[OverrideZip],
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
				[ChangeFlag],
				[EmployeeID]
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
						P.[ChangeFlag],                                                   -- [ChangeFlag]
						--TD #3127 
						P.[EmployeeID]													  -- [EmployeeID]
				FROM 	PersonsCampus AS P 
				WHERE 	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 2
				GOTO ERRHANDLER
			END


		/************************************************************
				PersonCOBCoverage50
		************************************************************/
		INSERT	INTO PersonCOBCoverage50
				(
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
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PersonCOBCoverageCampus AS P 
				WHERE	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 4
				GOTO ERRHANDLER
			END


		/************************************************************
				PersonInfoValue50
		************************************************************/
		INSERT	INTO PersonInfoValue50
				(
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
				SELECT @intErrNo  = 6
				GOTO ERRHANDLER
			END


		/************************************************************
				PersonOrgDateValue50
		************************************************************/
		INSERT	INTO PersonOrgDateValue50
			(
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
				SELECT @intErrNo  = 8
				GOTO ERRHANDLER
			END


		/************************************************************
				PersonOrgValue50
		************************************************************/
		INSERT	INTO PersonOrgValue50
				(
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
				SELECT @intErrNo  = 10
				GOTO ERRHANDLER
			END


		/************************************************************
				PersonSalaryIllustration50
		************************************************************/
		INSERT	INTO PersonSalaryIllustration50
				(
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
						P.[StateExceptions1],                                             -- [StateExceptions1]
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
				SELECT @intErrNo  = 12
				GOTO ERRHANDLER
			END


		/************************************************************
				PersonSalaryValue50
		************************************************************/
		INSERT	INTO PersonSalaryValue50
				(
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


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 14
				GOTO ERRHANDLER
			END


		/************************************************************
				PersonAdditionalInfo50
		************************************************************/
		INSERT	INTO PersonAdditionalInfo50
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[EmployersID],
				[EthnicCode],
				[CitizenshipStatus],
				[HealthRelatedCode],
				[Height],
				[Weight],
				[SameMailingAddressFlag],
				[MailingAddress],
				[MailingAddress1],
				[MailingCity],
				[MailingState],
				[MailingZip],
				[MailingCounty],
				[MailingCountry],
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
						P.[EthnicCode],                                                   -- [EthnicCode]
						P.[CitizenshipStatus],                                            -- [CitizenshipStatus]
						P.[HealthRelatedCode],                                            -- [HealthRelatedCode]
						P.[Height],                                                       -- [Height]
						P.[Weight],                                                       -- [Weight]
						P.[SameMailingAddressFlag],                                       -- [SameMailingAddressFlag]
						P.[MailingAddress],                                               -- [MailingAddress]
						P.[MailingAddress1],                                              -- [MailingAddress1]
						P.[MailingCity],                                                  -- [MailingCity]
						P.[MailingState],                                                 -- [MailingState]
						P.[MailingZip],                                                   -- [MailingZip]
						P.[MailingCounty],                                                -- [MailingCounty]
						P.[MailingCountry],                                               -- [MailingCountry]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PersonAdditionalInfoCampus AS P 
				WHERE	mapJobsID = @intJobsID
				)
				
				
		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 16
				GOTO ERRHANDLER
			END


		/************************************************************
				NextYearSalaries50
		************************************************************/
		INSERT	INTO NextYearSalaries50
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[PayCycleID],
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
						P.[PayCycleID],                                                   -- [PayCycleID]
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
				FROM 	NextYearSalariesCampus AS P 
				WHERE	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 37
				GOTO ERRHANDLER
			END
	END


IF @intPersonCoverage = 1
	BEGIN
		/************************************************************
				PersonCoverage66 
		************************************************************/
		INSERT	INTO PersonCoverage66
				(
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
				[TerminationAssignmentDate],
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
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[GoalAmount],
				[MonthlyCostPre],
				[MonthlyCostPost],
				[MonthlyPremium],
				[Volume],
				[EmployerKey],
				[Rate],
				[RatePer],
				[TaxFlag],
				[BillingCode],
				[ReasonID],
				[ReasonText],
				[PriorCoverageMonth],
				[ConfirmationFlag],
				[ConfirmationDateTime],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag],
				[Credits],
				[OriginalVolume],
				[VolumeAge],
				[PaidThroughDate]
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
						P.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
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
						P.[EstPCP1Patient],                                               -- [EstPCP1Patient]
						P.[EstPCP2Patient],                                               -- [EstPCP2Patient]
						P.[AssignmentDate],                                               -- [AssignmentDate]
						P.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						P.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						P.[GoalAmount],                                                   -- [GoalAmount]
						P.[MonthlyCostPre],                                               -- [MonthlyCostPre]
						P.[MonthlyCostPost],                                              -- [MonthlyCostPost]
						P.[MonthlyPremium],                                               -- [MonthlyPremium]
						P.[Volume],                                                       -- [Volume]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[Rate],                                                         -- [Rate]
						P.[RatePer],                    -- [RatePer]
						P.[TaxFlag],                                                      -- [TaxFlag]
						P.[BillingCode],                                                  -- [BillingCode]
						P.[ReasonID],                                                     -- [ReasonID]
						P.[ReasonText],                                                   -- [ReasonText]
						P.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
						P.[ConfirmationFlag],                                             -- [ConfirmationFlag]
						P.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag],                                                   -- [ChangeFlag]
						P.[Credits],                                                      -- [Credits]
						P.[OriginalVolume],                                               -- [OriginalVolume]
						P.[VolumeAge],                                                    -- [VolumeAge]
						P.[PaidThroughDate]                                              -- [PaidThroughDate]
				FROM 	PersonCoverageCampus AS P 
				WHERE 	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 18
				GOTO ERRHANDLER
			END


		/************************************************************
				PersonsLevelCoverage50
		************************************************************/
		INSERT	INTO PersonsLevelCoverage50
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[PersonsID],
				[CampusPersonsID],
				[OptionsLevelsID],
				[LevelFlag],
				[LevelAmount],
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
						P.[PersonsCoverageID],                                            -- [PersonsCoverageID]
						P.[CampusPersonsCoverageID],                                      -- [CampusPersonsCoverageID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[PersonsID],                                                    -- [PersonsID]
						P.[CampusPersonsID],                                              -- [CampusPersonsID]
						P.[OptionsLevelsID],                                              -- [OptionsLevelsID]
						P.[LevelFlag],                                                    -- [LevelFlag]
						P.[LevelAmount],                                                  -- [LevelAmount]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PersonsLevelCoverageCampus AS P 
				WHERE 	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 20
				GOTO ERRHANDLER
			END
	END
	

IF @intDependents = 1
	BEGIN
		/************************************************************
				Dependents66
		************************************************************/
		INSERT	INTO Dependents66
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[DependentsID],
				[CampusDependentsID],
				[PersonsID],
				[CampusPersonsID],
				[EmployersID],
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
				[HideUnhideFlag],
				[HomePhone],
				[WorkPhone],
				[DeathDate],
				[MedicareABeginDate],
				[MedicareAEndDate],
				[MedicareBBeginDate],
				[MedicareBEndDate],
				[MedicareNumber],
				[MedicareReason],
				[eeDependentRelationID],
				[eeDependentstatusID],
				[eeSalutationID],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag],
				[VerificationFlag],
				[VerificationChangeDate],
				[ExternalKey]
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
						P.[EmployersID],                                                  -- [EmployersID]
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
						P.[HideUnhideFlag],                                               -- [HideUnhideFlag]
						P.[HomePhone],                                                    -- [HomePhone]
						P.[WorkPhone],                                                    -- [WorkPhone]
						P.[DeathDate],                                                    -- [DeathDate]
						P.[MedicareABeginDate],                                           -- [MedicareABeginDate]
						P.[MedicareAEndDate],                                             -- [MedicareAEndDate]
						P.[MedicareBBeginDate],                                           -- [MedicareBBeginDate]
						P.[MedicareBEndDate],                                             -- [MedicareBEndDate]
						P.[MedicareNumber],                                               -- [MedicareNumber]
						P.[MedicareReason],                                               -- [MedicareReason]
						P.[eeDependentRelationID],                                        -- [eeDependentRelationID]
						P.[eeDependentstatusID],                                          -- [eeDependentstatusID]
						P.[eeSalutationID],                                               -- [eeSalutationID]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag],                                                   -- [ChangeFlag]
						P.[VerificationFlag],											  -- [VerificationFlag]
						P.[VerificationChangeDate],										  -- [VerificationChangeDate]
						-- TD #3127
						P.[ExternalKey]													  -- [ExternalKey]
				FROM 	DependentsCampus AS P 
				WHERE 	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 22
				GOTO ERRHANDLER
			END


		/************************************************************
				DependentsAdditionalInfo50 
		************************************************************/
		INSERT	INTO DependentsAdditionalInfo50
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[DependentsID],
				[CampusDependentsID],
				[EmployersID],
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
				[EmpPhone],
				[EmpFTID],
				[CurrentlyWorking],
				[OccupationCode],
				[NamePrefix],
				[HealthRelatedCode],
				[Height],
				[Weight],
				[SameMailingAddressFlag],
				[MailAddress],
				[MailAddress1],
				[MailCity],
				[MailState],
				[MailZip],
				[MailCounty],
				[MailCountry],
				[SchoolName],
				[SchoolAddress],
				[SchoolAddress1],
				[SchoolCity],
				[SchoolState],
				[SchoolZip],
				[SchoolPhone],
				[CustodialFlag],
				[ResponsiblePersonCode],
				[CustodialFirstName],
				[CustodialLastName],
				[CustodialAddress],
				[CustodialAddress1],
				[CustodialCity],
				[CustodialState],
				[CustodialZip],
				[CustodialPhone],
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
						P.[EmployersID],                                                  -- [EmployersID]
						P.[BirthState],                                                   -- [BirthState]
						P.[GrossAnnualPay],                                               -- [GrossAnnualPay]
						P.[HoursWorkedPerWeek],                                           -- [HoursWorkedPerWeek]
						P.[JobTitle],                                                     -- [JobTitle]
						P.[HireDate],                                                     -- [HireDate]
						P.[EmpName],                                                      -- [EmpName]
						P.[EmpAddress],                                           -- [EmpAddress]
						P.[EmpAddress1],                                                  -- [EmpAddress1]
						P.[EmpCity],                                                      -- [EmpCity]
						P.[EmpState],                                                     -- [EmpState]
						P.[EmpZip],                                                       -- [EmpZip]
						P.[EmpPhone],                                                     -- [EmpPhone]
						P.[EmpFTID],                                                      -- [EmpFTID]
						P.[CurrentlyWorking],                                             -- [CurrentlyWorking]
						P.[OccupationCode],                                               -- [OccupationCode]
						P.[NamePrefix],                                                   -- [NamePrefix]
						P.[HealthRelatedCode],                                            -- [HealthRelatedCode]
						P.[Height],                                                       -- [Height]
						P.[Weight],                                                       -- [Weight]
						P.[SameMailingAddressFlag],                                       -- [SameMailingAddressFlag]
						P.[MailAddress],                                                  -- [MailAddress]
						P.[MailAddress1],                                                 -- [MailAddress1]
						P.[MailCity],                                                     -- [MailCity]
						P.[MailState],                                                    -- [MailState]
						P.[MailZip],                                                      -- [MailZip]
						P.[MailCounty],                                                   -- [MailCounty]
						P.[MailCountry],                                                  -- [MailCountry]
						P.[SchoolName],                                                   -- [SchoolName]
						P.[SchoolAddress],                                                -- [SchoolAddress]
						P.[SchoolAddress1],                                               -- [SchoolAddress1]
						P.[SchoolCity],                                                   -- [SchoolCity]
						P.[SchoolState],                                                  -- [SchoolState]
						P.[SchoolZip],                                                    -- [SchoolZip]
						P.[SchoolPhone],                                                  -- [SchoolPhone]
						P.[CustodialFlag],                                                -- [CustodialFlag]
						P.[ResponsiblePersonCode],                                        -- [ResponsiblePersonCode]
						P.[CustodialFirstName],                                           -- [CustodialFirstName]
						P.[CustodialLastName],                                            -- [CustodialLastName]
						P.[CustodialAddress],                                             -- [CustodialAddress]
						P.[CustodialAddress1],                                            -- [CustodialAddress1]
						P.[CustodialCity],                                                -- [CustodialCity]
						P.[CustodialState],                                               -- [CustodialState]
						P.[CustodialZip],                                                 -- [CustodialZip]
						P.[CustodialPhone],                                               -- [CustodialPhone]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	DependentsAdditionalInfoCampus AS P 
				WHERE 	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 24
				GOTO ERRHANDLER
			END
	END
	

IF @intDependentCoverage = 1
	BEGIN
		/************************************************************
				DependentCoverage66 
		************************************************************/
		INSERT	INTO DependentCoverage66
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[DependentCoveragesID],
				[CampusDependentCoveragesID],
				[DependentsID],
				[CampusDependentsID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
				[EmployersID],
				[ProductStartDate],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[TerminationAssignmentDate],
				[PseudoSSN],
				[eeElectionTypeID],
				[eeEventID],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[OverageCoverageFlag],
				[PriorCoverageMonth],
				[ReasonID],
				[ReasonText],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[eeCoverageLevelsID],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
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
						P.[EmployersID],                                                  -- [EmployersID]
						P.[ProductStartDate],                                             -- [ProductStartDate]
						P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
						P.[CoverageEndDate],                                              -- [CoverageEndDate]
						P.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
						P.[PseudoSSN],                                                    -- [PseudoSSN]
						P.[eeElectionTypeID],                                             -- [eeElectionTypeID]
						P.[eeEventID],                                                    -- [eeEventID]
						P.[EventDate],                                                    -- [EventDate]
						P.[PCPName1],                                                     -- [PCPName1]
						P.[PCPName2],                                                     -- [PCPName2]
						P.[EstPCP1Patient],                                               -- [EstPCP1Patient]
						P.[EstPCP2Patient],                                               -- [EstPCP2Patient]
						P.[AssignmentDate],                                               -- [AssignmentDate]
						P.[OverageCoverageFlag],                                          -- [OverageCoverageFlag]
						P.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
						P.[ReasonID],                                                     -- [ReasonID]
						P.[ReasonText],                                                   -- [ReasonText]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						P.[CarrierStartDate],                                             -- [CarrierStartDate]
						P.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
						P.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	DependentCoverageCampus AS P 
				WHERE 	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 26
				GOTO ERRHANDLER
			END


		/************************************************************
				DependentCOBCoverage50
		************************************************************/
		INSERT	INTO DependentCOBCoverage50
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[DependentsID],
				[CampusDependentsID],
				[PersonCOBCoverageID],
				[CampusPersonCOBCoverageID],
				[CoverageBeginDate],
				[CoverageEndDate],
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
						P.[CampusDependentsID],                                           -- [CampusDependentsID]
						P.[PersonCOBCoverageID],                                          -- [PersonCOBCoverageID]
						P.[CampusPersonCOBCoverageID],                                    -- [CampusPersonCOBCoverageID]
						P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						P.[CoverageEndDate],                                              -- [CoverageEndDate]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	DependentCOBCoverageCampus AS P 
				WHERE	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 28
				GOTO ERRHANDLER
			END


		/************************************************************
				DependentCoverageProductOption50 
		************************************************************/
		INSERT	INTO DependentCoverageProductOption50
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[DependentsID],
				[DependentCoveragesID],
				[ProductsID],
				[OptionsID],
				[CoverageEndDate],
				[DepCovDataChangeDate],
				[DataChangeDate],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               -- [mapEmployersID]
						@intJobsID,                                                    -- [mapJobsID]
						P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
						P.[DependentsID],                                                 -- [DependentsID]
						P.[DependentCoveragesID],                                         -- [DependentCoveragesID]
						P.[ProductsID],                                                   -- [ProductsID]
						P.[OptionsID],                                                    -- [OptionsID]
						P.[CoverageEndDate],                                              -- [CoverageEndDate]
						P.[DepCovDataChangeDate],                                         -- [DepCovDataChangeDate]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	DependentCoverageProductOptionCampus AS P 
				WHERE	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 30
				GOTO ERRHANDLER
			END
	END
	

IF @intBeneficiaryCoveragePercents = 1
	BEGIN
		/************************************************************
				BeneficiaryCoveragePercents50
		************************************************************/
		INSERT	INTO BeneficiaryCoveragePercents50
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[DependentsID],
				[CampusDependentsID],
				[ProductsID],
				[EmployersID],
				[IsPrimary],
				[Percentage],
				[AssignmentDate],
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
						P.[CampusDependentsID],                                           -- [CampusDependentsID]
						P.[ProductsID],                                                   -- [ProductsID]
						P.[EmployersID],                                                  -- [EmployersID]
						P.[IsPrimary],                                                    -- [IsPrimary]
						P.[Percentage],                                                   -- [Percentage]
						P.[AssignmentDate],                                               -- [AssignmentDate]
						P.[EmployerKey],                                                  -- [EmployerKey]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	BeneficiaryCoveragePercentsCampus AS P 
				WHERE 	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 32
				GOTO ERRHANDLER
			END
	END


IF @intPendingPersonCoverage = 1
	BEGIN
		/************************************************************
				PendingPersCoverage66
		************************************************************/
		INSERT	INTO PendingPersCoverage66
				(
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
				[TerminationAssignmentDate],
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
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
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
				[RatePer],
				[ProcessFlag],
				[TaxFlag],
				[BillingCode],
				[ReasonID],
				[ReasonText],
				[AppPersonRecordID],
				[PriorCoverageMonth],
				[ConfirmationFlag],
				[ConfirmationDateTime],
				[DataChangeDate],
				[AuditLogonID],
				[OriginalVolume],
				[VolumeAge],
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
						P.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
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
						P.[EstPCP1Patient],                                               -- [EstPCP1Patient]
						P.[EstPCP2Patient],                                               -- [EstPCP2Patient]
						P.[AssignmentDate],                                               -- [AssignmentDate]
						P.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						P.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						P.[GoalAmount],                                                   -- [GoalAmount]
						P.[MonthlyCostPre],                                               -- [MonthlyCostPre]
						P.[MonthlyCostPost],                                              -- [MonthlyCostPost]
						P.[MonthlyPremium],                                               -- [MonthlyPremium]
						P.[Volume],                                                       -- [Volume]
						P.[EmployerKey],                        -- [EmployerKey]
						P.[eeApprovalFlagID],                                             -- [eeApprovalFlagID]
						P.[ApprovedBy],                                                   -- [ApprovedBy]
						P.[ApprovalDate],                                                 -- [ApprovalDate]
						P.[RejectionReason],                                              -- [RejectionReason]
						P.[ProofDocument],                                                -- [ProofDocument]
						P.[ProofSubmissionDate],                                          -- [ProofSubmissionDate]
						P.[ProofRequiredDate],                                            -- [ProofRequiredDate]
						P.[Rate],                                                         -- [Rate]
						P.[RatePer],                                                      -- [RatePer]
						P.[ProcessFlag],                                                  -- [ProcessFlag]
						P.[TaxFlag],                                                      -- [TaxFlag]
						P.[BillingCode],                                                  -- [BillingCode]
						P.[ReasonID],                                                     -- [ReasonID]
						P.[ReasonText],                                                   -- [ReasonText]
						P.[AppPersonRecordID],                                            -- [AppPersonRecordID]
						P.[PriorCoverageMonth],                                           -- [PriorCoverageMonth]
						P.[ConfirmationFlag],                                             -- [ConfirmationFlag]
						P.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
						P.[DataChangeDate],                                               -- [DataChangeDate]
						P.[AuditLogonID],                                                 -- [AuditLogonID]
						P.[OriginalVolume],                                               -- [OriginalVolume]
						P.[VolumeAge],                                                    -- [VolumeAge]
						P.[ChangeFlag]                                                   -- [ChangeFlag]
				FROM 	PendingPersCoverageCampus AS P 
				WHERE 	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 34
				GOTO ERRHANDLER
			END
	END


IF @intPersonDependentCobraCoverage = 1
	BEGIN
		/************************************************************
				PersonDependentCobraCoverage66
		************************************************************/
		INSERT	INTO PersonDependentCobraCoverage66
				(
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
				[ChangeFlag],
				[eeIRSEventID]
				)
				(
				SELECT 	DISTINCT
						@intEmployersID,                                               	-- [mapEmployersID]
						@intJobsID,                                                    	-- [mapJobsID]
						P.[mapFileLoadLogID],                                          	-- [mapFileLoadLogID]
						P.[TableRecordID],                                             	-- [TableRecordID]
						P.[PersonsID],                                                 	-- [PersonsID]
						P.[CampusPersonsID],                                           	-- [CampusPersonsID]
						P.[DependentsID],                                              	-- [DependentsID]
						P.[CampusDependentsID],                                        	-- [CampusDependentsID]
						P.[EmployersID],                                               	-- [EmployersID]
						P.[ProductsID],                                                	-- [ProductsID]
						P.[OptionsID],                                                 	-- [OptionsID]
						P.[eeCoverageLevelsID],                                        	-- [eeCoverageLevelsID]
						P.[CoverageEnddate],                                           	-- [CoverageEnddate]
						P.[eeEventsID],                                                	-- [eeEventsID]
						P.[Eventdate],                                                 	-- [Eventdate]
						P.[SendStatusFlag],                                            	-- [SendStatusFlag]
						P.[RecordStatusFlag],                                          	-- [RecordStatusFlag]
						P.[SendToCobraDate],                                           	-- [SendToCobraDate]
						P.[DataChangeDate],                                            	-- [DataChangeDate]
						P.[AuditLogonID],                                              	-- [AuditLogonID]
						P.[ChangeFlag],                                                	-- [ChangeFlag]
						P.[eeIRSEventID]												-- [eeIRSEventID]
				FROM 	PersonDependentCobraCoverageCampus AS P 
				WHERE 	mapJobsID = @intJobsID
				)


		IF @@ERROR != 0 
			BEGIN
				SELECT @intErrNo  = 36
				GOTO ERRHANDLER
			END
	END


RETURN


ERRHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intErrNo
			WHEN 1 THEN 	'Error There was a Problem Truncating Persons50 Table'
			WHEN 2 THEN 	'Error There was a Problem Inserting data into Persons50 Table'
			WHEN 3 THEN 	'Error There was a Problem Truncating PersonCOBCoverage50 Table'
			WHEN 4 THEN 	'Error There was a Problem Inserting data into PersonCOBCoverage50 Table'
			WHEN 5 THEN 	'Error There was a Problem Truncating PersonInfoValue50 Table'
			WHEN 6 THEN 	'Error There was a Problem Inserting data into PersonInfoValue50 Table'
			WHEN 7 THEN 	'Error There was a Problem Truncating PersonOrgDateValue50 Table'
			WHEN 8 THEN 	'Error There was a Problem Inserting data into PersonOrgDateValue50 Table'
			WHEN 9 THEN 	'Error There was a Problem Truncating PersonOrgValue50 Table'
			WHEN 10 THEN 	'Error There was a Problem Inserting data into PersonOrgValue50 Table'
			WHEN 11 THEN 	'Error There was a Problem Truncating PersonSalaryIllustration50 Table'
			WHEN 12 THEN 	'Error There was a Problem Inserting data into PersonSalaryIllustration50 Table'
			WHEN 13 THEN 	'Error There was a Problem Truncating PersonSalaryValue50 Table'
			WHEN 14 THEN 	'Error There was a Problem Inserting data into PersonSalaryValue50 Table'
			WHEN 15 THEN 	'Error There was a Problem Truncating PersonAdditionalInfo50 Table'
			WHEN 16 THEN 	'Error There was a Problem Inserting data into PersonAdditionalInfo50 Table'
			WHEN 17 THEN 	'Error There was a Problem Truncating PersonCoverage66 Table'
			WHEN 18 THEN 	'Error There was a Problem Inserting data into PersonCoverage66 Table'
			WHEN 19 THEN 	'Error There was a Problem Truncating PersonsLevelCoverage50 Table'
			WHEN 20 THEN 	'Error There was a Problem Inserting data into PersonsLevelCoverage50 Table'
			WHEN 21 THEN 	'Error There was a Problem Truncating Dependents50 Table'
			WHEN 22 THEN 	'Error There was a Problem Inserting data into Dependents50 Table'
			WHEN 23 THEN 	'Error There was a Problem Truncating DependentsAdditionalInfo50 Table'
			WHEN 24 THEN 	'Error There was a Problem Inserting data into DependentsAdditionalInfo50 Table'
			WHEN 25 THEN 	'Error There was a Problem Truncating DependentCoverage66 Table'
			WHEN 26 THEN 	'Error There was a Problem Inserting data into DependentCoverage66 Table'
			WHEN 27 THEN 	'Error There was a Problem Truncating DependentCOBCoverage50 Table'
			WHEN 28 THEN 	'Error There was a Problem Inserting data into DependentCOBCoverage50 Table'
			WHEN 29 THEN 	'Error There was a Problem Truncating DependentCoverageProductOption50 Table'
			WHEN 30 THEN 	'Error There was a Problem Inserting data into DependentCoverageProductOption50 Table'
			WHEN 31 THEN 	'Error There was a Problem Truncating BeneficiaryCoveragePercents50 Table'
			WHEN 32 THEN 	'Error There was a Problem Inserting data into BeneficiaryCoveragePercents50 Table'
			WHEN 33 THEN 	'Error There was a Problem Truncating PendingPersCoverage66 Table'
			WHEN 34 THEN 	'Error There was a Problem Inserting data into PendingPersCoverage66 Table'
			WHEN 35 THEN 	'Error There was a Problem Truncating PersonDependentCobraCoverage66 Table'
			WHEN 36 THEN 	'Error There was a Problem Inserting data into PersonDependentCobraCoverage66 Table'
			WHEN 37 THEN 	'Error There was a Problem Inserting data into NextYearSalaries50 Table'
			WHEN 38 THEN 	'Error There was a Problem Deleting data into NextYearSalaries50 Table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
