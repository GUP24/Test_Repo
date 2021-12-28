create procedure stage.sp_Interface_PLIC_C01_UHC (@intEmployersID as  int,
						@intJobsID as int
						)



AS

/******************************************************************
Purpose :   This Proc will process most of the information for C01 UHC

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		11/13/2001

History:	
		
*******************************************************************/

DECLARE @intErrorCode 		int 
DECLARE @intLogLoadID		int

DECLARE @dteForSP		smalldatetime

DECLARE @dteBeginDate		smalldatetime
DECLARE	@dteEndDate		smalldatetime
DECLARE @intCountParticipant	int
DECLARE @intCountDependent	int

DECLARE @varLSServerName	varchar(255)
DECLARE @varLSDatabaseName	varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix		varchar(255)

DECLARE @varSQL			varchar(8000)
DECLARE @varFileName		varchar(255)

DECLARE @intPersonsID		int

DECLARE @intTestMode		int

DECLARE @intCampusEmployersID	int
DECLARE @intNextYearMode	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 49
	SET @intJobsID = 105
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE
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
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID,@intJobsID,NULL,NULL,NULL,NULL



/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE mapErrors
WHERE mapJobsID = @intJobsID


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT ,@varLSServerName OUTPUT,@varLSDatabaseName OUTPUT,@intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT
IF @intLSCurrentDatabase = 1
	SET @varLSPrefix = ''
ELSE	
	SET @varLSPrefix = '[' + @varLSServerName + '].[' + @varLSDatabaseName + '].[dbo].'
	

/*************************************************************************
GET CAMPUS TABLES

******* YOU NEED TO GET THE TRUE EMPLOYERID FROM CAMPUS TO BE USED WITH CONSOLIDATE **********

*************************************************************************/
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	
										@intEmployersID, 
										@intJobsID, 
										@varLSPrefix, 
			     						@intEmployers 				= 1,
			     						@intEmployersLocation		= 1,
			     						@intProducts				= 1,
			     						@intOptions					= 1,
			     						@intOrgFieldsValues			= 1,
			     						@intPayCycleAndCalendar		= 1,
			     						@intClassesOptions 			= 0,
			     						@intClasses 				= 1,
			     						@inteePersonStatus 			= 0,
			     						@intNegativesOptions 		= 0,
			     						@inteeCoverageLevels 		= 0,
			     						@intOptionsCoverageLevels 	= 0,
										@inteeEvents 				= 0,
										@inteeElectionType 			= 0,
										@inteeDependentRelation 	= 0

	
SELECT @intCampusEmployersID = EmployersID
FROM camEmployers
WHERE EmployerKey = @intEmployersID


/*************************************************************************
BUSINESS RULES
SP Run from Production Server
*************************************************************************/


/*************************************************************************
CAMPUS CLONE TABLES
Load the PersonCampus, PersonCoverageCampus.... Tables
*************************************************************************/
EXEC sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 		@intEmployersID, @intJobsID, @intLogLoadID
EXEC sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
CONSOLIDATE CAMPUS TABLES
*************************************************************************/
/*************************************************************************
	CAMPUS CLONE TABLES
	Get the Consolidated Tables 

	** Get either the Consolidated Tables or the Normal Tables
		We put the Consolidate SP Next to the Pull to minimize risk
		of other processes stepping on each other
*************************************************************************/
-- *************   Consolidate PersonCoverage   ****************
SET @dteForSP = GetDate()

IF @intNextYearMode = 2
	SET @dteForSP = '1/1/' + CAST(YEAR(GETDATE()) + 1 AS varchar)
	
SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)
EXEC (@varSQL)
-- *************   Pull Data    ****************
EXEC sp_dt_Out_GetCampusConsolidatedPerCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
--EXEC sp_dt_Out_GetCampusPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID

-- *************   Consolidate DependentCoverage  ****************
SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)
EXEC (@varSQL)
-- *************   Pull Data    ****************
EXEC sp_dt_Out_GetCampusConsolidatedDepCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
--EXEC sp_dt_Out_GetCampusDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID


IF @intNextYearMode = 1
	BEGIN
	EXEC sp_dt_Out_GetCampusNextYearPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID
	EXEC sp_dt_Out_GetCampusNextYearDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
	END


/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
--exec sp_dt_Out_MapperCampusToMapper 	@intEmployersID, @intJobsID, 1, 1, 1, 1
exec sp_dt_Out_MapperCampusToMapper40 	@intEmployersID, @intJobsID, 1, 1, 1, 1



/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_PLIC_C01_UHC	@intEmployersID, @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
/***********************************************************************
Change the Members Covered Code for the Dead People
***********************************************************************/	
UPDATE 	DataOutPLICC01UHCDetail 
SET	MembersCoveredCode1 = 'A'
WHERE	MembersCoveredCode1 = '4'
AND	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	PersonsID IN (
		Select 	PersonsID
		FROM 	DataOutPLICC01UHCDetail 
		WHERE	eeDependentRelationID = 2
		AND	mapEmployersID = @intEmployersID
		AND	mapJobsID = @intJobsID)
		
