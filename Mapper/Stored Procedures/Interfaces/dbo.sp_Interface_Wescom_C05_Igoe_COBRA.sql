create procedure stage.sp_Interface_Wescom_C05_Igoe_COBRA
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will pull new hires data for Wescom

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		08/30/2004

History:	Thuy Bui		08/30/2004		Created

			Thuy Bui		02/10/2005		Err People that we have already sent

			Thuy Bui		03/14/2006		TD #1160, Wescom-C05-Igoe: Update plan code mapping for Kaiser options
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 63
SET		@intJobsID 		= 607

exec 	dbo.sp_Interface_Wescom_C05_Igoe_COBRA 	@intEmployersID, 
												@intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(500)

DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE	@intTableRecordIDMed	int
DECLARE	@intTableRecordIDEAP	int
DECLARE	@intTableRecordIDFSA	int
DECLARE	@intTableRecordIDOth	int

DECLARE @varSQL					varchar(8000)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= 63
	SET 	@intJobsID 			= 607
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
		SET		@intError = 1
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
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  			@intJobsID, 
										DEFAULT, 
										@varLSServerName OUTPUT, 
										@varLSDatabaseName OUTPUT, 
										@intLSCurrentDatabase OUTPUT, 
										@intLSServerAddressesID OUTPUT

exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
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
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID


exec sp_dt_Out_GetCampusCOBRATables	@intEmployersID, 
									@intJobsID, 
									@intLogLoadID


--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_DATAOUT_Wescom_C05_Igoe_COBRA		@intEmployersID, 
											@intJobsID,
											@intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Additonal CONVERSION
*************************************************************************/
create table #tmp
      (
      	PersonsMapperID	uniqueidentifier
      )
      
      
-- Medical
INSERT	INTO #tmp

SELECT	PersonsMapperID
FROM	DataOutWescomC05IgoeCOBRA AS DO
WHERE	[mapJobsID] 	= 	@intJobsID
AND		[ELIG_1]		=	'46'
AND		[ProcessOrder] 	= 	2
AND		[ErrorFlag]		IS	NULL
GROUP BY
		PersonsMapperID
HAVING	
		COUNT(*) = 1


UPDATE	DOD
SET		[ELIG_1]	=	'C'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN #tmp AS t 	ON	t.[PersonsMapperID]	=	DOD.[PersonsMapperID]
WHERE	[mapJobsID] = @intJobsID


-- Dental
DELETE	
FROM	#tmp


INSERT	INTO #tmp

SELECT	PersonsMapperID
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] 	= 	@intJobsID
AND		[ELIG_2]		=	'46'
AND		[ProcessOrder] 	= 	2
AND		[ErrorFlag]		IS	NULL
GROUP BY
		PersonsMapperID
HAVING	
		COUNT(*) = 1


UPDATE	DOD
SET		[ELIG_2]	=	'C'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN #tmp AS t 	ON	t.[PersonsMapperID]	=	DOD.[PersonsMapperID]
WHERE	[mapJobsID] = @intJobsID


-- Vision
DELETE	
FROM	#tmp


INSERT	INTO #tmp

SELECT	PersonsMapperID
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] 	= 	@intJobsID
AND		[ELIG_3]		=	'46'
AND		[ProcessOrder] 	= 	2
AND		[ErrorFlag]		IS	NULL
GROUP BY
		PersonsMapperID
HAVING	
		COUNT(*) = 1


UPDATE	DOD
SET		[ELIG_3]	=	'C'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN #tmp AS t 	ON	t.[PersonsMapperID]	=	DOD.[PersonsMapperID]
WHERE	[mapJobsID] = @intJobsID


-- EAP
DELETE	
FROM	#tmp


INSERT	INTO #tmp

SELECT	PersonsMapperID
FROM	DataOutWescomC05IgoeCOBRA AS DO
WHERE	[mapJobsID] 	= 	@intJobsID
AND		[ELIG_4]		=	'46'
AND		[ProcessOrder] 	= 	2
AND		[ErrorFlag]		IS	NULL
GROUP BY
		PersonsMapperID
