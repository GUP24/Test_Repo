/******** File 			-	sp_Interface_Ford_DonDavis_Census_Load.sql	******** 
 ******** Created By   	- 	Hung Bui									******** 
 ******** Date 			- 	02/28/2002									********/
   
/***************************************************************   
****************************************************************
****************************************************************
MAKE SURE YOU REMOVE ALL THE $ IN THIS TEMPLATE
****************************************************************
****************************************************************
***************************************************************/

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Ford_DonDavis_Census_Load]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Ford_DonDavis_Census_Load]
GO

CREATE PROCEDURE dbo.sp_Interface_Ford_DonDavis_Census_Load(@intEmployersID as int,
															@intJobsID 		as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for loading Don Davis Ford data onto
			Mapper's BAFF tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		02/28/2002

History:	Hung Bui		02/28/2002		Created	
		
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
	SET @intEmployersID = 55		
	SET @intJobsID = 212		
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
EXEC sp_DATAIN_Ford_DonDavis_Census_Load	@intEmployersID, @intJobsID, @intLogLoadID

EXEC sp_copy_BAFFIn_Tables 					@intEmployersID, @intJobsID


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

-- MaritalStatusID
UPDATE	e
SET		MaritalStatusID = '7'
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		((MaritalStatusID IS NULL) OR (MaritalStatusID = '0'))

-- We have to convert PersonStatus ID here because it is being used below
UPDATE	e
SET		PersonStatusID = 
			CASE PersonStatusID
				WHEN 'T' THEN '1'
				WHEN 'A' THEN '14'
				ELSE 'X'
			END
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID

-- PersonStatusID - Don't load those with status that is not Active ('A')
UPDATE	e
SET		ErrorFlag = 1
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		PersonStatusID != '14'
AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)

-- ClassDate
UPDATE	e
SET		ClassDate = HireDate
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ClassDate IS NULL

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

-- Rolling up the costs for Whole Life product
-- PayPeriodCost
UPDATE	ec
SET		PayPeriodCost = 
			(SELECT CAST(SUM(CAST(iec.[PAY_PERIOD_PREMIUM] AS Money)) AS VARCHAR)
			FROM	DataInDonDavisFordCovg AS iec 
			WHERE	iec.mapEmployersID = ec.mapEmployersID
			AND 	iec.mapJobsID = ec.mapJobsID 
			AND 	iec.[EMPLOYEE_SSN] = ec.SSN
			AND 	iec.[CATEGORY_EMPLOYER_CODE] = ec.[ProductsID]
			)
FROM	BAFFInEmployeeCoverage AS ec
WHERE	ec.[mapEmployersID] = ec.[mapEmployersID]
AND 	ec.[mapJobsID] = ec.[mapJobsID] 
AND		ec.[ProductsID] = '27'
				
-- Volume
UPDATE	ec
SET		Volume = 
			(SELECT CAST(SUM(CAST(iec.[VOLUME] AS Money)) AS VARCHAR)
			FROM	DataInDonDavisFordCovg AS iec 
			WHERE	iec.[mapEmployersID] = ec.[mapEmployersID]
			AND 	iec.[mapJobsID] = ec.[mapJobsID]
			AND 	iec.[EMPLOYEE_SSN] = ec.SSN
			AND 	iec.[CATEGORY_EMPLOYER_CODE] = ec.[ProductsID]
			)
FROM	BAFFInEmployeeCoverage AS ec
WHERE	ec.[mapEmployersID] = @intEmployersID
AND		ec.[mapJobsID] = @intJobsID
AND		ec.[ProductsID] = '27'

-- Convert ProductsID
UPDATE	ec
SET		ProductsID = prd.ProductsID
FROM	BAFFInEmployeeCoverage AS ec
			INNER JOIN camEmployers AS e ON e.EmployerKey = ec.mapEmployersID
			INNER JOIN camProducts AS prd ON prd.EmployersID = e.EmployersID
				AND ec.ProductsID = prd.EmployerKey
WHERE	ec.mapEmployersID = @intEmployersID
AND		ec.mapJobsID = @intJobsID

