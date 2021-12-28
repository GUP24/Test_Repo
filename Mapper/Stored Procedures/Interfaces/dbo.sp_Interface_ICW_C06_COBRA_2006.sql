create procedure stage.sp_Interface_ICW_C06_COBRA_2006
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a ICW C06 COBRA Pull (2006 version)

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		12/14/2005 	

History:	Richard W Collins		12/14/2005		TD #754 (BAEDI)
			Copied from sp_Interface_ICW_C06_COBRA

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 25
SET	@intJobsID 			= 819

exec 	sp_Interface_ICW_C06_COBRA_2006 	@intEmployersID, @intJobsID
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

DECLARE @varSQL					varchar(8000)

DECLARE	@intTableRecordID1		int
DECLARE	@intTableRecordID2		int
DECLARE	@intTableRecordID19		int
DECLARE	@intTableRecordID20		int
DECLARE	@intTableRecordID55		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 25
	SET 	@intJobsID 			= 819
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
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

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

--Move the Data from Campus to ...45 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_ICW_C06_COBRA_2006		@intEmployersID, 
										@intJobsID,
										@intLogLoadID
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
-- TNB 20040908 CODECHANGE
UPDATE	DOE
SET		[CoverageLevel1] = 
			CASE
				WHEN [QualifyingEventCode] IN ('11', '12', '15') THEN
					CASE
						WHEN [CoverageLevel1] = '9' 	THEN 'CHO'
						WHEN [CoverageLevel1] = '3' 	THEN 'SPO'
						WHEN [CoverageLevel1] = '43' 	THEN 'SPO'
						WHEN [CoverageLevel1] = '12' 	THEN 'LPO'
						WHEN [CoverageLevel1] = '48' 	THEN 'LPO'
						WHEN [CoverageLevel1] IN ('42', '49') 	THEN
							CASE	(
										SELECT	SUM(CAST(DOD.[Relationship] AS int))
										FROM	DataOutICWC06CobraSubscriber AS DOD
										WHERE	DOD.[mapJobsID] = @intJobsID
										AND		DOD.[TableRecordType] = 'D'
										AND		DOD.[PersonsMapperID] = DOE.[PersonsMapperID]
									) 
								WHEN 1 THEN 'SPO'
								WHEN 3 THEN 'SPC'
								WHEN 5 THEN 'LPO'
								ELSE 'LPC'
							END
						ELSE [CoverageLevel1]
					END
				ELSE [CoverageLevel1]
			END
FROM	DataOutICWC06CobraSubscriber AS DOE
WHERE	DOE.[mapJobsID] = @intJobsID
AND		DOE.[TableRecordType] = 'E'


UPDATE	DOE
SET		[CoverageLevel1A] = 
			CASE
				WHEN [QualifyingEventCode] IN ('11', '12', '15') THEN
					CASE
						WHEN [CoverageLevel1A] = '9' 	THEN 'CHO'
						WHEN [CoverageLevel1A] = '3' 	THEN 'SPO'
						WHEN [CoverageLevel1A] = '43' 	THEN 'SPO'
						WHEN [CoverageLevel1A] = '12' 	THEN 'LPO'
						WHEN [CoverageLevel1A] = '48' 	THEN 'LPO'
						WHEN [CoverageLevel1A] IN ('42', '49') 	THEN
							CASE	(
										SELECT	SUM(CAST(DOD.[Relationship] AS int))
										FROM	DataOutICWC06CobraSubscriber AS DOD
										WHERE	DOD.[mapJobsID] = @intJobsID
										AND		DOD.[TableRecordType] = 'D'
										AND		DOD.[PersonsMapperID] = DOE.[PersonsMapperID]
									) 
								WHEN 1 THEN 'SPO'
								WHEN 3 THEN 'SPC'
								WHEN 5 THEN 'LPO'
								ELSE 'LPC'
							END
						ELSE [CoverageLevel1A]
					END
				ELSE [CoverageLevel1A]
			END
FROM	DataOutICWC06CobraSubscriber AS DOE
WHERE	DOE.[mapJobsID] = @intJobsID
AND		DOE.[TableRecordType] = 'E'