HAVING	
		COUNT(*) = 1


UPDATE	DOD
SET		[ELIG_4]	=	'C'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN #tmp AS t 	ON	t.[PersonsMapperID]	=	DOD.[PersonsMapperID]
WHERE	[mapJobsID] = @intJobsID


drop table #tmp


UPDATE	DOD
SET		[ELIG_1]	=	'E'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[ELIG_1]	=	'46'


UPDATE	DOD
SET		[ELIG_2]	=	'E'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[ELIG_2]	=	'46'


UPDATE	DOD
SET		[ELIG_3]	=	'E'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[ELIG_3]	=	'46'


UPDATE	DOD
SET		[ELIG_4]	=	'E'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[ELIG_4]	=	'46'


UPDATE	DOD
SET		[PLAN_1]	=
			CASE
				WHEN [PLAN_1] IN ('1', '2', '3', '9', '10', '20') 	THEN 'MEDICAL HMO'
				WHEN [PLAN_1] IN ('4', '5') 						THEN 'MEDICAL POS'
				WHEN [PLAN_1] IN ('6', '7', '8') 					THEN 'MEDICAL PPO'
				ELSE 'XXX'
			END
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = 	@intJobsID
AND		[PLAN_1]	IS 	NOT NULL


UPDATE	DOD
SET		[PLAN_2]	=
			CASE
				WHEN [PLAN_2] IN ('1', '2', '4', '5', '6', '7', '9', '97', '98') 	THEN 'DENTAL  PDO'
				WHEN [PLAN_2] IN ('3', '8', '10', '11', '20') 						THEN 'DENTAL  PT'
				ELSE 'XXX'
			END
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = 	@intJobsID
AND		[PLAN_2]	IS 	NOT NULL


UPDATE	DOD
SET		[PLAN_3]	=
			CASE
				WHEN [PLAN_3] IN ('1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '20') THEN 'VISION  VSP'
				ELSE 'XXX'
			END
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = 	@intJobsID
AND		[PLAN_3]	IS 	NOT NULL


UPDATE	DOD
SET		[PLAN_4]	=
			CASE
				WHEN [PLAN_4] = '1' THEN 'EAP     EAP'
				ELSE 'XXX'
			END
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = 	@intJobsID
AND		[PLAN_4]	IS 	NOT NULL


/*

	Richard W Collins	12/20/04
	Update Elig fields with 'A' for all products when the Control = 0001
	and the MapperID is the Dependent in Campus.  Per ISD revision #2004.05
	
	TNB 20050117 CODECHANGE
	The code below does not do anything since Control = '1' is PQB record
	and it will not contain the eligible information.
	
	Per Eric, if PQB is employee then set the EAP eligible to 'A' since 
	EAP is an employee only product.
*/

/*
-- Elig 1
UPDATE	DataOutWescomC05IgoeCOBRA
SET		ELIG_1 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
		(
			SELECT	SSN
			FROM	DataOutWescomC05IgoeCOBRA
			WHERE	DependentsMapperID = MapperID
			AND		Control = '1'
			AND		mapJobsID = @intJobsID
		)
AND 	ELIG_1 IS NOT NULL
AND		mapJobsID = @intJobsID


-- Elig 2
UPDATE	DataOutWescomC05IgoeCOBRA
SET		ELIG_2 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_2 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 3
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_3 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_3 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 4
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_4 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_4 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 5
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_5 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_5 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 6
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_6 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_6 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 7
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_7 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_7 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 8
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_8 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_8 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 9
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_9 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_9 IS NOT NULL
AND	mapJobsID = @intJobsID
*/


UPDATE	DO
SET		[ELIG_4] = 'A'
FROM	DataOutWescomC05IgoeCOBRA AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[PersonsMapperID] = MapperID
AND		[Control] IN ('3', '0003')
AND		[Plan_4] IS NOT NULL


-- TNB 20050117 CODECHANGE
-- Per Eric, there should not be any dependent with EAP. We'll err out that record
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutWescomC05IgoeCOBRA AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[DependentsMapperID] = MapperID
AND		[Control] IN ('3', '0003')
AND		[Plan_4] IS NOT NULL


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'DOB', 			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'LOSS_OF_C', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'EVENT_DATE', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'NOTE_DATE', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'Q_DATE', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'PAY_DUE', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ORIG_START', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ORIG_START2', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ORIG_START3', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ORIG_START4', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ELIG-NOTE', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'HIRE_DATE', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ELIG_DATE1', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ELIG_DATE2', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ELIG_DATE3', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ELIG_DATE4', 	101


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/


/***********************************************************
		Err People that we have already sent
***********************************************************/
UPDATE	DO
SET		[ErrorFlag] = 3
FROM	DataOutWescomC05IgoeCOBRA AS DO
		INNER JOIN ArchiveDataOutWescomC05IgoeCOBRA AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
															AND	ADO.[MapperID]		=	DO.[MapperID]
															AND	ADO.[RELATION]		=	DO.[RELATION]
															AND	ADO.[CONTROL]		=	DO.[CONTROL]
															AND	ADO.[LOSS_OF_C]		=	DO.[LOSS_OF_C]
															AND	ADO.[EVENT_DATE]	=	DO.[EVENT_DATE]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		CAST(DO.[CONTROL] AS int) = 1


UPDATE	DO2
SET		[ErrorFlag] = 4
FROM	DataOutWescomC05IgoeCOBRA AS DO1
		INNER JOIN DataOutWescomC05IgoeCOBRA AS DO2	ON	DO2.[mapJobsID]			=	DO1.[mapJobsID]
													AND	DO2.[PersonsMapperID]	=	DO1.[PersonsMapperID]
													AND	CAST(DO2.[CONTROL] AS int) IN (2, 3)
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] = 3
AND		CAST(DO1.[CONTROL] AS int) = 1


