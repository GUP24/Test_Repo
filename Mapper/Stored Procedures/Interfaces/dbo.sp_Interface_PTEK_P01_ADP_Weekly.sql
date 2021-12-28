CREATE PROCEDURE stage.[sp_Interface_PTEK_P01_ADP_Weekly](	@intEmployersID as int,
															@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for $Name

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui	12/03/2001

History:	Hung Bui	12/03/2001		Created	
			Hung Bui	05/10/2002		Modified
										Added code for 4.0
										Added code to set AddressChangeDate, LocationChangeDate to
										BAFFInHeader.FileCreationDateTime if fields are nulls
			Hung Bui	08/12/2002		Modified
										Remmed out the edit check sp_ec_IllogicalDateCondition
										for HireDate against LeaveOfAbsenceDate
*******************************************************************/

DECLARE @intLogLoadID			int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)
DECLARE @varFileName			varchar(255)
	
DECLARE @intTestMode			int
DECLARE @intCampusEmployersID	int
DECLARE @intNextYearMode		int

DECLARE @iRuleID				int

DECLARE @vcTableName 			varchar(50)
DECLARE @vcFieldName 			varchar(50)

DECLARE @dtFileDateTime 		smalldatetime

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = 1
	SET @intJobsID = 17
*/

SET NOCOUNT ON


/*************************************************************************
Delete Data From BAFFIn Tables
*************************************************************************/
EXEC sp_delete_Inbound_Working_Tables 	@intEmployersID, @intJobsID


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
SELECT 	@intTestMode = TestMode, @intNextYearMode = NextYearMode
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @intJobsID

--PRINT 'TEST MODE = ' + cast(@intTestMode as varchar)


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
SET @dtFileDateTime = GETDATE()

EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, 'PTEK_P01_DATA.XLS', NULL, @dtFileDateTime, NULL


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
EXEC sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@intEmployersID, @intJobsID, @varLSPrefix, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
	
SELECT 	@intCampusEmployersID = EmployersID
FROM 	camEmployers
WHERE 	EmployerKey = @intEmployersID


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information from CLIENT SPECIFIC TABLES to BAFF TABLES
*************************************************************************/
EXEC sp_DATAIN_PTEK_P01_Payroll		@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
Copy Data From BAFFIn Tables To Error Tables
*************************************************************************/
EXEC sp_copy_BAFFIn40_Tables 		@intEmployersID, @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
-- MaritalStatusID
UPDATE	e
SET		MaritalStatusID = '0'
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		MaritalStatusID IS NULL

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

-- Get @dtFileDateTime from mapFileLoadLog table
SELECT	@dtFileDateTime = ISNULL(FileDateTime, GETDATE())
FROM	mapFileLoadLog
WHERE	mapFileLoadLogId = @intLogLoadID

-- ClassDate
UPDATE	e
SET		ClassDate = @dtFileDateTime
FROM	BAFFInEmployees AS e
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		ClassDate IS NULL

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


EXEC sp_ec_codecheck_OrgFields_PLI 	@intEmployersID, @intJobsID, 1, 9, @vcTableName


EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'BAFFInEmployees'


-- Phone field format
EXEC sp_br_FormatPhoneField 		@intEmployersID, @intJobsId, 'BAFFInEmployees',	'WorkPhone'


-- Put nulls in OrgDate3 field if it is blanks
UPDATE	BAFFInEmployees
SET		OrgDate3 = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(OrgDate3))) = 0

-- Put nulls in TerminationDate field if it is blanks
UPDATE	BAFFInEmployees
SET		TerminationDate = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(TerminationDate))) = 0

-- Put nulls in HomePhone field if it is blanks
UPDATE	BAFFInEmployees
SET		HomePhone = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(HomePhone))) = 0

-- Put nulls in WorkPhone field if it is blanks
UPDATE	BAFFInEmployees
SET		WorkPhone = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(WorkPhone))) = 0

