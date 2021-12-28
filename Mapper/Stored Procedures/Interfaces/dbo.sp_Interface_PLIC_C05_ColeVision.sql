SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Interface_PLIC_C05_ColeVision    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_PLIC_C05_ColeVision]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_PLIC_C05_ColeVision]
GO


/****** Object:  Stored Procedure dbo.sp_Interface_PLIC_C05_ColeVision    Script Date: 1/29/2002 12:34:41 PM ******/

CREATE PROCEDURE [dbo].[sp_Interface_PLIC_C05_ColeVision](	@intEmployersID as int,
							@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for PLIC C05 Cole Vision

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Christopher Richards		11/2/2001

History:	

Notes:		Use TestMode = 2 for Audit
		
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
DECLARE @intNextYearMode	int
DECLARE	@intTrackChanges	int

DECLARE @varJobType		varchar(20)
DECLARE @intCampusEmployersID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 49
	SET @intJobsID = 100
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT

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
	
	
/*************************************************************************
GET CAMPUS TABLES

******* YOU NEED TO GET THE TRUE EMPLOYERID FROM CAMPUS TO BE USED WITH CONSOLIDATE **********

*************************************************************************/
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@intEmployersID, @intJobsID, @varLSPrefix, 1,1,1,1,1,1
	
SELECT @intCampusEmployersID = EmployersID
FROM camEmployers
WHERE EmployerKey = @intEmployersID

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
DELETE mapErrors
WHERE mapJobsID = @intJobsID


/*************************************************************************
CAMPUS CLONE TABLES
Load the PersonCampus, PersonCoverageCampus.... Tables
*************************************************************************/
exec sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 		@intEmployersID, @intJobsID, @intLogLoadID
exec sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate 		@intEmployersID, @intJobsID, @intLogLoadID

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
exec sp_DATAOUT_PLIC_C05_ColeVision	@intEmployersID, @intJobsID



/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'SubscriberSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberSSN'

exec sp_br_Chop_Field		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberAreaCode', 3
exec sp_br_Chop_Field		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberWorkAreaCode', 3


UPDATE DataOutPLICC05ColeVisionDetail
SET MemberPhone = SUBSTRING(MemberPhone,5,8)
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	
UPDATE DataOutPLICC05ColeVisionDetail
SET MemberWorkPhone = SUBSTRING(MemberWorkPhone,5,8)
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID

UPDATE DataOutPLICC05ColeVisionDetail
SET MemberWorkExtension = SUBSTRING(MemberWorkExtension,CHARINDEX(' ',MemberWorkExtension,1) + 1, Len(MemberWorkExtension) - CHARINDEX(' ',MemberWorkExtension,1) + 1)
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberPhone', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberWorkPhone', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberPostalCode', '-', NULL

/*************************************************************************
EDIT CHECKS
*************************************************************************/
--Identify the people whose CoverageBeginDate > CoverageEndDate

-- Flag people that were termd more than 3 months ago
/*
Update $TableNameSubscriber
SET ErrorFlag = -1
WHERE CAST(QEDate as datetime) < DATEADD(m,-3,GetDate())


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
BUSINESS RULES
*************************************************************************/
exec sp_br_ZeroPad	@intEmployersID, @intJobsID

--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'SubscriberDOB', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberDOB', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'EffectiveDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'DisenrollDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionDetail', 'MemberDeceasedDate', 999

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionHeader', 'CreateDate', 999

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPLICC05ColeVisionHeader', 'CreateTime', ':', NULL



UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutPLICC05ColeVisionDetail DO
		INNER JOIN ArchiveDataOutPLICC05ColeVisionDetail ADO ON DO.mapJobsID = ADO.mapJobsID
															AND ISNULL(DO.SubscriberSSN,'') = RIGHT(ISNULL(ADO.SubscriberSSN,''),9)
															AND ISNULL(DO.MemberSSN,'') = RIGHT(ISNULL(ADO.MemberSSN,''),9)
															AND ISNULL(DO.MemberDOB,'') = RIGHT(ISNULL(ADO.MemberDOB,''),9)
WHERE	DO.mapJobsID = @intJobsID
AND		DO.DisenrollDate IS NOT NULL
AND		ADO.DisenrollDate IS NOT NULL
AND		DATEDIFF(
			day,
			CAST((substring(DO.DisenrollDate,1,2) + "/" + substring(DO.DisenrollDate,3,2) + "/" + substring(DO.DisenrollDate,5,4)) as datetime),
			CAST((substring(ADO.DisenrollDate,1,2) + "/" + substring(ADO.DisenrollDate,3,2) + "/" + substring(ADO.DisenrollDate,5,4)) as datetime)
			) = 0


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE 
FROM DataOutPLICC05ColeVisionHeader
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	
--JobType
SET @varJobType = CASE @intTestMode
			WHEN 1 THEN 'TST'
			WHEN 0 THEN 'ENR'
			WHEN 2 THEN 'AUD'
			END

--Insert the New Header
INSERT INTO DataOutPLICC05ColeVisionHeader
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[FileType],
	[SenderName],
	[SenderContact],
	[CreateDate],
	[CreateTime],
	--[EnrollmentEntityID],
	[JobType],
	[FullFileIndicator]
	--[DisenrollAfterFullFileIndicator]
	--[EnrollmentDate],
	--[DisenrollmentDate],
	)
	VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'HDR',
		'ENROLL',
		'Benefit America',
		'Sharon Sneed 800-319-5633 x136',
		CONVERT(varchar,GetDate(),101),
		CONVERT(varchar,GetDate(),108),
		--
		@varJobType,
		'Y'
		--'Y'
		)

/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM DataOutPLICC05ColeVisionTrailer
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID

--Get Counts of the Records
SELECT @intCountParticipant = ISNULL(Count(*),0)
FROM DataOutPLICC05ColeVisionDetail
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	AND (ErrorFlag IS NULL OR ErrorFlag = 0)

--Insert the new Trailer
INSERT INTO DataOutPLICC05ColeVisionTrailer
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[RecordCount])
	VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'TRL',
		@intCountParticipant + 2)


/*************************************************************************
Change Tracking
*************************************************************************/
--Log the Records to the Archive Table
IF	@intTestMode = 0
	BEGIN
	
		INSERT INTO ArchiveDataOutPLICC05ColeVisionDetail
		SELECT	*
		FROM	DataOutPLICC05ColeVisionDetail
		WHERE	mapJobsID = @intJobsID
		AND		ErrorFlag IS NULL
		AND		DisenrollDate IS NOT NULL
		
	END

--UPDATE FILENAME
--Update ErrorTableName
UPDATE mapErrorReport
SET [FileName] = 'COBRA' + CONVERT(varchar, GetDate(),112) + '_err.html'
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

