CREATE PROCEDURE stage.[sp_ec_client_PLIC]
	@iEmpID 		int,
	@iJobID 		int

/******************************************************************
Purpose :   This stored procedure will execute all edit check rules set up for certain fields
			in the 5 BAFF tables (i.e. Employees, EmployeeCoverage, Dependents,
			DependentCoverage, and BeneficiaryPercentage).

Inputs  :	@iEmpID	Employers ID
			@iJobID	Job ID   

Returns :   None

Authors :	Hung Bui	Created		08/27/2001
			Hung Bui	Modified	05/10/2002
									Added code for 4.0
									Added code to set AddressChangeDate, LocationChangeDate to
									BAFFInHeader.FileCreationDateTime if fields are nulls
			Hung Bui	Modified	06/06/2002
									Added code for 4.0
									MaritalStatusID is '0' for Unknown not '7'
			Hung Bui	Modified	06/12/2002
									We are no longer putting default values for Null OrgFields 4 & 5
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iRuleID		int

DECLARE @vcTableName 	varchar(30)
DECLARE @vcFieldName 	varchar(30)

DECLARE @dteMaxDate		smalldatetime
DECLARE @dtFileDateTime smalldatetime

-- Clean out mapErrors table
DELETE 
FROM	mapErrors
WHERE 	mapJobsID = @iJobID

-- Get BAFFInHeader.FileCreationDateTime for job
SELECT	@dtFileDateTime = CAST(LEFT(FileCreationDateTime, 10) AS smalldatetime)
FROM	BAFFInHeader
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID

-------------------------------------------------------------------
-- 'BAFFInEmployees'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInEmployees'

-- Update eeSalutationID field with '0' if it is null
UPDATE	BAFFInEmployees
SET		SalutationID = '0'
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID
AND		SalutationID IS NULL

-- the PLIC class date should be defaulted to 1/1/2001 for the initial load
-- Per Sharon, set classdate to hiredate
UPDATE 	BAFFInEmployees
SET		ClassDate = 
			CASE 
				WHEN TerminationDate IS NOT NULL THEN 
					CASE
						WHEN @dtFileDateTime > CAST(TerminationDate AS datetime) THEN TerminationDate
						ELSE CAST(@dtFileDateTime AS varchar)
					END
				ELSE CAST(@dtFileDateTime AS varchar)
			END
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID
AND		ClassDate IS NULL

-- Adjusted Hire Date
UPDATE	BAFFInEmployees
SET		AdjustedHireDate = HireDate
WHERE	mapEmployersID = @iEmpID	
AND		mapJobsID = @iJobID
AND		AdjustedHireDate IS Null

-- AddressChangeDate
UPDATE	BAFFInEmployees
SET		AddressChangeDate = @dtFileDateTime
WHERE	mapEmployersID = @iEmpID	
AND		mapJobsID = @iJobID
AND		AddressChangeDate IS Null

-- LocationChangeDate
UPDATE	BAFFInEmployees
SET		LocationChangeDate = @dtFileDateTime
WHERE	mapEmployersID = @iEmpID	
AND		mapJobsID = @iJobID
AND		LocationChangeDate IS Null

UPDATE	BAFFInEmployees
SET		MaritalStatusID = '0'
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID
AND		((MaritalStatusID IS NULL) OR (MaritalStatusID = '7'))


-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID = @iJobID
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck @iJobID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric @iJobID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century @iJobID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck @iEmpID, @iJobID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

-- Code check for EmployersLocationName field
EXEC sp_ec_codecheck_employerslocationname @iEmpID, @iJobID, @vcTableName, 'EmployersLocationName'

-- Convert EmployersLocationName
UPDATE	e
SET		EmployersLocationName = CAST(el.EmployersLocationID AS VARCHAR)
FROM		BAFFInEmployees AS e
			INNER JOIN camEmployers AS ce ON  ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
			INNER JOIN camEmployersLocation AS el ON ce.EmployersID = el.EmployersID
				AND e.EmployersLocationName = el.EmployerKey
WHERE	e.mapEmployersID = @iEmpID

-- Convert PayCycleID
UPDATE	E
SET		PayCycleID = CPC.PayCycleID
FROM		BAFFInEmployees AS E
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(E.mapEmployersID AS VARCHAR)
			INNER JOIN camPayCycle AS CPC ON CPC.EmployersID = CE.EmployersID
				AND CPC.EmployerKey = E.PayCycleID
WHERE	E.mapEmployersID = @iEmpID
AND		E.mapJobsID = @iJobID


EXEC sp_ec_ssn @iJobID, @vcTableName, 'SSN'
EXEC sp_ec_dup_ssn @iJobID, @vcTableName, 'SSN'

EXEC sp_ec_state @iEmpID, @iJobID, @vcTableName, 'State'

EXEC sp_ec_email @iJobID, @vcTableName, 'Email'

EXEC sp_ec_codecheck_OrgFields_PLI @iEmpID, @iJobID, 1, 7, @vcTableName

-- Convert nulls values for orgfields
EXEC sp_br_OrgFieldsValues_PLI @iEmpID, @iJobID, @vcTableName, 'OrgField1ID', '000'
EXEC sp_br_OrgFieldsValues_PLI @iEmpID, @iJobID, @vcTableName, 'OrgField2ID', '0'
EXEC sp_br_OrgFieldsValues_PLI @iEmpID, @iJobID, @vcTableName, 'OrgField3ID', '0'
EXEC sp_br_OrgFieldsValues_PLI @iEmpID, @iJobID, @vcTableName, 'OrgField4ID', '0'
EXEC sp_br_OrgFieldsValues_PLI @iEmpID, @iJobID, @vcTableName, 'OrgField5ID', '0'
EXEC sp_br_OrgFieldsValues_PLI @iEmpID, @iJobID, @vcTableName, 'OrgField6ID', '0'
EXEC sp_br_OrgFieldsValues_PLI @iEmpID, @iJobID, @vcTableName, 'OrgField7ID', '000'

EXEC sp_br_OrgFieldsValues @iEmpID, @iJobID, @vcTableName, 'OrgField1ID', 'Payroll System Code'
EXEC sp_br_OrgFieldsValues @iEmpID, @iJobID, @vcTableName, 'OrgField2ID', 'Cost Codes'
EXEC sp_br_OrgFieldsValues @iEmpID, @iJobID, @vcTableName, 'OrgField3ID', 'Accounting Code'
EXEC sp_br_OrgFieldsValues @iEmpID, @iJobID, @vcTableName, 'OrgField4ID', 'Retiree Alternative Option'
EXEC sp_br_OrgFieldsValues @iEmpID, @iJobID, @vcTableName, 'OrgField5ID', 'Alternative Option Flag'
EXEC sp_br_OrgFieldsValues @iEmpID, @iJobID, @vcTableName, 'OrgField6ID', 'Work State'
EXEC sp_br_OrgFieldsValues @iEmpID, @iJobID, @vcTableName, 'OrgField7ID', 'Site Codes'

EXEC sp_ec_terminationdate @iJobId, @vcTableName, 'TerminationDate'
-- EXEC sp_ec_rehiredate @iJobId, @vcTableName, 'AdjustedHireDate'
EXEC sp_ec_retirementdate @iJobId, @vcTableName, 'RetirementDate'
EXEC sp_ec_leaveofabsencedate @iJobId, @vcTableName, 'LeaveOfAbsenceDate'
EXEC sp_ec_deathdate @iJobId, @vcTableName, 'DeathDate'

-- phone check
EXEC sp_ec_phone @iJobID, @vcTableName, 'HomePhone'
EXEC sp_ec_phone @iJobID, @vcTableName, 'WorkPhone'
EXEC sp_ec_phone @iJobID, @vcTableName, 'CellularPhone'
EXEC sp_ec_phone @iJobID, @vcTableName, 'Fax'

-- Convert input code to appropriate code
EXEC sp_Conversion @iEmpID, @iJobId, @vcTableName

-- Status change
EXEC sp_br_status_changed_to_active @iEmpID, @iJobID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_death @iEmpID, @iJobID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_leaveofabsence @iEmpID, @iJobID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_retirement @iEmpID, @iJobID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_termination @iEmpID, @iJobID, @vcTableName, 'PersonStatusID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'DateOfBirth', 		'HireDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'HireDate', 			'ClassDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'HireDate', 			'TerminationDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'HireDate', 			'RetirementDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'HireDate', 			'LeaveOfAbsenceDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'HireDate', 			'DeathDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'LeaveOfAbsenceDate', 	'TerminationDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'LeaveOfAbsenceDate', 	'DeathDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'LeaveOfAbsenceDate', 	'RetirementDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'LeaveOfAbsenceDate', 	'RetirementDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'LeaveOfAbsenceDate', 	'LeaveOfAbsenceReturnDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'RetirementDate',	 	'DeathDate'

-- PLIC is now on production
-- We are no longer need to go beyond this point
RETURN

-------------------------------------------------------------------
-- 'BAFFInEmployeeCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInEmployeeCoverage'
/*
-- take the Retirees that were in Dental Option 2 and code them to have 
-- the Retiree Dental Option for the Dental Product
UPDATE 	BAFFInEmployeeCoverage
SET		OptionsID = 4
FROM		BAFFInEmployees AS e INNER JOIN BAFFInEmployeeCoverage AS ec ON e.SSN = ec.SSN
WHERE	e.mapEmployersID = @iEmpID
AND		e.mapJobsID = @iJobID
AND		e.PersonStatusID IN (3, 9, 12)
AND		ec.ProductsID = 2
AND		ec.OptionsID = 2
*/
-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID = @iJobID
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN

		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck @iJobID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric @iJobID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century @iJobID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck @iEmpID, @iJobID, @vcTableName, @vcFieldName


		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