-- Put nulls in CellularPhone field if it is blanks
UPDATE	BAFFInEmployees
SET		CellularPhone = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(CellularPhone))) = 0

-- Put nulls in Fax field if it is blanks
UPDATE	BAFFInEmployees
SET		Fax = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(Fax))) = 0

-- Put AdjustedHireDate into HireDate if AdjustedHireDate is not null and > HireDate
UPDATE	BAFFInEmployees
SET		HireDate = AdjustedHireDate
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		AdjustedHireDate IS NOT Null
AND		CAST(AdjustedHireDate AS datetime) > CAST(HireDate AS datetime) 

-- Update TerminationDate = Null where AdjustedHireDate or HireDate > TerminationDate
UPDATE	BAFFInEmployees
SET		TerminationDate = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		TerminationDate IS Null
AND		(
		CAST(AdjustedHireDate AS datetime) > CAST(TerminationDate AS datetime) 
		OR CAST(HireDate AS datetime) > CAST(TerminationDate AS datetime) 
		)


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


EXEC sp_ec_ssn @intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_ssn @intJobsID, @vcTableName, 'SSN'

EXEC sp_ec_state @intEmployersID, @intJobsID, @vcTableName, 'State'

EXEC sp_ec_email @intJobsID, @vcTableName, 'Email'

-- EXEC sp_ec_codecheck_OrgFields_PLI @intEmployersID, @intJobsID, 1, 9, @vcTableName

-- phone check
EXEC sp_ec_phone @intJobsID, @vcTableName, 'HomePhone'
EXEC sp_ec_phone @intJobsID, @vcTableName, 'WorkPhone'
EXEC sp_ec_phone @intJobsID, @vcTableName, 'CellularPhone'
EXEC sp_ec_phone @intJobsID, @vcTableName, 'Fax'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- Status change
EXEC sp_br_status_changed_to_active 		@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_death 			@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_leaveofabsence @intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_retirement 	@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_termination 	@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'DateOfBirth', 			'HireDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'HireDate', 			'ClassDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'HireDate', 			'TerminationDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'HireDate', 			'RetirementDate'

-- HTB CODECHANGE 08/12/2002
-- EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'HireDate', 			'LeaveOfAbsenceDate'

EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'HireDate', 			'DeathDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'TerminationDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'DeathDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'RetirementDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'RetirementDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 	'LeaveOfAbsenceReturnDate'
EXEC sp_ec_IllogicalDateCondition @intJobsID, @vcTableName, 'RetirementDate',	 	'DeathDate'

EXEC sp_ec_terminationdate @intJobsID, @vcTableName, 'TerminationDate'
-- EXEC sp_ec_rehiredate @intJobsID, @vcTableName, 'AdjustedHireDate'
EXEC sp_ec_retirementdate @intJobsID, @vcTableName, 'RetirementDate'
EXEC sp_ec_leaveofabsencedate @intJobsID, @vcTableName, 'LeaveOfAbsenceDate'
EXEC sp_ec_deathdate @intJobsID, @vcTableName, 'DeathDate'

-- Code check for EmployersLocationName field
EXEC sp_ec_codecheck_employerslocationname 	@intEmployersID, @intJobsID, @vcTableName, 'EmployersLocationName'
EXEC sp_ec_codecheck_classid 				@intEmployersID, @intJobsID, @vcTableName, 'ClassID'
-- EXEC sp_ec_codecheck_personstatusid			@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_ec_codecheck_paycycleid				@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'

-- EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField1ID', 'Department ID'
-- EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField2ID', 'Job Code'
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField1ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField2ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField3ID', ''
EXEC sp_br_OrgFieldsValues @intEmployersID, @intJobsID, 'BAFFInEmployees', 'OrgField5ID', ''


/*************************************************************************
POPULATE MAPPER PERSONS TABLE
*************************************************************************/
exec sp_populate_Persons @intEmployersID, @intJobsID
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
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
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
