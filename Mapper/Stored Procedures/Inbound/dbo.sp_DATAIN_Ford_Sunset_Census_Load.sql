/******** File 			-	sp_DATAIN_Ford_Sunset_Census_Load.sql		******** 
 ******** Created By   	- 	Hung Bui									******** 
 ******** Date 			- 	04/03/2002	 								********/

/*******************************************************************************
Document History

Date		Author			Description

04/03/2002	Hung Bui		Created			As of today it is identical as DonDavis
04/24/2002	Hung Bui		Modified		Use PCP1Other field instead of PCP1ID field
*******************************************************************************/

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAIN_Ford_Sunset_Census_Load]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAIN_Ford_Sunset_Census_Load]
GO

CREATE PROCEDURE dbo.sp_DATAIN_Ford_Sunset_Census_Load (@intEmployersID 	as int,
														@intJobsID 			as int,
														@intLogLoadID		as int)

WITH ENCRYPTION

AS

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = 57
	SET @intJobsID = 214		
*/

SET NOCOUNT ON

--Purge data from BAFFIn tables to prepare for the load
TRUNCATE TABLE BAFFInEmployees
TRUNCATE TABLE BAFFInEmployeeCoverage
TRUNCATE TABLE BAFFInDependents
TRUNCATE TABLE BAFFInDependentCoverage
TRUNCATE TABLE BAFFInBeneficiaryPercentage
TRUNCATE TABLE BAFFInPendingEmployeeCoverage


/************************************************************
--Insert new Employee Data for BAFFInEmployees
************************************************************/
INSERT INTO BAFFInEmployees(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[EmployersLocationName],
	[SalutationID],
	[FirstName],
	[MiddleName],
	[LastName],
	[GenderID],
	[SSN],
	[DateOfBirth],
	[MaritalStatusID],
	[Title],
	[Address],
	[Address2],
	[City],
	[State],
	[Zip],
	[ZipExt],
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
	[LeaveofAbsenceDate],
	[DeathDate],
	[ClassDate],
	[EmployerKey],
	[OrgField1ID],
	[OrgField2ID],
	[OrgField3ID],
	[OrgField4ID],
	[OrgField5ID],
	[OrgField6ID],
	[OrgField7ID],
	[OrgField8ID],
	[OrgField9ID],
	[Salary1Value],
	[Salary2Value],
	[Salary3Value],
	[OrgDate1],
	[OrgDate2],
	[OrgDate3],
	[OrgDate4],
	[OrgDate5],
	[COBRAFlag],
	[ErrorFlag]
	)
	(SELECT @intEmployersID,
			@intJobsID,
			@intLogLoadID,
			'EE' AS [RecordType],
			LEFT([DEPARTMENT], 9) AS [EmployersLocationName],
			0 AS [SalutationID],									-- Set to unknown
			[EMPLOYEE_FIRST_NAME] AS [FirstName],
			[EMPLOYEE_INITIAL] AS [MiddleName],
			[EMPLOYEE_LAST_NAME] AS [LastName],
			[EMPLOYEE_GENDER] AS [GenderID],						-- Set up conversion values
			[EMPLOYEE_SSN] AS [SSN],
			[EMPLOYEE_DOB] AS [DateOfBirth],
			[MARITAL_STATUS] AS [MaritalStatusID],				-- Set up conversion values
			[EMPLOYEE_OCCUPATION] AS [Title],
			[STREET_1] AS [Address],
			[STREET_2] AS [Address2],
			[CITY] AS [City],
			[STATE] AS [State],
			[Zip] = CASE LEN(LTRIM(RTRIM([ZIP])))
				WHEN 0 THEN Null
				ELSE LEFT([ZIP], 5)
			END,
			[ZipExt] = CASE LEN(LTRIM(RTRIM([ZIP])))
				WHEN 5 THEN Null
				ELSE RIGHT([ZIP], 4)
			END,
			[PHONE] AS [HomePhone],
			Null AS [WorkPhone],
			Null AS [CellularPhone],
			Null AS [Fax],
			Null AS [Email],
			LEFT([CLASS_DESCRIPTION], 3) AS [ClassID],
			[STATUS] AS [PersonStatusID],							
			[PAY_FREQUENCY] AS [PayCycleID],						-- Set up conversion values
			[HIRE_DATE] AS [HireDate],
			[HIRE_DATE] AS [AdjustedHireDate],
			Null AS [TerminationDate],
			Null AS [RetirementDate],
			Null AS [LeaveofAbsenceDate],
			Null AS [DeathDate],
			[HIRE_DATE] AS [ClassDate],
			Null AS [EmployerKey],
			'N' AS [OrgField1ID],
			Null AS [OrgField2ID],
			Null AS [OrgField3ID],
			Null AS [OrgField4ID],
			Null AS [OrgField5ID],
			Null AS [OrgField6ID],
			Null AS [OrgField7ID],
			Null AS [OrgField8ID],
			Null AS [OrgField9ID],
			[GROSS_PAY] AS [Salary1Value],
			Null AS [Salary2Value],
			Null AS [Salary3Value],
			Null AS [OrgDate1],
			Null AS [OrgDate2],
			Null AS [OrgDate3],
			Null AS [OrgDate4],
			Null AS [OrgDate5],
			Null AS [COBRAFlag],
			Null AS [ErrorFlag]
	FROM	[DataInDonDavisFordEmp]
	WHERE	[mapEmployersID] = @intEmployersID
	AND		[mapJobsID] = @intJobsID
	AND		[STATUS] = 'A'											-- Only load active employees
	)