-- Convert OptionsID
UPDATE	ec
SET		OptionsID = o.OptionsID
FROM	BAFFInEmployeeCoverage AS ec
			INNER JOIN camEmployers AS e ON e.EmployerKey = ec.mapEmployersID
			INNER JOIN camOptions AS o ON o.EmployersID = e.EmployersID
				AND o.ProductsID = ec.ProductsID
				AND ec.OptionsID = o.EmployerKey
WHERE	ec.mapEmployersID = @intEmployersID
AND		ec.mapJobsID = @intJobsID

UPDATE	ec
SET		OptionsID = '444'
FROM	BAFFInEmployeeCoverage AS ec
WHERE	ec.mapEmployersID = @intEmployersID
AND		ec.mapJobsID = @intJobsID
AND		ec.ProductsID = '73'					-- Basic Life and AD&D
AND		ec.OptionsID = '99'

-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage'


-- Convert ProductsID
UPDATE	ec
SET		ProductsID = prd.ProductsID
FROM	BAFFInPendingEmployeeCoverage AS ec
			INNER JOIN camEmployers AS e ON e.EmployerKey = ec.mapEmployersID
			INNER JOIN camProducts AS prd ON prd.EmployersID = e.EmployersID
				AND ec.ProductsID = prd.EmployerKey
WHERE	ec.mapEmployersID = @intEmployersID
AND		ec.mapJobsID = @intJobsID

-- Convert OptionsID
UPDATE	ec
SET		OptionsID = o.OptionsID
FROM	BAFFInPendingEmployeeCoverage AS ec
			INNER JOIN camEmployers AS e ON e.EmployerKey = ec.mapEmployersID
			INNER JOIN camOptions AS o ON o.EmployersID = e.EmployersID
				AND o.ProductsID = ec.ProductsID
				AND ec.OptionsID = o.EmployerKey
WHERE	ec.mapEmployersID = @intEmployersID
AND		ec.mapJobsID = @intJobsID

UPDATE	ec
SET		OptionsID = '444'						-- Option 2
FROM	BAFFInPendingEmployeeCoverage AS ec
WHERE	ec.mapEmployersID = @intEmployersID
AND		ec.mapJobsID = @intJobsID
AND		ec.ProductsID = '73'					-- Basic Life and AD&D
AND		ec.OptionsID = '99'						-- Opt Out

-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFInPendingEmployeeCoverage'

-- Please change the mapping to assign a marital status of "unknown" for employee's dependents
UPDATE	BAFFIndependents
SET		MaritalStatusID = 7									-- Unknown
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		MaritalStatusID IS NULL

-- DependentStatusID
UPDATE	D
SET		[DependentStatusID] = 
			CASE [DependentStatusID]
				WHEN 'Y' THEN 	CASE [Title]
									WHEN 'STUDENT' THEN '4'
									ELSE '2'
								END
				ELSE 	CASE [Title]
							WHEN 'STUDENT' THEN '3'
							ELSE '1'
						END					
			END
FROM	[BAFFInDependents] AS D
WHERE	D.[mapEmployersID] = @intEmployersID
AND		D.[mapJobsID] = @intJobsID
AND		D.[IsBeneficiary] = '2'

-- Dependent SSN
UPDATE	D
SET		[SSN] = Null
FROM	[BAFFInDependents] AS D
WHERE	D.[mapEmployersID] = @intEmployersID
AND		D.[mapJobsID] = @intJobsID
AND		LTRIM(RTRIM([SSN])) = '000-00-0000'

-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFIndependents'


-- DependentRelationID
UPDATE	D
SET		[DependentRelationID] = 
			CASE [DependentRelationID]
				WHEN ISNUMERIC([DependentRelationID]) THEN [DependentRelationID]
				ELSE '6'									-- Convert those that have not met any
															-- conversion conditions to '6'
			END
FROM	[BAFFInDependents] AS D
WHERE	D.mapEmployersID = @intEmployersID
AND		D.mapJobsID = @intJobsID
AND		D.[IsBeneficiary] = '1'