UPDATE 	DataOutPLICC01UHCDetail 
SET	MembersCoveredCode1 = 'B'
WHERE	MembersCoveredCode1 = '4'
AND	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	PersonsID IN (
		Select 	PersonsID
		FROM 	DataOutPLICC01UHCDetail 
		WHERE	eeDependentRelationID != 2
		AND	mapEmployersID = @intEmployersID
		AND	mapJobsID = @intJobsID)
		

UPDATE 	DataOutPLICC01UHCDetail 
SET	MembersCoveredCode1 = '6'
WHERE	MembersCoveredCode1 IN ('19','28')
AND	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	PersonsID IN (
		Select 	PersonsID
		FROM 	DataOutPLICC01UHCDetail 
		WHERE	eeDependentRelationID = 2
		AND	mapEmployersID = @intEmployersID
		AND	mapJobsID = @intJobsID)


UPDATE 	DataOutPLICC01UHCDetail 
SET	MembersCoveredCode1 = 'C'
WHERE	MembersCoveredCode1 IN ('19','28')
AND	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	PersonsID IN (
		Select 	PersonsID
		FROM 	DataOutPLICC01UHCDetail 
		WHERE	eeDependentRelationID != 2
		AND	mapEmployersID = @intEmployersID
		AND	mapJobsID = @intJobsID)

--Conversion Table
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail'

/*
--Do the Coverage Conversions
UPDATE UHC1
SET MembersCoveredCode1 = '6'
FROM DataOutPLICC01UHCDetail UHC1 
	INNER JOIN DataOutPLICC01UHCDetail UHC2 ON UHC1.PersonsID = UHC2.PersonsID
WHERE (UHC1.eeCoverageLevelsID IN (19,28)
	OR UHC1.MembersCoveredCode1 IN ('7','8'))
	AND UHC2.RecordType = 'D'
	AND UHC2.eeDependentRelationID IN (2,8)

UPDATE DataOutPLICC01UHCDetail
SET MembersCoveredCode1 = 'C'
WHERE eeCoverageLevelsID IN (19,28)
	OR MembersCoveredCode1 IN ('7','8')
*/


--Update Employee Records
UPDATE 	UHC1
SET	MembersCoveredCode1 = UHC2.MembersCoveredCode1
FROM	DataOutPLICC01UHCDetail UHC1
	INNER JOIN DataOutPLICC01UHCDetail UHC2 ON UHC1.PersonsID = UHC2.PersonsID
WHERE	UHC1.MembersCoveredCode1 = '14'
AND	UHC1.RecordType = 'E'
AND	UHC2.RecordType = 'D'
AND	UHC1.mapEmployersID = @intEmployersID
AND	UHC1.mapJobsID = @intJobsID
AND	UHC2.mapEmployersID = @intEmployersID
AND	UHC2.mapJobsID = @intJobsID

UPDATE 	DataOutPLICC01UHCDetail
SET 	RelationshipCode = 'SS'
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	RecordType = 'D'
AND	eeDependentRelationID IN (2,8)
AND	PersonsID IN (
			Select	PersonsID
			FROM 	DataOutPLICC01UHCDetail
			WHERE	mapEmployersID = @intEmployersID
			AND	mapJobsID = @intJobsID
			AND	StatusCode1 = 'S'
			)

UPDATE 	DataOutPLICC01UHCDetail
SET	ForiegnAddressInd = 'F'
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	State = 'F'

/*************************************************************************
BUSINESS RULES
*************************************************************************/





/*************************************************************************
EDIT CHECKS
*************************************************************************/
--Error Deps that have an alternative option (Org5) and are not thr right Dep Relation
UPDATE	DataOutPLICC01UHCDetail
SET	ErrorFlag = 1
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	RecordType = 'D'
AND	OrgField5 = '1'
AND	eeDependentRelationID NOT IN ('2','8')

UPDATE	DataOutPLICC01UHCDetail
SET	ErrorFlag = 1
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	RecordType = 'D'
AND	OrgField5 = '3'
AND	eeDependentRelationID IN ('2','8')


--Error Employee's that are Dead, and Don't have any Dependents
UPDATE	DataOutPLICC01UHCDetail
SET	ErrorFlag = 1
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	StatusCode1 = 'S'
AND	PersonsID NOT IN (
		Select 	PersonsID
		FROM 	DataOutPLICC01UHCDetail 
		WHERE	eeDependentRelationID IS NOT NULL
		AND	mapEmployersID = @intEmployersID
		AND	mapJobsID = @intJobsID)


--Identify the people whose CoverageBeginDate > CoverageEndDate

-- Flag people that were termd more than 3 months ago


/*
--Check Dependents with NO SSN
Update $TableNameSubscriber
SET ErrorFlag = 1
WHERE RecordSource = 'D' AND SSN IS NULL AND mapJobsID = @intJobsID

INSERT INTO mapErrors
Select mapJobsID, 50000, RecordID, 'SSN', '$TableNameSubscriber', NULL, 'E', 0,1
FROM $TableNameSubscriber
WHERE RecordSource = 'D' AND SSN IS NULL AND mapJobsID = @intJobsID
*/


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'EmployeeID'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'MemberSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'XREFPayeeSSN'

