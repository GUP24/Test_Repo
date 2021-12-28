SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Interface_Ptek_Ceridain_COBRA    Script Date: 4/5/2002 10:25:44 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Ptek_Ceridain_COBRA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Ptek_Ceridain_COBRA]
GO


/****** Object:  Stored Procedure dbo.sp_Interface_Ptek_Ceridain_COBRA    Script Date: 1/29/2002 12:34:41 PM ******/

CREATE PROCEDURE [dbo].[sp_Interface_Ptek_Ceridain_COBRA](	@intEmployersID as int,
							@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for Ptek Ceridian  

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		8/2/01

History:	
10/1/01		Christopher Richards	Added More Filters - 
									Error's people who appear in the Archive Table
									Flag People that have been terminated more than 3 Months ago
									Insert the Records into the Archive Table when not in Test mode

07/09/2004	Thuy Bui				Added FAST_FORWARD to cursor creation

04/22/2005	Thuy Bui				Use distinct ErrorFlag value

05/09/2005	Thuy Bui				Deirdre Dwane <ddwane>, 5/9/2005: 
									Please remove logic preventing dependents without SSN to be sent.
									
05/17/2005	Jason Carden			Added script to populate Archive...Participant & Dependent...History tables
*******************************************************************/

DECLARE @intErrorCode 			int 
DECLARE @intLogLoadID			int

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
DECLARE	@intDependentsID		int
DECLARE	@intTableRecordID		int

DECLARE @intTestMode			int
DECLARE @intCampusEmployersID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 1
	SET @intJobsID = 10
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
WHERE 	mapJobsID = @intJobsID

--PRINT 'TEST MODE = ' + cast(@intTestMode as varchar)


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID,@intJobsID,NULL,NULL,NULL,NULL


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT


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
							@intOrgFieldsValues 		= 1,
							@intPayCycleAndCalendar		= 1,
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
CONSOLIDATE CAMPUS TABLES
Get the Next LogLoad ID
*************************************************************************/


/*************************************************************************
BUSINESS RULES
Flag the Dependents as being eligible who's Persons are not.  
SP Run from Production Server
*************************************************************************/
--SET @varSQL =  @varLSPrefix + '[stp_DependentCobra] ' + CAST(@intCampusEmployersID as varchar)
--EXEC (@varSQL)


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
exec sp_dt_Out_GetCampusCOBRATables									@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
exec sp_dt_Out_MapperCampusToMapper40 	@intEmployersID 				= @intEmployersID,
										@intJobsID						= @intJobsID,
										@intPersons						= 1,
			     						@intPersonCoverage				= 1,
			     						@intDependents					= 1,
			     						@intDependentCoverage			= 1,
			     						@intBeneficiaryCoveragePercents = 0,
			     						@intPendingPersonCoverage		= 0,
			     						@intPersonDependentCobraCoverage= 1


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUTCeridianCOBRA	@intEmployersID, @intJobsID


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Make sure the QECode exists in the Coversion Table
UPDATE	DataOutPtekCeridianCOBRAParticipant
SET 	QECode = -1
WHERE 	QECode NOT IN 
		(
			Select 	CodeValue
			FROM 	Conversion
			WHERE 	TableName = 'DataOutPtekCeridianCOBRAParticipant'
			AND 	ColumnName = 'QECode'
			AND 	mapEmployersID = @intEmployersID
			AND 	mapJobsID = @intJobsID
		)	
AND 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant'
exec sp_Conversion 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRADependent'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_AppendVarCharToField	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRADependent','PartSSN',' '

exec sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'FSAAmount'

--Delete People that we have already sent
UPDATE 	P
SET 	[ErrorFlag] = 1
FROM	DataOutPtekCeridianCOBRAParticipant P
		INNER JOIN ArchiveDataOutPtekCeridianCOBRAParticipant AP 	ON 	P.SSN 		= 	AP.SSN
																	AND P.QEDate 	= 	AP.QEDate
WHERE 	P.mapJobsID = @intJobsID
AND		(
			AP.ErrorFlag IS NULL 
		OR	AP.ErrorFlag = 0
		)

UPDATE 	D
SET 	[ErrorFlag] = 1
FROM 	DataOutPtekCeridianCOBRADependent D
		INNER JOIN ArchiveDataOutPtekCeridianCOBRADependent DP 		ON 	D.PartSSN 	= 	DP.PartSSN
																	AND D.DOB 		= 	DP.DOB
WHERE 	D.mapJobsID = @intJobsID
AND		(
			DP.ErrorFlag IS NULL 
		OR	DP.ErrorFlag = 0
		)


--Update Date's Previous to 7/1/96 = 7/1/96
UPDATE 	DataOutPtekCeridianCOBRAParticipant 
SET 	WaitBeginDt = '7/1/96'
WHERE 	CAST(WaitBeginDt as datetime) < '7/1/96'
AND		mapJobsID = @intJobsID


UPDATE 	DataOutPtekCeridianCOBRAParticipant 
SET 	MedCovDt = '7/1/96'
WHERE 	CAST(MedCovDt as datetime) < '7/1/96'
AND		mapJobsID = @intJobsID


UPDATE 	DataOutPtekCeridianCOBRADependent 
SET 	WaitBeginDt = '7/1/96'
WHERE 	CAST(WaitBeginDt as datetime) < '7/1/96'
AND		mapJobsID = @intJobsID


UPDATE 	DataOutPtekCeridianCOBRADependent 
SET 	MedCovDt = '7/1/96'
WHERE 	CAST(MedCovDt as datetime) < '7/1/96'
AND		mapJobsID = @intJobsID


--Set MedOpt = NULL and Option is Dental Only
UPDATE 	DataOutPtekCeridianCOBRAParticipant 
SET 	MedOpt = null, MedFamStat = Null 
WHERE 	MedCar IS NULL OR MedCar = ''
AND		mapJobsID = @intJobsID


-- Change Middle Name to Middle Initial --
UPDATE 	DataOutPtekCeridianCOBRAParticipant
SET 	MI = SUBSTRING(MI, 1, 1)
WHERE	mapJobsID = @intJobsID


UPDATE 	DataOutPtekCeridianCOBRADependent
SET 	MI = SUBSTRING(MI,1,1)
WHERE	mapJobsID = @intJobsID


--Add Parens to Phone Number
UPDATE 	DataOutPtekCeridianCOBRAParticipant
SET 	Phone = '(' + SUBSTRING(Phone,1,3) + ')' + SUBSTRING(Phone,5,8)
WHERE 	Phone IS NOT NULL 
AND		Phone NOT Like '%(%)%'
AND		mapJobsID = @intJobsID


/*************************************************************************
EDIT CHECKS
*************************************************************************/
--Identify the people whose CoverageBeginDate > CoverageEndDate

-- Flag people that were termd more than 3 months ago
Update 	DataOutPtekCeridianCOBRAParticipant
SET 	ErrorFlag = -1
WHERE 	CAST(QEDate as datetime) < DATEADD(m, -3, GetDate())
AND 	(
			ErrorFlag IS NULL 
		OR	ErrorFlag = 0
		)
AND		mapJobsID = @intJobsID


--Identify people whose QEDate or BenTermDate IS NULL
--EXEC sp_ec_isnumeric @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'QEDate'
--EXEC sp_ec_isnumeric @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'BenTermDate'


--Check Dependents with NO SSN
-- Deirdre Dwane <ddwane>, 5/9/2005: Please remove logic preventing dependents without SSN to be sent.
/*
Update 	DataOutPtekCeridianCOBRAParticipant
SET 	ErrorFlag = 2
WHERE 	RecordSource = 'D' 
AND 	SSN IS NULL 
AND 	mapJobsID = @intJobsID


INSERT 	INTO mapErrors
SELECT 	mapJobsID, 
		50000, 
		RecordID, 
		'SSN', 
		'DataOutPtekCeridianCOBRAParticipant', 
		NULL, 
		'E', 
		0,
		1
FROM 	DataOutPtekCeridianCOBRAParticipant
WHERE 	RecordSource = 'D' 
AND 	SSN IS NULL 
AND 	mapJobsID = @intJobsID
*/


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE 
FROM 	DataOutPtekCeridianCOBRAHeader 
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

	
--Get the Date Of the Last Success
SELECT 	@dteBeginDate = ISNULL(MAX(CompletedDateTime), GetDate())	
FROM 	mapFileLoadLog
WHERE 	mapJobsID = @intJobsID 
AND 	LoadSuccess = 1


--Insert the New Header
INSERT INTO DataOutPtekCeridianCOBRAHeader 
		(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		RecType,
		CoName,
		AcctNum,
		RptBegDat,
		RptEndDat,
		CreateDT,
		[DataType],
		[Database]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		'PTEK HOLDINGS INC',
		'593090113',
		CONVERT(varchar,@dteBeginDate,112),
		CONVERT(varchar,GetDate(),112),
		CONVERT(varchar,GetDate(),112),
		'ALL',
		'COBRA'
		)


/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutPtekCeridianCOBRATrailer 
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID


--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*),0)
FROM 	DataOutPtekCeridianCOBRAParticipant
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(
			ErrorFlag IS NULL 
		OR ErrorFlag <= 0
		)

	
