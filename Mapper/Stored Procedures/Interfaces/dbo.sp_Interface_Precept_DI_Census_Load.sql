CREATE PROCEDURE stage.[sp_Interface_Precept_DI_Census_Load](	@intEmployersID as int,
															@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for sp_Interface_Precept_DI_Census_Load

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		02/12/2002

History:	Hung Bui		02/12/2002		Created	
		
*******************************************************************/

DECLARE @intLogLoadID		int

DECLARE @varLSServerName	varchar(255)
DECLARE @varLSDatabaseName	varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix		varchar(255)

DECLARE @varSQL				varchar(8000)

DECLARE @intTestMode		int
DECLARE @intCampusEmployersID	int
DECLARE @intNextYearMode	int

DECLARE @iRuleID		int

DECLARE @vcTableName 		varchar(50)
DECLARE @vcFieldName 		varchar(50)

DECLARE	@dteMaxDate			smalldatetime

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = 54		
	SET @intJobsID = 210			
*/

SET NOCOUNT ON

/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
SELECT 	@intTestMode = TestMode, 
		@intNextYearMode = NextYearMode
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @intJobsID

--PRINT 'TEST MODE = ' + cast(@intTestMode as varchar)


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, NULL, NULL, NULL, NULL


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

IF @intLSCurrentDatabase = 1
	SET @varLSPrefix = ''
ELSE	
	SET @varLSPrefix = '[' + @varLSServerName + '].[' + @varLSDatabaseName + '].[dbo].'
	

/*************************************************************************
GET CAMPUS TABLES

******* YOU NEED TO GET THE TRUE EMPLOYERID FROM CAMPUS TO BE USED WITH CONSOLIDATE **********

*************************************************************************/
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@intEmployersID, @intJobsID, @varLSPrefix, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
	
SELECT 	@intCampusEmployersID = EmployersID
FROM 	camEmployers
WHERE 	EmployerKey = CAST(@intEmployersID AS VARCHAR)


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information from CLIENT SPECIFIC TABLES to BAFF TABLES
*************************************************************************/


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-- ClassDate
UPDATE	e
SET		ClassDate = HireDate
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ClassDate IS NULL

-- MaritalStatusID
UPDATE	e
SET		MaritalStatusID = '7'
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		((MaritalStatusID IS NULL) OR (MaritalStatusID = '0'))


-------------------------------------------------------------------
-- 'BAFFInEmployees'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInEmployees'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID IN (-1, @intJobsID)
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck @intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric @intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century @intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck @intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

-- Code check for EmployersLocationName field
EXEC sp_ec_codecheck_employerslocationname 	@intEmployersID, @intJobsID, @vcTableName, 'EmployersLocationName'
EXEC sp_ec_codecheck_classid 				@intEmployersID, @intJobsID, @vcTableName, 'ClassID'
-- EXEC sp_ec_codecheck_personstatusid			@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_ec_codecheck_paycycleid				@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'

EXEC sp_ec_ssn @intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_ssn @intJobsID, @vcTableName, 'SSN'

EXEC sp_ec_state @intEmployersID, @intJobsID, @vcTableName, 'State'

EXEC sp_ec_email @intJobsID, @vcTableName, 'Email'

EXEC sp_ec_codecheck_OrgFields_PLI @intEmployersID, @intJobsID, 1, 9, @vcTableName

EXEC sp_ec_terminationdate @intJobsID, @vcTableName, 'TerminationDate'
-- EXEC sp_ec_rehiredate @intJobsID, @vcTableName, 'AdjustedHireDate'
EXEC sp_ec_retirementdate @intJobsID, @vcTableName, 'RetirementDate'
EXEC sp_ec_leaveofabsencedate @intJobsID, @vcTableName, 'LeaveOfAbsenceDate'
EXEC sp_ec_deathdate @intJobsID, @vcTableName, 'DeathDate'

-- phone check
EXEC sp_ec_phone @intJobsID, @vcTableName, 'HomePhone'
EXEC sp_ec_phone @intJobsID, @vcTableName, 'WorkPhone'
EXEC sp_ec_phone @intJobsID, @vcTableName, 'CellularPhone'
EXEC sp_ec_phone @intJobsID, @vcTableName, 'Fax'

-- Status change
EXEC sp_br_status_changed_to_active @intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_death @intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_leaveofabsence @intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_retirement @intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_termination @intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'DateOfBirth', 			'HireDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'HireDate', 			'ClassDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'HireDate', 			'TerminationDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'HireDate', 			'RetirementDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'HireDate', 			'LeaveOfAbsenceDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'HireDate', 			'DeathDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'TerminationDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'DeathDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'RetirementDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'RetirementDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'LeaveOfAbsenceReturnDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'RetirementDate',	 	'DeathDate'


-------------------------------------------------------------------
-- 'BAFFInEmployeeCoverage'
-------------------------------------------------------------------
/*
-- Coverage Change Date
UPDATE	ec
SET		CoverageChangeDate = CoverageBeginDate
FROM	BAFFInEmployeeCoverage AS ec
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		CoverageChangeDate IS NULL

-- OptionsID
DELETE
FROM	BAFFInEmployeeCoverage
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		OptionsID = 'EI'
*/

SET @vcTableName = 'BAFFInEmployeeCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID IN (-1, @intJobsID)
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN

		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck @intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric @intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century @intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck @intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

EXEC sp_ec_codecheck_productsid		@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

EXEC sp_ec_dup_productsid_emp 		@intJobsID, @vcTableName, 'SSN', 'ProductsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

EXEC sp_ec_eligibility @intEmployersID, @intJobsID, @vcTableName, 'RecordID'

-- EXEC sp_ec_coverage_levels5 @intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-------------------------------------------------------------------
-- 'BAFFInPendingEmployeeCoverage'
-------------------------------------------------------------------
/*
-- Coverage Begin Date
UPDATE	pec
SET		CoverageBeginDate = ec.CoverageBeginDate
FROM	BAFFInPendingEmployeeCoverage AS pec
		INNER JOIN BAFFInEmployeeCoverage AS ec ON ec.SSN = pec.SSN
			AND ec.ProductsID = pec.ProductsID
WHERE	pec.mapEmployersID = @intEmployersID
AND		pec.mapJobsID = @intJobsID
AND		pec.CoverageBeginDate IS NULL

-- Coverage Change Date
UPDATE	ec
SET		CoverageChangeDate = CoverageBeginDate
FROM	BAFFInPendingEmployeeCoverage AS ec
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		CoverageChangeDate IS NULL

-- OptionsID
DELETE
FROM	BAFFInPendingEmployeeCoverage
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		OptionsID = 'EI'
*/

SET @vcTableName = 'BAFFInPendingEmployeeCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	
	FROM	mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join 	mapFieldRules d
			on d.mapJobsID IN (-1, @intJobsID)
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	
	ORDER BY	
			d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN

		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck @intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric @intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century @intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck @intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

EXEC sp_ec_codecheck_productsid		@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

EXEC sp_ec_dup_productsid_emp 		@intJobsID, @vcTableName, 'SSN', 'ProductsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition 	@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition 	@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

EXEC sp_ec_eligibility 				@intEmployersID, @intJobsID, @vcTableName, 'RecordID'

-- EXEC sp_ec_coverage_levels5 		@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'


-------------------------------------------------------------------
-- 'BAFFInDependents'
-------------------------------------------------------------------
-- Temporary fix for IsBeneficiary field
-- Customer sending nulls
-- HTB 12/20/2001
UPDATE	BAFFInDependents
SET		IsBeneficiary = '2'
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		IsBeneficiary IS NULL

SET @vcTableName = 'BAFFInDependents'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID IN (-1, @intJobsID)
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck @intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric @intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century @intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck @intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

EXEC sp_ec_ssn @intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_dep_ssn @intJobsID, @vcTableName, 'EmployeeSSN', 'SSN'

EXEC sp_ec_state @intEmployersID, @intJobsID, @vcTableName, 'State'

EXEC sp_ec_email @intJobsID, @vcTableName, 'Email'

EXEC sp_ec_dependentfirstname @intJobsID, @vcTableName
EXEC sp_ec_dependentgender @intJobsID, @vcTableName
EXEC sp_ec_dependentdob @intJobsID, @vcTableName
EXEC sp_ec_dependentaddress @intJobsID, @vcTableName
EXEC sp_ec_deprelationid @intJobsID, @vcTableName

-- phone check
EXEC sp_ec_phone @intJobsID, @vcTableName, 'HomePhone'
EXEC sp_ec_phone @intJobsID, @vcTableName, 'WorkPhone'

EXEC sp_ec_codecheck_dependentrelationid_precept 	@intEmployersID, @intJobsID, @vcTableName, 'DependentRelationID'

-------------------------------------------------------------------
-- 'BAFFInDependentCoverage'
-------------------------------------------------------------------
-- Coverage Change Date
UPDATE	dc
SET		CoverageChangeDate = CoverageBeginDate
FROM	BAFFInDependentCoverage AS dc
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		CoverageChangeDate IS NULL

/*
-- OptionsID
DELETE
FROM	BAFFInDependentCoverage
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		OptionsID = 'EI'
*/

SET @vcTableName = 'BAFFInDependentCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	
	FROM	mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID IN (-1, @intJobsID)
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	
	ORDER BY	
			d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck @intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric @intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century @intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck @intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

EXEC sp_ec_codecheck_productsid		@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

EXEC sp_ec_dup_productsid_dep 		@intJobsID, @vcTableName, 'DependentsID', 'ProductsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

EXEC sp_br_Init_HasCOB @intEmployersID, @intJobsID, @vcTableName, 'HasCOB', '0'

EXEC sp_ec_dep_option @intEmployersID, @intJobsID, @vcTableName, 'OptionsID'

-- This has to be execute after sp_ec_dep_option stored procedure !!!!!
EXEC sp_ec_dep_product @intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- Coverage Levels
-- EXEC sp_ec_coverage_levels @intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
-- EXEC sp_ec_coverage_levels2 @intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
-- EXEC sp_ec_coverage_levels3 @intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-------------------------------------------------------------------
-- 'BAFFInBeneficiaryPercentage'
-------------------------------------------------------------------
/*
-- OptionsID
DELETE
FROM	BAFFInBeneficiaryPercentage
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		OptionsID = 'EI'
*/

SET @vcTableName = 'BAFFInBeneficiaryPercentage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	
	FROM	mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID IN (-1, @intJobsID)
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck @intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric @intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century @intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck @intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor


/*************************************************************************
CONVERSION
*************************************************************************/
-- Convert EmployersLocationName
UPDATE	e
SET		EmployersLocationName = el.EmployersLocationID
FROM	BAFFInEmployees AS e
			INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
			INNER JOIN camEmployersLocation AS el ON ce.EmployersID = el.EmployersID
				AND e.EmployersLocationName = el.EmployerKey
WHERE	e.mapEmployersID = @intEmployersID
AND		e.mapJobsID = @intJobsID

-- Convert ClassID
UPDATE	e
SET		ClassID = cc.eeClassID
FROM	BAFFInEmployees AS e
			INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
			INNER JOIN camClasses AS cc ON cc.EmployersID = ce.EmployersID
				AND cc.EmployerKey = e.ClassID
WHERE	e.mapEmployersID = @intEmployersID
AND		e.mapJobsID = @intJobsID

-- Convert PayCycleID
UPDATE	E
SET		PayCycleID = CPC.PayCycleID
FROM		BAFFInEmployees AS E
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(E.mapEmployersID AS VARCHAR)
			INNER JOIN camPayCycle AS CPC ON CPC.EmployersID = CE.EmployersID
				AND CPC.EmployerKey = E.PayCycleID
WHERE	E.mapEmployersID = @intEmployersID
AND		E.mapJobsID = @intJobsID

-- Update SalutationID field with '0' if it is null
UPDATE	BAFFInEmployees
SET		SalutationID = '0'
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		SalutationID IS NULL

-- Update COBRAFlag field with '0' if it is null
UPDATE	BAFFInEmployees
SET		COBRAFlag = '0'
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		COBRAFlag IS NULL

-- Adjusted Hire Date
UPDATE	BAFFInEmployees
SET		AdjustedHireDate = HireDate
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		AdjustedHireDate IS Null

-- Set Defaults Values for OrgFields
/*
UPDATE	BAFFInEmployees
SET		OrgField1ID = '2'
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		OrgField1ID IS Null
*/
UPDATE	BAFFInEmployees
SET		OrgField2ID = 'N - EE Prior Medical'
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		OrgField2ID IS Null

UPDATE	BAFFInEmployees
SET		OrgField3ID = 'N - EE Maintain Other Medical'
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		OrgField3ID IS Null

UPDATE	BAFFInEmployees
SET		OrgField4ID = 'N/A'
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		OrgField4ID IS Null

UPDATE	BAFFInEmployees
SET		OrgField5ID = 'N/A'
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		OrgField5ID IS Null

UPDATE	BAFFInEmployees
SET		OrgField6ID = 'N'
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		OrgField6ID IS Null


EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField1ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField2ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField3ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField4ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField5ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField6ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField7ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField8ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField9ID', ''

exec sp_Conversion @intEmployersID, @intJobsID, 'BAFFInEmployees'

-- Convert ProductsID
UPDATE	ec
SET		ProductsID = prd.ProductsID
FROM		BAFFInEmployeeCoverage AS ec
				INNER JOIN camEmployers AS e ON e.EmployerKey = ec.mapEmployersID
				INNER JOIN camProducts AS prd ON prd.EmployersID = e.EmployersID
					AND ec.ProductsID = prd.EmployerKey
WHERE	ec.mapEmployersID = @intEmployersID
AND		ec.mapJobsID = @intJobsID

-- Convert OptionsID
UPDATE	ec
SET		OptionsID = o.OptionsID
FROM		BAFFInEmployeeCoverage AS ec
				INNER JOIN camEmployers AS e ON e.EmployerKey = ec.mapEmployersID
				INNER JOIN camOptions AS o ON o.EmployersID = e.EmployersID
					AND o.ProductsID = ec.ProductsID
					AND ec.OptionsID = o.EmployerKey
WHERE	ec.mapEmployersID = @intEmployersID
AND		ec.mapJobsID = @intJobsID

-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage'


-- Convert ProductsID
UPDATE	ec
SET		ProductsID = prd.ProductsID
FROM		BAFFInPendingEmployeeCoverage AS ec
				INNER JOIN camEmployers AS e ON e.EmployerKey = ec.mapEmployersID
				INNER JOIN camProducts AS prd ON prd.EmployersID = e.EmployersID
					AND ec.ProductsID = prd.EmployerKey
WHERE	ec.mapEmployersID = @intEmployersID
AND		ec.mapJobsID = @intJobsID

-- Convert OptionsID
UPDATE	ec
SET		OptionsID = o.OptionsID
FROM		BAFFInPendingEmployeeCoverage AS ec
				INNER JOIN camEmployers AS e ON e.EmployerKey = ec.mapEmployersID
				INNER JOIN camOptions AS o ON o.EmployersID = e.EmployersID
					AND o.ProductsID = ec.ProductsID
					AND ec.OptionsID = o.EmployerKey
WHERE	ec.mapEmployersID = @intEmployersID
AND		ec.mapJobsID = @intJobsID

-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFInPendingEmployeeCoverage'


-- according to Joelle, in order for all the dependents to show up as
-- possible beneficiaries on the 2002 beneficiary list, they must have the
-- beneficiary flag changed to code 3(Both). Would you please map dependents
-- with Beneficiary flag of 2(Dependent only) to 3(Both)
UPDATE	BAFFInDependents
SET		IsBeneficiary = '3'
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		IsBeneficiary = '2'

-- Please change the mapping to assign a marital status of "unknown" for employee's dependents
UPDATE	BAFFIndependents
SET		MaritalStatusID = 7		-- Unknown
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		MaritalStatusID IS NULL

-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFIndependents'


-- Convert ProductsID
UPDATE	dc
SET		ProductsID = prd.ProductsID
FROM		BAFFInDependentCoverage AS dc
				INNER JOIN camEmployers AS e ON e.EmployerKey = dc.mapEmployersID
				INNER JOIN camProducts AS prd ON e.EmployersID = prd.EmployersID
					AND dc.ProductsID = prd.EmployerKey

WHERE	dc.mapEmployersID = @intEmployersID
AND		dc.mapJobsID = @intJobsID

-- Convert OptionsID
UPDATE	dc
SET		OptionsID = o.OptionsID
FROM		BAFFInDependentCoverage AS dc
				INNER JOIN camEmployers AS e ON e.EmployerKey = dc.mapEmployersID
				INNER JOIN camOptions AS o ON e.EmployersID = o.EmployersID
					AND o.ProductsID = dc.ProductsID
					AND dc.OptionsID = o.EmployerKey
WHERE	dc.mapEmployersID = @intEmployersID
AND		dc.mapJobsID = @intJobsID

-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFInDependentCoverage'


-- Convert ProductsID
UPDATE	bp
SET		ProductsID = prd.ProductsID
FROM		BAFFInBeneficiaryPercentage AS bp
				INNER JOIN camEmployers AS e ON e.EmployerKey = bp.mapEmployersID
				INNER JOIN camProducts AS prd ON e.EmployersID = prd.EmployersID
					AND bp.ProductsID = prd.EmployerKey
WHERE	bp.mapEmployersID = @intEmployersID
AND		bp.mapJobsID = @intJobsID

-- Convert OptionsID
UPDATE	bp
SET		OptionsID = o.OptionsID
FROM		BAFFInBeneficiaryPercentage AS bp
				INNER JOIN camEmployers AS e ON e.EmployerKey = bp.mapEmployersID
				INNER JOIN camOptions AS o ON e.EmployersID = o.EmployersID
					AND o.ProductsID = bp.ProductsID
					AND bp.OptionsID = o.EmployerKey
WHERE	bp.mapEmployersID = @intEmployersID
AND		bp.mapJobsID = @intJobsID

-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFInBeneficiaryPercentage'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck	@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
EXEC sp_ec_CoverageLevelCheck_DI_Cancer	@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate

EXEC sp_ec_DC_no_DP				@intEmployersID, @intJobsID, 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'ProductsID', 'OptionsID', 'SSN', 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM				@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInDependents', 'SSN', 'EmployeeSSN'
EXEC sp_ec_EC_no_EM				@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInEmployeeCoverage', 'SSN'


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID
exec sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID
exec sp_populate_Dependents 				@intEmployersID, @intJobsID
exec sp_populate_DependentCoverage 			@intEmployersID, @intJobsID
exec sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID


/*************************************************************************
UPDATE ERROR TABLE NAME
*************************************************************************/
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'DIGITAL_M01_' + CONVERT(varchar, GetDate(), 112) + '_err.html'
WHERE 	mapJobsID = @intJobsID
	

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


GO
dba.stagetodbo
go
