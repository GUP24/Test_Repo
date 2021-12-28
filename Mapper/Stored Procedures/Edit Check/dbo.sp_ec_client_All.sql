CREATE PROCEDURE  stage.[sp_ec_client_All]
	@iEmpID 		int,
	@iJobID 		int

/******************************************************************
Purpose :   This stored procedure will execute all edit check rules set up for certain fields
			in the 5 BAFF tables (i.e. Employees, EmployeeCoverage, Dependents,
			DependentCoverage, and BeneficiaryPercentage).

Inputs  :	@iEmpID	Employers ID
			@iJobID	Job ID   

Returns :   None

Authors :	Hung Bui		Created		09/11/2001
			Hung Bui		Modified	10/23/2001
										Moved codes from other stored procedures
			Thuy Bui		Modified	07/08/2004
										Add FAST_FORWARD to cursor creation
*******************************************************************/

AS

DECLARE @iRuleID		int

DECLARE @dteMaxDate	smalldatetime

DECLARE @vcTableName 	varchar(30)
DECLARE @vcFieldName 	varchar(30)

SET NOCOUNT ON

-- Clean out mapErrors table for this job
DELETE 
FROM		mapErrors
WHERE 	mapJobsID = @iJobID

-------------------------------------------------------------------
-- 'BAFFInEmployees'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInEmployees'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a
		inner join mapTables b
			on a.mapTablesID = b.mapTablesID
				and b.TableName = @vcTableName
		inner join mapFieldRules d
			on d.mapJobsID IN (-1, @iJobID)
				and a.mapFieldFormatsID = d.mapFieldFormatsID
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
SET		EmployersLocationName = el.EmployersLocationID
FROM		BAFFInEmployees AS e
			INNER JOIN camEmployers AS ce ON e.mapEmployersID = ce.EmployerKey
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

-- What are we going to do about OrgFieldValues?????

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

-- Update eeSalutationID field with '0' if it is null

UPDATE	BAFFInEmployees
SET		SalutationID = '0'
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID
AND		SalutationID IS NULL

-- the class date should be defaulted to 1/1/2001 for the initial load
-- Per Sharon, set classdate to hiredate
/*
UPDATE 	BAFFInEmployees
-- SET		ClassDate = '01/01/2001'
SET		ClassDate = HireDate
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID
AND		((ClassDate IS NULL) OR (ClassDate = '01/01/2002'))
*/

-- Update COBRAFlag field with '0' if it is null
UPDATE	BAFFInEmployees
SET		COBRAFlag = '0'
WHERE	mapEmployersID = @iEmpID
AND		mapJobsID = @iJobID
AND		COBRAFlag IS NULL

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

-- PNM customization
IF @iEmpID = 51
	BEGIN
		-- Change Person Status ID to active for LTD class ids
		UPDATE	BAFFInEmployees
		SET		PersonStatusID = 14		-- Active
		WHERE	mapEmployersID = @iEmpID	
		AND		ClassID IN (6, 7, 8, 9, 10)		-- LTD classes
	END

-- Adjusted Hire Date
UPDATE	BAFFInEmployees
SET		AdjustedHireDate = HireDate
WHERE	mapEmployersID = @iEmpID	
AND		mapJobsID = @iJobID
AND		AdjustedHireDate IS Null

-- PRINT 'Done with edit check for BAFFInEmployees.'

-------------------------------------------------------------------
-- 'BAFFInEmployeeCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInEmployeeCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @iJobID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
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

-- PNM customization
IF @iEmpID = 51
	BEGIN
		EXEC sp_br_Init_HasCOB @iEmpID, @iJobId, @vcTableName, 'HasCOB', '0'

		-- Set CoverageLevelsID to Null if it is 0
		UPDATE	BAFFInEmployeeCoverage
		SET 		CoverageLevelsID = Null
		WHERE	mapEmployersID = @iEmpID	
		AND		ProductsID IN (7	, 8)		-- Basic AD&D, Additional AD&D
		AND		CoverageLevelsID = 0
	END