-- Business rule for OptionsID
UPDATE	dc
SET		OptionsID = 
			CASE idc.[SEL_STATUS]
				WHEN 'D' THEN '99'
				WHEN 'W' THEN '99'
				ELSE 	CASE idc.[CATEGORY_EMPLOYER_CODE]
							WHEN '8' THEN [COVERAGE_EMPLOYER_CODE]
							WHEN '13' THEN [COVERAGE_EMPLOYER_CODE]
							ELSE [PRODUCT_EMPLOYER_CODE]
						END
			END
FROM	BAFFInDependentCoverage AS dc
			INNER JOIN BAFFInDependents AS d ON d.mapEmployersID = dc.mapEmployersID
				AND d.mapJobsID = dc.mapJobsID
				AND d.DependentsID = dc.DependentsID
			INNER JOIN DataInDonDavisFordCovg AS idc ON idc.mapEmployersID = dc.mapEmployersID
				AND idc.mapJobsID = dc.mapJobsID
				AND	idc.[EMPLOYEE_SSN] = d.[EmployeeSSN]
				AND idc.[DEPENDENT_KEY] = dc.[DependentsID]
				AND idc.[CATEGORY_EMPLOYER_CODE] = dc.[ProductsID]
WHERE	dc.mapEmployersID = @intEmployersID
AND		dc.mapJobsID = @intJobsID

-- Do not load Whole Life product for dependents
UPDATE	DC
SET		[ErrorFlag] = 1
FROM	BAFFInDependentCoverage AS DC
WHERE	DC.[mapEmployersID] = @intEmployersID
AND		DC.[mapJobsID] = @intJobsID
AND		DC.[ProductsID] = '27'

-- Convert ProductsID
UPDATE	dc
SET		ProductsID = prd.ProductsID
FROM	BAFFInDependentCoverage AS dc
			INNER JOIN camEmployers AS e ON e.EmployerKey = dc.mapEmployersID
			INNER JOIN camProducts AS prd ON e.EmployersID = prd.EmployersID
				AND dc.ProductsID = prd.EmployerKey

WHERE	dc.mapEmployersID = @intEmployersID
AND		dc.mapJobsID = @intJobsID

-- Convert OptionsID
UPDATE	dc
SET		OptionsID = o.OptionsID
FROM	BAFFInDependentCoverage AS dc
			INNER JOIN camEmployers AS e ON e.EmployerKey = dc.mapEmployersID
			INNER JOIN camOptions AS o ON e.EmployersID = o.EmployersID
				AND o.ProductsID = dc.ProductsID
				AND dc.OptionsID = o.EmployerKey
WHERE	dc.mapEmployersID = @intEmployersID
AND		dc.mapJobsID = @intJobsID

UPDATE	dc
SET		OptionsID = '444'						-- Option 2
FROM	BAFFInDependentCoverage AS dc
WHERE	dc.mapEmployersID = @intEmployersID
AND		dc.mapJobsID = @intJobsID
AND		dc.ProductsID = '73'					-- Basic Life and AD&D
AND		dc.OptionsID = '99'						-- Opt Out


-- Coverage Change Date
UPDATE	dc
SET		CoverageChangeDate = CoverageBeginDate
FROM	BAFFInDependentCoverage AS dc
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		CoverageChangeDate IS NULL

EXEC sp_br_Init_HasCOB @intEmployersID, @intJobsID, 'BAFFInDependentCoverage', 'HasCOB', '0'

-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFInDependentCoverage'


-- Business rule for OptionsID
UPDATE	bp
SET		OptionsID = 
			CASE idc.[SEL_STATUS]
				WHEN 'D' THEN '99'
				WHEN 'W' THEN '99'
				ELSE 	CASE idc.[CATEGORY_EMPLOYER_CODE]
							WHEN '8' THEN [COVERAGE_EMPLOYER_CODE]
							WHEN '13' THEN [COVERAGE_EMPLOYER_CODE]
							ELSE [PRODUCT_EMPLOYER_CODE]
						END
			END