-- Conver ProductsID
UPDATE	ec
SET		ProductsID = prd.ProductsID
FROM		BAFFInEmployeeCoverage AS ec
			INNER JOIN camEmployers AS e ON e.EmployerKey = ec.mapEmployersID
			INNER JOIN camProducts AS prd ON prd.EmployersID = e.EmployersID
				AND ec.ProductsID = prd.EmployerKey
WHERE	ec.mapEmployersID = @iEmpID

-- Conver OptionsID
UPDATE	ec
SET		OptionsID = o.OptionsID
FROM		BAFFInEmployeeCoverage AS ec
			INNER JOIN camEmployers AS e ON e.EmployerKey = ec.mapEmployersID
			INNER JOIN camOptions AS o ON o.EmployersID = e.EmployersID
				AND o.ProductsID = ec.ProductsID
				AND ec.OptionsID = o.EmployerKey
WHERE	ec.mapEmployersID = @iEmpID

EXEC sp_ec_dup_productsid_emp @iJobID, @vcTableName, 'SSN', 'ProductsID'

-- Convert input code to appropriate code
EXEC sp_Conversion @iEmpID, @iJobId, @vcTableName

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

EXEC sp_br_Init_HasCOB @iEmpID, @iJobId, @vcTableName, 'HasCOB', '0'

