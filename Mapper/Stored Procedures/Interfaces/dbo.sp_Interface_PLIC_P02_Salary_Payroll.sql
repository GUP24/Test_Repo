create procedure stage.sp_Interface_PLIC_P02_Salary_Payroll(	@intEmployersID as  int,
								@intJobsID as int)



AS

/******************************************************************
Purpose :   This Proc will process most of the information for PLIC P02

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Christopher Richards		11/26/2001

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
DECLARE @intOutboundChangesOnly	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 49
	SET @intJobsID = 300
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
SELECT @intTestMode = TestMode, @intNextYearMode = NextYearMode, @intOutboundChangesOnly = OutboundChangesOnly
FROM mapJobsPrefs
WHERE mapJobsID = @intJobsID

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

SELECT 	TOP 1 @dteForSP = PayrollSnapDate 
FROM 	camPayCalendar CAL
		INNER JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID
WHERE 	CYC.EmployerKey = '2'
AND	CAL.PayrollFeedDate <= GetDate()
ORDER BY PayrollFeedDate DESC

IF @intNextYearMode = 2
	SET @dteForSP = '1/1/' + CAST(YEAR(GETDATE()) + 1 AS varchar)
	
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

IF @intNextYearMode = 1
	BEGIN
	EXEC sp_dt_Out_GetCampusNextYearPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID
	EXEC sp_dt_Out_GetCampusNextYearDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID
	END

/*************************************************************************
**************************************************************************
**************************************************************************
*************************************************************************/

/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
exec sp_dt_Out_MapperCampusToMapper 	@intEmployersID, @intJobsID, 1, 1, 1, 1



/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_PLIC_P02_Salary_Payroll	@intEmployersID, @intJobsID



/*************************************************************************
EDIT CHECK
*************************************************************************/


--exec sp_ec_codecheck 	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMedicalPlan', 'Coverage_Level'
exec sp_ec_codecheck 	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMedicalPlan', 'Option_ID'
exec sp_ec_codecheck 	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMaritalStatus', 'Marital_Status'
exec sp_ec_codecheck 	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollPremiumAmount', 'Genesys_Mnemonic'

exec sp_ec_nullcheck 	@intJobsID, 'DataOutPLICP02P03PayrollMedicalPlan', 'Employer_Key'
exec sp_ec_nullcheck 	@intJobsID, 'DataOutPLICP02P03PayrollMedicalPlanDate', 'Employer_Key'
exec sp_ec_nullcheck 	@intJobsID, 'DataOutPLICP02P03PayrollMaritalStatus', 'Employer_Key'
exec sp_ec_nullcheck 	@intJobsID, 'DataOutPLICP02P03PayrollPremiumAmount', 'Employer_Key'

/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMedicalPlan'
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMedicalPlanDate'
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMaritalStatus'
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollPremiumAmount'





/*************************************************************************
BUSINESS RULES
*************************************************************************/

exec sp_br_Chop_Field	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMedicalPlan'	,'Employer_Key',8
exec sp_br_Chop_Field	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMedicalPlanDate'	,'Employer_Key',8
exec sp_br_Chop_Field	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMaritalStatus'	,'Employer_Key',8
exec sp_br_Chop_Field	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollPremiumAmount'	,'Employer_Key',8

/*
UPDATE	DataOutPLICP02P03PayrollPremiumAmount
SET	Premium_Amount = 0
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	Premium_Amount IS NULL
*/

UPDATE 	DataOutPLICP02P03PayrollPremiumAmount
SET 	Premium_Amount = CAST(CAST(CAST(Premium_Amount as decimal(15,2)) * 100 as int) as varchar)
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	Premium_Amount IS NOT NULL
--AND	(Group_Life_Type != 'Vol' OR Group_Life_Type IS NULL)

--exec sp_br_Roundto2ImpliedDecimal	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollPremiumAmount','Premium_Amount'
exec sp_br_CostConversion 	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollPremiumAmount', 'Premium_Amount'
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollPremiumAmount', 'Premium_Amount', '-', NULL



/*************************************************************************
EDIT CHECKS
*************************************************************************/
--Identify the people whose CoverageBeginDate > CoverageEndDate

-- Flag people that were termd more than 3 months ago

--We don't want to send MaritalStatus prior to 1/1/2002
IF GetDate() < '1/1/2002'
	BEGIN
	UPDATE 	DataOutPLICP02P03PayrollMaritalStatus
	SET 	ErrorFlag = 9
	WHERE 	mapEmployersID = @intEmployersID
	AND	mapJobsID = @intJobsID
	AND 	(ErrorFlag IS NULL
		OR ErrorFlag < 1)
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE 
FROM DataOutPLICP02P03PayrollHeader
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	
--Get the Date Of the Last Success

--Insert the New Header
INSERT INTO DataOutPLICP02P03PayrollHeader
			(mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
			Record_Type,
			Transmission_Date)
	VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'HD',
		CONVERT(varchar,GetDate(),101))


/**********************
*****	Trailer  ******
**********************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMedicalPlanDate',	'emp_med_cvg_eff_date',112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollSpouseDOB',	'SpouseDOB',112

exec sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID,'UPPER'

--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, @intJobsID


--UPDATE FILENAME



--Update ErrorTableName

--Track Changes
IF @intOutboundChangesOnly = 1
	exec sp_TrackChanges_PLIC_P02P03_Payroll	@intEmployersID, @intJobsID, @intTestMode


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE mapFileLoadLog 
SET CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE mapFileLoadLogID = @intLogLoadID	


go
dba.stagetodbo
go