/************************************************************
--Insert new Employee Data for BAFFInEmployeeCoverage
************************************************************/
INSERT INTO [BAFFInEmployeeCoverage] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[SSN],
	[ProductsID],
	[OptionsID],
	[HasCOB],
	[CoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABegin],
	[COBRAEnd],
	[COBRAPaidThru],
	[EventDate],
	[PCPName1],
	[PCPName2],
	[PayPeriodCost],
	[GoalAmount],
	[MonthlyCost],
	[MonthlyPremium],
	[Volume],
	[EmployerKey],
	[ErrorFlag])
	(SELECT 	@intEmployersID,
				@intJobsID,
				@intLogLoadID,
				'EC' AS [RecordType],
				[EMPLOYEE_SSN] AS [SSN],
				[CATEGORY_EMPLOYER_CODE] AS [ProductsID],
				[OptionsID] =
					CASE SEL_STATUS
						WHEN 'D' THEN '99'
						WHEN 'W' THEN '99'
						ELSE
							CASE [CATEGORY_EMPLOYER_CODE]
								WHEN '8' THEN [COVERAGE_EMPLOYER_CODE]
								WHEN '13' THEN [COVERAGE_EMPLOYER_CODE]
							ELSE
								[PRODUCT_EMPLOYER_CODE]
							END
					END,
				0 AS [HasCOB],											-- Set to zero
				[CoverageLevelsID] = 
					CASE [CATEGORY_EMPLOYER_CODE]
						WHEN '8' THEN Null
						WHEN '13' THEN Null
					ELSE
						[COVERAGE_EMPLOYER_CODE]
					END,
				[BENEFIT_EFFECTIVE_DATE] AS [CoverageBeginDate],
				[BENEFIT_EFFECTIVE_DATE] AS [CoverageChangeDate],
				Null AS [CoverageEndDate],
				Null AS [COBRABegin],
				Null AS [COBRAEnd],
				Null AS [COBRAPaidThru],
				Null AS [EventDate],
				-- HTB CODECHANGE 04/24/2002
				[PROVIDER_1_OTHER] AS [PCPName1],
				[PROVIDER_2_ID] AS [PCPName2],
				[PAY_PERIOD_PREMIUM] AS [PayPeriodCost],				-- Roll up for Whole Life else will be calculate after load via a script
				Null AS [GoalAmount],
				[MonthlyCost] = 
					CASE [CATEGORY_EMPLOYER_CODE]
						WHEN '27' THEN CAST(CAST([PAY_PERIOD_PREMIUM] AS Money) * CAST([DEDUCTION_FREQUENCY] AS Money) / 12 AS VARCHAR)
						ELSE Null
					END,												-- If Category Employer Code = 27 (Whole Life) then 
																		-- Pay Period Premium * Deduction Frequency / 12
																		-- Else
																		-- Will be calculated using a script after the load
				[MonthlyPremium] =
					CASE [CATEGORY_EMPLOYER_CODE]
						WHEN '27' THEN CAST(CAST([PAY_PERIOD_PREMIUM] AS Money) * CAST([DEDUCTION_FREQUENCY] AS Money) / 12 AS VARCHAR)
						ELSE Null
					END,												-- Will be calculated using a script after the load
				Null AS [Volume],
				Null AS [EmployerKey],
				Null AS [ErrorFlag]
		FROM	[DataInDonDavisFordCovg]
		WHERE	mapEmployersID = @intEmployersID
		AND		mapJobsID = @intJobsID
		AND		[DEPENDENT_KEY] = '0'
	)
	
