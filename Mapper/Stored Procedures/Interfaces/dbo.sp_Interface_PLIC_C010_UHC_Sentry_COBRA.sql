SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Interface_PLIC_C010_UHC_Sentry_COBRA    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_PLIC_C010_UHC_Sentry_COBRA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_PLIC_C010_UHC_Sentry_COBRA]
GO


CREATE PROCEDURE [dbo].[sp_Interface_PLIC_C010_UHC_Sentry_COBRA](	@intEmployersID as int,
														@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for PLIC UHC Sentry COBRA pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		11/09/2001

History:	Hung Bui 		11/09/2001	Created
			Hung Bui		01/07/2002	Modified	Added column DependentSSN to the output file.
													Stripped off "-" character from Dependent SSN field

			Hung Bui		01/09/2002	Modified	Remove records that has Qualifying Event Date < 01/01/2002
			Hung Bui		03/12/2002	Modified	Added code to handle the new spec & clean up.
			Hung Bui		05/30/2002	Modified	Implement revision 1.7
													Added HealthCare Flexible Spending Account code & cost
*******************************************************************/

DECLARE @intLogLoadID			int

DECLARE	@dteQualifyingEventDate	smalldatetime

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)
DECLARE @varFileName			varchar(255)

DECLARE @intPersonsID			int
DECLARE	@intTableRecordIDMed	int
DECLARE	@intTableRecordIDDent	int
DECLARE	@intTableRecordIDVis	int
DECLARE	@intTableRecordIDFSA	int

DECLARE @intTestMode			int

DECLARE @intCampusEmployersID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID = 49
	SET @intJobsID = 201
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
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@intEmployersID, @intJobsID, @varLSPrefix, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1

SELECT @intCampusEmployersID = EmployersID
FROM camEmployers
WHERE EmployerKey = @intEmployersID

/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, NULL, NULL, NULL, NULL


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
CONVERSION
*************************************************************************/


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_PLIC_C010_UHC_Sentry	@intEmployersID, @intJobsID


/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- It is now in the Conversion table
/*
UPDATE	DataOutPLICC010UHCSentry
SET		MedicalPlanTier = 
			CASE MedicalPlanTier
				WHEN '9' THEN '2'
				WHEN '14' THEN '3'
				WHEN '25' THEN '5'
				WHEN '4' THEN '6'
				WHEN '19' THEN '7'
				WHEN '28' THEN '8'
				ELSE MedicalPlanTier
			END,
		DentalPlanTier = 
			CASE DentalPlanTier
				WHEN '9' THEN '2'
				WHEN '14' THEN '3'
				WHEN '25' THEN '5'
				WHEN '4' THEN '6'
				WHEN '19' THEN '7'
				WHEN '28' THEN '8'
				ELSE DentalPlanTier
			END,
		VisionPlanTier = 
			CASE VisionPlanTier
				WHEN '9' THEN '2'
				WHEN '14' THEN '3'
				WHEN '25' THEN '5'
				WHEN '4' THEN '6'
				WHEN '19' THEN '7'
				WHEN '28' THEN '8'
				ELSE VisionPlanTier
			END
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
*/

-- Location Name
UPDATE	Out
SET		Location = CEL.EmployerKey
FROM	DataOutPLICC010UHCSentry AS Out
			INNER JOIN camEmployers AS CE ON CE.EmployerKey = CAST(Out.mapEmployersID AS VARCHAR)
			INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
				AND CEL.EmployersLocationID = CAST(Out.Location AS int)
WHERE	Out.mapEmployersID = @intEmployersID
AND		Out.mapJobsID = @intJobsID

-- OrgFieldsValues
EXEC sp_br_OrgFieldsValues_Reverse @intEmployersID, @intJobsID, 'DataOutPLICC010UHCSentry', 'OrgField3ID'

-- Blank out Plan & Tier field if decline coverage
UPDATE	DataOutPLICC010UHCSentry
SET		MedicalPlan = Null,
		MedicalPlanTier = Null
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		MedicalPlan IN ('12', '13')		-- Decline, Waive

UPDATE	DataOutPLICC010UHCSentry
SET		DentalPlan = Null,
		DentalPlanTier = Null
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		DentalPlan IN ('5', '6')		-- Decline, Waive

UPDATE	DataOutPLICC010UHCSentry
SET		VisionPlan = Null,
		VisionPlanTier = Null
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		VisionPlan = '2'				-- Decline


-- HTB CODECHANGE 20020109
-- Delete People that have QualifyingEventDate <= '12/31/2001'
SET @dteQualifyingEventDate = '12/31/2001'

DELETE
FROM 	DataOutPLICC010UHCSentry 
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		CAST(QualifyingEventDate AS SMALLDATETIME) <= @dteQualifyingEventDate


-- Delete People that we have already sent
UPDATE 	P
SET 	ErrorFlag = 1
FROM 	DataOutPLICC010UHCSentry P
			INNER JOIN ArchiveDataOutPLICC010UHCSentry AP ON P.SSN = AP.SSN
				AND P.QualifyingEventDate = AP.QualifyingEventDate
WHERE 	AP.ErrorFlag IS NULL or AP.ErrorFlag = 0


/*************************************************************************
EDIT CHECKS
*************************************************************************/



/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/


