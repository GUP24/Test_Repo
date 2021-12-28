create procedure stage.sp_Conversion_Euro	(@intEmployersID 	AS int,
											@intJobsID 			AS int,
											@intLogLoadID		AS int)

AS

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			06/04/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				To convert data from BAFF codes to Campus codes
**
** MODIFICATION HISTORY:	06/04/2002		HTB		CREATED
**							06/11/2002		HTB		MODIFIED
**													Added code to work for both in and out bound
**							08/30/2002		HTB		MODIFIED
**													Added code for tax flag in employee coverage table
**							10/10/2002		HTB		MODIFIED
**													Changed code for sp_br_LocationChangeDate to pass
**													in HireDate as a parameter
**							04/16/2003		HTB		MODIFIED
**													Added code for DataInBAFFSalaryIllustration
**							05/09/2003		HTB		MODIFIED
**													Added code for to set CoverageLevelsID to 0 if Null
**							09/18/2003		TNB		MODIFIED
**													Added code for Oxford Zip Code Eligibility Handling
*/

set nocount on

DECLARE	@vcTableName	varchar(50)

DECLARE @dtFileDateTime smalldatetime


-- *********************************
SET @vcTableName = 'BAFFInEmployees'

-- Convert EmployersLocationName
EXEC sp_conversion_LocationName	@intEmployersID, @intJobsID, @vcTableName, 'EmployersLocationName'

-- Convert ClassID
EXEC sp_conversion_ClassID		@intEmployersID, @intJobsID, @vcTableName, 'ClassID'

-- Convert PayCycleID
EXEC sp_conversion_PayCycleID	@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'

-- MaritalStatusID
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'MaritalStatusID', '0'

EXEC sp_br_MaritalStatusID 		@intEmployersID, @intJobsID, @vcTableName, 'MaritalStatusID'

-- Update SalutationID field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'SalutationID', '0'

-- Adjusted Hire Date
EXEC sp_br_AdjustedHireDate		@intEmployersID, @intJobsID, @vcTableName, 'HireDate'

-- Get @dtFileDateTime from mapFileLoadLog table
SELECT	@dtFileDateTime = ISNULL(FileDateTime, GETDATE())
FROM	mapFileLoadLog
WHERE	mapFileLoadLogId = @intLogLoadID

-- ClassDate
EXEC sp_br_ClassDate 			@intEmployersID, @intJobsID, @vcTableName, 'ClassDate', @dtFileDateTime, '[HireDate]'

-- AddressChangeDate
EXEC sp_br_AddressChangeDate 	@intEmployersID, @intJobsID, @vcTableName, 'AddressChangeDate', @dtFileDateTime, '[HireDate]'

-- LocationChangeDate
EXEC sp_br_LocationChangeDate 	@intEmployersID, @intJobsID, @vcTableName, 'LocationChangeDate', 'HireDate'

-- Update HoursWorkedPerWeek field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'HoursWorkedPerWeek', '0'

-- Update PayCheckFreq field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'PayCheckFreq', '0'

-- HoursWorkedPerWeek
EXEC sp_br_HoursWorkedPerWeek	@intEmployersID, @intJobsID, @vcTableName, 'HoursWorkedPerWeek'

-- OrgFields
EXEC sp_conversion_OrgFieldsValues @intEmployersID, @intJobsID, @vcTableName, 1, 9

-- Update OverrideEligibilityFlag field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue 	@intEmployersID, @intJobsID, @vcTableName, 'OverrideEligibilityFlag', '0'


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'BAFFInEmployees', 'ClassDate', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'BAFFInEmployees', 'AddressChangeDate', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'BAFFInEmployees', 'LocationChangeDate', 		101

EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFInEmployees'


-- *********************************
SET @vcTableName = 'DataInBAFFSalaryIllustration'

-- Update StateMaritalStatusID field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'StateMaritalStatusID', '0'

-- Update GrossAnnualPay field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'GrossAnnualPay', '0'

-- Update LocalTaxPercent field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'LocalTaxPercent', '0'

-- Update LocalTaxDollarAmount field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'LocalTaxDollarAmount', '0'

-- Update FederalExemptions field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'FederalExemptions', '0'

-- Update StateExemptions field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'StateExemptions', '0'

-- Update OtherDeductions field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OtherDeductions', '0'

-- Update BenefitBankAmount field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'BenefitBankAmount', '0'

-- Update FICAMedicareFlag field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'FICAMedicareFlag', '0'

-- Update FederalMaritalStatusID field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'FederalMaritalStatusID', '0'

-- Update GrossPayPerPayPeriod field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'GrossPayPerPayPeriod', '0'