-- Employer Category Code = 30 (Critical Illness - Spouse) with a dependent key
/*
INSERT INTO [BAFFInEmployeeCoverage] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[SSN],
	[ProductsID],
	[OptionsID],
	[HasCOB],
	[CoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABegin],
	[COBRAEnd],
	[COBRAPaidThru],
	[EventDate],
	[PCPName1],
	[PCPName2],
	[PayPeriodCost],
	[GoalAmount],
	[MonthlyCost],
	[MonthlyPremium],
	[Volume],
	[EmployerKey],
	[ErrorFlag])
	(SELECT 	@intEmployersID,
				@intJobsID,
				@intLogLoadID,
				'EC' AS [RecordType],
				[EMPLOYEE_SSN] AS [SSN],
				[CATEGORY_EMPLOYER_CODE] AS [ProductsID],
				[OptionsID] =
					CASE SEL_STATUS
						WHEN 'D' THEN '99'
						WHEN 'W' THEN '99'
						ELSE
							CASE [CATEGORY_EMPLOYER_CODE]
								WHEN '8' THEN [COVERAGE_EMPLOYER_CODE]
								WHEN '13' THEN [COVERAGE_EMPLOYER_CODE]
							ELSE
								[PRODUCT_EMPLOYER_CODE]
							END
					END,
				0 AS [HasCOB],											-- Set to zero
				[CoverageLevelsID] = 
					CASE [CATEGORY_EMPLOYER_CODE]
						WHEN '8' THEN Null
						WHEN '13' THEN Null
					ELSE
						[COVERAGE_EMPLOYER_CODE]
					END,
				[BENEFIT_EFFECTIVE_DATE] AS [CoverageBeginDate],
				[BENEFIT_EFFECTIVE_DATE] AS [CoverageChangeDate],
				Null AS [CoverageEndDate],
				Null AS [COBRABegin],
				Null AS [COBRAEnd],
				Null AS [COBRAPaidThru],
				Null AS [EventDate],
				[PROVIDER_1_OTHER] AS [PCPName1],
				[PROVIDER_2_ID] AS [PCPName2],
				[PAY_PERIOD_PREMIUM] AS [PayPeriodCost],				-- Roll up for Whole Life else will be calculate after load via a script
				Null AS [GoalAmount],
				[MonthlyCost] = 
					CASE [CATEGORY_EMPLOYER_CODE]
						WHEN '27' THEN CAST(CAST([PAY_PERIOD_PREMIUM] AS Money) * CAST([DEDUCTION_FREQUENCY] AS Money) / 12 AS VARCHAR)
						ELSE Null
					END,												-- If Category Employer Code = 27 (Whole Life) then 
																		-- Pay Period Premium * Deduction Frequency / 12
																		-- Else
																		-- Will be calculated using a script after the load
				[MonthlyPremium] =
					CASE [CATEGORY_EMPLOYER_CODE]
						WHEN '27' THEN CAST(CAST([PAY_PERIOD_PREMIUM] AS Money) * CAST([DEDUCTION_FREQUENCY] AS Money) / 12 AS VARCHAR)
						ELSE Null
					END,												-- Will be calculated using a script after the load
				Null AS [Volume],
				Null AS [EmployerKey],
				Null AS [ErrorFlag]
		FROM	[DataInDonDavisFordCovg]
		WHERE	[mapEmployersID] = @intEmployersID
		AND		[mapJobsID] = @intJobsID
		AND		[CATEGORY_EMPLOYER_CODE] = '30'
		AND		[DEPENDENT_KEY] != '0'
	)
*/


