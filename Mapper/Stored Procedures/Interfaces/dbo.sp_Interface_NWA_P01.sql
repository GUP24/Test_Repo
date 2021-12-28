CREATE PROCEDURE stage.sp_Interface_NWA_P01 (	@intEmployersID as int,
							@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for NWA P01 Interface

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Christopher Richards		10/12/2001

History:	
		
*******************************************************************/

DECLARE @intErrorCode 		int 
DECLARE @intLogLoadID		int

DECLARE @dteForSP		smalldatetime
DECLARE @dteDataAsOfDate	smalldatetime

DECLARE @dteBeginDate		smalldatetime
DECLARE	@dteEndDate		smalldatetime
DECLARE @intCount		int
DECLARE @intTotalAmount		int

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

SET NOCOUNT ON

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 50
	SET @intJobsID = 13
*/

/*************************************************************************
TEST MODE
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
SELECT 	@intTestMode = TestMode
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @intJobsID

--PRINT 'TEST MODE = ' + cast(@intTestMode as varchar)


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
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@intEmployersID, @intJobsID, @varLSPrefix, 1,1,1,1--,1,1
	
SELECT @intCampusEmployersID = EmployersID
FROM camEmployers
WHERE EmployerKey = @intEmployersID



/*************************************************************************
CONSOLIDATE CAMPUS TABLES
Get the Next LogLoad ID
*************************************************************************/


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID,@intJobsID,NULL,NULL,NULL,NULL


/*************************************************************************
BUSINESS RULES
Run this SP on the Campus Database
*************************************************************************/


/*************************************************************************
CAMPUS CLONE TABLES
Load the PersonCampus, PersonCoverageCampus.... Tables
*************************************************************************/
EXEC sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 		@intEmployersID, @intJobsID, @intLogLoadID
EXEC sp_dt_Out_GetCampusPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
exec sp_dt_Out_MapperCampusToMapper 	@intEmployersID, @intJobsID,1,1


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_NWA_P01	@intEmployersID, @intJobsID



/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutNWAP01Deduction'



/*************************************************************************
BUSINESS RULES
*************************************************************************/


exec sp_br_Roundto2ImpliedDecimal @intEmployersID,@intJobsID, 'DataOutNWAP01Deduction','BiDedAmt'
exec sp_br_Roundto2ImpliedDecimal @intEmployersID,@intJobsID, 'DataOutNWAP01Deduction','MonthLimAmt'


exec sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutNWAP01Deduction', 'SSN'

--Multiply the Monthly Limit if it is null
UPDATE DataOutNWAP01Deduction
SET MonthLimAmt = CAST(BiDedAmt as int) * 2
WHERE MonthLimAmt IS NULL

/*************************************************************************
EDIT CHECKS
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/

--UPDATE FILENAME
SET @varFileName = 'NWA_P01_data_' + CONVERT(varchar, GetDate(),112) + '.txt'
UPDATE mapFileCreator
SET FileName = @varFileName
WHERE mapJobsID = @intJobsID


--Update ErrorTableName
UPDATE mapErrorReport
SET [FileName] = 'NWA_P01_' + CONVERT(varchar, GetDate(),112) + '_wrn.html'
WHERE mapJobsID = @intJobsID


/*************************************************************************
EDIT CHECKS
*************************************************************************/

			

/*****************************************************************************
ARCHIVE DATA
*****************************************************************************/
IF @intTestMode = 0
	BEGIN
	
	INSERT INTO [DataOutNWAP01Deduction] (
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PersonsID],
			[PersonsCoverageID],
			[EmployeeNo],
			[SSN],
			[BiDedAmt],
			[MonthLimAmt],
			[FirstName],
			[LastName],
			[ProductsID],
			[OptionsID],
			[ActionFlag])
		SELECT 
			ADO.[mapEmployersID],
			ADO.[mapJobsID],
			ADO.[mapFileLoadLogID],
			ADO.[PersonsID],
			ADO.[PersonsCoverageID],
			ADO.[EmployeeNo],
			ADO.[SSN],
			'0',
			'0',
			ADO.[FirstName],
			ADO.[LastName],
			ADO.[ProductsID],
			ADO.[OptionsID],
			'TERM'
		FROM 	ArchiveDataOutNWAP01Deduction ADO
				LEFT JOIN DataOutNWAP01Deduction DO ON ADO.mapJobsID = DO.mapJobsID
												AND ADO.SSN = DO.SSN
		WHERE	DO.SSN IS NULL
		AND		ADO.mapJobsID = @intJobsID
		
		
		DELETE
		FROM	ArchiveDataOutNWAP01Deduction
		WHERE	mapJobsID = @intJobsID

	
		INSERT INTO ArchiveDataOutNWAP01Deduction
		SELECT	*
		FROM	DataOutNWAP01Deduction
		WHERE	mapJobsID = @intJobsID
		AND		ActionFlag IS NULL
	
	
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  ******
**********************/
--Delete the Old Header
DELETE 
FROM DataOutNWAP01Header 
WHERE mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID

--Insert the new Header
INSERT INTO DataOutNWAP01Header
		([mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[SenderID],
		[ReceiverID],
		[ControlID],
		[FileCreationDateTime],
		[DataAsOfDate])
	VALUES
		(@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'HD',
		'62-1848256',
		'41-0449230',
		@intLogLoadID,
		CONVERT(varchar, GetDate(), 101) + ' ' + CONVERT(varchar, GetDate(), 24),
		CONVERT(varchar, GetDate(), 101) + ' ' + CONVERT(varchar, GetDate(), 24))
		
/*************************************************************************
BUSINESS RULES
*************************************************************************/

exec sp_br_ZeroPad	@intEmployersID, @intJobsID
	
/*************************************************************************
CONVERSION
*************************************************************************/
--Do the Trailer Record


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE mapFileLoadLog 
SET CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE mapFileLoadLogID = @intLogLoadID	




go
dba.stagetodbo
go