/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/
IF @intTestMode = 0
	BEGIN
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	DISTINCT
				TableRecordIDMed, 
				TableRecordIDEAP, 
				TableRecordIDFSA
		FROM 	DataOutWescomC05IgoeCOBRA 
		WHERE 	[mapJobsID]	= @intJobsID
		-- AND		[ProcessOrder] = 3
		AND		[ErrorFlag] IS NULL

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDEAP, @intTableRecordIDFSA

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMed IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMed as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				--Check to see if there is a Dental Record
				IF @intTableRecordIDEAP IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDEAP as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				--Check to see if there is a FSA Record
				IF @intTableRecordIDFSA IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDFSA as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDEAP, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate

		DEALLOCATE CobraUpdate


		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	DISTINCT
				TableRecordIDMed, 
				TableRecordIDEAP, 
				TableRecordIDFSA
		FROM 	DataOutWescomC05IgoeCOBRA 
		WHERE 	[mapJobsID]	= @intJobsID
		-- AND		[ProcessOrder] = 3
		AND		[ErrorFlag] IS NOT NULL

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDEAP, @intTableRecordIDFSA

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMed IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 2, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMed as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				--Check to see if there is a Dental Record
				IF @intTableRecordIDEAP IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 2, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDEAP as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				--Check to see if there is a FSA Record
				IF @intTableRecordIDFSA IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 2, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDFSA as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDEAP, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate

		DEALLOCATE CobraUpdate


		SET @varSQL = 	
			'
			UPDATE PDCC 
			SET 	SendStatusFlag = 2, 
					AuditLogonID = -99 
			FROM 	[PersonDependentCobraCoverage] AS PDCC 
					INNER JOIN Options AS O 
						ON 	PDCC.[ProductsID] 	= 	O.[ProductsID]
						AND PDCC.[OptionsID] 	= 	O.[OptionsID]
			WHERE 	PDCC.[SendStatusFlag] = 0 
			AND 	PDCC.[RecordStatusFlag] = 0 
			AND 	O.[OptOutFlag] = 1
			'

		INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
		VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
	END


/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut_COBRA	@intEmployersID, 
								@intJobsID,
								@intTestMode,
								@intLogHistory	= 1,
								@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	[mapJobsID] = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	[CompletedDateTime] = GetDate(), 
		[LoadSuccess] = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
