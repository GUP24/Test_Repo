CREATE PROCEDURE stage.sp_Interface_Belcan_C07_Ceridian_COBRA
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will pull new hires data for Belcan

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		08/30/2004

History:	Thuy Bui		08/30/2004		Created

Notes:		Thuy Bui		10/01/2004		Version 2004.04
											MultiBenTerm 	= 	'N'
											MedFamStat 		= 	If the Event ID = 11 (Divorce), then set to 1
											MedBenTErm		= 	BLANK
											DentBenTerm		=	BLANK

			Nathan Johnson	10/04/2004		Modified
											Fixed bug in DentFamStat.

			Nathan Johnson	4/1/2005		Modified
											Per TD #3608, set MedFamStat and DentFamStat = 1 if relationship=SELF

			Thuy Bui		04/07/2005		Use sp_br_ArchiveDataOut_COBRA for COBRA feed that stamp ActionFlag w/ values.
			
			Thuy Bui		05/12/2005		TD #3952, BenTermDt

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 26
SET		@intJobsID 		= 524

exec 	dbo.sp_Interface_Belcan_C07_Ceridian_COBRA 	@intEmployersID, 
													@intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intTestMode		int
DECLARE @intNextYearMode	int
DECLARE @intTrackChanges	int

DECLARE @varLSServerName	varchar(255)
DECLARE @varLSDatabaseName	varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix		varchar(500)

DECLARE @intLogLoadID		int
DECLARE @intCampusEmployersID	int

DECLARE	@intTableRecordIDMed	int
DECLARE	@intTableRecordIDDent	int
DECLARE	@intTableRecordIDFSA	int
DECLARE	@intTableRecordIDOth	int

DECLARE @varSQL			varchar(8000)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET 	@intEmployersID 	= 26
	SET 	@intJobsID 		= 524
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
exec sp_Util_AddLinkServer  		@intJobsID, 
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
exec sp_get_Mapper50_Tables		@intEmployersID,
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
exec sp_DATAOUT_Belcan_C07_Ceridian_COBRA	@intEmployersID, 
						@intJobsID,
						@intLogLoadID


--Call the Dynamic Mapper sp
/*
EXEC sp_br_DynamicMapping	@intEmployersID, 
				@intJobsID, 
				@intLogLoadID, 
				1
*/

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
/*************************************************************************
		Removed per td 3952 & conversation w/ Nuchada
		The Coverage End Date for products are now the same
*************************************************************************/
/* 

	Changed logic per TD #1525

	If there is only one coverage end date then populate MultiBenTerm with N and
	BenTermDt with the coverage end date

*/
/*
-- 	Medical Coverage End Date 
UPDATE	DO
SET		[MultiBenTerm] = 'N',
		[BenTermDt] = Convert(datetime, [CoverageEndDate1], 112)
FROM	DataOutBelcanCeridianCobraParticipant AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[CoverageEndDate1] 	IS NOT NULL
AND		[CoverageEndDate2] 	IS NULL
AND		[CoverageEndDate19] IS NULL


-- 	Dental Coverage End Date 
UPDATE	DO
SET		[MultiBenTerm] = 'N',
		[BenTermDt] = Convert(datetime, [CoverageEndDate2], 112)
FROM	DataOutBelcanCeridianCobraParticipant AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[CoverageEndDate1] 	IS NULL
AND		[CoverageEndDate2] 	IS NOT NULL
AND		[CoverageEndDate19] IS NULL


-- 	FSA Coverage End Date 
UPDATE	DO
SET		[MultiBenTerm] = 'N',
		[BenTermDt] = Convert(datetime, [CoverageEndDate19], 112)
FROM	DataOutBelcanCeridianCobraParticipant AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[CoverageEndDate1] 	IS NULL
AND		[CoverageEndDate2] 	IS NULL
AND		[CoverageEndDate19] IS NOT NULL


-- 	When 2 or more coverage end dates are present Populate MultiBenTerm with Y
-- 	and fill in the MedBenTerm, DentBenTerm with the coverage end dates.
UPDATE	DO
SET		[MultiBenTerm] = 'Y',
		[MedBenTerm] = DO.[CoverageEndDate1],
		[DentBenTerm] = DO.[CoverageEndDate2]
FROM	DataOutBelcanCeridianCobraParticipant AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[MultiBenTerm] IS NULL
*/
/*

	Update Coverage Level Code mapping per TD #1525
	
*/