EXEC sp_ec_eligibility @iEmpID, @iJobID, @vcTableName, 'ProductsID'
-- PRINT'Done checking eligibility.'

-- Coverage Levels
-- EXEC sp_ec_coverage_levels25 @iEmpID, @iJobID, @vcTableName, 'ProductsID'
-- PRINT'Done sp_ec_coverage_levels.'

RETURN

-------------------------------------------------------------------
-- 'BAFFInDependents'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInDependents'
/*
-- according to Joelle, in order for all the dependents to show up as
-- possible beneficiaries on the 2002 beneficiary list, they must have the
-- beneficiary flag changed to code 3(Both). Would you please map dependents
-- with Beneficiary flag of 2(Dependent only) to 3(Both)
UPDATE	BAFFInDependents
SET		IsBeneficiary = '3'
WHERE	mapEmployersID = @iEmpID
AND		IsBeneficiary = '2'
*/
-- Please change the mapping to assign a marital status of "unknown" for PLI employee's dependents
UPDATE	BAFFIndependents
SET		MaritalStatusID = '0'			-- Unknown in 4.0
WHERE	mapEmployersID = @iEmpID
AND		((MaritalStatusID IS NULL) OR (MaritalStatusID = '7'))

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID = @iJobID
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck @iJobID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric @iJobID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century @iJobID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck @iEmpID, @iJobID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

EXEC sp_ec_ssn @iJobID, @vcTableName, 'SSN'
EXEC sp_ec_dup_dep_ssn @iJobID, @vcTableName, 'EmployeeSSN', 'SSN'

EXEC sp_ec_state @iEmpID, @iJobID, @vcTableName, 'State'

EXEC sp_ec_email @iJobID, @vcTableName, 'Email'

EXEC sp_ec_dependentfirstname @iJobID, @vcTableName
EXEC sp_ec_dependentgender @iJobID, @vcTableName
EXEC sp_ec_dependentdob @iJobID, @vcTableName
EXEC sp_ec_dependentaddress @iJobID, @vcTableName
EXEC sp_ec_deprelationid @iJobID, @vcTableName


-- phone check
EXEC sp_ec_phone @iJobID, @vcTableName, 'HomePhone'
EXEC sp_ec_phone @iJobID, @vcTableName, 'WorkPhone'

-- Convert input code to appropriate code
EXEC sp_Conversion @iEmpID, @iJobId, @vcTableName

