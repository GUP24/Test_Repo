SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Interface_PLIC_H01_HumanResource    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_PLIC_H01_HumanResource]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_PLIC_H01_HumanResource]
GO


CREATE PROCEDURE [dbo].[sp_Interface_PLIC_H01_HumanResource](	@intEmployersID as int,
															@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for sp_Interface_PLIC_H01_HumanResource

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui	11/27/2001

History:	Hung Bui	11/27/2001	Created
		
*******************************************************************/

DECLARE @intErrorCode 			int 
DECLARE @intLogLoadID			int

DECLARE @dteForSP				smalldatetime

DECLARE @dteBeginDate			smalldatetime
DECLARE	@dteEndDate				smalldatetime
DECLARE @intCountParticipant	int
DECLARE @intCountDependent		int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)
DECLARE @varFileName			varchar(255)

DECLARE @intPersonsID			int

DECLARE @intTestMode			int
DECLARE @intCampusEmployersID	int
DECLARE @intNextYearMode		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID = 49
	SET @intJobsID = 203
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
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@intEmployersID, @intJobsID, @varLSPrefix, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
	
SELECT 	@intCampusEmployersID = EmployersID
FROM 	camEmployers
WHERE 	EmployerKey = @intEmployersID


/*************************************************************************
BUSINESS RULES
SP Run from Production Server
*************************************************************************/
-- SET @varSQL =  @varLSPrefix + '[$sp_Name] ' + CAST(@intEmployersID as varchar)
-- EXEC (@varSQL)


/*************************************************************************
CAMPUS CLONE TABLES
Load the PersonCampus, PersonCoverageCampus.... Tables
*************************************************************************/
EXEC sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 			@intEmployersID, @intJobsID, @intLogLoadID
EXEC sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate 		@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
CONSOLIDATE CAMPUS TABLES
*************************************************************************/
/*************************************************************************
	CAMPUS CLONE TABLES
	Get the Consolidated Tables 

	** Get either the Consolidated Tables or the Normal Tables
		We put the Consolidate SP Next to the Pull to minimize risk
		of other processes stepping on each other
	--If NextYearMode = 2 then we use 1/1/NextYear
	--If NextYearMode = 1 then we pull NextYearTables
		
*************************************************************************/
/*************************************************************************
**************************************************************************
**************************************************************************
*************************************************************************/
-- *************   Consolidate PersonCoverage   ****************

--Calc the Date to use for the Consolidate
SET @dteForSP = GetDate()

IF @intNextYearMode = 2
	SET @dteForSP = '1/1/' + CAST(YEAR(GETDATE()) + 1 AS varchar)
	
SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)

EXEC (@varSQL)

-- *************   Pull Data    ****************
EXEC sp_dt_Out_GetCampusConsolidatedPerCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
-- EXEC sp_dt_Out_GetCampusPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID

-- *************   Consolidate DependentCoverage  ****************
SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)

EXEC (@varSQL)

-- *************   Pull Data    ****************
EXEC sp_dt_Out_GetCampusConsolidatedDepCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
-- EXEC sp_dt_Out_GetCampusDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID

IF @intNextYearMode = 1
	BEGIN
		EXEC sp_dt_Out_GetCampusNextYearPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID
		EXEC sp_dt_Out_GetCampusNextYearDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
	END

-- *************   Pull Data    ****************
EXEC sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTableEmployerKey_Truncate		@intEmployersID, @intJobsID, @intLogLoadID

/*************************************************************************
**************************************************************************
**************************************************************************
*************************************************************************/

/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
exec sp_dt_Out_MapperCampusToMapper 	@intEmployersID, @intJobsID, 1, 1, 1, 1, 1


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_PLIC_H01_HumanResource_Interface	@intEmployersID, @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
-- exec sp_Conversion	@intEmployersID, @intJobsID, '$TableNameSubscriber'
-- exec sp_Conversion 	@intEmployersID, @intJobsID, '$TableNameDependent'

-- Location Name
UPDATE	H01E
SET		LocationName = CEL.EmployerKey
FROM	DataOutPLICH01HREmployees AS H01E
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01E.mapEmployersID AS VARCHAR)
			INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
				AND CEL.EmployersLocationID = H01E.LocationName
WHERE	H01E.mapEmployersID = @intEmployersID
AND		H01E.mapJobsID = @intJobsID

-- Class ID
UPDATE	H01E
SET		ClassID = CC.EmployerKey
FROM	DataOutPLICH01HREmployees AS H01E
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01E.mapEmployersID AS VARCHAR)
			INNER JOIN camClasses AS CC ON CC.EmployersID = CE.EmployersID
				AND H01E.ClassID = CC.eeClassID