/************************************************************
--Insert new Employee Data for BAFFInPendingEmployeeCoverage
************************************************************/
-- There is none for Don Davis


/************************************************************
--Insert new Employee Data for BAFFInDependents
************************************************************/
INSERT INTO [BAFFInDependents] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[EmployeeSSN],
	[DependentsID],
	[DependentOrder],
	[IsBeneficiary],
	[FirstName],
	[MiddleName],
	[LastName],
	[Gender],
	[SSN],
	[DateOfBirth],
	[MaritalStatusID],
	[Title],
	[Email],
	[SameAddressAsPerson],
	[Address],
	[Address2],
	[City],
	[State],
	[Zip],
	[ZipExt],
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
	[ErrorFlag] )
	(SELECT 	@intEmployersID,
				@intJobsID,
				@intLogLoadID,
				'DE' AS [RecordType],
				[EMPLOYEE_SSN] AS [EmployeeSSN],
				[DEPENDENT_KEY] AS [DependentsID],
				Null AS [DependentOrder],
				'2' AS [IsBeneficiary],									-- Set to 2 (dependent only)
				[DEPENDENT_FIRST_NAME] AS [FirstName],
				[DEPENDENT_INITIAL] AS [MiddleName],
				[DEPENDENT_LAST_NAME] AS [LastName],
				[DEPENDENT_GENDER] AS [Gender],							-- Set up conversion values
				[DEPENDENT_SSN] AS [SSN],
				[DEPENDENT_DOB] AS [DateOfBirth],
				Null AS [MaritalStatusID],
				[DEPENDENT_OCCUPATION] AS [Title],
				Null AS [Email],
				'1' AS [SameAddressAsPerson],							-- Set to 1
				Null AS [Address],
				Null AS [Address2],
				Null AS [City],
				Null AS [State],
				Null AS [Zip],
				Null AS [ZipExt],
				Null AS [HomePhone],
				Null AS [WorkPhone],
				[DEPENDENT_RELATIONSHIP] AS [DependentRelationID],		-- Set up conversion values
				[HANDICAPPED] AS [DependentStatusID],					-- Set up conversion values
				[DEPENDENT_KEY] AS [EmployerKey],
				Null AS [COBRAFlag],
				Null AS [County],
				Null AS [Country],
				Null AS [MedicareABeginDate],
				Null AS [MedicareAEndDate],
				Null AS [MedicareBBeginDate],
				Null AS [MedicareBEndDate],
				Null AS [MedicareNumber],
				Null AS [MedicareReason],
				[SCHOOL] AS [SchoolName],
				Null AS [ErrorFlag]
		FROM	[DataInDonDavisFordDep]
		WHERE	mapEmployersID = @intEmployersID
		AND		mapJobsID = @intJobsID)