/******************************************************************
		Store dependent relationship information for conversion
		of MedFamStat & DentFamStat
*******************************************************************/
UPDATE	DOD
SET		[Relt] = '1'
FROM	DataOutBelcanCeridianCobraDependent AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[Relt] IN ('24', '27')


UPDATE	DOP
SET		[ActionFlag] = 
		(
			SELECT	ISNULL(MAX( [Relt] ), 0)
			FROM	DataOutBelcanCeridianCobraDependent AS DOD
			WHERE	DOD.[mapJobsID] 		= 	@intJobsID
			AND		DOD.[ErrorFlag]			IS	NULL
			AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		)
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
/*

	End TD#1525 Mods

*/


EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


/*************************************************************************
		MultiBenTerm = 'N'
*************************************************************************/
UPDATE	DO
SET		[MultiBenTerm] = 'N'
FROM	DataOutBelcanCeridianCobraParticipant AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		MedFamStat & DentFamStat conversion
*************************************************************************/
UPDATE	DOP
SET		[MedFamStat] = '14'				-- Individual + Child
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] = '15'				-- Employee + 1
AND		[ActionFlag] = '1'				-- Child


UPDATE	DOP
SET		[MedFamStat] = '9'				-- Individual + Spouse
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] = '15'				-- Employee + 1
AND		[ActionFlag] = '2'				-- Spouse


UPDATE	DOP
SET		[MedFamStat] = '15'				-- Individual + Children
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] = '5'				-- Family
AND		[ActionFlag] = '1'				-- Child


UPDATE	DOP
SET		[MedFamStat] = '3'				-- Family
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] = '5'				-- Family
AND		[ActionFlag] = '2'				-- Spouse


UPDATE	DOP
SET		[DentFamStat] = '14'			-- Individual + Child
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
--AND		[MedFamStat] = '15'				-- Employee + 1
AND		[DentFamStat] = '15'				-- Employee + 1
AND		[ActionFlag] = '1'				-- Child


UPDATE	DOP
SET		[DentFamStat] = '9'				-- Individual + Spouse
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
--AND		[MedFamStat] = '15'				-- Employee + 1
AND		[DentFamStat] = '15'				-- Employee + 1
AND		[ActionFlag] = '2'				-- Spouse


UPDATE	DOP
SET		[DentFamStat] = '15'			-- Individual + Children
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
--AND		[MedFamStat] = '5'				-- Family
AND		[DentFamStat] = '5'				-- Family
AND		[ActionFlag] = '1'				-- Child


UPDATE	DOP
SET		[DentFamStat] = '3'				-- Family
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
--AND		[MedFamStat] = '5'				-- Family
AND		[DentFamStat] = '5'				-- Family
AND		[ActionFlag] = '2'				-- Spouse


-- Per TD #3608, set MedFamStat and DentFamStat = 1 if relationship=SELF
UPDATE	DOP
SET		[MedFamStat] = '1'
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] IS NOT NULL
AND		[ActionFlag] = '0'	-- SELF

UPDATE	DOP
SET		[DentFamStat] = '1'	
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[DentFamStat] IS NOT NULL
AND		[ActionFlag] = '0'	-- SELF


-- Update MedFamStat to 1 if QECode = 6
UPDATE	DataOutBelcanCeridianCobraParticipant
SET		[MedFamStat] = '1'
FROM	DataOutBelcanCeridianCobraParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] IS NOT NULL
AND		[QECode] = '6'


-- Update DentFamStat to 1 if QECode = 6
UPDATE	DataOutBelcanCeridianCobraParticipant
SET		[DentFamStat] = '1'
FROM	DataOutBelcanCeridianCobraParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[DentFamStat] IS NOT NULL
AND		[QECode] = '6'


-- Update MedFamStat to 1 if QECode = 4, 5
UPDATE	DataOutBelcanCeridianCobraParticipant
SET		[MedFamStat] = '1'
FROM	DataOutBelcanCeridianCobraParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] IS NOT NULL
-- AND		[QECode] = '4'
AND		[QECode] IN ('4', '5')