UPDATE	DOE
SET		[CoverageLevel1V] = 
			CASE
				WHEN [QualifyingEventCode] IN ('11', '12', '15') THEN
					CASE
						WHEN [CoverageLevel1V] = '9' 	THEN 'CHO'
						WHEN [CoverageLevel1V] = '3' 	THEN 'SPO'
						WHEN [CoverageLevel1V] = '43' 	THEN 'SPO'
						WHEN [CoverageLevel1V] = '12' 	THEN 'LPO'
						WHEN [CoverageLevel1V] = '48' 	THEN 'LPO'
						WHEN [CoverageLevel1V] IN ('42', '49') 	THEN
							CASE	(
										SELECT	SUM(CAST(DOD.[Relationship] AS int))
										FROM	DataOutICWC06CobraSubscriber AS DOD
										WHERE	DOD.[mapJobsID] = @intJobsID
										AND		DOD.[TableRecordType] = 'D'
										AND		DOD.[PersonsMapperID] = DOE.[PersonsMapperID]
									) 
								WHEN 1 THEN 'SPO'
								WHEN 3 THEN 'SPC'
								WHEN 5 THEN 'LPO'
								ELSE 'LPC'
							END
						ELSE [CoverageLevel1V]
					END
				ELSE [CoverageLevel1V]
			END
FROM	DataOutICWC06CobraSubscriber AS DOE
WHERE	DOE.[mapJobsID] = @intJobsID
AND		DOE.[TableRecordType] = 'E'


UPDATE	DOE
SET		[CoverageLevel2] = 
			CASE
				WHEN [QualifyingEventCode] IN ('11', '12', '15') THEN
					CASE
						WHEN [CoverageLevel2] = '9' 	THEN 'CHO'
						WHEN [CoverageLevel2] = '3' 	THEN 'SPO'
						WHEN [CoverageLevel2] = '43' 	THEN 'SPO'
						WHEN [CoverageLevel2] = '12' 	THEN 'LPO'
						WHEN [CoverageLevel2] = '48' 	THEN 'LPO'
						WHEN [CoverageLevel2] IN ('42', '49') 	THEN
							CASE	(
										SELECT	SUM(CAST(DOD.[Relationship] AS int))
										FROM	DataOutICWC06CobraSubscriber AS DOD
										WHERE	DOD.[mapJobsID] = @intJobsID
										AND		DOD.[TableRecordType] = 'D'
										AND		DOD.[PersonsMapperID] = DOE.[PersonsMapperID]
									) 
								WHEN 1 THEN 'SPO'
								WHEN 3 THEN 'SPC'
								WHEN 5 THEN 'LPO'
								ELSE 'LPC'
							END
						ELSE [CoverageLevel2]
					END
				ELSE [CoverageLevel2]
			END
FROM	DataOutICWC06CobraSubscriber AS DOE
WHERE	DOE.[mapJobsID] = @intJobsID
AND		DOE.[TableRecordType] = 'E'


EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END

EXEC sp_br_Chop_Field		 	@intEmployersId, @intJobsId, 'DataOutICWC06CobraSubscriber', 'MiddleInitial', 1
EXEC sp_br_SSN_To_AllNumeric	@intEmployersId, @intJobsId, 'DataOutICWC06CobraSubscriber', 'EmployeeSSN'
EXEC sp_br_SSN_To_AllNumeric	@intEmployersId, @intJobsId, 'DataOutICWC06CobraSubscriber', 'DependentSSN'
EXEC sp_br_ReplaceField_For_Job					 @intJobsId, 'DataOutICWC06CobraSubscriber', 'Zip', 			'-', ''
EXEC sp_br_ReplaceField_For_Job					 @intJobsId, 'DataOutICWC06CobraSubscriber', 'EmployeeSSN', 	'-', ''
EXEC sp_br_ReplaceField_For_Job					 @intJobsId, 'DataOutICWC06CobraSubscriber', 'DependentSSN',	'-', ''

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'DateOfBirth', 				999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'WaitingPeriodStartDate',		999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'MedicalCoverageStartDate',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'QualifyingEventDate',			999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'TransmitDate',				999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate1',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate1V',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate1A',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate2',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate19',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate20',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate55',	999


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
/*
IF @intTrackChanges = 1 
	exec sp_TrackChanges_BAFF_Coverage_Options_Standard	@intEmployersID, 
														@intJobsID, 
														@intTestMode, 
														@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
*/