SELECT 	@intCountDependent = ISNULL(Count(*),0)
FROM 	DataOutPtekCeridianCOBRADependent
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(
			ErrorFlag IS NULL 
		OR ErrorFlag <= 0
		)


--Insert the new Trailer
INSERT INTO DataOutPtekCeridianCOBRATrailer 
		(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		RecType,
		CoName,
		AcctNum,
		RptBegDat,
		RptEndDat,
		CreateDT,
		TotRecords,
		TotPartic,
		TotDepend
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'T',
		'PTEK HOLDINGS INC',
		'593090113',
		CONVERT(varchar,@dteBeginDate,112),
		CONVERT(varchar,GetDate(),112),
		CONVERT(varchar,GetDate(),112),
		@intCountParticipant + @intCountDependent,
		@intCountParticipant,
		@intCountDependent
		)


/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_ZeroPad	@intEmployersID, @intJobsID

--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'DOB'			,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'QEDate'		,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'BenTermDt'		,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'HireDate'		,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'WaitBeginDt'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'MedCovDt'		,112

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRADependent', 	'DOB'			,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRADependent', 	'WaitBeginDt'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRADependent', 	'MedCovDt'		,112


--UPDATE FILENAME
SET 	@varFileName = 'ptk' + SUBSTRING(CONVERT(varchar, GetDate(),1),1,2) + SUBSTRING(CONVERT(varchar, GetDate(),1),4,2) + SUBSTRING(CONVERT(varchar, GetDate(),1),7,2) + '.qe1'