-------------------------------------------------------------------
-- 'BAFFInDependentCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInDependentCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID = @iJobID
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID				
	ORDER BY	d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck @iJobID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric @iJobID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century @iJobID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck @iEmpID, @iJobID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

-- Conver ProductsID
UPDATE	dc
SET		ProductsID = prd.ProductsID
FROM		BAFFInDependentCoverage AS dc
			INNER JOIN camEmployers AS e ON e.EmployerKey = dc.mapEmployersID
			INNER JOIN camProducts AS prd ON e.EmployersID = prd.EmployersID
				AND dc.ProductsID = prd.EmployerKey

WHERE	dc.mapEmployersID = @iEmpID

-- Conver OptionsID
UPDATE	dc
SET		OptionsID = o.OptionsID
FROM		BAFFInDependentCoverage AS dc
			INNER JOIN camEmployers AS e ON e.EmployerKey = dc.mapEmployersID
			INNER JOIN camOptions AS o ON e.EmployersID = o.EmployersID
				AND o.ProductsID = dc.ProductsID
				AND dc.OptionsID = o.EmployerKey
WHERE	dc.mapEmployersID = @iEmpID

EXEC sp_ec_dup_productsid_dep @iJobID, @vcTableName, 'DependentsID', 'ProductsID'

-- Convert input code to appropriate code
EXEC sp_Conversion @iEmpID, @iJobId, @vcTableName

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition @iJobId, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

EXEC sp_br_Init_HasCOB @iEmpID, @iJobId, @vcTableName, 'HasCOB', '0'

EXEC sp_ec_dep_option @iEmpID, @iJobID, @vcTableName, 'OptionsID'
-- PRINT'Done sp_ec_dep_option.'

-- This has to be execute after sp_ec_dep_option stored procedure !!!!!
EXEC sp_ec_dep_product @iEmpID, @iJobID, @vcTableName, 'ProductsID'
-- PRINT'Done sp_ec_dep_product.'

-- Coverage Levels
-- EXEC sp_ec_coverage_levels @iEmpID, @iJobID, @vcTableName, 'ProductsID'
-- EXEC sp_ec_coverage_levels9 @iEmpID, @iJobID, @vcTableName, 'ProductsID'
-- EXEC sp_ec_coverage_levels14 @iEmpID, @iJobID, @vcTableName, 'ProductsID'
-- PRINT'Done sp_ec_coverage_levels.'

-------------------------------------------------------------------
-- 'BAFFInBeneficiaryPercentage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInBeneficiaryPercentage'

-- Declare a cursor to get the BAFFInBeneficiaryPercentage
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID = @iJobID
				and a.mapFieldFormatsID = d.mapFieldFormatsID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck @iJobID, @vcTableName, @vcFieldName

		-- Numeric Check

		IF @iRuleID = 3
			EXEC sp_ec_isnumeric @iJobID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century @iJobID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck @iEmpID, @iJobID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

-- Conver ProductsID
UPDATE	bp
SET		ProductsID = prd.ProductsID
FROM		BAFFInBeneficiaryPercentage AS bp
			INNER JOIN camEmployers AS e ON e.EmployerKey = bp.mapEmployersID
			INNER JOIN camProducts AS prd ON e.EmployersID = prd.EmployersID
				AND bp.ProductsID = prd.EmployerKey
WHERE	bp.mapEmployersID = @iEmpID

-- Conver OptionsID
UPDATE	bp
SET		OptionsID = o.OptionsID
FROM		BAFFInBeneficiaryPercentage AS bp
			INNER JOIN camEmployers AS e ON e.EmployerKey = bp.mapEmployersID
			INNER JOIN camOptions AS o ON e.EmployersID = o.EmployersID
				AND o.ProductsID = bp.ProductsID
				AND bp.OptionsID = o.EmployerKey
WHERE	bp.mapEmployersID = @iEmpID

-- Convert input code to appropriate code
EXEC sp_Conversion @iEmpID, @iJobId, @vcTableName

SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck	@iEmpID, @iJobId, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate

EXEC sp_ec_DC_no_DP		@iEmpID, @iJobId, 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC			@iEmpID, @iJobId, 'BAFFInEmployeeCoverage', 'ProductsID', 'OptionsID', 'SSN', 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM		@iEmpID, @iJobId, 'BAFFInEmployees', 'BAFFInDependents', 'SSN', 'EmployeeSSN'
EXEC sp_ec_EC_no_EM		@iEmpID, @iJobId, 'BAFFInEmployees', 'BAFFInEmployeeCoverage', 'SSN'

RETURN




GO
dba.stagetodbo
go

