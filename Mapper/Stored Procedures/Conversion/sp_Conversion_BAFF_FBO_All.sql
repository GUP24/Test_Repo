-- EXEC DBA.StageToDBO

/****** Object:  Stored Procedure dbo.sp_Conversion_BAFF    Script Date: 2002-05-30 10:25:36 AM ******/
create procedure [STAGE].[sp_Conversion_BAFF_FBO_All]
	(
			@intJobsID 			AS int,
			@intLogLoadID		AS int
	)

AS

BEGIN


/******************************************************************
Purpose :	This Proc will do Conversions for multiple EmployersID

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins			02/16/2009	

History:	
Notes:		

Sample:

exec 	sp_Conversion_BAFF_FBO_All 	388, -1
*******************************************************************/

set nocount on

DECLARE	@vcTableName	varchar(50)

DECLARE @dtFileDateTime smalldatetime

DECLARE @intEmployersID as int

CREATE TABLE #t
(	
 	RecordID int identity(1,1) NOT NULL,
	EmployersID int NULL
)

Insert into #t (EmployersID)
SELECT distinct EmployersID
FROM	camEmployers

DECLARE @intCur as int
DECLARE @intTot as int

SELECT @intTot = COUNT(*) 
FROM #t

SET @intCur = 0

WHILE(@intCur < @intTot)
BEGIN

	SET @intCur = @intCur + 1


	SELECT @intEmployersID = EmployersID
	FROM	#t t
	WHERE	t.RecordID = @intCur
	
	-- *********************************
	SET @vcTableName = 'BAFFInEmployees'

	-- Convert EmployersLocationName
	EXEC sp_conversion_LocationName	@intEmployersID, @intJobsID, @vcTableName, 'EmployersLocationName'

	-- Convert ClassID
	EXEC sp_conversion_ClassID		@intEmployersID, @intJobsID, @vcTableName, 'ClassID'

	-- Convert PayCycleID
	EXEC sp_conversion_PayCycleID	@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'

END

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
SET @vcTableName = 'DataInBAFFEmployeeAdditionalInformation'

UPDATE	tn
SET		[HealthRelatedCode] = 
			CASE [HealthRelatedCode]
				WHEN 'U' THEN '0'
				WHEN 'N' THEN '1'
				WHEN 'S' THEN '2'
				WHEN 'T' THEN '3'
				ELSE tn.[HealthRelatedCode]
			END
FROM	DataInBAFFEmployeeAdditionalInformation AS tn
WHERE	[mapJobsID] = @intJobsID


UPDATE	tn
SET		[EthnicCode] = 
			CASE [EthnicCode]
				WHEN '8' THEN '0'
				WHEN '7' THEN '1'
				WHEN 'A' THEN '2'
				WHEN 'B' THEN '3'
				WHEN 'C' THEN '4'
				WHEN 'H' THEN '5'
				WHEN 'I' THEN '6'
				WHEN 'N' THEN '7'
				WHEN 'O' THEN '8'
				WHEN 'D' THEN '9'
				WHEN 'E' THEN '10'
				WHEN 'F' THEN '11'
				WHEN 'G' THEN '12'
				WHEN 'J' THEN '13'
				WHEN 'P' THEN '14'
				WHEN 'Z' THEN '15'
				ELSE tn.[EthnicCode]
			END
FROM	DataInBAFFEmployeeAdditionalInformation AS tn
WHERE	[mapJobsID] = @intJobsID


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
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'CoverageCostChangeDate', 	'CoverageChangeDate'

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
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'ProductStartDate', 			'CoverageBeginDate'
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'CarrierStartDate', 			'CoverageBeginDate'
EXEC sp_br_SetFieldValueToDefaultValue	@intEmployersID, @intJobsID, @vcTableName, 'CoverageCostChangeDate', 	'CoverageChangeDate'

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


-- *********************************
SET @vcTableName = 'DataInBAFFPremiumPayment'

-- Convert EmployersLocationName
EXEC sp_conversion_LocationName	@intEmployersID, @intJobsID, @vcTableName, 'EmployersLocationName'

-- Convert ProductsID
EXEC sp_conversion_ProductsID @intEmployersID, @intJobsID, @vcTableName, 'ProductsID'


END



go
dba.stagetodbo
go