FROM	BAFFInBeneficiaryPercentage AS bp
			INNER JOIN BAFFInDependents AS d ON d.mapEmployersID = bp.mapEmployersID
				AND d.mapJobsID = bp.mapJobsID
				AND d.DependentsID = bp.DependentsID
			INNER JOIN DataInDonDavisFordCovg AS idc ON idc.mapEmployersID = bp.mapEmployersID
				AND idc.mapJobsID = bp.mapJobsID
				AND	idc.[EMPLOYEE_SSN] = d.[EmployeeSSN]
				AND idc.[DEPENDENT_KEY] = bp.[DependentsID]
				AND idc.[CATEGORY_EMPLOYER_CODE] = bp.[ProductsID]
WHERE	bp.mapEmployersID = @intEmployersID
AND		bp.mapJobsID = @intJobsID

-- Do not load Whole Life product for dependent
UPDATE	BP
SET		[ErrorFlag] = 1
FROM	BAFFInBeneficiaryPercentage AS BP
WHERE	BP.[mapEmployersID] = @intEmployersID
AND		BP.[mapJobsID] = @intJobsID
AND		BP.[ProductsID] = '27'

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
FROM	BAFFInBeneficiaryPercentage AS bp
			INNER JOIN camEmployers AS e ON e.EmployerKey = bp.mapEmployersID
			INNER JOIN camOptions AS o ON e.EmployersID = o.EmployersID
				AND o.ProductsID = bp.ProductsID
				AND bp.OptionsID = o.EmployerKey
WHERE	bp.mapEmployersID = @intEmployersID
AND		bp.mapJobsID = @intJobsID

UPDATE	bp
SET		OptionsID = '444'						-- Option 2
FROM	BAFFInBeneficiaryPercentage AS bp
WHERE	bp.mapEmployersID = @intEmployersID
AND		bp.mapJobsID = @intJobsID
AND		bp.ProductsID = '73'					-- Basic Life and AD&D
AND		bp.OptionsID = '99'						-- Opt Out

-- Convert input code to appropriate code
EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFInBeneficiaryPercentage'


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-------------------------------------------------------------------
-- 'BAFFInEmployees'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInEmployees'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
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
			EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck 			@intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

-- Code check for EmployersLocationName field
EXEC sp_ec_codecheck_employerslocationname1	@intEmployersID, @intJobsID, @vcTableName, 'EmployersLocationName'
EXEC sp_ec_codecheck_classid1 				@intEmployersID, @intJobsID, @vcTableName, 'ClassID'
-- EXEC sp_ec_codecheck_personstatusid			@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_ec_codecheck_paycycleid1			@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'

EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_ssn 							@intJobsID, @vcTableName, 'SSN'

EXEC sp_ec_state 							@intEmployersID, @intJobsID, @vcTableName, 'State'

EXEC sp_ec_email 							@intJobsID, @vcTableName, 'Email'

--EXEC sp_ec_codecheck_OrgFields_PLI 			@intEmployersID, @intJobsID, 1, 9, @vcTableName

EXEC sp_ec_terminationdate 					@intJobsID, @vcTableName, 'TerminationDate'
--EXEC sp_ec_rehiredate 						@intJobsID, @vcTableName, 'AdjustedHireDate'
EXEC sp_ec_retirementdate 					@intJobsID, @vcTableName, 'RetirementDate'
EXEC sp_ec_leaveofabsencedate 				@intJobsID, @vcTableName, 'LeaveOfAbsenceDate'
EXEC sp_ec_deathdate 						@intJobsID, @vcTableName, 'DeathDate'

-- phone check
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'HomePhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'WorkPhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'CellularPhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'Fax'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'DateOfBirth', 			'HireDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'HireDate', 			'ClassDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'HireDate', 			'TerminationDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'HireDate', 			'RetirementDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'HireDate', 			'LeaveOfAbsenceDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'HireDate', 			'DeathDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'TerminationDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'DeathDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'RetirementDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'RetirementDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'LeaveOfAbsenceReturnDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'RetirementDate',	 	'DeathDate'

-- Status change
EXEC sp_br_status_changed_to_active 		@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_death 			@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_leaveofabsence @intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_retirement 	@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_termination 	@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'


-------------------------------------------------------------------
-- 'BAFFInEmployeeCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInEmployeeCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM		mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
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
			EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck 			@intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

