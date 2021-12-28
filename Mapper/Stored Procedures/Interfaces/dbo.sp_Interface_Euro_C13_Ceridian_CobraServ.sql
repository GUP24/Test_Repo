CREATE PROCEDURE stage.sp_Interface_Euro_C13_Ceridian_CobraServ
	(
		@intEmployersID as int,
		@intJobsID 		as int
	)
AS

/******************************************************************
Purpose :   This Proc will process COBRA information for Euro

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		08/12/2005

History:	Thuy Bui 		08/12/2005		Created

			Thuy Bui		10/10/2005		Nuchada Prypriroonrojn <nprypiroonrojn>, 10/7/2005: 
											Starting from positon 267, if the QECode = "H", then leave blank up until 
											position 362. Please check the mapping in positon 314 and 318.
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

DECLARE	@intTableRecordIDMedUHC	int
DECLARE	@intTableRecordIDDent	int
DECLARE	@intTableRecordIDMedAetna	int
DECLARE	@intTableRecordIDFSA	int

DECLARE @dteBeginDate			smalldatetime
DECLARE	@dteEndDate				smalldatetime

DECLARE @intCountParticipant	int
DECLARE @intCountDependent		int

DECLARE	@cToday					char(8)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 45
	SET @intJobsID 				= 735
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
CLEAR MAP ERROR'S TABLE and other DataOut Tables
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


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


--Move the Data from Campus to ...50 Tables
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
exec sp_DATAOUT_Euro_C13_Ceridian_COBRA	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRAParticipant'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRADependent'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Foreign Country CONVERSION
*************************************************************************/
UPDATE	DOP
SET		[Street2] = ISNULL([City], '') + ' ' + ISNULL([CountryCode], '') + ' ' + ISNULL([Zip], '')
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[State] = 'XX'


/*************************************************************************
		Add Parens to Phone Number
*************************************************************************/
UPDATE 	DOP
SET 	[Phone] = '(' + SUBSTRING([Phone], 1, 3) + ')' + SUBSTRING([Phone], 5, 8)
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE 	[mapJobsID] = @intJobsID
AND		[Phone] IS NOT NULL 
AND		[Phone] NOT Like '%(%)%'


/*************************************************************************
		Marital
*************************************************************************/
UPDATE	DOP
SET 	[Marital] = 'C'
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE 	[mapJobsID] = @intJobsID
AND		[Marital] NOT IN 
		(
			SELECT 	DeCodeValue
			FROM 	Conversion
			WHERE 	[mapJobsID] = @intJobsID
			AND 	[TableName] = 'DataOutFBOHolmanC07CeridianCOBRAParticipant'
			AND 	[ColumnName] = 'Marital'
		)	


/*************************************************************************
		Blank Fill if QECode = "H"
*************************************************************************/
UPDATE	DOP
SET 	[FSAAmount] 	= 	NULL,
		[MedCar] 		= 	NULL,
		[MedOpt] 		= 	NULL,
		[MedFamStat] 	= 	NULL,
		[DentCar] 		= 	NULL,
		[DentOpt] 		= 	NULL,
		[DentFamStat] 	= 	NULL,
		[VisCar] 		= 	NULL,
		[VisOpt] 		= 	NULL,
		[VisFamStat] 	= 	NULL
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE 	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[QECode] = 'H'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- CCYYMMDD
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRAParticipant', 'DOB', 		112
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRAParticipant', 'QEDate', 	112
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRAParticipant', 'BenTermDt', 112
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRAParticipant', 'HireDate', 112

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRADependent', 	'DOB', 		112


-- Err People that we have already sent
UPDATE 	DOP
SET 	[ErrorFlag] = 7
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
		INNER JOIN ArchiveDataOutFBOHolmanC07CeridianCOBRAParticipant AS ADOP 
			ON 	ADOP.[mapJobsID] 	= 	DOP.[mapJobsID]
			AND	ADOP.[MapperID] 	= 	DOP.[MapperID]
			AND	ADOP.[SSN] 			= 	DOP.[SSN]
			AND ADOP.[QEDate] 		= 	DOP.[QEDate]
WHERE 	DOP.[mapJobsID] = @intJobsID
AND		(
			DOP.[ErrorFlag] IS NULL OR	
			DOP.[ErrorFlag] <= 0
		)


UPDATE 	DOD
SET 	[ErrorFlag] = 8
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD
		INNER JOIN ArchiveDataOutFBOHolmanC07CeridianCOBRADependent AS ADOD
			ON 	ADOD.[mapJobsID] 		= 	DOD.[mapJobsID]
			AND	ADOD.[MapperID] 		= 	DOD.[MapperID]
			AND	ADOD.[PartSSN] 			= 	DOD.[PartSSN]
			AND ISNULL(ADOD.[DOB], '')	= 	ISNULL(DOD.[DOB], '')
