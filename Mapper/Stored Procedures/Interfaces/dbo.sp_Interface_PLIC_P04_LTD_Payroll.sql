CREATE PROCEDURE stage.sp_Interface_PLIC_P04_LTD_Payroll
								(	
								@intEmployersID as int,
								@intJobsID 		as int
								)

AS

/******************************************************************
Purpose :   This Proc will process most of the information for PLIC P03

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Christopher Richards		11/27/2001

History:	
		
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @dteForSP		smalldatetime
DECLARE @varSQL			varchar(8000)

/*
DECLARE @intErrorCode 		int 
DECLARE @intLogLoadID		int


DECLARE @dteBeginDate		smalldatetime
DECLARE	@dteEndDate		smalldatetime
DECLARE @intCountParticipant	int
DECLARE @intCountDependent	int

DECLARE @varLSServerName	varchar(255)
DECLARE @varLSDatabaseName	varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix		varchar(255)

DECLARE @varFileName		varchar(255)

DECLARE @intPersonsID		int

DECLARE @intTestMode		int
DECLARE @intCampusEmployersID	int
DECLARE @intNextYearMode	int
DECLARE @intOutboundChangesOnly	int
*/
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 49
	SET @intJobsID = 301
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT
IF @@ERROR != 0 
	BEGIN
	SET		@intError = 2
	GOTO 	ERRORHANDLER
	END



/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
	SET		@intError = 3
	GOTO 	ERRORHANDLER
	END



/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
	SET		@intError = 4
	GOTO 	ERRORHANDLER
	END
	
	
/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
	SET		@intError = 5
	GOTO 	ERRORHANDLER
	END

/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
	SET		@intError = 6
	GOTO 	ERRORHANDLER
	END


/*************************************************************************
CAMPUS CLONE TABLES
Load the PersonCampus, PersonCoverageCampus.... Tables
*************************************************************************/
EXEC sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 		@intEmployersID, 
																@intJobsID, 
																@intLogLoadID

EXEC sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate 	@intEmployersID, 
																@intJobsID, 
																@intLogLoadID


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
WHERE 	CYC.EmployerKey = '5'
AND		CAL.PayrollFeedDate <= GetDate()
ORDER 	BY PayrollFeedDate DESC

IF	@dteForSP IS NULL
	SET	@dteForSP = GetDate()
	
IF @intNextYearMode = 2
	SET @dteForSP = '1/1/' + CAST(YEAR(GETDATE()) + 1 AS varchar)

IF @intNextYearMode = 1
	BEGIN
	EXEC sp_dt_Out_GetCampusNextYearPersonCoverageTableEmployerKey_Truncate		@intEmployersID, 
																				@intJobsID, 
																				@intLogLoadID
	END
ELSE
	BEGIN
	
	SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)
	EXEC (@varSQL)
	-- *************   Pull Data    ****************
	EXEC sp_dt_Out_GetCampusConsolidatedPerCovTableEmployerKey_Truncate		@intEmployersID, 
																			@intJobsID, 
																			@intLogLoadID
	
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
exec sp_dt_Out_MapperCampusToMapper 	@intEmployersID, 
										@intJobsID, 
										1, 
										1, 
										1, 
										1

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_PLIC_P04_LTD_Payroll	@intEmployersID, 
										@intJobsID



/*************************************************************************
EDIT CHECK
*************************************************************************/


exec sp_ec_codecheck 	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMaritalStatus', 'Marital_Status'
exec sp_ec_codecheck 	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollPremiumAmount', 'Genesys_Mnemonic'

exec sp_ec_nullcheck 	@intJobsID, 'DataOutPLICP02P03PayrollMaritalStatus', 'Employer_Key'
exec sp_ec_nullcheck 	@intJobsID, 'DataOutPLICP02P03PayrollPremiumAmount', 'Employer_Key'



/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMaritalStatus'
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollPremiumAmount'


/*************************************************************************
BUSINESS RULES
*************************************************************************/

exec sp_br_Chop_Field	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollMaritalStatus'	,'Employer_Key',8
exec sp_br_Chop_Field	@intEmployersID, @intJobsID, 'DataOutPLICP02P03PayrollPremiumAmount'	,'Employer_Key',8


UPDATE 	DataOutPLICP02P03PayrollPremiumAmount
SET 	Premium_Amount = CAST(CAST(CAST(Premium_Amount as decimal(15,2)) * 100 as int) as varchar)
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	Premium_Amount IS NOT NULL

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
	WHERE 	mapJobsID = @intJobsID
	AND 	(
				ErrorFlag IS NULL
			OR 	ErrorFlag < 1
			)
			
	END

/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE 
FROM 	DataOutPLICP02P03PayrollHeader
WHERE 	mapJobsID = @intJobsID
	
--Get the Date Of the Last Success

--Insert the New Header
INSERT INTO DataOutPLICP02P03PayrollHeader
		(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		Record_Type,
		Transmission_Date
		)
	VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'HD',
		CONVERT(varchar,GetDate(),101)
		)


/**********************
*****	Trailer  ******
**********************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Clear the Filler 2 that we were using to ident Retiree's or LTD People
UPDATE	DataOutPLICP02P03PayrollPremiumAmount
SET		Filler2 = NULL
WHERE	mapJobsID = @intJobsID

UPDATE	DataOutPLICP02P03PayrollMaritalStatus
SET		Filler2 = NULL
WHERE	mapJobsID = @intJobsID

--Update Dates to the Correct format
exec sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID,'UPPER'

--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


--UPDATE FILENAME



--Update ErrorTableName

--Track Changes
IF @intTrackChanges = 1
	exec sp_TrackChanges_PLIC_P02P03_Payroll	@intEmployersID, @intJobsID, @intTestMode



/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE mapFileLoadLog 
SET CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE mapFileLoadLogID = @intLogLoadID	

IF @@ERROR != 0 
	BEGIN
	SET @intError = 1
	GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
