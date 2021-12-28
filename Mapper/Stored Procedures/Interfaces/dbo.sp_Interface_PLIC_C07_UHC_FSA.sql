SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Interface_PLIC_C07_UHC_FSA    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_PLIC_C07_UHC_FSA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_PLIC_C07_UHC_FSA]
GO

CREATE PROCEDURE [dbo].[sp_Interface_PLIC_C07_UHC_FSA](	@intEmployersID as int,
														@intJobsID 		as int)
							
AS

/******************************************************************
Purpose :   This Proc will process most of the information for PLIC C06 UHC FSA

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		11/07/2001

History:	Hung Bui					10/07/2002
										Filler16 now contains DateOfBirth with format YYYYMMDD.
			Thuy Bui					02/17/2004
										Modified
										Correct Info field value in the Header record

Notes:		Use TestMode = 2 for Enrollment file in December
				
*******************************************************************/

DECLARE @intErrorCode 				int 
DECLARE @intLogLoadID				int

DECLARE @dteForSP					smalldatetime

DECLARE @dteBeginDate				smalldatetime
DECLARE	@dteEndDate					smalldatetime
DECLARE @intCountParticipant		int
DECLARE @intCountDependent			int

DECLARE @varLSServerName			varchar(255)
DECLARE @varLSDatabaseName			varchar(255)
DECLARE @intLSCurrentDatabase		int
DECLARE @intLSServerAddressesID		int
DECLARE @varLSPrefix				varchar(255)

DECLARE @varSQL						varchar(8000)
DECLARE @varFileName				varchar(255)

DECLARE @intPersonsID				int

DECLARE @intTestMode				int

DECLARE @varJobType					varchar(30)
DECLARE @intTemp					int
DECLARE @varType					varchar(30)

DECLARE @monSumHC					money
DECLARE @monSumDC					money

DECLARE @intCampusEmployersID		int
DECLARE @intNextYearMode			int

DECLARE @varCycleInfo				char(3)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 49
	SET @intJobsID = 102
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

IF	@intNextYearMode = 1
	SET	@intTestMode = 2
--PRINT 'TEST MODE = ' + cast(@intTestMode as varchar)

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
	
	
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@intEmployersID, @intJobsID, @varLSPrefix, 1,1,1,1,1,1

SELECT 	@intCampusEmployersID = EmployersID
FROM 	camEmployers
WHERE 	EmployerKey = @intEmployersID


/*************************************************************************
CONSOLIDATE CAMPUS TABLES
Get the Next LogLoad ID
*************************************************************************/
--SELECT TOP 1 @dteForSP = PayrollFeedDate 
--FROM camPayCalendar 
--WHERE PaycycleID = 3
--ORDER BY PayrollFeedDate

--SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)
--PRINT @varSQL
--EXEC (@varSQL)


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID,@intJobsID,NULL,NULL,NULL,NULL


/*************************************************************************
BUSINESS RULES
SP Run from Production Server
*************************************************************************/


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
CAMPUS CLONE TABLES
Load the PersonCampus, PersonCoverageCampus.... Tables
*************************************************************************/
exec sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 		@intEmployersID, @intJobsID, @intLogLoadID

SELECT 	TOP 1 @dteForSP = PayrollSnapDate 
FROM 	camPayCalendar CAL
		INNER JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID
WHERE 	CYC.EmployerKey = '3'
AND		CAL.PayrollFeedDate <= GetDate()
ORDER BY 
		PayrollFeedDate DESC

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
	--exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate		@intEmployersID, @intJobsID, @varLSPrefix, 1,1,1,1,1,1
	END

/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
exec sp_dt_Out_MapperCampusToMapper 	@intEmployersID, @intJobsID, 1, 1


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_PLIC_C07_UHC_FSA	@intEmployersID, @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'SSN'

exec sp_br_Roundto2Decimal	@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'HealthCareElectionAmount', 15
exec sp_br_Roundto2Decimal	@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'DependentCareElectionAmount', 15

--Remove the Decimal from the Data
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'HealthCareElectionAmount', '.', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'DependentCareElectionAmount', '.', NULL

/*************************************************************************
EDIT CHECKS
*************************************************************************/


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Get the CycleInfo Of the Last Success
SELECT 	@varCycleInfo = ISNULL([Info], '00')	
FROM 	DataOutPLICC06UHCFSAHeader
WHERE 	mapJobsID = @intJobsID 


--Delete the Old Header
DELETE 
FROM 	DataOutPLICC06UHCFSAHeader
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
	
--Get the Date Of the Last Success
/*
SELECT 	@dteBeginDate = ISNULL(MAX(CompletedDateTime),GetDate())	
FROM 	mapFileLoadLog
WHERE 	mapJobsID = @intJobsID AND LoadSuccess = 1
*/