WHERE	H01E.mapEmployersID = @intEmployersID
AND		H01E.mapJobsID = @intJobsID

-- PayCycleID
UPDATE	H01E
SET		PayCycleID = CPC.EmployerKey
FROM	DataOutPLICH01HREmployees AS H01E
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01E.mapEmployersID AS VARCHAR)
			INNER JOIN camPayCycle AS CPC ON CPC.EmployersID = CE.EmployersID
				AND H01E.PayCycleID = CPC.PayCycleID
WHERE	H01E.mapEmployersID = @intEmployersID
AND		H01E.mapJobsID = @intJobsID

-- Gender
-- DataOutPLICH01HREmployees
UPDATE	H01E
SET		Gender =
			CASE UPPER(Gender)
				WHEN 'M' THEN '1'
				WHEN 'F' THEN '2'
				ELSE Gender
			END
FROM	DataOutPLICH01HREmployees AS H01E
WHERE	H01E.mapEmployersID = @intEmployersID
AND		H01E.mapJobsID = @intJobsID

-- Gender
-- DataOutPLICH01HRDependents
UPDATE	H01D
SET		Gender =
			CASE UPPER(Gender)
				WHEN 'M' THEN '1'
				WHEN 'F' THEN '2'
				ELSE Gender
			END
FROM	DataOutPLICH01HRDependents AS H01D
WHERE	H01D.mapEmployersID = @intEmployersID
AND		H01D.mapJobsID = @intJobsID

-- OrgFieldsValues
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgField1ID'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgField2ID'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgField3ID'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgField4ID'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgField5ID'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgField6ID'
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgField7ID'

-- OptionsID
-- DataOutPLICH01HREmployeeCoverage
UPDATE	H01EC
SET		OptionsID = CO.EmployerKey
FROM	DataOutPLICH01HREmployeeCoverage AS H01EC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01EC.mapEmployersID AS VARCHAR)
			INNER JOIN camOptions AS CO ON CO.EmployersID = CE.EmployersID
				AND CO.ProductsID = CAST(H01EC.ProductsID AS INT)
				AND	CO.OptionsID = CAST(H01EC.OptionsID AS INT)
WHERE	H01EC.mapEmployersID = @intEmployersID
AND		H01EC.mapJobsID = @intJobsID

-- DataOutPLICH01HRDependentCoverage
UPDATE	H01DC
SET		OptionsID = CO.EmployerKey
FROM	DataOutPLICH01HRDependentCoverage AS H01DC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01DC.mapEmployersID AS VARCHAR)
			INNER JOIN camOptions AS CO ON CO.EmployersID = CE.EmployersID
				AND CO.ProductsID = CAST(H01DC.ProductsID AS INT)
				AND	CO.OptionsID = CAST(H01DC.OptionsID AS INT)
WHERE	H01DC.mapEmployersID = @intEmployersID
AND		H01DC.mapJobsID = @intJobsID

-- DataOutPLICH01HRBeneficiaryCoveragePercents
UPDATE	H01BP
SET		OptionsID = CO.EmployerKey
FROM	DataOutPLICH01HRBeneficiaryCoveragePercents AS H01BP
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01BP.mapEmployersID AS VARCHAR)
			INNER JOIN camOptions AS CO ON CO.EmployersID = CE.EmployersID
				AND CO.ProductsID = CAST(H01BP.ProductsID AS INT)
				AND	CO.OptionsID = CAST(H01BP.OptionsID AS INT)
WHERE	H01BP.mapEmployersID = @intEmployersID
AND		H01BP.mapJobsID = @intJobsID

-- ProductsID
-- DataOutPLICH01HREmployeeCoverage
UPDATE	H01EC
SET		ProductsID = CP.EmployerKey
FROM	DataOutPLICH01HREmployeeCoverage AS H01EC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01EC.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = CE.EmployersID
				AND CP.ProductsID = CAST(H01EC.ProductsID AS INT)
WHERE	H01EC.mapEmployersID = @intEmployersID
AND		H01EC.mapJobsID = @intJobsID

-- DataOutPLICH01HRDependentCoverage
UPDATE	H01DC
SET		ProductsID = CP.EmployerKey
FROM	DataOutPLICH01HRDependentCoverage AS H01DC
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01DC.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = CE.EmployersID
				AND CP.ProductsID = CAST(H01DC.ProductsID AS INT)
