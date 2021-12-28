CREATE PROCEDURE stage.sp_Interface_Euro_C16_ADP_COBRA_NewHire
		(
			@intEmployersID as int, 
			@intJobsID 		as int
		)


AS


/******************************************************************
Purpose :	This Proc will pull COBRA new hires data for Euro

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		11/01/2005

History:	Thuy Bui		11/01/2005		Created

			Thuy Bui		02/17/2006		TD #1093, data did not archived
			
			Thuy Bui		03/13/2006		TD #1157, Euro C16 - Counts in Termination Record off.
			
			Thuy Bui		04/20/2006		TD #1267, Euro-C16-ADP COBRA New Hire: Incorrect record counts

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 45
SET		@intJobsID 		= 794

exec 	dbo.sp_Interface_Euro_C16_ADP_COBRA_NewHire 	@intEmployersID, 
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
DECLARE	@intTableRecordIDDent	int
DECLARE	@intTableRecordIDFSA	int
DECLARE	@intTableRecordIDOth	int
DECLARE	@intTableRecordIDVis	int
DECLARE	@intTableRecordIDEAP	int

DECLARE @varSQL					varchar(8000)

DECLARE @vcEmployerID			varchar(12)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= 45
	SET 	@intJobsID 			= 794
*/


SET NOCOUNT ON

SET	@vcEmployerID = '22010'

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
DECLARE	@cFileNumber	char(3)

SELECT	@cFileNumber = [FileNumber]
FROM	DataOutActivisionC07ADPCOBRAHeader
WHERE	[mapJobsID] = @intJobsID

IF @cFileNumber IS NULL
	SET @cFileNumber = '002'
ELSE
	SET @cFileNumber = RIGHT('000' + CAST(CAST(@cFileNumber AS int) + 2 AS varchar), 3)
	

EXEC sp_br_DeleteTablesForJob				@intEmployersID, 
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
exec sp_Util_AddLinkServer  				@intJobsID, 
											DEFAULT, 
											@varLSServerName 		OUTPUT, 
											@varLSDatabaseName 		OUTPUT, 
											@intLSCurrentDatabase 	OUTPUT, 
											@intLSServerAddressesID OUTPUT


exec sp_Util_AddLinkedServer_WithReturn 	@intEmployersID,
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
exec sp_get_BAFF_CampusConfigTables			@intEmployersID, 
											@intJobsID,
											@varLSPrefix,
											@intCampusEmployersID 	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables			@intEmployersID, 
											@intJobsID,
											@intLogLoadID,
											@varLSPrefix,
											@intNextYearMode,
											@intCampusEmployersID


--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables					@intEmployersID,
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
exec sp_DATAOUT_Euro_C16_ADP_COBRA_NewHire	@intEmployersID, 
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
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'DateofBirth', 					112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'COBRAQualifyingEventDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'HireDateCoverageStartDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRADep', 	'DateofBirth', 					112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAAWaitPeriodStartDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAACoverageStartDate', 		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAACoverageEndDate',			112


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'xxxxDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= 'xx',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		*/
		
		
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
	END
	

/**********************************************************************************************	
		Do not send record prior to 1/1/2006
**********************************************************************************************/
UPDATE	DO
SET	   	[ErrorFlag] = 794
FROM	DataOutActivisionC07ADPCOBRABen AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		CAST(DO.HireDateCoverageStartDate AS datetime) < '01/01/2006'


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut_COBRA	@intEmployersID			=	@intEmployersID, 
								@intJobsID				=	@intJobsID,
								@intTestMode			=	@intTestMode,
								@intLogHistory			= 	1,
								@intLogErrorsToArchive 	= 	1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/*************************************************************************
HEADER / TRAILER

DataOutActivisionC07ADPCOBRAHeader.FileNumber 
	begins w/ "002" and increment by 2 each time we send a file
*************************************************************************/
UPDATE	FC
SET		[FileName] = @cFileNumber
FROM	mapFileCreator AS FC
WHERE	[mapJobsID] = @intJobsID


-- Clean out old data
DELETE
FROM	DataOutActivisionC07ADPCOBRAHeader
WHERE	[mapJobsID] = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutActivisionC07ADPCOBRAHeader --
************************************************************/
INSERT	INTO DataOutActivisionC07ADPCOBRAHeader
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[EmployerID],
		[FileNumber],
		[FileCreationDate],
		[EDTVersion],
		[Filler],
		[Terminator],
		[AdditionalInformation],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'H',                                                   -- [RecordType]
				@vcEmployerID,                                                   -- [EmployerID]
				@cFileNumber,                                                   -- [FileNumber]
				GETDATE(),                                             -- [FileCreationDate]
				'4.1',                                                   -- [EDTVersion]
				NULL,                                                       -- [Filler]
				'X',                                                   -- [Terminator]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


--Purge the data for the load
DELETE
FROM	DataOutActivisionC07ADPCOBRATrailer
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the Data into  -- DataOutActivisionC07ADPCOBRATrailer --
************************************************************/
DECLARE	@iRowCount	int
DECLARE	@iBenCount	int
DECLARE	@iDepCount	int
DECLARE	@iCovCount	int
DECLARE	@iParCount	int

SELECT	@iBenCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRABen
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL	


SELECT	@iDepCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRADep
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL	


SELECT	@iCovCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRACov
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL	


SELECT	@iParCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRAPart
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL	


SET		@iRowCount = @iBenCount + @iDepCount + @iCovCount + @iParCount


INSERT	INTO DataOutActivisionC07ADPCOBRATrailer
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[EmployerID],
		[RowCount],
		[BeneficiaryRecordCount],
		[DependentRecordCount],
		[CoverageRecordCount],
		[ParticipantRecordCount],
		[Filler],
		[Terminator],
		[AdditionalInformation],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'T',                                                   -- [RecordType]
				@vcEmployerID,                                                   -- [EmployerID]
				CAST(@iRowCount AS varchar),                                                     -- [RowCount]
				CAST(@iBenCount AS varchar),                                       -- [BeneficiaryRecordCount]
				CAST(@iDepCount AS varchar),                                         -- [DependentRecordCount]
				CAST(@iCovCount AS varchar),                                          -- [CoverageRecordCount]
				CAST(@iParCount AS varchar),                                       -- [ParticipantRecordCount]
				NULL,                                                       -- [Filler]
				'X',                                                   -- [Terminator]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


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


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAHeader', 'FileCreationDate', 112


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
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