SET @varJobType = 
	CASE @intTestMode
		WHEN 0 THEN 'T'
		WHEN 1 THEN 'T00'
		WHEN 2 THEN 'E01'
	END


IF @intTestMode = 0
	BEGIN
		/*
		SELECT 	@intTemp = COUNT(*)
		FROM 	camPayCalendar CAL
				INNER JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID
		WHERE 	CYC.EmployerKey = '3'
		AND		CAL.PayrollFeedDate <= GetDate()
		*/
		SELECT 	@intTemp = CAST(SUBSTRING(@varCycleInfo, 2, 2) AS int) + 1


		IF @intTemp < 10
			SET @varJobType = @varJobType + '0' + CAST(@intTemp as varchar)
		ELSE
			SET @varJobType = @varJobType + CAST(@intTemp as varchar)
	END

SET @varType = 
	CASE @intTestMode
		WHEN 0 THEN 'PROD'
		WHEN 1 THEN 'TEST'
		WHEN 2 THEN 'ENRL'
	END

--Insert the New Header
INSERT INTO DataOutPLICC06UHCFSAHeader (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[Filler1],
	[MasterLayout],
	[SystemName],
	[SystemNumber],
	[CustomerCode],
	[VersionNumber],
	[EffDate],
	[TaxIDNumber],
	[CustomerName],
	[Info],
	[PolicyNumber],
	[TypeOfFeed],
	[MultiCoverageDataIndicator]
	--[Filler14]
	)
	VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		--
		'6',
		'FSA',
		'5426',
		'PHOENI02',
		'001',
		CONVERT(varchar,GetDate(),112),
		'060493340',
		'PHOENIX LIFE INX. CO.',
		@varJobType,
		'0228131',
		@varType,
		'A'
		--
		)
		

/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutPLICC06UHCFSATrailer
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*),0)
FROM 	DataOutPLICC06UHCFSADetail
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)
	
SELECT 	@monSumHC = ISNULL(SUM(CAST(HealthCareElectionAmount as money)),0)
FROM 	DataOutPLICC06UHCFSADetail
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	HealthCareElectionAmount IS NOT NULL
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)
	

SELECT 	@monSumDC = ISNULL(SUM(CAST(DependentCareElectionAmount as money)),0)
FROM 	DataOutPLICC06UHCFSADetail
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	DependentCareElectionAmount IS NOT NULL
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

--Insert the new Trailer
INSERT 	INTO [DataOutPLICC06UHCFSATrailer] (
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[Filler1],
		[RecordCount],
		--[TotalHealthCareContributionAmountSign],
		--[TotalHealthCareContributionAmount],
		--[TotalDependentCareContributionAmountSign],
		--[TotalDependentCareContributionAmount],
		[TotalHealthCareElectionAmount],
		[TotalDependentCareElectionAmount])
VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'99999999999999999999',
		@intCountParticipant,
		--
		--
		--
		--
		CAST(@monSumHC as varchar),
		CAST(@monSumDC as varchar))


/*************************************************************************
BUSINESS RULES
*************************************************************************/

--Update Dates to the Correct format

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'EnrollmentDate',					112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'TerminationDate',					112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'HealthCareEffectiveDate',			112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'DependentCareTerminationDate',		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'DependentCareElectionEffectiveDate',112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'PlanEffectiveDate',					112

-- DateOfBirth
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSADetail', 'Filler16',							112

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSATrailer', 'TotalHealthCareElectionAmount', '.', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC06UHCFSATrailer', 'TotalDependentCareElectionAmount', '.', NULL

--This MUST GO AFTER THE DATE CHANGE FORMAT SP's
exec sp_br_ZeroPad	@intEmployersID, @intJobsID

--Update ErrorTableName
UPDATE mapErrorReport
SET [FileName] = 'UHC_FSA_07_' + CONVERT(varchar, GetDate(),112) + '_wrn.html'
WHERE mapJobsID = @intJobsID

--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE



/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE mapFileLoadLog 
SET CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE mapFileLoadLogID = @intLogLoadID	

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[sp_Interface_PLIC_C13_CERA_UHC]  TO [eeMapper]
GO

GRANT  EXECUTE  ON [dbo].[sp_Interface_PLIC_C13_CERA_UHC]  TO [PROVCO\ETCHADevelopment]
GO

GRANT  EXECUTE  ON [dbo].[sp_Interface_PLIC_C13_CERA_UHC]  TO [UP\C3B2A1DEVUA]
GO

GRANT  EXECUTE  ON [dbo].[sp_Interface_PLIC_C13_CERA_UHC]  TO [UP\C3B2A1PRD]
GO