-- Data from the Beneficiaries table, (P)rimary beneficiaries
INSERT INTO [BAFFInDependents] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[EmployeeSSN],
	[DependentsID],
	[DependentOrder],
	[IsBeneficiary],
	[FirstName],
	[MiddleName],
	[LastName],
	[Gender],
	[SSN],
	[DateOfBirth],
	[MaritalStatusID],
	[Title],
	[Email],
	[SameAddressAsPerson],
	[Address],
	[Address2],
	[City],
	[State],
	[Zip],
	[ZipExt],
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
	[ErrorFlag] )
	(SELECT 	@intEmployersID,
				@intJobsID,
				@intLogLoadID,
				'DE' AS [RecordType],
				[EMPLOYEE_SSN] AS [EmployeeSSN],
				[DependentsID] = [RecordID],
				Null AS [DependentOrder],
				'1' AS [IsBeneficiary],									-- Set to 1 (beneficiary only)
				[BENEFICIARY_FIRST_NAME] AS [FirstName],
				[BENEFICIARY_INITIAL] AS [MiddleName],
				[BENEFICIARY_LAST_NAME] AS [LastName],
				Null AS [Gender],							
				Null AS [SSN],
				Null AS [DateOfBirth],
				Null AS [MaritalStatusID],
				Null AS [Title],
				Null AS [Email],
				'0' AS [SameAddressAsPerson],							-- Set to 0
				Null AS [Address],
				Null AS [Address2],
				Null AS [City],
				Null AS [State],
				Null AS [Zip],
				Null AS [ZipExt],
				Null AS [HomePhone],
				Null AS [WorkPhone],
				[BENEFICIARY_RELATION] AS [DependentRelationID],		-- Set up conversion values
				Null AS [DependentStatusID],							-- Set up conversion values
				[EmployerKey] = 
					CASE [DEPENDENT_KEY]
						WHEN '0' THEN [BENEFICIARY_KEY]
						ELSE [DEPENDENT_KEY]
					END,
				Null AS [COBRAFlag],
				Null AS [County],
				Null AS [Country],
				Null AS [MedicareABeginDate],
				Null AS [MedicareAEndDate],
				Null AS [MedicareBBeginDate],
				Null AS [MedicareBEndDate],
				Null AS [MedicareNumber],
				Null AS [MedicareReason],
				Null AS [SchoolName],
				Null AS [ErrorFlag]
	FROM		[DataInDonDavisFordBen]
	WHERE		[mapEmployersID] = @intEmployersID
	AND			[mapJobsID] = @intJobsID
	AND			[BENEFICIARY_TYPE] = 'P'
	AND			CAST([DISTRIBUTION_PERCENTAGE] AS Money) != 0
	AND			[CATEGORY_KEY] NOT IN ('1000000408', '1000000409', '1000000410', '1000000411')
	)

-- Data from the Beneficiaries table, (C)ontigency beneficiaries
INSERT INTO [BAFFInDependents] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[EmployeeSSN],
	[DependentsID],
	[DependentOrder],
	[IsBeneficiary],
	[FirstName],
	[MiddleName],
	[LastName],
	[Gender],
	[SSN],
	[DateOfBirth],
	[MaritalStatusID],
	[Title],
	[Email],
	[SameAddressAsPerson],
	[Address],
	[Address2],
	[City],
	[State],
	[Zip],
	[ZipExt],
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
	[ErrorFlag] )
	(SELECT 	@intEmployersID,
				@intJobsID,
				@intLogLoadID,
				'DE' AS [RecordType],
				[EMPLOYEE_SSN] AS [EmployeeSSN],
				[DependentsID] = [RecordID],
				Null AS [DependentOrder],
				'1' AS [IsBeneficiary],									-- Set to 1 (beneficiary only)
				[BENEFICIARY_FIRST_NAME] AS [FirstName],
				[BENEFICIARY_INITIAL] AS [MiddleName],
				[BENEFICIARY_LAST_NAME] AS [LastName],
				Null AS [Gender],							
				Null AS [SSN],
				Null AS [DateOfBirth],
				Null AS [MaritalStatusID],
				Null AS [Title],
				Null AS [Email],
				'0' AS [SameAddressAsPerson],							-- Set to 0
				Null AS [Address],
				Null AS [Address2],
				Null AS [City],
				Null AS [State],
				Null AS [Zip],
				Null AS [ZipExt],
				Null AS [HomePhone],
				Null AS [WorkPhone],
				[BENEFICIARY_RELATION] AS [DependentRelationID],		-- Set up conversion values
				Null AS [DependentStatusID],							-- Set up conversion values
				[EmployerKey] = 
					CASE [DEPENDENT_KEY]
						WHEN '0' THEN [BENEFICIARY_KEY]
						ELSE [DEPENDENT_KEY]
					END,
				Null AS [COBRAFlag],
				Null AS [County],
				Null AS [Country],
				Null AS [MedicareABeginDate],
				Null AS [MedicareAEndDate],
				Null AS [MedicareBBeginDate],
				Null AS [MedicareBEndDate],
				Null AS [MedicareNumber],
				Null AS [MedicareReason],
				Null AS [SchoolName],
				Null AS [ErrorFlag]
	FROM		[DataInDonDavisFordBen]
	WHERE		[mapEmployersID] = @intEmployersID
	AND			[mapJobsID] = @intJobsID
	AND			[BENEFICIARY_TYPE] = 'C'
	AND			CAST([DISTRIBUTION_PERCENTAGE] AS Money) != 0
	AND			[CATEGORY_KEY] NOT IN ('1000000408', '1000000409', '1000000410', '1000000411')
	)