WHERE 	DOD.[mapJobsID] = @intJobsID
AND		(
			DOD.[ErrorFlag] IS NULL OR	
			DOD.[ErrorFlag] <= 0
		)


/*********************************************
		Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@mapEmployersId 	= @intEmployersID, 
									@mapJobsId 			= @intJobsID,
									@vcAdditionalClause = '',
									@intAddBackTerm		= 0,
									@intAddBackChange	= 0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC 	sp_br_ZeroPad				@intEmployersID, @intJobsID


/*********************************************
		Zero pad FSAAmount manually here since it can be null
*********************************************/
UPDATE 	DO
SET 	[FSAAmount] = RIGHT(REPLICATE('0', 8) + [FSAAmount], 8)
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DO
WHERE 	[mapJobsID] = @intJobsID
AND		ISNUMERIC([FSAAmount]) = 1


--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE
IF @intTestMode = 0
	BEGIN
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordIDMedicalUHC, TableRecordIDDental, TableRecordIDAetna, TableRecordIDFSA
		FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant 
		WHERE 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMedUHC, @intTableRecordIDDent, @intTableRecordIDMedAetna, @intTableRecordIDFSA

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical UHC Record
				IF @intTableRecordIDMedUHC IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMedUHC as varchar)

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

				--Check to see if there is a Medical Aetna Record
				IF @intTableRecordIDMedAetna IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMedAetna as varchar)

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

				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMedUHC, @intTableRecordIDDent, @intTableRecordIDMedAetna, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate
		DEALLOCATE CobraUpdate


		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordIDMedicalUHC, TableRecordIDDental, TableRecordIDAetna, TableRecordIDFSA
		FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant 
		WHERE 	ISNULL([ErrorFlag], 0) > 0

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMedUHC, @intTableRecordIDDent, @intTableRecordIDMedAetna, @intTableRecordIDFSA

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical UHC Record
				IF @intTableRecordIDMedUHC IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 2, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMedUHC as varchar)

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

				--Check to see if there is a Medical Aetna Record
				IF @intTableRecordIDMedAetna IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 2, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMedAetna as varchar)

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

				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMedUHC, @intTableRecordIDDent, @intTableRecordIDMedAetna, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate
		DEALLOCATE CobraUpdate
		

		SET @varSQL = 	
			'
			UPDATE PDCC 
			SET 	SendStatusFlag = 2, 
					AuditLogonID = -99 
			FROM 	[PersonDependentCobraCoverage] AS PDCC 
					INNER JOIN [Options] AS O 
						ON 	PDCC.ProductsID = O.ProductsID 
						AND PDCC.OptionsID = O.OptionsID 
			WHERE 	PDCC.SendStatusFlag = 0 
			AND 	PDCC.RecordStatusFlag = 0 
			AND 	O.OptOutFlag = 1
			'

		INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
		VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
	END


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut_COBRA	@intEmployersID, 
								@intJobsID,
								@intTestMode,
								@intLogHistory	= 1,
								@intLogErrorsToArchive = 1


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
-- 	Euro will need 6 Header records, 1 for each location.
--	Get the Date Of the Last Success pull
SELECT 	@dteBeginDate = [RptEndDat]
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader
WHERE 	[mapJobsID] = @intJobsID 
AND		[AcctNum] = '521988039'


IF @dteBeginDate IS NULL
	SET @dteBeginDate = GETDATE()
ELSE
	SET @dteBeginDate = DATEADD(d, 1, @dteBeginDate)
	
	
--	Delete the Old Header
DELETE 
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader 
WHERE 	[mapJobsID] = @intJobsID
AND		[AcctNum] = '521988039'
	

--	Insert the New Header
INSERT 	INTO DataOutFBOHolmanC07CeridianCOBRAHeader 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDT],
		[DataType],
		[Database],
		[CobraServFromType]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		'EURO RSCG TATHAM PARTNERS',
		'521988039',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		'QE',
		'COBRA',
		'Q'
		)


--	Get the Date Of the Last Success pull
SELECT 	@dteBeginDate = [RptEndDat]
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader
WHERE 	[mapJobsID] = @intJobsID 
AND		[AcctNum] = '36432804701'


IF @dteBeginDate IS NULL
	SET @dteBeginDate = GETDATE()
ELSE
	SET @dteBeginDate = DATEADD(d, 1, @dteBeginDate)
	
	