-- Update DentFamStat to 1 if QECode = 4, 5
UPDATE	DataOutBelcanCeridianCobraParticipant
SET		[DentFamStat] = '1'
FROM	DataOutBelcanCeridianCobraParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[DentFamStat] IS NOT NULL
-- AND		[QECode] = '4'
AND		[QECode] IN ('4', '5')


-- Update MedBenTerm to BLANK
UPDATE	DOP
SET		[MedBenTerm] 	= 	NULL,
		[DentBenTerm] 	= 	NULL
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		TD #3952, TNB 20050512 (Remmed out code below)
		
		BenTermDt = CoverageEndDate
*************************************************************************/
/*
UPDATE	DOP
SET		[BenTermDt] = [CoverageEndDate1]
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[BenTermDt] IS NULL
*/


/***********************************************************************
		TD #3952, TNB 20050512

		27      BenTermDt       Char    239-246 
		Coverage End Date of Product 1 is not null, then Product 1 Coverage End Date. 
		Else if Coverage End Date of Product 2 is not null, then Product 2 Coverage End Date. 
		Else if Coverage End Date of Product 19 is not null, then Product 19 Coverage end Date. 
***********************************************************************/
UPDATE	DO
SET		[BenTermDt] = 
			CASE
				WHEN [CoverageEndDate1] 	IS NOT NULL THEN [CoverageEndDate1]
				WHEN [CoverageEndDate2] 	IS NOT NULL THEN [CoverageEndDate2]
				WHEN [CoverageEndDate19]	IS NOT NULL THEN [CoverageEndDate19]
				ELSE [BenTermDt]
			END
FROM	DataOutBelcanCeridianCobraParticipant AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		QEDate = CoverageEndDate
*************************************************************************/
UPDATE	DOP
SET		[QEDate] = DOP.[BenTermDt]
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	DOP.[mapJobsID]	= @intJobsID
AND		DOP.[QEDate] = DATEADD(d, 1, DOP.[BenTermDt])


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraParticipant', 	'DOB',			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraParticipant', 	'QEDate',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraParticipant', 	'BenTermDt',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraParticipant', 	'MedBenTerm',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraParticipant', 	'DentBenTerm',	112

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraDependent', 	'DOB',			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraDependent', 	'MedCov',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraDependent', 	'DentCov',		112


-- Phone format
/*
EXEC [dbo].[sp_br_FormatPhoneField_Paren] 	@intEmployersId = @intEmployersID,
											@intJobsId 		= @intJobsID,
											@varTableName 	= 'DataOutBelcanCeridianCobraParticipant',
											@varFieldName 	= 'Phone'
*/


/***********************************************************
		Delete People that we have already sent
***********************************************************/
UPDATE 	DO
SET 	[ErrorFlag] = 1
FROM 	DataOutBelcanCeridianCobraParticipant AS DO
		INNER JOIN ArchiveDataOutBelcanCeridianCobraPart AS ADO 
			ON 	ADO.[mapJobsID]				=	DO.[mapJobsID]
			AND	ADO.[MapperID] 				= 	DO.[MapperID]
			AND ISNULL(ADO.[QEDate], '') 	= 	ISNULL(DO.[QEDate], '')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL


UPDATE 	DO
SET 	[ErrorFlag] = 1
FROM 	DataOutBelcanCeridianCobraDependent AS DO
		INNER JOIN ArchiveDataOutBelcanCeridianCobraDep AS ADO 
			ON 	ADO.[mapJobsID]				=	DO.[mapJobsID]
			AND	ADO.[MapperID] 				= 	DO.[MapperID]
			AND ISNULL(ADO.[MedCov], '') 	= 	ISNULL(DO.[MedCov], '')
			AND ISNULL(ADO.[DentCov], '') 	= 	ISNULL(DO.[DentCov], '')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL


