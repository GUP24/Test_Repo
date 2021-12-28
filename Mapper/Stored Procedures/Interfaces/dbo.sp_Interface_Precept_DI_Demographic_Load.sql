create procedure stage.sp_Interface_Precept_DI_Demographic_Load(	@intEmployersID as  int,
																	@intJobsID 		as int)



AS

/******************************************************************
Purpose :   This Proc will process most of the information for sp_Interface_Precept_DI_Demographic_Load

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui	02/22/2002

History:	Hung Bui	02/22/2002		Created	
			Hung Bui	03/06/2002		Modified
										Added code to set Salary2Value to Salary1Value 
										Encrypt
			Hung Bui	05/03/2002		Modified
										Added code to set all Null ClassDate to FileDateTime
			Hung Bui	05/10/2002		Modified
										Added code for 4.0
										Added code to set AddressChangeDate, LocationChangeDate to
										BAFFInHeader.FileCreationDateTime if fields are nulls
			Hung Bui	05/24/2002		eeMaritalStatusID is no longer 7 == Unknown.
										We should use 0 instead
*******************************************************************/

DECLARE @intLogLoadID			int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)

DECLARE @intTestMode			int
DECLARE @intCampusEmployersID	int
DECLARE @intNextYearMode		int

DECLARE @iRuleID				int

DECLARE @vcTableName 			varchar(50)
DECLARE @vcFieldName 			varchar(50)

DECLARE	@dteMaxDate				smalldatetime
DECLARE @dtFileDateTime 		smalldatetime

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
/*
UPDATE	e
SET		ClassDate = HireDate
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ClassDate IS NULL
*/

-- Get BAFFInHeader.FileCreationDateTime for job
SELECT	@dtFileDateTime = CAST(LEFT(FileCreationDateTime, 10) AS smalldatetime)
FROM	BAFFInHeader
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID

-- HTB CODECHANGE 05/03/2002
UPDATE	e
SET		ClassDate = @dtFileDateTime
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ClassDate IS NULL

-- MaritalStatusID
/*
UPDATE	e
SET		MaritalStatusID = '7'
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		((MaritalStatusID IS NULL) OR (MaritalStatusID = '0'))
*/

UPDATE	e
SET		MaritalStatusID = '0'
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		MaritalStatusID IS NULL

-- Salary2Value
UPDATE	e
SET		Salary2Value = Salary1Value
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		Salary2Value IS NULL

-- HTB CODECHANGE 20020510
UPDATE	e
SET		AddressChangeDate = @dtFileDateTime
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		AddressChangeDate IS NULL

UPDATE	e
SET		LocationChangeDate = @dtFileDateTime
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		LocationChangeDate IS NULL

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
			on d.mapJobsID = @intJobsID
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
*/

EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField1ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField2ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField3ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField4ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField5ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField6ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField7ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField8ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField9ID', ''

EXEC sp_Conversion @intEmployersID, @intJobsID, 'BAFFInEmployees'


/*************************************************************************
BUSINESS RULES
*************************************************************************/


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID


/*************************************************************************
UPDATE ERROR TABLE NAME
*************************************************************************/
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'DIGITAL_P01_' + CONVERT(varchar, GetDate(), 112) + '_err.html'
WHERE 	mapJobsID = @intJobsID
	

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


go
dba.stagetodbo
go