--	Delete the Old Header
DELETE 
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader 
WHERE 	[mapJobsID] = @intJobsID
AND		[AcctNum] = '36432804701'
	

--	Insert the New Header
INSERT 	INTO DataOutFBOHolmanC07CeridianCOBRAHeader 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDT],
		[DataType],
		[Database],
		[CobraServFromType]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		'EURO RSCG 4D',
		'36432804701',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		'QE',
		'COBRA',
		'Q'
		)


--	Get the Date Of the Last Success pull
SELECT 	@dteBeginDate = [RptEndDat]
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader
WHERE 	[mapJobsID] = @intJobsID 
AND		[AcctNum] = '223823708'


IF @dteBeginDate IS NULL
	SET @dteBeginDate = GETDATE()
ELSE
	SET @dteBeginDate = DATEADD(d, 1, @dteBeginDate)
	
	
--	Delete the Old Header
DELETE 
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader 
WHERE 	[mapJobsID] = @intJobsID
AND		[AcctNum] = '223823708'
	

--	Insert the New Header
INSERT 	INTO DataOutFBOHolmanC07CeridianCOBRAHeader 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDT],
		[DataType],
		[Database],
		[CobraServFromType]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		'EURO RSCG IMPACT',
		'223823708',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		'QE',
		'COBRA',
		'Q'
		)


--	Get the Date Of the Last Success pull
SELECT 	@dteBeginDate = [RptEndDat]
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader
WHERE 	[mapJobsID] = @intJobsID 
AND		[AcctNum] = '870560431'


IF @dteBeginDate IS NULL
	SET @dteBeginDate = GETDATE()
ELSE
	SET @dteBeginDate = DATEADD(d, 1, @dteBeginDate)
	
	
--	Delete the Old Header
DELETE 
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader 
WHERE 	[mapJobsID] = @intJobsID
AND		[AcctNum] = '870560431'
	

--	Insert the New Header
INSERT 	INTO DataOutFBOHolmanC07CeridianCOBRAHeader 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDT],
		[DataType],
		[Database],
		[CobraServFromType]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		'EURO RSCG PORTLAND',
		'870560431',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		'QE',
		'COBRA',
		'Q'
		)


--	Get the Date Of the Last Success pull
SELECT 	@dteBeginDate = [RptEndDat]
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader
WHERE 	[mapJobsID] = @intJobsID 
AND		[AcctNum] = '300008335'


IF @dteBeginDate IS NULL
	SET @dteBeginDate = GETDATE()
ELSE
	SET @dteBeginDate = DATEADD(d, 1, @dteBeginDate)
	
	
--	Delete the Old Header
DELETE 
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader 
WHERE 	[mapJobsID] = @intJobsID
AND		[AcctNum] = '300008335'
	

--	Insert the New Header
INSERT 	INTO DataOutFBOHolmanC07CeridianCOBRAHeader 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDT],
		[DataType],
		[Database],
		[CobraServFromType]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		'EURO RSCG 4D DRTV',
		'300008335',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		'QE',
		'COBRA',
		'Q'
		)


--	Get the Date Of the Last Success pull
SELECT 	@dteBeginDate = [RptEndDat]
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader
WHERE 	[mapJobsID] = @intJobsID 
AND		[AcctNum] = '364328047'


IF @dteBeginDate IS NULL
	SET @dteBeginDate = GETDATE()
ELSE
	SET @dteBeginDate = DATEADD(d, 1, @dteBeginDate)
	
	
--	Delete the Old Header
DELETE 
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader 
WHERE 	[mapJobsID] = @intJobsID
AND		[AcctNum] = '364328047'
	

--	Insert the New Header
INSERT 	INTO DataOutFBOHolmanC07CeridianCOBRAHeader 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDT],
		[DataType],
		[Database],
		[CobraServFromType]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		'EURO RSCG 4D DISCOVERY',
		'364328047',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		'QE',
		'COBRA',
		'Q'
		)


/**********************
*****	Trailer  ******
**********************/
--	Delete the Old Trailer
DELETE 
FROM 	DataOutFBOHolmanC07CeridianCOBRATrailer 
WHERE 	[mapJobsID] = @intJobsID


-- 	Euro will need 6 trailer records, 1 for each location.
--	Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[AcctNum] = '521988039'

	
SELECT 	@intCountDependent = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS D
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRAParticipant AS P	ON	P.[mapJobsID]	=	D.[mapJobsID]
																	AND	P.[ErrorFlag]	IS	NULL
																	AND	P.[AcctNum] 	= 	'521988039'
																	AND	P.[PersonsID]	=	D.[PersonsID]