--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE
IF @intTestMode = 0
	BEGIN
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordIDMed, TableRecordIDent, TableRecordIDFSA
		FROM 	DataOutBelcanCeridianCobraParticipant 
		WHERE 	[ErrorFlag] IS NULL

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDFSA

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
				IF @intTableRecordIDDent IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDDent as varchar)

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


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate

		DEALLOCATE CobraUpdate


		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordIDMed, TableRecordIDent, TableRecordIDFSA
		FROM 	DataOutBelcanCeridianCobraDependent
		WHERE 	[ErrorFlag] IS NULL

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDFSA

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
				IF @intTableRecordIDDent IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDDent as varchar)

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


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate

		DEALLOCATE CobraUpdate


/*
	Error flag is not null
*/

		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordIDMed, TableRecordIDent, TableRecordIDFSA
		FROM 	DataOutBelcanCeridianCobraParticipant 
		WHERE 	[ErrorFlag] IS NOT NULL

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDFSA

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
				IF @intTableRecordIDDent IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 2, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDDent as varchar)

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


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate

		DEALLOCATE CobraUpdate


		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordIDMed, TableRecordIDent, TableRecordIDFSA
		FROM 	DataOutBelcanCeridianCobraDependent
		WHERE 	[ErrorFlag] IS NOT NULL

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDFSA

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
				IF @intTableRecordIDDent IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 2, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDDent as varchar)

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


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDFSA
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
DECLARE	@vcRptBegDat	varchar(20)


SELECT	@vcRptBegDat = [RptEndDat]
FROM	DataOutBelcanCeridianCobraHeader
WHERE	[mapJobsID] = @intJobsID


--Purge the data for the load
DELETE
FROM	DataOutBelcanCeridianCobraHeader
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert Data into  -- DataOutBelcanCeridianCobraHeader --
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraHeader(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDt],
		[DataType],
		[Database],
		[Reserved9],
		[CobraServFormType],
		[Reserved11],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'H',                                                      -- [RecType]
				'Belcan Corporation',                                                       -- [CoName]
				'311312684',                                                      -- [AcctNum]
				ISNULL(@vcRptBegDat, GETDATE()),                                                    -- [RptBegDat]
				GETDATE(),                                                    -- [RptEndDat]
				GETDATE(),                                                     -- [CreateDt]
				'QE',                                                     -- [DataType]
				'COBRA',                                                     -- [Database]
				NULL,                                                     -- [Reserved9]
				'Q',                                            -- [CobraServFormType]
				NULL,                                                   -- [Reserved11]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraHeader', 	'RptBegDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraHeader', 	'RptEndDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraHeader', 	'CreateDt',		112


--Purge the data for the load
DELETE
FROM	DataOutBelcanCeridianCobraTrailer
WHERE	mapJobsID = @intJobsID


DECLARE	@iTotPart	int
DECLARE	@iTotDep	int


SELECT	@iTotPart = COUNT(*)
FROM	DataOutBelcanCeridianCobraParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL


SELECT	@iTotDep = COUNT(DOD.[PersonsID])
FROM	DataOutBelcanCeridianCobraDependent AS DOD
		INNER JOIN DataOutBelcanCeridianCobraParticipant AS DOP
			ON 	DOP.[mapJobsID] 		= 	DOD.[mapJobsID]
			AND DOP.[PersonsMapperID] 	= 	DOD.[PersonsMapperID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ErrorFlag] IS NULL


/************************************************************
		Insert the Data into  -- DataOutBelcanCeridianCobraTrailer --
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraTrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDt],
		[TotRecords],
		[TotPartic],
		[TotDepend],
		[Reserved10],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'T',                                                      -- [RecType]
				'Belcan Corporation',                                                       -- [CoName]
				'311312684',                                                      -- [AcctNum]
				ISNULL(@vcRptBegDat, GETDATE()),                                                    -- [RptBegDat]
				GETDATE(),                                                    -- [RptEndDat]
				GETDATE(),                                                     -- [CreateDt]
				CAST((@iTotPart + @iTotDep) AS varchar),                                                   -- [TotRecords]
				CAST(@iTotPart AS varchar),                                                    -- [TotPartic]
				CAST(@iTotDep AS varchar),                                                    -- [TotDepend]
				NULL,                                                   -- [Reserved10]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraTrailer', 	'RptBegDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraTrailer', 	'RptEndDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraTrailer', 	'CreateDt',		112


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

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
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