-- Update StateExceptions field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'StateExceptions', '0'

-- Update StateExceptions1 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'StateExceptions1', '0'

-- Update StateExceptions2 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'StateExceptions2', '0'

-- Update StateExceptions3 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'StateExceptions3', '0'


-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, @vcTableName


-- *********************************
SET @vcTableName = 'BAFFInEmployeeCoverage'


/************************************************************
		Oxford Zip Code Eligibily Handling
************************************************************/
UPDATE	EC
SET		[OptionsID] = '5',
		[ActionFlag] = 'C5'
FROM	BAFFInEmployeeCoverage AS EC
		INNER JOIN BAFFInEmployees AS E
			ON E.[SSN]= EC.[SSN]
		LEFT JOIN carEuroZipCode AS ZC
			ON 	ZC.[State] = E.[State]
			AND	ZC.[ZipCode] = E.[Zip]
WHERE	EC.[mapJobsID] = @intJobsID
AND		EC.[ProductsID] = '1'
AND		EC.[OptionsID] = '1'
AND		ZC.[ZipCode] IS NULL


UPDATE	EC
SET		[OptionsID] = '6',
		[ActionFlag] = 'C6'
FROM	BAFFInEmployeeCoverage AS EC
		INNER JOIN BAFFInEmployees AS E
			ON E.[SSN]= EC.[SSN]
		LEFT JOIN carEuroZipCode AS ZC
			ON 	ZC.[State] = E.[State]
			AND	ZC.[ZipCode] = E.[Zip]
WHERE	EC.[mapJobsID] = @intJobsID
AND		EC.[ProductsID] = '1'
AND		EC.[OptionsID] = '2'
AND		ZC.[ZipCode] IS NULL


UPDATE	EC
SET		[OptionsID] = '7',
		[ActionFlag] = 'C7'
FROM	BAFFInEmployeeCoverage AS EC
		INNER JOIN BAFFInEmployees AS E
			ON E.[SSN]= EC.[SSN]
		LEFT JOIN carEuroZipCode AS ZC
			ON 	ZC.[State] = E.[State]
			AND	ZC.[ZipCode] = E.[Zip]
WHERE	EC.[mapJobsID] = @intJobsID
AND		EC.[ProductsID] = '1'
AND		EC.[OptionsID] = '3'
AND		ZC.[ZipCode] IS NULL


UPDATE	DC
SET		[OptionsID] = EC.[OptionsID]
FROM	BAFFInEmployeeCoverage AS EC
		INNER JOIN BAFFInDependents AS D
			ON D.[EmployeeSSN] = EC.[SSN]
		INNER JOIN BAFFInDependentCoverage AS DC
			ON 	DC.[DependentsID] = D.[DependentsID]
			AND	DC.[ProductsID] = EC.[ProductsID]
WHERE	EC.[mapJobsID] = @intJobsID
AND		EC.[ProductsID] = '1'
AND		EC.[ActionFlag] LIKE 'C%'
AND		EC.[OptionsID] != DC.[OptionsID]


-- Convert ProductsID
EXEC sp_conversion_ProductsID @intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- Convert OptionsID
EXEC sp_conversion_OptionsID @intEmployersID, @intJobsID, @vcTableName, 'OptionsID'

-- Update PayPeriodCost field with '0' if it is null
EXEC sp_br_SetFieldValueToZero 	@intEmployersID, @intJobsID, @vcTableName, 'PayPeriodCost'

-- Update GoalAmount field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue 	@intEmployersID, @intJobsID, @vcTableName, 'GoalAmount', '0'

-- Update Volume field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue 	@intEmployersID, @intJobsID, @vcTableName, 'Volume', '0'

-- Update CoverageLevelsID field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageLevelsID', '0'

-- Update ProductStartDate field with CoverageBeginDate if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate', 			'CoverageBeginDate'
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'CarrierStartDate', 			'CoverageBeginDate'
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'CoverageCostChangeDate', 	'CoverageBeginDate'

-- Update EstPCP1Patient field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'EstPCP1Patient', '0'

-- Update EstPCP2Patient field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'EstPCP2Patient', '0'

-- Update OptionComponent1 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent1', '0'

-- Update OptionComponent2 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent2', '0'

-- Update OptionComponent3 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent3', '0'

-- Update OptionComponent4 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent4', '0'

-- Update OptionComponent5 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent5', '0'

-- Update OptionComponent6 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent6', '0'

-- Update OptionComponent7 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent7', '0'

-- Update OptionComponent8 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent8', '0'