/***********************************************************
		Err record that already sent before
***********************************************************/
UPDATE 	DOP
SET 	[ErrorFlag] = 1
FROM	DataOutICWC06CobraSubscriber AS DOP
		INNER JOIN ArchiveDataOutICWC06CobraSubscriber AS ADOP 
			ON 	ADOP.[mapJobsID] 						= 	DOP.[mapJobsID]
			AND ADOP.[MapperID] 						= 	DOP.[MapperID]
			AND	ISNULL(ADOP.[QualifyingEventDate], '')	=	ISNULL(DOP.[QualifyingEventDate], '')
			AND	ISNULL(ADOP.[PlanID1], '')				=	ISNULL(DOP.[PlanID1], '')
			AND	ISNULL(ADOP.[PlanID1V], '')				=	ISNULL(DOP.[PlanID1V], '')
			AND	ISNULL(ADOP.[PlanID1A], '')				=	ISNULL(DOP.[PlanID1A], '')
			AND	ISNULL(ADOP.[PlanID2], '')				=	ISNULL(DOP.[PlanID2], '')
			AND	ISNULL(ADOP.[PlanID19], '')				=	ISNULL(DOP.[PlanID19], '')
			AND	ISNULL(ADOP.[PlanID20], '')				=	ISNULL(DOP.[PlanID20], '')
			AND	ISNULL(ADOP.[PlanID55], '')				=	ISNULL(DOP.[PlanID55], '')
WHERE 	DOP.[mapJobsID] = @intJobsID
AND		(
			DOP.[ErrorFlag] IS NULL OR	
			DOP.[ErrorFlag] <= 0
		)


