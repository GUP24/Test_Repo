/******** File 	-  Blue Oval C01 Don Davis Unicare	******** 
 ******** Created By   - Christopher Richards	******** 
 ******** Date 	- 4/3/2002	 		********/
   
/***************************************************************   
****************************************************************
****************************************************************
MAKE SURE YOU REMOVE ALL THE $ IN THIS TEMPLATE
****************************************************************
****************************************************************
***************************************************************/

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Blue_Oval_C01_DonDavis_Unicare]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Blue_Oval_C01_DonDavis_Unicare]
GO

CREATE PROCEDURE dbo.sp_Interface_Blue_Oval_C01_DonDavis_Unicare(	@intEmployersID as int,
																	@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for $Name

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Christopher Richards		4/3/2002

History:	
		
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
	SET 	@intEmployersID 	= 55
	SET 	@intJobsID 			= 215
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
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID,@intJobsID,NULL,NULL,NULL,NULL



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
							@intEmployersLocation 		= 1,
							@intProducts 				= 1,
							@intOptions 				= 1,
							@intOrgFieldsValues 		= 0,
							@intPayCycleAndCalendar		= 0,
							@intClassesOptions 			= 0,
							@intClasses 				= 0,
							@inteePersonStatus 			= 0,
							@intNegativesOptions 		= 0,
							@inteeCoverageLevels 		= 0,
							@intOptionsCoverageLevels 	= 0,
							@inteeEvents 				= 0,
							@inteeElectionType 			= 0,
							@inteeDependentRelation 	= 0
	
SELECT 	@intCampusEmployersID = EmployersID
FROM 	camEmployers
WHERE 	EmployerKey = @intEmployersID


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
SET @dteForSP = DATEADD(m,1,GetDate())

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
exec sp_DATAOUT_Blue_Oval_C01_DonDavis_Unicare	@intEmployersID, @intJobsID



/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail'


/*************************************************************************
BUSINESS RULES
*************************************************************************/

exec sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','SubscriberID'
exec sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','MemberSSN'

exec sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','ZipCode', '-', NULL
exec sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','ZipCode4', '-', NULL
exec sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','PhoneNumber', '-', NULL
exec sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','PhoneNumberExtension', '-', NULL

--Update the ZipCode + 4 field
UPDATE	DataOutBlueOvalUnicareDetail
SET		ZipCode4 = NULL
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		LEN(ZipCode4) = 5

UPDATE	DataOutBlueOvalUnicareDetail
SET		ZipCode4 = SUBSTRING(ZipCode4,6,4)
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		LEN(ZipCode4)>5


--Set the Coverage Term Code = NULL WHERE Not = 05
UPDATE	DataOutBlueOvalUnicareDetail
SET		CoverageTerminationCode = NULL
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		CoverageTerminationCode != '05'

--Update the PhoneNumberExtension
UPDATE	DataOutBlueOvalUnicareDetail
SET		PhoneNumberExtension = NULL
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		LEN(PhoneNumberExtension) = 10

UPDATE	DataOutBlueOvalUnicareDetail
SET		PhoneNumberExtension = SUBSTRING(PhoneNumberExtension,11,LEN(PhoneNumberExtension)-10)
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		LEN(PhoneNumberExtension) > 10

UPDATE	DataOutBlueOvalUnicareDetail
SET		PhoneNumber = NULL
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		PhoneNumber = '0000000000'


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
	--This was deleted in the DataOut Section
	
--Insert the New Header
INSERT INTO [DataOutBlueOvalUnicareHeader] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	--[PersonsID],
	--[Filler1],
	[RecordType],
	[HeaderEffectiveDate],
	[FileCreationDate],
	[FullFileIndicator],
	--[Filler6],
	[CaseNumber]
	--[Filler8],
	)
	VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		--
		--
		'0',
		@dteForSP,
		GetDate(),
		'F',
		--
		'0000130807'
		--
		)


/**********************
*****	Trailer  ******
**********************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareHeader', 	'HeaderEffectiveDate'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareHeader', 	'FileCreationDate'	,112

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail', 	'BirthDate'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail', 	'CoverageEffectiveDate'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail', 	'CoverageTerminationDate'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail', 	'RetireDate'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail', 	'ChangeEffectiveDate'	,112

--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, @intJobsID


--UPDATE FILENAME


--Update ErrorTableName

--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
	LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


GO