/**********************
*****	Trailer  ******
**********************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC010UHCSentry', 'DOB', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC010UHCSentry', 'QualifyingEventDate', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC010UHCSentry', 'BillingBeginDate', 101

exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC010UHCSentry', 'SSN', 			'-', NULL
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC010UHCSentry', 'DependentSSN', 	'-', NULL

exec sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, 'DataOutPLICC010UHCSentry', 'MonthlyIncrements'

exec sp_br_ZeroPad				@intEmployersID, @intJobsID

exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPLICC010UHCSentry'


--UPDATE FILENAME
SET @varFileName = 'PLIC_COBRA_' + 
					SUBSTRING(CONVERT(varchar, GetDate(), 20), 1, 4) + 
					SUBSTRING(CONVERT(varchar, GetDate(), 20), 6, 2) + 
					SUBSTRING(CONVERT(varchar, GetDate(), 20), 9, 2) + '.txt'
					
UPDATE 	mapFileCreator
SET 	FileName = @varFileName
WHERE 	mapJobsID = @intJobsID

--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'NCO_Cobra_' + 
					SUBSTRING(CONVERT(varchar, GetDate(), 20), 1, 4) + 
					SUBSTRING(CONVERT(varchar, GetDate(), 20), 6, 2) + 
					SUBSTRING(CONVERT(varchar, GetDate(), 20), 9, 2) + 
					'_wrn.html'
WHERE 	mapJobsID = @intJobsID

--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE
IF @intTestMode = 0
BEGIN
	DECLARE CobraUpdate CURSOR FOR
		SELECT 	TableRecordIDMed, TableRecordIDDent, TableRecordIDVis, TableRecordIDFSA
		FROM 	DataOutPLICC010UHCSentry 
		WHERE 	(ErrorFlag IS NULL OR ErrorFlag <=0)
		--AND 	RecordSource = 'P'
		
	OPEN CobraUpdate
	
	FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA
	
	WHILE @@FETCH_STATUS = 0
	BEGIN
		
		--Check to see if there is a Medical Record
		IF @intTableRecordIDMed IS NOT NULL
			BEGIN
			SET @varSQL = 	'UPDATE 	[PersonDependentCobraCoverage] ' +
							'SET 	SendStatusFlag = 1, SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',AuditLogonID = -99 ' +
							'WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMed as varchar)

			INSERT INTO mapExecuteStatements 
				(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
				Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
			END
		
		--Check to see if there is a Dental Record
		IF @intTableRecordIDDent IS NOT NULL
			BEGIN
			SET @varSQL = 	'UPDATE 	[PersonDependentCobraCoverage] ' +
							'SET 	SendStatusFlag = 1, SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',AuditLogonID = -99 ' +
							'WHERE 	TableRecordID = ' + CAST(@intTableRecordIDDent as varchar)

			INSERT INTO mapExecuteStatements 
				(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
				Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
			END

		--Check to see if there is a Vision Record
		IF @intTableRecordIDVis IS NOT NULL
			BEGIN
			SET @varSQL = 	'UPDATE 	[PersonDependentCobraCoverage] ' +
							'SET 	SendStatusFlag = 1, SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',AuditLogonID = -99 ' +
							'WHERE 	TableRecordID = ' + CAST(@intTableRecordIDVis as varchar)

			INSERT INTO mapExecuteStatements 
				(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
				Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
			END
		
		--Check to see if there is a FSA Record
		IF @intTableRecordIDFSA IS NOT NULL
			BEGIN
			SET @varSQL = 	'UPDATE 	[PersonDependentCobraCoverage] ' +
							'SET 	SendStatusFlag = 1, SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',AuditLogonID = -99 ' +
							'WHERE 	TableRecordID = ' + CAST(@intTableRecordIDFSA as varchar)

			INSERT INTO mapExecuteStatements 
				(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
				Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
			END
		

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA
	END
	
	CLOSE CobraUpdate
	DEALLOCATE CobraUpdate

	/*
	DECLARE CobraUpdate CURSOR FOR
		SELECT 	DependentsID
		FROM 	DataOutPLICC010UHCSentry
		WHERE 	(ErrorFlag IS NULL OR ErrorFlag <=0) AND RecordSource = 'D'
	
	OPEN CobraUpdate
	FETCH NEXT FROM CobraUpdate INTO @intPersonsID
	WHILE @@FETCH_STATUS = 0
	BEGIN
		SET @varSQL = 'UPDATE [Dependents] ' +
				'SET COBRAFlag = 2 ' + 
				'WHERE DependentsID = ' + CAST(@intPersonsID as varchar)

		INSERT INTO mapExecuteStatements 
			(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
			Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, REPLACE(@varSQL, '''', ''''''), 0)

		FETCH NEXT FROM CobraUpdate INTO @intPersonsID
	END
	
	CLOSE CobraUpdate
	DEALLOCATE CobraUpdate
*/
	-- HTB
	-- Added code to remove leftover Dependents records with COBRA flag that still set to 4
/*	SET @varSQL = 	'UPDATE D ' +
					'SET COBRAFlag = 5 ' +
					'FROM [Persons] AS P ' +
					' INNER JOIN [Employers] AS E ON E.EmployersID = P.EmployersID ' +
					' INNER JOIN [Dependents] AS D ON D.PersonsID = P.PersonsID ' +
					'WHERE E.EmployerKey = ''' + CAST(@intEmployersID AS VARCHAR) + ''' ' +
					'AND D.COBRAFlag = 4'
*/
/*
	INSERT INTO mapExecuteStatements 
		(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
		Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, REPLACE(@varSQL, '''', ''''''), 0)
*/
/*
INSERT INTO mapExecuteStatements 
		(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
		Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
*/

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
	INSERT INTO ArchiveDataOutPLICC010UHCSentry
		SELECT * FROM DataOutPLICC010UHCSentry 
	
	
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