-- Update OptionComponent9 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent9', '0'


EXEC sp_br_AssignmentDate				@intEmployersID, @intJobsID, @vcTableName, 'AssignmentDate'


-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, @vcTableName


-- *********************************
SET @vcTableName = 'BAFFInPendingEmployeeCoverage'


-- Convert ProductsID
EXEC sp_conversion_ProductsID @intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- Convert OptionsID
EXEC sp_conversion_OptionsID @intEmployersID, @intJobsID, @vcTableName, 'OptionsID'

-- Update PayPeriodCost field with '0' if it is null
EXEC sp_br_SetFieldValueToZero 	@intEmployersID, @intJobsID, @vcTableName, 'PayPeriodCost'

-- Update GoalAmount field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue 	@intEmployersID, @intJobsID, @vcTableName, 'GoalAmount', '0'

-- Update Volume field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue 	@intEmployersID, @intJobsID, @vcTableName, 'Volume', '0'

-- Update CoverageLevelsID field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue 	@intEmployersID, @intJobsID, @vcTableName, 'CoverageLevelsID', '0'


-- Update ProductStartDate field with CoverageBeginDate if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate', 'CoverageBeginDate'
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'CarrierStartDate', 			'CoverageBeginDate'
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'CoverageCostChangeDate', 	'CoverageBeginDate'

-- Update EstPCP1Patient field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'EstPCP1Patient', '0'

-- Update EstPCP2Patient field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'EstPCP2Patient', '0'

-- Update OptionComponent1 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent1', '0'

-- Update OptionComponent2 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent2', '0'

-- Update OptionComponent3 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent3', '0'

-- Update OptionComponent4 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent4', '0'

-- Update OptionComponent5 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent5', '0'

-- Update OptionComponent6 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent6', '0'

-- Update OptionComponent7 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent7', '0'

-- Update OptionComponent8 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent8', '0'

-- Update OptionComponent9 field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'OptionComponent9', '0'


EXEC sp_br_AssignmentDate				@intEmployersID, @intJobsID, @vcTableName, 'AssignmentDate'


-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, @vcTableName


-- *********************************
SET @vcTableName = 'BAFFInDependents'


-- Please change the mapping to assign a marital status of "unknown" for employee's dependents
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'MaritalStatusID', '0'

-- Please change the mapping to assign a DependentStatusID of "unknown" for employee's dependents
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'DependentStatusID', '1'

-- MaritalStatusID
EXEC sp_br_MaritalStatusID 				@intEmployersID, @intJobsID, @vcTableName, 'MaritalStatusID'


-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, @vcTableName


-- *********************************
SET @vcTableName = 'DataInBAFFDependentAdditionalInformation'


-- BirthState
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'BirthState', '''xx'''

-- GrossAnnualPay
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'GrossAnnualPay', '0'

-- HoursWorkedPerWeek
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'HoursWorkedPerWeek', '0'

-- SameMailingAddressFlag
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'SameMailingAddressFlag', '0'


-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, @vcTableName


-- *********************************
SET @vcTableName = 'BAFFInDependentCoverage'


-- Convert ProductsID
EXEC sp_conversion_ProductsID @intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- Convert OptionsID
EXEC sp_conversion_OptionsID @intEmployersID, @intJobsID, @vcTableName, 'OptionsID'


-- Coverage Change Date
EXEC sp_br_CoverageChangeDate @intEmployersID, @intJobsID, @vcTableName, 'CoverageBeginDate'

EXEC sp_br_Init_HasCOB @intEmployersID, @intJobsID, @vcTableName, 'HasCOB', '0'

-- Update ProductStartDate field with CoverageBeginDate if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate', 'CoverageBeginDate'

-- Update EstPCP1Patient field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'EstPCP1Patient', '0'

-- Update EstPCP2Patient field with '0' if it is null
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'EstPCP2Patient', '0'


EXEC sp_br_AssignmentDate				@intEmployersID, @intJobsID, @vcTableName, 'AssignmentDate'


-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, @vcTableName


-- *********************************
SET @vcTableName = 'BAFFInBeneficiaryPercentage'


-- Convert ProductsID
EXEC sp_conversion_ProductsID @intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- Convert OptionsID
EXEC sp_conversion_OptionsID @intEmployersID, @intJobsID, @vcTableName, 'OptionsID'


-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, @vcTableName


-- *********************************
SET @vcTableName = 'DataInBAFFNextYearSalaries'

-- Convert PayCycleID
EXEC sp_conversion_NextYearPayCycleID	@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'


END



go
dba.stagetodbo
go