--Do the Date Change of out Date Fields
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'CoverageStartDate', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'OrgDate2', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'OrgDate3', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'DatePolicyNumber', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'DatePlanVariation', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'DateReportingCode', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'DateStatusCode', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'DateMembersCoveredCode', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'DateZipcode', 101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'ResolvedCoverageStartDate', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'ResolvedCoverageEndDate', 101

--Perform Date Change for the items that are going to be on the outbound file
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'MemberBirthDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'EmployementDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'RetirementDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'DeathDate', 999

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'CoverageStartDate1', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'CoverageStopDate1', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'PrimaryPhysicianStartDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'PrimaryPhysicianStopDate', 999

--Get the ZipCode Extension
UPDATE DataOutPLICC01UHCDetail
SET ZipCodeExtension = SUBSTRING(ZipCodeExtension,6,5)
WHERE LEN(ZipCodeExtension)>5

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'ZipCodeExtension', '-', NULL

exec sp_br_JobReplaceField	@intEmployersID, @intJobsID,'%',' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID,'''',' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID,',',' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID,'.',' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID,';',' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID,':',' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID,'-',' '
exec sp_br_JobReplaceField	@intEmployersID, @intJobsID,'_',' '

exec sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID,'UPPER'

/*
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'StreetAddress2', 'APTNO', '#'
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'StreetAddress2', 'APT NO', '#'
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC01UHCDetail', 'StreetAddress2', 'APT', '#'
*/

--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, @intJobsID



/****************************************************************************
Get the Survising Spouse information in the Employee Record if they are dead
****************************************************************************/	
UPDATE 	UHC1
SET	XREFPayeeInd = 'S',
	XREFPayeeLastName = UHC2.MemberLastName,
	XREFPayeeFirstName = UHC2.MemberFirstName,
	XREFPayeeSSN = CASE UHC2.MemberSSN
				WHEN '00000000000' THEN UHC2.EmployeeID
				ELSE UHC2.MemberSSN
			END
FROM	DataOutPLICC01UHCDetail UHC1
	INNER JOIN DataOutPLICC01UHCDetail UHC2 ON UHC1.PersonsID = UHC2.PersonsID
WHERE	UHC1.mapEmployersID = @intEmployersID
AND	UHC2.mapEmployersID = @intEmployersID
AND	UHC1.mapJobsID = @intJobsID
AND	UHC2.mapJobsID = @intJobsID
AND	UHC1.StatusCode1 = 'S'
AND	UHC1.RecordType = 'E'
AND	UHC2.RecordType = 'D'
AND	UHC1.MembersCoveredCode1 IN ('A','6')
AND	UHC2.eeDependentRelationID IN (2,8)

UPDATE 	UHC1
SET	XREFPayeeInd = 'D',
	XREFPayeeLastName = UHC2.MemberLastName,
	XREFPayeeFirstName = UHC2.MemberFirstName,
	XREFPayeeSSN = CASE UHC2.MemberSSN
				WHEN '00000000000' THEN UHC2.EmployeeID
				ELSE UHC2.MemberSSN
			END
FROM	DataOutPLICC01UHCDetail UHC1
	INNER JOIN DataOutPLICC01UHCDetail UHC2 ON UHC1.PersonsID = UHC2.PersonsID
WHERE	UHC1.mapEmployersID = @intEmployersID
AND	UHC2.mapEmployersID = @intEmployersID
AND	UHC1.mapJobsID = @intJobsID
AND	UHC2.mapJobsID = @intJobsID
AND	UHC1.StatusCode1 = 'S'
AND	UHC1.RecordType = 'E'
AND	UHC2.RecordType = 'D'
AND	UHC1.MembersCoveredCode1 NOT IN ('A','6')
AND	UHC2.eeDependentRelationID NOT IN (2,8)
AND	UHC1.XREFPayeeInd IS NULL




--UPDATE FILENAME



--Update ErrorTableName
UPDATE mapErrorReport
SET [FileName] = 'UHC_Medical_' + CONVERT(varchar, GetDate(),112) + '_wrn.html'
WHERE mapJobsID = @intJobsID

--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE

--Ident the People that have Termd Coverage

/*
IF @intTestMode = 0
BEGIN
	
	TRUNCATE TABLE ArchiveDataOutPLICC01UHCDetail
	
	INSERT INTO ArchiveDataOutPLICC01UHCDetail
	SELECT 	* 
	FROM 	DataOutPLICC01UHCDetail
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL
	AND		ActionFlag IS NULL
	
END
*/

exec sp_TrackChanges_PLIC_C01_UHC	@intEmployersID, @intJobsID, @intTestMode


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE mapFileLoadLog 
SET CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE mapFileLoadLogID = @intLogLoadID	


go
dba.stagetodbo
go
