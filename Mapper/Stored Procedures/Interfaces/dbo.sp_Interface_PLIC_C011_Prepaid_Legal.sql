SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Interface_PLIC_C011_Prepaid_Legal    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_PLIC_C011_Prepaid_Legal]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_PLIC_C011_Prepaid_Legal]
GO


CREATE PROCEDURE [dbo].[sp_Interface_PLIC_C011_Prepaid_Legal](	@intEmployersID as int,
														@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for PLIC C011 Prepaid Legal

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui	11/13/2001

History:	R.Collins	08/24/2005		Modified
			Removed TRUNC. and replaced with Delete from

Notes:		
		
*******************************************************************/

DECLARE @intLogLoadID		int

DECLARE @dteForSP			smalldatetime

DECLARE @dteBeginDate		smalldatetime
DECLARE	@dteEndDate			smalldatetime
DECLARE @intCountParticipant int
DECLARE @intCountDependent	int

DECLARE @varLSServerName	varchar(255)
DECLARE @varLSDatabaseName	varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix		varchar(255)

DECLARE @varSQL				varchar(8000)
DECLARE @varFileName		varchar(255)

DECLARE @intPersonsID		int

DECLARE @intTestMode		int

DECLARE @varJobType			varchar(20)

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	
	SET @intEmployersID = 49
	SET @intJobsID = 202
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
SELECT 	@intTestMode = TestMode
FROM 	mapJobsPrefs
WHERE	mapJobsID = @intJobsID

--PRINT 'TEST MODE = ' + cast(@intTestMode as varchar)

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
CONSOLIDATE CAMPUS TABLES
Get the Next LogLoad ID
*************************************************************************/
-- SET @dteForSP = DATEADD(m,1,GetDate())
-- SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intEmployersID as varchar)
-- PRINT @varSQL
-- EXEC (@varSQL)

-- SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intEmployersID as varchar)
-- EXEC (@varSQL)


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
exec sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 			@intEmployersID, @intJobsID, @intLogLoadID
exec sp_dt_Out_GetCampusPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID
exec sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate 		@intEmployersID, @intJobsID, @intLogLoadID
exec sp_dt_Out_GetCampusDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intLogLoadID


exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate			@intEmployersID, @intJobsID, @varLSPrefix

/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
exec sp_dt_Out_MapperCampusToMapper	@intEmployersID, @intJobsID, 1, 1, 1, 1



/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_PLIC_C011_Prepaid_Legal	@intEmployersID, @intJobsID



/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant'
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalDependent'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- Get Work Phone Extension
UPDATE 	DataOutPLICC011PrepaidLegalParticipant
SET 	WorkPhoneExtension = SUBSTRING(WorkPhone, 
										CHARINDEX(' ', WorkPhone, 1) + 1, 
										Len(WorkPhone) - CHARINDEX(' ', WorkPhone, 1) + 1)
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

-- Strip out dashes in fields
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 	'HomePhone', 	'-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 	'WorkPhone', 	'-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 	'MemberNumber', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 	'MemberNumber', '-', NULL


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-- Check Required fields

-- Employee
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'RecordType'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'LastName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'FirstName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'Address'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'City'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'State'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'PostalCode'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'MemberNumber'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'DateOfBirth'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'HomePhone'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'GroupNumber'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'AgentOfRecord'
-- exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'CoverageType'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'RecordType'

-- Dependent
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'RecordType'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'MemberNumber'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'LastName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'FirstName'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'DateOfBirth'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'RelationshipID'
exec sp_ec_nullcheck		@intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'RecordType'


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE FROM DataOutPLICC011PrepaidLegalHeader
	
--JobType

--Insert the New Header
INSERT INTO DataOutPLICC011PrepaidLegalHeader(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[FileDate],
	[TransmitterName]
	-- [Filler],
	-- [ErrorFlag],
	-- [ActionFlag] 
	)
	VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		GETDATE(),
		'Phoenix Life Insurance Company'
		)

/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE FROM DataOutPLICC011PrepaidLegalTrailer

--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutPLICC011PrepaidLegalParticipant
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag = 0)

SELECT 	@intCountDependent = ISNULL(Count(*), 0)
FROM 	DataOutPLICC011PrepaidLegalDependent
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag = 0)

--Insert the new Trailer
INSERT INTO DataOutPLICC011PrepaidLegalTrailer(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[FileDate],
	[TransmitterName],
	[CountOfRecords]
	-- [Filler],
	-- [ErrorFlag],
	-- [ActionFlag] 
	)
	VALUES(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'T',
		GETDATE(),
		'Phoenix Life Insurance Company',
		@intCountParticipant + @intCountDependent + 2)


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'CoverageEffectiveDate', 20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalParticipant', 'DateOfBirth', 20
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalDependent', 'DateOfBirth', 20

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalHeader', 'FileDate', 20

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC011PrepaidLegalTrailer', 'FileDate', 20

-- need to do this after sp_br_ChangeDateFormat !!!!!
exec sp_br_ZeroPad				@intEmployersID, @intJobsID

--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'Pre_Paid_Legal_' + CONVERT(varchar, GetDate(), 112) + '_wrn.html'
WHERE 	mapJobsID = @intJobsID

--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


/*************************************************************************
UPDATE OUTPUT FILE NAME
*************************************************************************/
-- Get current file name
UPDATE	mapFileCreator
SET		FileName = 'PLIC_' + CONVERT(varchar, GetDate(), 112) + '.txt'
FROM	mapFileCreator
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