EXEC sp_ec_codecheck_productsid1			@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
EXEC sp_ec_dup_productsid_emp 				@intJobsID, @vcTableName, 'SSN', 'ProductsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

EXEC sp_ec_eligibility 						@intEmployersID, @intJobsID, @vcTableName, 'RecordID'


-------------------------------------------------------------------
-- 'BAFFInPendingEmployeeCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInPendingEmployeeCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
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
			EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck 			@intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

EXEC sp_ec_codecheck_productsid1			@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
EXEC sp_ec_dup_productsid_emp 				@intJobsID, @vcTableName, 'SSN', 'ProductsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

EXEC sp_ec_eligibility 						@intEmployersID, @intJobsID, @vcTableName, 'RecordID'


-------------------------------------------------------------------
-- 'BAFFInDependents'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInDependents'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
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
			EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck 			@intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_dep_ssn 						@intJobsID, @vcTableName, 'EmployeeSSN', 'SSN'

EXEC sp_ec_state 							@intEmployersID, @intJobsID, @vcTableName, 'State'
EXEC sp_ec_email 							@intJobsID, @vcTableName, 'Email'

EXEC sp_ec_dependentfirstname 				@intJobsID, @vcTableName
EXEC sp_ec_dependentgender 					@intJobsID, @vcTableName
EXEC sp_ec_dependentdob 					@intJobsID, @vcTableName
--EXEC sp_ec_dependentaddress 				@intJobsID, @vcTableName
EXEC sp_ec_deprelationid 					@intJobsID, @vcTableName

-- phone check
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'HomePhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'WorkPhone'


-------------------------------------------------------------------
-- 'BAFFInDependentCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInDependentCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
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
			EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck 			@intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

EXEC sp_ec_codecheck_productsid1			@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

EXEC sp_ec_dup_productsid_dep 				@intJobsID, @vcTableName, 'DependentsID', 'ProductsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition 			@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

--EXEC sp_br_Init_HasCOB 						@intEmployersID, @intJobsID, @vcTableName, 'HasCOB', '0'

EXEC sp_ec_dep_option 						@intEmployersID, @intJobsID, @vcTableName, 'OptionsID'

-- This has to be execute after sp_ec_dep_option stored procedure !!!!!
EXEC sp_ec_dep_product 						@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'


-------------------------------------------------------------------
-- 'BAFFInBeneficiaryPercentage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInBeneficiaryPercentage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	a.FieldName, d.mapRulesID
	
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
	AND		a.mapFieldFormatsID = d.mapFieldFormatsID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck 			@intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate

EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID'
--EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'ProductsID', 'OptionsID', 'SSN', 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInDependents', 'SSN', 'EmployeeSSN'
EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInEmployeeCoverage', 'SSN'

-- Customized for Don Davis Ford
EXEC sp_br_DonDavis_PayCycleID 	@intEmployersID, @intJobsID, 'BAFFInEmployees', 'PayCycleID'

/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
-- Customize for Don Davis - PayCycleID
update	e
set		errorflag = null
from	baffinemployees as e
where	mapjobsid = @intJobsID
and		errorflag = 1
and		recordid not in
(
select	recordid
from	maperrors
where	mapjobsid = @intJobsID
and		tablename = 'baffinemployees'
and		columnname != 'paycycleid'
)

delete
from	maperrors
where	mapjobsid = @intJobsID
and		tablename = 'baffinemployees'
and		columnname = 'paycycleid'

exec sp_populate_Persons 					@intEmployersID, @intJobsID
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID
exec sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID

update	d
set		errorflag = 1
from	baffindependents as d
where	mapjobsid = @intJobsID
and		d.DateOfBirth = '12/30/1899'
and		errorflag is null

exec sp_populate_Dependents 				@intEmployersID, @intJobsID
exec sp_populate_DependentCoverage 			@intEmployersID, @intJobsID
exec sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID


/*************************************************************************
UPDATE ERROR TABLE NAME
*************************************************************************/
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'DonDavisFord_M01_' + CONVERT(varchar, GetDate(), 112) + '_err.html'
WHERE 	mapJobsID = @intJobsID
	

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	

GO