/************************************************************
	UPDATE THE CAMPUS with People that have been sent to COBRA
	Do Not Update the Campus if We are in TEST MODE
************************************************************/
IF @intTestMode = 0
	BEGIN
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR
			
		SELECT 	DISTINCT TableRecordID1, TableRecordID2, TableRecordID19, TableRecordID20, TableRecordID55
		FROM 	DataOutICWC06CobraSubscriber 
		WHERE 	[mapJobsID] = @intJobsID
		AND		(
					[ErrorFlag] IS NULL OR 
					[ErrorFlag] <=0
				)

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordID1, @intTableRecordID2, @intTableRecordID19, @intTableRecordID20, @intTableRecordID55

		WHILE @@FETCH_STATUS = 0
		BEGIN
			IF @intTableRecordID1 IS NOT NULL
				BEGIN
					SET @varSQL = 
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	[SendStatusFlag] 	= 	1, 
								[SendToCobraDate] 	= 	''' + CAST(GetDate() as varchar) + ''', 
								[AuditLogonID] 		= 	-99 
						WHERE 	[TableRecordID] 	= 	' + CAST(@intTableRecordID1 as varchar)

					INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
					VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

			IF @intTableRecordID2 IS NOT NULL
				BEGIN
					SET @varSQL = 
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	[SendStatusFlag] 	= 	1, 
								[SendToCobraDate] 	= 	''' + CAST(GetDate() as varchar) + ''', 
								[AuditLogonID] 		= 	-99 
						WHERE 	[TableRecordID] 	= 	' + CAST(@intTableRecordID2 as varchar)

					INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
					VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

			IF @intTableRecordID19 IS NOT NULL
				BEGIN
					SET @varSQL = 
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	[SendStatusFlag] 	= 	1, 
								[SendToCobraDate] 	= 	''' + CAST(GetDate() as varchar) + ''', 
								[AuditLogonID] 		= 	-99 
						WHERE 	[TableRecordID] 	= 	' + CAST(@intTableRecordID19 as varchar)

					INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
					VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

			IF @intTableRecordID20 IS NOT NULL
				BEGIN
					SET @varSQL = 
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	[SendStatusFlag] 	= 	1, 
								[SendToCobraDate] 	= 	''' + CAST(GetDate() as varchar) + ''', 
								[AuditLogonID] 		= 	-99 
						WHERE 	[TableRecordID] 	= 	' + CAST(@intTableRecordID20 as varchar)

					INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
					VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

			IF @intTableRecordID55 IS NOT NULL
				BEGIN
					SET @varSQL = 
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	[SendStatusFlag] 	= 	1, 
								[SendToCobraDate] 	= 	''' + CAST(GetDate() as varchar) + ''', 
								[AuditLogonID] 		= 	-99 
						WHERE 	[TableRecordID] 	= 	' + CAST(@intTableRecordID55 as varchar)

					INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
					VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

			FETCH NEXT FROM CobraUpdate INTO @intTableRecordID1, @intTableRecordID2, @intTableRecordID19, @intTableRecordID20, @intTableRecordID55
		END

		CLOSE CobraUpdate
		DEALLOCATE CobraUpdate


		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR
			
		SELECT 	DISTINCT TableRecordID1, TableRecordID2, TableRecordID19, TableRecordID20, @intTableRecordID55
		FROM 	DataOutICWC06CobraSubscriber 
		WHERE 	[mapJobsID] = @intJobsID
		AND		(
					[ErrorFlag] IS NOT NULL OR 
					[ErrorFlag] > 0
				)

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordID1, @intTableRecordID2, @intTableRecordID19, @intTableRecordID20, @intTableRecordID55

		WHILE @@FETCH_STATUS = 0
		BEGIN
			IF @intTableRecordID1 IS NOT NULL
				BEGIN
					SET @varSQL = 
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	[SendStatusFlag] 	= 	2, 
								[SendToCobraDate] 	= 	''' + CAST(GetDate() as varchar) + ''', 
								[AuditLogonID] 		= 	-99 
						WHERE 	[TableRecordID] 	= 	' + CAST(@intTableRecordID1 as varchar)

					INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
					VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

			IF @intTableRecordID2 IS NOT NULL
				BEGIN
					SET @varSQL = 
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	[SendStatusFlag] 	= 	2, 
								[SendToCobraDate] 	= 	''' + CAST(GetDate() as varchar) + ''', 
								[AuditLogonID] 		= 	-99 
						WHERE 	[TableRecordID] 	= 	' + CAST(@intTableRecordID2 as varchar)

					INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
					VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

			IF @intTableRecordID19 IS NOT NULL
				BEGIN
					SET @varSQL = 
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	[SendStatusFlag] 	= 	2, 
								[SendToCobraDate] 	= 	''' + CAST(GetDate() as varchar) + ''', 
								[AuditLogonID] 		= 	-99 
						WHERE 	[TableRecordID] 	= 	' + CAST(@intTableRecordID19 as varchar)

					INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
					VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

			IF @intTableRecordID20 IS NOT NULL
				BEGIN
					SET @varSQL = 
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	[SendStatusFlag] 	= 	2, 
								[SendToCobraDate] 	= 	''' + CAST(GetDate() as varchar) + ''', 
								[AuditLogonID] 		= 	-99 
						WHERE 	[TableRecordID] 	= 	' + CAST(@intTableRecordID20 as varchar)

					INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
					VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

			IF @intTableRecordID55 IS NOT NULL
				BEGIN
					SET @varSQL = 
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	[SendStatusFlag] 	= 	2, 
								[SendToCobraDate] 	= 	''' + CAST(GetDate() as varchar) + ''', 
								[AuditLogonID] 		= 	-99 
						WHERE 	[TableRecordID] 	= 	' + CAST(@intTableRecordID55 as varchar)

					INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
					VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

				
			FETCH NEXT FROM CobraUpdate INTO @intTableRecordID1, @intTableRecordID2, @intTableRecordID19, @intTableRecordID20, @intTableRecordID55
		END

		CLOSE CobraUpdate
		DEALLOCATE CobraUpdate


		SET @varSQL = 
			'
			UPDATE 	PDCC 
			SET 	[SendStatusFlag] 	= 	2, 
					[AuditLogonID] 		= 	-99 
			FROM 	[PersonDependentCobraCoverage] AS PDCC 
					INNER JOIN [Options] AS O 
						ON PDCC.ProductsID = O.ProductsID 
						AND PDCC.OptionsID = O.OptionsID 
			WHERE 	PDCC.SendStatusFlag = 0 
			AND 	PDCC.RecordStatusFlag = 0 
			AND 	O.OptOutFlag = 1
			'

		INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
		VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
	END
	

/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--		Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
/*
EXEC dbo.sp_br_ArchiveDataOut	@intEmployersID, 
								@intJobsID,
								@intTestMode,
								1,
								1
*/


INSERT	INTO ArchiveDataOutICWC06CobraSubscriberHistory

SELECT	*
FROM	DataOutICWC06CobraSubscriber
WHERE	mapJobsID = @intJobsID
		

DELETE	ADO
FROM	ArchiveDataOutICWC06CobraSubscriber ADO
WHERE	mapJobsID = @intJobsID


INSERT	INTO ArchiveDataOutICWC06CobraSubscriber

SELECT	*
FROM	DataOutICWC06CobraSubscriber
WHERE	mapJobsID = @intJobsID
	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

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


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID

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