EXEC sp_ec_eligibility @iEmpID, @iJobID, @vcTableName, 'RecordID'
-- PRINT 'Done checking eligibility.'

-- PNM customization
/*
IF @iEmpID = 51
	EXEC sp_ec_coverage_levels25 @iEmpID, @iJobID, @vcTableName, 'ProductsID'
ELSE
	EXEC sp_ec_coverage_levels5 @iEmpID, @iJobID, @vcTableName, 'ProductsID'
*/

-- PRINT 'Done sp_ec_coverage_levels.'

-- PRINT 'Done with edit check for BAFFInEmployeeCoverage.'

-------------------------------------------------------------------
-- 'BAFFInDependents'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInDependents'

-- according to Joelle, in order for all the dependents to show up as
-- possible beneficiaries on the 2002 beneficiary list, they must have the
-- beneficiary flag changed to code 3(Both). Would you please map dependents
-- with Beneficiary flag of 2(Dependent only) to 3(Both)
/*
UPDATE	BAFFInDependents
SET		IsBeneficiary = '3'
WHERE	mapEmployersID = @iEmpID
AND		IsBeneficiary = '2'
*/
-- Please change the mapping to assign a marital status of "unknown" for employee's dependents
UPDATE	BAFFIndependents
SET		MaritalStatusID = 7		-- Unknown
WHERE	mapEmployersID = @iEmpID
AND		MaritalStatusID IS NULL

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID IN (-1, @iJobID)
				and a.mapFieldFormatsID = d.mapFieldFormatsID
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

-- PRINT 'Done with edit check for BAFFInDependents.'

-------------------------------------------------------------------
-- 'BAFFInDependentCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInDependentCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID IN (-1, @iJobID)
				and a.mapFieldFormatsID = d.mapFieldFormatsID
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
-- 			EXEC sp_ec_codecheck @iEmpID, @iJobID, @vcTableName, @vcFieldName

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
-- PRINT 'Done sp_ec_dep_option.'

-- This has to be execute after sp_ec_dep_option stored procedure !!!!!
EXEC sp_ec_dep_product @iEmpID, @iJobID, @vcTableName, 'ProductsID'
-- PRINT 'Done sp_ec_dep_product.'

-- Coverage Levels
-- EXEC sp_ec_coverage_levels @iEmpID, @iJobID, @vcTableName, 'ProductsID'

/*
IF @iEmpID = 51	-- PNM
	BEGIN
		EXEC sp_ec_coverage_levels9 @iEmpID, @iJobID, @vcTableName, 'ProductsID'
		EXEC sp_ec_coverage_levels14 @iEmpID, @iJobID, @vcTableName, 'ProductsID'
	END
ELSE	
	BEGIN
		EXEC sp_ec_coverage_levels2 @iEmpID, @iJobID, @vcTableName, 'ProductsID'
		EXEC sp_ec_coverage_levels3 @iEmpID, @iJobID, @vcTableName, 'ProductsID'
	END
*/

-- PRINT 'Done sp_ec_coverage_levels.'

-- PRINT 'Done with edit check for BAFFInDependentCoverage.'

-------------------------------------------------------------------
-- 'BAFFInBeneficiaryPercentage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInBeneficiaryPercentage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID IN (-1, @iJobID)
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID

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

-- PRINT 'Done with edit check for BAFFInBeneficiaryPercentage.'

SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck	@iEmpID, @iJobId, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate

EXEC sp_ec_DC_no_DP		@iEmpID, @iJobId, 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC			@iEmpID, @iJobId, 'BAFFInEmployeeCoverage', 'ProductsID', 'OptionsID', 'SSN', 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM		@iEmpID, @iJobId, 'BAFFInEmployees', 'BAFFInDependents', 'SSN', 'EmployeeSSN'
EXEC sp_ec_EC_no_EM		@iEmpID, @iJobId, 'BAFFInEmployees', 'BAFFInEmployeeCoverage', 'SSN'

RETURN




go
dba.stagetodbo
go