WHERE	H01DC.mapEmployersID = @intEmployersID
AND		H01DC.mapJobsID = @intJobsID

-- DataOutPLICH01HRBeneficiaryCoveragePercents
UPDATE	H01BP
SET		ProductsID = CP.EmployerKey
FROM	DataOutPLICH01HRBeneficiaryCoveragePercents AS H01BP
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(H01BP.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = CE.EmployersID
				AND CP.ProductsID = CAST(H01BP.ProductsID AS INT)
WHERE	H01BP.mapEmployersID = @intEmployersID
AND		H01BP.mapJobsID = @intJobsID

exec sp_Conversion_Reverse	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployeeCoverage'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- exec sp_br_AppendVarCharToField	@intEmployersID, @intJobsID, '$TableNameSubscriber','PartSSN',' '

-- Add Parens to Phone Number
/*
UPDATE $TableNameSubscriber
SET Phone = '(' + SUBSTRING(Phone,1,3) + ')' + SUBSTRING(Phone,5,8)
WHERE Phone is NOT NULL and Phone NOT Like '%(%)%'
*/


/*************************************************************************
EDIT CHECKS
*************************************************************************/
/*
--Identify the people whose CoverageBeginDate > CoverageEndDate

-- Flag people that were termd more than 3 months ago
Update 	$TableNameSubscriber
SET 	ErrorFlag = -1
WHERE 	CAST(QEDate as datetime) < DATEADD(m,-3,GetDate())


-- Check Dependents with NO SSN
Update 	$TableNameSubscriber
SET 	ErrorFlag = 1
WHERE 	RecordSource = 'D' AND SSN IS NULL AND mapJobsID = @intJobsID

INSERT 	INTO mapErrors
Select 	mapJobsID, 50000, RecordID, 'SSN', '$TableNameSubscriber', NULL, 'E', 0,1
FROM 	$TableNameSubscriber
WHERE 	RecordSource = 'D' AND SSN IS NULL AND mapJobsID = @intJobsID
*/


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE 
FROM 	DataOutPLICH01HRHeader
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
	
--Get the Date Of the Last Success
SELECT 	@dteBeginDate = ISNULL(MAX(CompletedDateTime), GetDate())	
FROM 	mapFileLoadLog
WHERE 	mapJobsID = @intJobsID 
AND 	LoadSuccess = 1

--Insert the New Header
INSERT INTO DataOutPLICH01HRHeader(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	-- [RecordID],
	[PersonsID],
	[RecordType],
	[SenderID],
	[ReceiverID],
	[ControlID],
	[FileCreationDateTime],
	[DataAsOfDate],
	[VersionNumber],
	[ErrorFlag],
	[ActionFlag])
	VALUES(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		Null,
		'HD',
		'62-1848256',
		'06-0493340',
		'15',
		convert(varchar, @dteBeginDate, 101) + 
		right('0' + cast(datepart(hh, @dteBeginDate) as varchar), 2) + 
		':' +
		right('0' + cast(datepart(mi, @dteBeginDate) as varchar), 2) + 
		':' +
		right('0' + cast(datepart(ss, @dteBeginDate) as varchar), 2),
		convert(varchar, getdate(), 101) + 
		right('0' + cast(datepart(hh, getdate()) as varchar), 2) + 
		':' +
		right('0' + cast(datepart(mi, getdate()) as varchar), 2) + 
		':' +
		right('0' + cast(datepart(ss, getdate()) as varchar), 2),
		'BAFF_1_0',
		Null,
		Null)


/**********************
*****	Trailer  ******
**********************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'DateOfBirth', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'HireDate', 			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'AdjustedHireDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'TerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'RetirementDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'LeaveOfAbsenceDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'DeathDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'ClassDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgDate1Value',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgDate2Value',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgDate3Value',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgDate4Value',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployees', 'OrgDate5Value',		101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployeeCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployeeCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployeeCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployeeCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployeeCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployeeCoverage', 'COBRAPaidThruDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HREmployeeCoverage', 'EventDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HRDependents', 'DateOfBirth', 		101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HRDependentCoverage', 'CoverageBeginDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HRDependentCoverage', 'CoverageChangeDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HRDependentCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HRDependentCoverage', 'COBRABeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HRDependentCoverage', 'COBRAEndDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICH01HRDependentCoverage', 'COBRAPaidThruDate',	101

--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, @intJobsID


-- UPDATE FILENAME


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'HR_Load_Errors.txt'
WHERE 	mapJobsID = @intJobsID

--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