/************************************************************
--Insert new Employee Data for BAFFInDependentCoverage
************************************************************/
INSERT INTO [BAFFInDependentCoverage] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[ProductsID],
	[OptionsID],
	[DependentsID],
	[HasCOB],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABegin],
	[COBRAEnd],
	[COBRAPaidThru],
	[PCPName1],
	[PCPName2],
	[EmployerKey],
	[ErrorFlag] )
	(SELECT 	@intEmployersID,
				@intJobsID,
				@intLogLoadID,
				'DC' AS [RecordType],
				[CATEGORY_EMPLOYER_CODE] AS [ProductsID],
				[PRODUCT_EMPLOYER_CODE] AS [OptionsID],					-- Set up conversion values
				[DEPENDENT_KEY] AS [DependentsID],
				0 AS [HasCOB],											-- Set to zero
				[BENEFIT_EFFECTIVE_DATE] AS [CoverageBeginDate],
				[BENEFIT_EFFECTIVE_DATE] AS [CoverageChangeDate],
				Null AS [CoverageEndDate],
				Null AS [COBRABegin],
				Null AS [COBRAEnd],
				Null AS [COBRAPaidThru],
				[PROVIDER_1_OTHER] AS [PCPName1],
				[PROVIDER_2_ID] AS [PCPName2],
				[DEPENDENT_KEY] AS [EmployerKey],
				Null AS [ErrorFlag]

	FROM	[DataInDonDavisFordCovg]
	WHERE	[mapEmployersID] = @intEmployersID
	AND		[mapJobsID] = @intJobsID
	AND		[DEPENDENT_KEY] != '0'
	AND		[CATEGORY_EMPLOYER_CODE] NOT IN ('27', '30')
	)
	

/************************************************************
--Insert new Employee Data for BAFFInBeneficiaryPercentage
************************************************************/
INSERT INTO [BAFFInBeneficiaryPercentage] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[DependentsID],
	[ProductsID],
	[OptionsID],
	[PrimaryFlag],
	[Percentage],
	[ErrorFlag] )
	(SELECT 	@intEmployersID,
				@intJobsID,
				@intLogLoadID,
				'BP' AS [RecordType],
				[DependentsID] = 
					CASE Ben.[DEPENDENT_KEY]
						WHEN '0' THEN Ben.[RecordID]
						ELSE Ben.[DEPENDENT_KEY]
					END,
				Covg.[CATEGORY_EMPLOYER_CODE] AS [ProductsID],
				[OptionsID] = 
					CASE Covg.[SEL_STATUS]
						WHEN 'D' THEN '99'
						WHEN 'W' THEN '99'
						ELSE CASE Covg.[CATEGORY_EMPLOYER_CODE]
								WHEN '8' THEN Covg.[COVERAGE_EMPLOYER_CODE]
								WHEN '13' THEN Covg.[COVERAGE_EMPLOYER_CODE]
								ELSE Covg.[PRODUCT_EMPLOYER_CODE]
							END
					END,
				[PrimaryFlag] = 
					CASE [BENEFICIARY_TYPE]
						WHEN 'P' THEN 0
						WHEN 'C' THEN 1
						ELSE 'X'
					END,
				CAST((CAST(Ben.[DISTRIBUTION_PERCENTAGE] AS Money) * 100) AS VARCHAR) AS [Percentage],
				Null AS [ErrorFlag]

	FROM	[DataInDonDavisFordBen] AS Ben
				INNER JOIN [DataInDonDavisFordCovg] AS Covg ON Covg.[EMPLOYEE_SSN] = Ben.[EMPLOYEE_SSN]
					AND Covg.[DEPENDENT_KEY] = Ben.[DEPENDENT_KEY]
					AND Covg.[CATEGORY_KEY] = Ben.[CATEGORY_KEY]
	WHERE	Ben.[mapEmployersID] = @intEmployersID
	AND		Ben.[mapJobsID] = @intJobsID
	AND		Ben.[CATEGORY_KEY] NOT IN ('1000000408', '1000000409', '1000000410', '1000000411')
	)


GO