WHERE 	D.[mapJobsID] = @intJobsID
AND 	D.[ErrorFlag] IS NULL 


--Insert the new Trailer
INSERT INTO DataOutFBOHolmanC07CeridianCOBRATrailer 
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
		'EURO RSCG TATHAM PARTNERS',
		'521988039',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		@intCountParticipant + @intCountDependent,
		@intCountParticipant,
		@intCountDependent
		)


--	Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[AcctNum] = '36432804701'

	
SELECT 	@intCountDependent = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS D
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRAParticipant AS P	ON	P.[mapJobsID]	=	D.[mapJobsID]
																	AND	P.[ErrorFlag]	IS	NULL
																	AND	P.[AcctNum] 	= 	'36432804701'
																	AND	P.[PersonsID]	=	D.[PersonsID]
WHERE 	D.[mapJobsID] = @intJobsID
AND 	D.[ErrorFlag] IS NULL 


--Insert the new Trailer
INSERT INTO DataOutFBOHolmanC07CeridianCOBRATrailer 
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
		'EURO RSCG 4D',
		'36432804701',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		@intCountParticipant + @intCountDependent,
		@intCountParticipant,
		@intCountDependent
		)


--	Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[AcctNum] = '223823708'

	
SELECT 	@intCountDependent = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS D
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRAParticipant AS P	ON	P.[mapJobsID]	=	D.[mapJobsID]
																	AND	P.[ErrorFlag]	IS	NULL
																	AND	P.[AcctNum] 	= 	'223823708'
																	AND	P.[PersonsID]	=	D.[PersonsID]
WHERE 	D.[mapJobsID] = @intJobsID
AND 	D.[ErrorFlag] IS NULL 


--Insert the new Trailer
INSERT INTO DataOutFBOHolmanC07CeridianCOBRATrailer 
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
		'EURO RSCG IMPACT',
		'223823708',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		@intCountParticipant + @intCountDependent,
		@intCountParticipant,
		@intCountDependent
		)


--	Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[AcctNum] = '870560431'

	
SELECT 	@intCountDependent = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS D
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRAParticipant AS P	ON	P.[mapJobsID]	=	D.[mapJobsID]
																	AND	P.[ErrorFlag]	IS	NULL
																	AND	P.[AcctNum] 	= 	'870560431'
																	AND	P.[PersonsID]	=	D.[PersonsID]
WHERE 	D.[mapJobsID] = @intJobsID
AND 	D.[ErrorFlag] IS NULL 


--Insert the new Trailer
INSERT INTO DataOutFBOHolmanC07CeridianCOBRATrailer 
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
		'EURO RSCG PORTLAND',
		'870560431',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		@intCountParticipant + @intCountDependent,
		@intCountParticipant,
		@intCountDependent
		)


--	Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[AcctNum] = '300008335'

	
SELECT 	@intCountDependent = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS D
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRAParticipant AS P	ON	P.[mapJobsID]	=	D.[mapJobsID]
																	AND	P.[ErrorFlag]	IS	NULL
																	AND	P.[AcctNum] 	= 	'300008335'
																	AND	P.[PersonsID]	=	D.[PersonsID]
WHERE 	D.[mapJobsID] = @intJobsID
AND 	D.[ErrorFlag] IS NULL 


--Insert the new Trailer
INSERT INTO DataOutFBOHolmanC07CeridianCOBRATrailer 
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
		'EURO RSCG 4D DRTV',
		'300008335',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		@intCountParticipant + @intCountDependent,
		@intCountParticipant,
		@intCountDependent
		)


--	Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[AcctNum] = '364328047'

	
SELECT 	@intCountDependent = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS D
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRAParticipant AS P	ON	P.[mapJobsID]	=	D.[mapJobsID]
																	AND	P.[ErrorFlag]	IS	NULL
																	AND	P.[AcctNum] 	= 	'364328047'
																	AND	P.[PersonsID]	=	D.[PersonsID]
WHERE 	D.[mapJobsID] = @intJobsID
AND 	D.[ErrorFlag] IS NULL 


--Insert the new Trailer
INSERT INTO DataOutFBOHolmanC07CeridianCOBRATrailer 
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
		'EURO RSCG 4D DISCOVERY',
		'364328047',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		@intCountParticipant + @intCountDependent,
		@intCountParticipant,
		@intCountDependent
		)


/*************************************************************************
	File Name
*************************************************************************/
SET @cToday = CONVERT(char, GETDATE(), 112)

UPDATE 	mapFileCreator
SET 	[FileName] = RIGHT(@cToday, 4) + SUBSTRING(@cToday, 3, 2)
WHERE 	[mapJobsID] = @intJobsID


/*************************************************************************
	UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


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