UPDATE 	mapFileCreator
SET 	FileName = @varFileName
WHERE 	mapJobsID = @intJobsID


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'COBRA' + CONVERT(varchar, GetDate(),112) + '_err.html'
WHERE 	mapJobsID = @intJobsID


--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE
IF 	@intTestMode = 0
BEGIN
	-- Sent records
	DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

	SELECT 	TableRecordID
	FROM 	DataOutPtekCeridianCOBRAParticipant 
	WHERE	(
				ErrorFlag IS NULL 
			OR ErrorFlag <=0
			) 
		
	OPEN CobraUpdate
	
	FETCH NEXT FROM CobraUpdate INTO @intTableRecordID
	
	WHILE @@FETCH_STATUS = 0
	BEGIN
		SET @varSQL = 	'UPDATE [PersonDependentCobraCoverage] ' +
						'SET    SendStatusFlag = 1, SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',AuditLogonID = -99 ' +
						'WHERE  TableRecordID = ' + CAST(@intTableRecordID as varchar)

		INSERT INTO mapExecuteStatements 
			(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
			Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
			
		FETCH NEXT FROM CobraUpdate INTO @intTableRecordID
	END
	
	CLOSE CobraUpdate
	
	DEALLOCATE CobraUpdate
	
	
	DECLARE CobraUpdate CURSOR FAST_FORWARD FOR
	SELECT 	TableRecordID
	FROM 	DataOutPtekCeridianCOBRADependent
	WHERE 	(
				ErrorFlag IS NULL 
			OR	ErrorFlag <=0
			)

	OPEN CobraUpdate

	FETCH NEXT FROM CobraUpdate INTO @intTableRecordID

	WHILE @@FETCH_STATUS = 0
	BEGIN
		SET @varSQL = 	'UPDATE [PersonDependentCobraCoverage] ' +
						'SET    SendStatusFlag = 1, SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',AuditLogonID = -99 ' +
						'WHERE  TableRecordID = ' + CAST(@intTableRecordID as varchar)

		INSERT INTO mapExecuteStatements 
			(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
			Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
		
		FETCH NEXT FROM CobraUpdate INTO @intTableRecordID
	END
	
	CLOSE CobraUpdate
	DEALLOCATE CobraUpdate
	

	-- Err records
	DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

	SELECT 	TableRecordID
	FROM 	DataOutPtekCeridianCOBRAParticipant 
	WHERE	ISNULL([ErrorFlag], 0) > 0
		
	OPEN CobraUpdate
	
	FETCH NEXT FROM CobraUpdate INTO @intTableRecordID
	
	WHILE @@FETCH_STATUS = 0
	BEGIN
		SET @varSQL = 	'UPDATE [PersonDependentCobraCoverage] ' +
						'SET    SendStatusFlag = 2, SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',AuditLogonID = -99 ' +
						'WHERE  TableRecordID = ' + CAST(@intTableRecordID as varchar)

		INSERT INTO mapExecuteStatements 
			(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
			Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
			
		FETCH NEXT FROM CobraUpdate INTO @intTableRecordID
	END
	
	CLOSE CobraUpdate
	
	DEALLOCATE CobraUpdate
	
	
	DECLARE CobraUpdate CURSOR FAST_FORWARD FOR
	SELECT 	TableRecordID
	FROM 	DataOutPtekCeridianCOBRADependent
	WHERE	ISNULL([ErrorFlag], 0) > 0

	OPEN CobraUpdate

	FETCH NEXT FROM CobraUpdate INTO @intTableRecordID

	WHILE @@FETCH_STATUS = 0
	BEGIN
		SET @varSQL = 	'UPDATE [PersonDependentCobraCoverage] ' +
						'SET    SendStatusFlag = 2, SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',AuditLogonID = -99 ' +
						'WHERE  TableRecordID = ' + CAST(@intTableRecordID as varchar)

		INSERT INTO mapExecuteStatements 
			(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
			Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
		
		FETCH NEXT FROM CobraUpdate INTO @intTableRecordID
	END
	
	CLOSE CobraUpdate
	DEALLOCATE CobraUpdate
	

	SET @varSQL = 	'UPDATE PDCC ' +
					'SET SendStatusFlag = 2, AuditLogonID = -99 ' +
					'FROM [PersonDependentCobraCoverage] AS PDCC ' +
					'INNER JOIN [Persons] AS P ON PDCC.PersonsID = P.PersonsID ' +
					'WHERE PDCC.SendStatusFlag = 0 ' +
					'AND PDCC.RecordStatusFlag = 0 ' + 
					'AND P.TerminationDate IS NOT NULL ' + 
					'AND P.TerminationDate < ''5/1/2000'''

	INSERT INTO mapExecuteStatements 
		(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
		Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)

	SET @varSQL = 	'UPDATE PDCC ' +
					'SET SendStatusFlag = 2, AuditLogonID = -99 ' +
					'FROM [PersonDependentCobraCoverage] AS PDCC ' +
					'INNER JOIN [Options] AS O ON PDCC.ProductsID = O.ProductsID AND PDCC.OptionsID = O.OptionsID ' +
					'WHERE PDCC.SendStatusFlag = 0 ' +
					'AND PDCC.RecordStatusFlag = 0 ' + 
					'AND O.OptOutFlag = 1'

	INSERT INTO mapExecuteStatements 
		(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
		Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
	
	
	-- Move the items to the Archive Table
	INSERT INTO ArchiveDataOutPtekCeridianCOBRAParticipant 
	SELECT	* 
	FROM 	DataOutPtekCeridianCOBRAParticipant 
	WHERE	mapJobsID = @intJobsID

	INSERT INTO ArchiveDataOutPtekCeridianCOBRADependent
	SELECT 	* 
	FROM 	DataOutPtekCeridianCOBRADependent
	WHERE	mapJobsID = @intJobsID
	
	INSERT INTO ArchiveDataOutPtekCeridianCOBRAParticipantHistory
	SELECT	* 
	FROM 	DataOutPtekCeridianCOBRAParticipant 
	WHERE	mapJobsID = @intJobsID

	INSERT INTO ArchiveDataOutPtekCeridianCOBRADependentHistory
	SELECT 	* 
	FROM 	DataOutPtekCeridianCOBRADependent
	WHERE	mapJobsID = @intJobsID
END


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

