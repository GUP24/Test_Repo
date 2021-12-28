create procedure stage.sp_Interface_PLIC_C09_UHC_CERA(	@intEmployersID as  int,
							@intJobsID as int)



AS

/******************************************************************
Purpose :   This Proc will process most of the information for PLIC C09 UHC CERA

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Christopher Richards		11/9/2001

History:	
		
Notes:		Use TestMode = 2 for Enrollment file in December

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

DECLARE @varJobType		varchar(30)
DECLARE @intTemp		int
DECLARE @varType		varchar(30)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 49
	SET @intJobsID = 104
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
SELECT @intTestMode = TestMode, @intNextYearMode = NextYearMode
FROM mapJobsPrefs
WHERE mapJobsID = @intJobsID

--PRINT 'TEST MODE = ' + cast(@intTestMode as varchar)
IF	@intNextYearMode = 1
	SET	@intTestMode = 2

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
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@intEmployersID, @intJobsID, @varLSPrefix, 1,1,1,1,1,1
	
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
--EXEC sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate 		@intEmployersID, @intJobsID, @intLogLoadID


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
SELECT 	TOP 1 @dteForSP = PayrollSnapDate 
FROM 	camPayCalendar CAL
		INNER JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID
WHERE 	CYC.EmployerKey = '3'
AND	CAL.PayrollFeedDate <= GetDate()
ORDER 	BY PayrollFeedDate DESC

IF @intNextYearMode = 2
	SET @dteForSP = '1/1/' + CAST(YEAR(GETDATE()) + 1 AS varchar)
	
IF @intNextYearMode = 1
	BEGIN
	EXEC sp_dt_Out_GetCampusNextYearPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID
	END
ELSE
	BEGIN

	SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)
	EXEC (@varSQL)
	-- *************   Pull Data    ****************
	EXEC sp_dt_Out_GetCampusConsolidatedPerCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
	--EXEC sp_dt_Out_GetCampusPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID

	-- *************   Consolidate DependentCoverage  ****************
	--SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)
	--EXEC (@varSQL)
	-- *************   Pull Data    ****************
	--EXEC sp_dt_Out_GetCampusConsolidatedDepCovTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
	--EXEC sp_dt_Out_GetCampusDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID

	END

/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
EXEC sp_dt_Out_MapperCampusToMapper 	@intEmployersID, @intJobsID, 1, 1 --, 1, 1



/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_DATAOUT_PLIC_C09_UHC_CERA	@intEmployersID, @intJobsID



/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICC08C09UHCCERADetail'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPLICC08C09UHCCERADetail', 'SSN'

--Get the ZipCode Extension
UPDATE DataOutPLICC08C09UHCCERADetail
SET EmployeeZip4 = SUBSTRING(EmployeeZip4,6,5)
WHERE LEN(EmployeeZip4)>5

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC08C09UHCCERADetail', 'EmployeeZip4', '-', NULL


/*************************************************************************
EDIT CHECKS
*************************************************************************/


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE 
FROM DataOutPLICC08C09UHCCERAHeader
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	
--Get the Date Of the Last Success
SELECT @dteBeginDate = ISNULL(MAX(CompletedDateTime),GetDate())	
FROM mapFileLoadLog
WHERE mapJobsID = @intJobsID AND LoadSuccess = 1

SET @varJobType = CASE @intTestMode
			WHEN 0 THEN 'T'
			WHEN 1 THEN 'T00'
			WHEN 2 THEN 'E01'
			END
			


IF @intTestMode = 0
BEGIN
	SELECT 	@intTemp = COUNT(*)
	FROM 	camPayCalendar CAL
			INNER JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID
	WHERE 	CYC.EmployerKey = '3'
	AND	CAL.PayrollFeedDate <= GetDate()
	
	IF @intTemp < 10
		SET @varJobType = @varJobType + '0' + CAST(@intTemp as varchar)
	ELSE
		SET @varJobType = @varJobType + CAST(@intTemp as varchar)
END

SET @varType = CASE @intTestMode
			WHEN 0 THEN 'PROD'
			WHEN 1 THEN 'TEST'
			WHEN 2 THEN 'ENRL'
			END

--Insert the New Header
INSERT INTO DataOutPLICC08C09UHCCERAHeader
			([mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			--[Filler1],
			[MasterLayout],
			[SystemName],
			[SystemNumber],
			[CustomerCode],
			--[Filler6],
			[EffDate],
			--[Filler8],
			[PolicyholderName],
			[CycleInfo],
			[TransportationPolicyNumber],
			[TypeOfFeed]
			--[Filler13]
			)
	VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		--
		'T',
		'TRA',
		'5426',
		'PHOENI06',
		--
		CONVERT(varchar,GetDate(),112),
		--
		'PHOENIX LIFE INS. CO.',
		@varJobType,
		'0228233',
		@varType
		--
		)
		

/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM DataOutPLICC08C09UHCCERATrailer
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID

--Get Counts of the Records
SELECT @intCountParticipant = ISNULL(Count(*),0)
FROM DataOutPLICC08C09UHCCERADetail
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	AND (ErrorFlag IS NULL OR ErrorFlag <= 0)
	
/*	
SELECT @monSumHC = ISNULL(SUM(CAST(HealthCareElectionAmount as money)),0)
FROM DataOutPLICC06UHCFSADetail
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	AND HealthCareElectionAmount IS NOT NULL
	AND (ErrorFlag IS NULL OR ErrorFlag <= 0)
	
SELECT @monSumDC = ISNULL(SUM(CAST(DependentCareElectionAmount as money)),0)
FROM DataOutPLICC06UHCFSADetail
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	AND DependentCareElectionAmount IS NOT NULL
	AND (ErrorFlag IS NULL OR ErrorFlag <= 0)
*/

--Insert the new Trailer
INSERT INTO [DataOutPLICC08C09UHCCERATrailer] (
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[Filler1],
		[RecordCount]
		--[TotalContributionAmountSign1],
		--[TotalPARContributionAmount],
		--[TotalContributionAmountSign2],
		--[TotalCOMContributionAmount],
		--[Filler7]
		)

	VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'99999999999999999999',
		@intCountParticipant
		--
		--CAST(@monSumHC as varchar),
		--
		--CAST(@monSumDC as varchar)
		)



/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC08C09UHCCERADetail', 'EmployeeEnrollmentDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC08C09UHCCERADetail', 'EmployeeTerminationDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC08C09UHCCERADetail', 'PlanEffectiveDate',			112


--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, @intJobsID


--UPDATE FILENAME


--Update ErrorTableName
UPDATE mapErrorReport
SET [FileName] = 'UHC_CERA_09_' + CONVERT(varchar, GetDate(),112) + '_wrn.html'
WHERE mapJobsID = @intJobsID

--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE mapFileLoadLog 
SET CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE mapFileLoadLogID = @intLogLoadID	


go
dba.stagetodbo
go
