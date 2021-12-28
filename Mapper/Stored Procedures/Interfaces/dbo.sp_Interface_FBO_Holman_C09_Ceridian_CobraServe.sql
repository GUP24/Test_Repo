CREATE PROCEDURE stage.sp_Interface_FBO_Holman_C09_Ceridian_CobraServe(	@intEmployersID as int,
																			@intJobsID 		as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for FBO Holman C09 Ceridian CobraServe pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		03/22/2004

History:	Thuy Bui 		03/22/2004		Created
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

DECLARE	@intTableRecordID	int
DECLARE	@intTableRecordIDDent	int
DECLARE	@intTableRecordIDMedAetna	int
DECLARE	@intTableRecordIDFSA	int

DECLARE @dteBeginDate			smalldatetime
DECLARE	@dteEndDate				smalldatetime

DECLARE @intCountParticipant	int
DECLARE @intCountDependent		int

DECLARE	@cToday				char(8)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 50
	SET @intJobsID 				= 490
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
exec sp_DATAOUT_FBO_Holman_C09_Ceridian_CobraServ	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutFBOHolmanC09CeridianCobraServNoti'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Foreign Country CONVERSION
*************************************************************************/
UPDATE	DOP
SET		[Street2] = ISNULL([City], '') + ' ' + ISNULL([Zip], '')
FROM	DataOutFBOHolmanC09CeridianCobraServNoti AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[State] = 'XX'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- CCYYMMDD
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC09CeridianCobraServNoti', 'TermDate', 112


-- EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutFBOHolmanC09CeridianCobraServ', 			'SSN',		'-', ''


-- Delete People that we have already sent
UPDATE 	DOP
SET 	[ErrorFlag] = 1
FROM	DataOutFBOHolmanC09CeridianCobraServNoti AS DOP
		INNER JOIN ArchiveDataOutFBOHolmanC09CeridianCobraServNoti AS ADOP 
			ON 	ADOP.[SSN] 		= DOP.[SSN]
			AND ADOP.[TermDate] = DOP.[TermDate]
WHERE 	DOP.[mapJobsID] = @intJobsID
AND		(
			ADOP.[ErrorFlag] IS NULL 
		OR	ADOP.[ErrorFlag] = 0
		)


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE 
FROM 	DataOutFBOHolmanC09CeridianCobraServHeader 
WHERE 	[mapJobsID] = @intJobsID
	

--Get the Date Of the Last Success
SELECT 	@dteBeginDate = ISNULL(MAX(CompletedDateTime), GetDate())	
FROM 	mapFileLoadLog
WHERE 	mapJobsID = @intJobsID 
AND 	LoadSuccess = 1


--Insert the New Header
INSERT 	INTO DataOutFBOHolmanC09CeridianCobraServHeader 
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
		[Database]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		'HOLMAN ENTERPRISES',
		'210610247',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		'NO',
		'NOTIC'
		)


/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutFBOHolmanC09CeridianCobraServTrailer 
WHERE 	[mapJobsID] = @intJobsID


--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC09CeridianCobraServNoti
WHERE 	[mapJobsID] = @intJobsID
AND 	(
			[ErrorFlag] IS NULL 
		OR [ErrorFlag] = 0
		)
	

--Insert the new Trailer
INSERT INTO DataOutFBOHolmanC09CeridianCobraServTrailer 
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
		TotPartic
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'T',
		'HOLMAN ENTERPRISES',
		'210610247',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		@intCountParticipant,
		@intCountParticipant
		)


EXEC 	sp_br_ZeroPad				@intEmployersID, @intJobsID


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_FBO_Holman_C09_Ceridian_CobraServ	@intEmployersID, 
															@intJobsID, 
															@intTestMode, 
															@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE
/*
IF @intTestMode = 0
	BEGIN
		DECLARE CobraUpdate CURSOR FOR

		SELECT 	TableRecordIDMedical
		FROM 	DataOutFBOHolmanC09CeridianCobraServ 
		WHERE 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordID

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical UHC Record
				IF @intTableRecordID IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordID as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				FETCH NEXT FROM CobraUpdate INTO @intTableRecordID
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


		-- Move the items to the Archive Table
		INSERT INTO ArchiveDataOutFBOHolmanC09CeridianCobraServ
		SELECT * FROM DataOutFBOHolmanC09CeridianCobraServ 
	END
*/


/*************************************************************************
	File Name
*************************************************************************/
SET @cToday = CONVERT(char, GETDATE(), 112)

UPDATE 	mapFileCreator
-- SET 	[FileName] = REPLACE(CONVERT(varchar, GETDATE(), 108), ':', '') + RIGHT(@cToday, 4) + SUBSTRING(@cToday, 3, 2)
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
