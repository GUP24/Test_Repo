CREATE PROCEDURE stage.sp_br_Restore_Archived_Error_Data
	(
		@intJobsID	as int
	)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		Created		02/24/2006

History:	

Notes:		

Sample:

exec 	sp_br_Restore_Archived_Error_Data 839
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)


/*
	DECLARE @intJobsID 	int
	
	SET @intJobsID 		= 839
*/

/************************************************************
		Restore data from Archive tables
************************************************************/
--	Purge the data for the load
DELETE
FROM	DataOutBAFFEmployees
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Data into  -- DataOutBAFFEmployees --
************************************************************/
INSERT	INTO DataOutBAFFEmployees
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[LocationName],
		[SalutationID],
		[FirstName],
		[MiddleName],
		[LastName],
		[Gender],
		[SSN],
		[DateOfBirth],
		[MaritalStatusID],
		[JobTitle],
		[Address],
		[Address2],
		[City],
		[State],
		[ZipCode],
		[ZipCodeExtension],
		[HomePhone],
		[WorkPhone],
		[CellularPhone],
		[Fax],
		[Email],
		[ClassID],
		[PersonStatusID],
		[PayCycleID],
		[HireDate],
		[AdjustedHireDate],
		[TerminationDate],
		[RetirementDate],
		[LOADate],
		[DeathDate],
		[ClassDate],
		[EmployerKey],
		[OrgField1],
		[OrgField2],
		[OrgField3],
		[OrgField4],
		[OrgField5],
		[OrgField6],
		[OrgField7],
		[OrgField8],
		[OrgField9],
		[Salary1Value],
		[Salary2Value],
		[Salary3Value],
		[OrgDate1],
		[OrgDate2],
		[OrgDate3],
		[OrgDate4],
		[OrgDate5],
		[COBRAFlag],
		[County],
		[Country],
		[HCEFlag],
		[TerminationReason],
		[HandicapStatus],
		[AddressChangeDate],
		[LOAReason],
		[LOAReturnDate],
		[MedicareABeginDate],
		[MedicareAEndDate],
		[MedicareBBeginDate],
		[MedicareBEndDate],
		[MedicareNumber],
		[MedicareReason],
		[InfoField1],
		[InfoField2],
		[InfoField3],
		[InfoField4],
		[InfoField5],
		[InfoField6],
		[InfoField7],
		[InfoField8],
		[IVRPin],
		[LocationChangeDate],
		[LTDDate],
		[LTDReturnDate],
		[OverrideEligibilityFlag],
		[OverrideZip],
		[OverrideState],
		[DataChangeDate],
		[InitialUserName],
		[InitialPassword],
		[NameSuffix],
		[BirthState],
		[Department],
		[OccupationCode],
		[HoursWorkedPerWeek],
		[PayCheckFreq],
		[Salary4Value],
		[Salary5Value],
		[Salary6Value],
		[Salary7Value],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				--[RecordID],
				[PersonsID],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[RecordType],
				[LocationName],
				[SalutationID],
				[FirstName],
				[MiddleName],
				[LastName],
				[Gender],
				[SSN],
				[DateOfBirth],
				[MaritalStatusID],
				[JobTitle],
				[Address],
				[Address2],
				[City],
				[State],
				[ZipCode],
				[ZipCodeExtension],
				[HomePhone],
				[WorkPhone],
				[CellularPhone],
				[Fax],
				[Email],
				[ClassID],
				[PersonStatusID],
				[PayCycleID],
				[HireDate],
				[AdjustedHireDate],
				[TerminationDate],
				[RetirementDate],
				[LOADate],
				[DeathDate],
				[ClassDate],
				[EmployerKey],
				[OrgField1],
				[OrgField2],
				[OrgField3],
				[OrgField4],
				[OrgField5],
				[OrgField6],
				[OrgField7],
				[OrgField8],
				[OrgField9],
				[Salary1Value],
				[Salary2Value],
				[Salary3Value],
				[OrgDate1],
				[OrgDate2],
				[OrgDate3],
				[OrgDate4],
				[OrgDate5],
				[COBRAFlag],
				[County],
				[Country],
				[HCEFlag],
				[TerminationReason],
				[HandicapStatus],
				[AddressChangeDate],
				[LOAReason],
				[LOAReturnDate],
				[MedicareABeginDate],
				[MedicareAEndDate],
				[MedicareBBeginDate],
				[MedicareBEndDate],
				[MedicareNumber],
				[MedicareReason],
				[InfoField1],
				[InfoField2],
				[InfoField3],
				[InfoField4],
				[InfoField5],
				[InfoField6],
				[InfoField7],
				[InfoField8],
				[IVRPin],
				[LocationChangeDate],
				[LTDDate],
				[LTDReturnDate],
				[OverrideEligibilityFlag],
				[OverrideZip],
				[OverrideState],
				[DataChangeDate],
				[InitialUserName],
				[InitialPassword],
				[NameSuffix],
				[BirthState],
				[Department],
				[OccupationCode],
				[HoursWorkedPerWeek],
				[PayCheckFreq],
				[Salary4Value],
				[Salary5Value],
				[Salary6Value],
				[Salary7Value],
				[ErrorFlag],
				[ActionFlag]
		FROM 	ArchiveDataOutBAFFEmployees AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutBAFFEmployeeCoverage
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Data into  -- DataOutBAFFEmployeeCoverage --
************************************************************/
INSERT	INTO DataOutBAFFEmployeeCoverage
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[ProductsID],
		[OptionsID],
		[HasCOB],
		[CoverageLevelsID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[COBRABeginDate],
		[COBRAEndDate],
		[COBRAPaidThruDate],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[PayPeriodCost],
		[GoalAmount],
		[MonthlyCost],
		[MonthlyPremium],
		[Volume],
		[EmployerKey],
		[ElectionTypeName],
		[EventName],
		[CoverageCobraFlag],
		[DataChangeDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[PayPeriodCostPosttax],
		[MonthlyCostPosttax],
		[TaxFlag],
		[ConfirmationFlag],
		[ConfirmationDateTime],
		[PseudoSSN],
		[EmployeeGUID],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[BillingCode],
		[PriorMonthCoverage],
		[OptionComponent1],
		[OptionComponent2],
		[OptionComponent3],
		[OptionComponent4],
		[OptionComponent5],
		[OptionComponent6],
		[OptionComponent7],
		[OptionComponent8],
		[OptionComponent9],
		[TerminationAssignmentDate],
		[OriginalVolume],
		[VolumeAge],
		[Credits],
		[PaidThroughDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				--[RecordID],
				[PersonsID],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[RecordType],
				[SSN],
				[ProductsID],
				[OptionsID],
				[HasCOB],
				[CoverageLevelsID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
				[COBRABeginDate],
				[COBRAEndDate],
				[COBRAPaidThruDate],
				[EventDate],
				[PCPName1],
				[PCPName2],
				[PayPeriodCost],
				[GoalAmount],
				[MonthlyCost],
				[MonthlyPremium],
				[Volume],
				[EmployerKey],
				[ElectionTypeName],
				[EventName],
				[CoverageCobraFlag],
				[DataChangeDate],
				[ProductStartDate],
				[CarrierStartDate],
				[CarrierTerminationDate],
				[ProdOptCovTerminationDate],
				[CoverageCostChangeDate],
				[PayPeriodCostPosttax],
				[MonthlyCostPosttax],
				[TaxFlag],
				[ConfirmationFlag],
				[ConfirmationDateTime],
				[PseudoSSN],
				[EmployeeGUID],
				[EstPCP1Patient],
				[EstPCP2Patient],
				[AssignmentDate],
				[BillingCode],
				[PriorMonthCoverage],
				[OptionComponent1],
				[OptionComponent2],
				[OptionComponent3],
				[OptionComponent4],
				[OptionComponent5],
				[OptionComponent6],
				[OptionComponent7],
				[OptionComponent8],
				[OptionComponent9],
				[TerminationAssignmentDate],
				[OriginalVolume],
				[VolumeAge],
				[Credits],
				[PaidThroughDate],
				[ErrorFlag],
				[ActionFlag]
		FROM 	ArchiveDataOutBAFFEmployeeCoverage AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


--Purge the data for the load
DELETE
FROM	DataOutBAFFEmployeePendingCoverage
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert Data into DataOutBAFFEmployeePendingCoverage
************************************************************/
INSERT	INTO DataOutBAFFEmployeePendingCoverage
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[ProductsID],
		[OptionsID],
		[HasCOB],
		[CoverageLevelsID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[COBRABeginDate],
		[COBRAEndDate],
		[COBRAPaidThruDate],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[PayPeriodCost],
		[GoalAmount],
		[MonthlyCost],
		[MonthlyPremium],
		[Volume],
		[EmployerKey],
		[ElectionTypeName],
		[EventName],
		[CoverageCobraFlag],
		[DataChangeDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[PayPeriodCostPosttax],
		[MonthlyCostPosttax],
		[TaxFlag],
		[ConfirmationFlag],
		[ConfirmationDateTime],
		[PseudoSSN],
		[EmployeeGUID],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[BillingCode],
		[PriorMonthCoverage],
		[OptionComponent1],
		[OptionComponent2],
		[OptionComponent3],
		[OptionComponent4],
		[OptionComponent5],
		[OptionComponent6],
		[OptionComponent7],
		[OptionComponent8],
		[OptionComponent9],
		[TerminationAssignmentDate],
		[OriginalVolume],
		[VolumeAge],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				P.[mapEmployersID],
				P.[mapJobsID],
				P.[mapFileLoadLogID],
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[RecordType],                                                   -- [RecordType]
				P.[SSN],                                                          -- [SSN]
				P.[ProductsID],                                                   -- [ProductsID]
				P.[OptionsID],                                                    -- [OptionsID]
				P.[HasCOB],                                                       -- [HasCOB]
				P.[CoverageLevelsID],                                             -- [CoverageLevelsID]
				P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
				P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				P.[CoverageEndDate],                                              -- [CoverageEndDate]
				P.[COBRABeginDate],                                               -- [COBRABeginDate]
				P.[COBRAEndDate],        -- [COBRAEndDate]
				P.[COBRAPaidThruDate],                                            -- [COBRAPaidThruDate]
				P.[EventDate],                                                    -- [EventDate]
				P.[PCPName1],                                                     -- [PCPName1]
				P.[PCPName2],                                                     -- [PCPName2]
				P.[PayPeriodCost],                                                -- [PayPeriodCost]
				P.[GoalAmount],                                                   -- [GoalAmount]
				P.[MonthlyCost],                                                  -- [MonthlyCost]
				P.[MonthlyPremium],                                               -- [MonthlyPremium]
				P.[Volume],                                                       -- [Volume]
				P.[EmployerKey],                                                  -- [EmployerKey]
				P.[ElectionTypeName],                                             -- [ElectionTypeName]
				P.[EventName],                                                    -- [EventName]
				P.[CoverageCobraFlag],                                            -- [CoverageCobraFlag]
				P.[DataChangeDate],                                               -- [DataChangeDate]
				P.[ProductStartDate],                                             -- [ProductStartDate]
				P.[CarrierStartDate],                                             -- [CarrierStartDate]
				P.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
				P.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
				P.[CoverageCostChangeDate],                                       -- [CoverageCostChangeDate]
				P.[PayPeriodCostPosttax],                                         -- [PayPeriodCostPosttax]
				P.[MonthlyCostPosttax],                                           -- [MonthlyCostPosttax]
				P.[TaxFlag],                                                      -- [TaxFlag]
				P.[ConfirmationFlag],                                             -- [ConfirmationFlag]
				P.[ConfirmationDateTime],                                         -- [ConfirmationDateTime]
				P.[PseudoSSN],                                                    -- [PseudoSSN]
				P.[EmployeeGUID],                                                 -- [EmployeeGUID]
				P.[EstPCP1Patient],                                               -- [EstPCP1Patient]
				P.[EstPCP2Patient],                                               -- [EstPCP2Patient]
				P.[AssignmentDate],                                               -- [AssignmentDate]
				P.[BillingCode],                                                  -- [BillingCode]
				P.[PriorMonthCoverage],                                           -- [PriorMonthCoverage]
				P.[OptionComponent1],                                             -- [OptionComponent1]
				P.[OptionComponent2],                                             -- [OptionComponent2]
				P.[OptionComponent3],                                             -- [OptionComponent3]
				P.[OptionComponent4],                                             -- [OptionComponent4]
				P.[OptionComponent5],                                             -- [OptionComponent5]
				P.[OptionComponent6],                                             -- [OptionComponent6]
				P.[OptionComponent7],                                             -- [OptionComponent7]
				P.[OptionComponent8],                                             -- [OptionComponent8]
				P.[OptionComponent9],                                             -- [OptionComponent9]
				P.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
				P.[OriginalVolume],                                               -- [OriginalVolume]
				P.[VolumeAge],                                                    -- [VolumeAge]
				NULL,                                   -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	ArchiveDataOutBAFFEmployeePendingCoverage AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutBAFFDependents
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Data into  -- DataOutBAFFDependents --
************************************************************/
INSERT	INTO DataOutBAFFDependents
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[EmployeeSSN],
		[DependentsID],
		[DependentOrder],
		[IsBeneficiary],
		[FirstName],
		[MiddleName],
		[LastName],
		[Gender],
		[DependentSSN],
		[DateOfBirth],
		[MaritalStatusID],
		[JobTitle],
		[Email],
		[SameAddressAsEmployee],
		[Address],
		[Address2],
		[City],
		[State],
		[ZipCode],
		[ZipCodeExtension],
		[HomePhone],
		[WorkPhone],
		[DependentRelationID],
		[DependentStatusID],
		[EmployerKey],
		[COBRAFlag],
		[County],
		[Country],
		[MedicareABeginDate],
		[MedicareAEndDate],
		[MedicareBBeginDate],
		[MedicareBEndDate],
		[MedicareNumber],
		[MedicareReason],
		[SchoolName],
		[DataChangeDate],
		[NameSuffix],
		[SalutationID],
		[EmployeeGUID],
		[DependentGUID],
		[DeathDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				--[RecordID],
				[PersonsID],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[RecordType],
				[EmployeeSSN],
				[DependentsID],
				[DependentOrder],
				[IsBeneficiary],
				[FirstName],
				[MiddleName],
				[LastName],
				[Gender],
				[DependentSSN],
				[DateOfBirth],
				[MaritalStatusID],
				[JobTitle],
				[Email],
				[SameAddressAsEmployee],
				[Address],
				[Address2],
				[City],
				[State],
				[ZipCode],
				[ZipCodeExtension],
				[HomePhone],
				[WorkPhone],
				[DependentRelationID],
				[DependentStatusID],
				[EmployerKey],
				[COBRAFlag],
				[County],
				[Country],
				[MedicareABeginDate],
				[MedicareAEndDate],
				[MedicareBBeginDate],
				[MedicareBEndDate],
				[MedicareNumber],
				[MedicareReason],
				[SchoolName],
				[DataChangeDate],
				[NameSuffix],
				[SalutationID],
				[EmployeeGUID],
				[DependentGUID],
				[DeathDate],
				[ErrorFlag],
				[ActionFlag]
		FROM 	ArchiveDataOutBAFFDependents AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


--Purge the data for the load
DELETE
FROM	DataOutBAFFDependentCoverage
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert Data into DataOutBAFFDependentCoverage
************************************************************/
INSERT	INTO DataOutBAFFDependentCoverage
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[ProductsID],
		[OptionsID],
		[DependentsID],
		[HasCOB],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[COBRABeginDate],
		[COBRAEndDate],
		[COBRAPaidThruDate],
		[PCPName1],
		[PCPName2],
		[EmployerKey],
		[ElectionTypeName],
		[EventName],
		[EventDate],
		[CoverageCOBRAFlag],
		[OverageFlag],
		[DataChangeDate],
		[PseudoSSN],
		[ProductStartDate],
		[EmployeeGUID],
		[DependentGUID],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[PriorMonthCoverage],
		[TerminationAssignmentDate],
		[eeCoverageLevelsID],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				P.[mapEmployersID],
				P.[mapJobsID],
				P.[mapFileLoadLogID],
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[RecordType],                                                   -- [RecordType]
				P.[ProductsID],                                                   -- [ProductsID]
				P.[OptionsID],                                                    -- [OptionsID]
				P.[DependentsID],                                                 -- [DependentsID]
				P.[HasCOB],                                                       -- [HasCOB]
				P.[CoverageBeginDate],                                            -- [CoverageBeginDate]
				P.[CoverageChangeDate],                                           -- [CoverageChangeDate]
				P.[CoverageEndDate],                                              -- [CoverageEndDate]
				P.[COBRABeginDate],                                               -- [COBRABeginDate]
				P.[COBRAEndDate],                                                 -- [COBRAEndDate]
				P.[COBRAPaidThruDate],                                            -- [COBRAPaidThruDate]
				P.[PCPName1],                                                     -- [PCPName1]
				P.[PCPName2],                                                     -- [PCPName2]
				P.[EmployerKey],                                                  -- [EmployerKey]
				P.[ElectionTypeName],                                             -- [ElectionTypeName]
				P.[EventName],                                                    -- [EventName]
				P.[EventDate],                                                    -- [EventDate]
				P.[CoverageCOBRAFlag],                                            -- [CoverageCOBRAFlag]
				P.[OverageFlag],                                                  -- [OverageFlag]
				P.[DataChangeDate],                                               -- [DataChangeDate]
				P.[PseudoSSN],                                                    -- [PseudoSSN]
				P.[ProductStartDate],                                             -- [ProductStartDate]
				P.[EmployeeGUID],                                                 -- [EmployeeGUID]
				P.[DependentGUID],                                                -- [DependentGUID]
				P.[EstPCP1Patient],                                               -- [EstPCP1Patient]
				P.[EstPCP2Patient],                                               -- [EstPCP2Patient]
				P.[AssignmentDate],                                               -- [AssignmentDate]
				P.[PriorMonthCoverage],                                           -- [PriorMonthCoverage]
				P.[TerminationAssignmentDate],                                    -- [TerminationAssignmentDate]
				P.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
				P.[CarrierStartDate],                                             -- [CarrierStartDate]
				P.[CarrierTerminationDate],                                       -- [CarrierTerminationDate]
				P.[ProdOptCovTerminationDate],                                    -- [ProdOptCovTerminationDate]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	ArchiveDataOutBAFFDependentCoverage AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	DataOutBAFFBeneficiaryCoveragePercents
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Data into  -- DataOutBAFFBeneficiaryCoveragePercents --
************************************************************/
INSERT	INTO DataOutBAFFBeneficiaryCoveragePercents
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[DependentsID],
		[ProductsID],
		[OptionsID],
		[PrimaryFlag],
		[Percentage],
		[DataChangeDate],
		[AssignmentDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				--[RecordID],
				[PersonsID],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[RecordType],
				[DependentsID],
				[ProductsID],
				[OptionsID],
				[PrimaryFlag],
				[Percentage],
				[DataChangeDate],
				[AssignmentDate],
				[ErrorFlag],
				[ActionFlag]
		FROM 	ArchiveDataOutBAFFBeneficiaryCoveragePercents AS P 
		WHERE	P.[mapJobsID] = @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	DROP TABLE #tError


	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Deleting from DataOutBAFFEmployees.'
			WHEN 2 	THEN 'Error There was a Problem Inserting into DataOutBAFFEmployees.'
			WHEN 3 	THEN 'Error There was a Problem Deleting from DataOutBAFFEmployeeCoverage.'
			WHEN 4 	THEN 'Error There was a Problem Inserting into DataOutBAFFEmployeeCoverage.'
			WHEN 5 	THEN 'Error There was a Problem Deleting from DataOutBAFFPendingEmployeeCoverage.'
			WHEN 6 	THEN 'Error There was a Problem Inserting into DataOutBAFFPendingEmployeeCoverage.'
			WHEN 7 	THEN 'Error There was a Problem Deleting from DataOutBAFFDependents.'
			WHEN 8 	THEN 'Error There was a Problem Inserting into DataOutBAFFDependents.'
			WHEN 9 	THEN 'Error There was a Problem Deleting from DataOutBAFFDependentCoverage.'
			WHEN 10	THEN 'Error There was a Problem Inserting into DataOutBAFFDependentCoverage.'
			WHEN 11 THEN 'Error There was a Problem Deleting from DataOutBAFFBeneficiaryCoveragePercents.'
			WHEN 12	THEN 'Error There was a Problem Inserting into DataOutBAFFBeneficiaryCoveragePercents.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
