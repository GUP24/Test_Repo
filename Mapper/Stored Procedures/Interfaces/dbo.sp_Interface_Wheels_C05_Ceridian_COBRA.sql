CREATE PROCEDURE stage.sp_Interface_Wheels_C05_Ceridian_COBRA
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a WHEELS C05 COBRA Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	12/05/2002

History:	Christopher Richards	12/05/2002	Created

			Thuy Bui				07/09/2004	Added FAST_FORWARD to cursor creation

			Thuy Bui				04/15/2005	Added code to stamp the err records and archive the data
			
			Thuy Bui				09/02/2005	Per BAEDI td #115
												We need to track changes since this interface is a combination of COBRA
												new hires and life events
												
			Richard W Collins		03/27/2006	Per TD #1182 (BAEDI) ITG #35524
												Replaced Old Mark Campus COBRA Records Code with new stored procedure call.
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 22
SET	@intJobsID 			= 332

exec 	sp_Interface_Wheels_C05_Ceridian_COBRA @intEmployersID, @intJobsID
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
DECLARE	@intTableRecordID		int

DECLARE	@intCountParticipant 	int
DECLARE	@intCountDependent		int


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 22
	SET 	@intJobsID 			= 332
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
exec sp_get_Mapper45_Tables			@intEmployersID,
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
exec sp_DATAOUT_Wheels_C05_Ceridian_COBRA	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAHeader'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutCeridianCOBRADependent'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutCeridianCOBRATrailer'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END

EXEC sp_br_Chop_Field		 	@intEmployersId, @intJobsId, 'DataOutCeridianCOBRAParticipant', 'MI', 1
EXEC sp_br_ReplaceField			@intEmployersId, @intJobsId, 'DataOutCeridianCOBRAParticipant', 'Zip', '-', ''

--Phone
EXEC sp_br_ReplaceField			@intEmployersId, @intJobsId, 'DataOutCeridianCOBRAParticipant', 'Phone', '-', ''
EXEC sp_br_Chop_Field		 	@intEmployersId, @intJobsId, 'DataOutCeridianCOBRAParticipant', 'Phone', 10

UPDATE	DataOutCeridianCOBRAParticipant
SET		Phone = '(' + SUBSTRING(Phone,1,3) + ')' + SUBSTRING(Phone,4,3) + '-' + SUBSTRING(Phone,7,4)
WHERE	mapJobsID = @intJobsID
AND		Phone IS NOT NULL
AND		LEN(Phone) = 10

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'DOB', 			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'QEDate',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'BenTermDt',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'HireDate',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'WaitBeginDt',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAParticipant', 'MedCovDt',		112


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRADependent', 'DOB', 			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRADependent', 'WaitBeginDt',	112
-- TD #1182
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRADependent', 'MedCovDt',		112

/************************************************************
	TD #1182
	Update Campus with COBRA Records if we are not running
	in TEST Mode.
************************************************************/
IF @intTestMode = 0
	BEGIN
		-- Mark Participant Records in Campus
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutCeridianCOBRAParticipant',
									@intCOBRAProducts 				= 2,
									@varAryCOBRARecordIDFieldNames 	= 'MedicalPDCCRecordID,DentalPDCCRecordID',
									@varErrorFlagFieldName 			= 'ErrorFlag'
		
		-- Mark Dependent Records in Campus
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutCeridianCOBRADependent',
									@intCOBRAProducts 				= 2,
									@varAryCOBRARecordIDFieldNames 	= 'MedicalPDCCRecordID,DentalPDCCRecordID',
									@varErrorFlagFieldName 			= 'ErrorFlag'

	END
	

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
											@vcAdditionalClause	= 
												'
												AND	ISNULL(A.[MedicalPDCCRecordID], 0)	= 	ISNULL(B.[MedicalPDCCRecordID], 0)
												AND	ISNULL(A.[DentalPDCCRecordID], 0)	= 	ISNULL(B.[DentalPDCCRecordID], 0)
												',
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
	

/*************************************************************************
		Err out new hire record that sent before
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutCeridianCOBRAParticipant AS DO
		INNER JOIN ArchiveDataOutCeridianCOBRAParticipantHistory AS ADOH	ON	ADOH.[mapJobsID]	=	DO.[mapJobsID]
																			AND	ADOH.[MapperID]		=	DO.[MapperID]
																			AND	ADOH.[ErrorFlag] 	IS 	NULL
																			AND	ISNULL(ADOH.[MedicalPDCCRecordID], 0)	= 	ISNULL(DO.[MedicalPDCCRecordID], 0)
																			AND	ISNULL(ADOH.[DentalPDCCRecordID], 0)	= 	ISNULL(DO.[DentalPDCCRecordID], 0)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL


/*************************************************************************
		Archive data sent
*************************************************************************/
EXEC [dbo].[sp_br_ArchiveDataOut_COBRA]	@intEmployersID, 
										@intJobsID,
										@intTestMode,
										@intLogHistory = 1,
										@intLogErrorsToArchive = 0


IF @@ERROR != 0 
	BEGIN

		SET @intError = 12

		GOTO ERRORHANDLER
	END

/*************************************************************************
HEADER / TRAILER
*************************************************************************/
--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*),0)
FROM 	DataOutCeridianCOBRAParticipant
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	ErrorFlag IS NULL 
	
SELECT 	@intCountDependent = ISNULL(Count(*),0)
FROM 	DataOutCeridianCOBRADependent
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	ErrorFlag IS NULL 

UPDATE	DO
SET		[TotRecords] = @intCountParticipant + @intCountDependent,
		[TotPartic] = @intCountParticipant,
		[TotDepend] = @intCountDependent
FROM	DataOutCeridianCOBRATrailer DO
WHERE	mapJobsID = @intJobsID

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAHeader', 'RptBegDat',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAHeader', 'RptEndDat',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRAHeader', 'CreateDt',		112

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRATrailer', 'RptBegDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRATrailer', 'RptEndDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianCOBRATrailer', 'CreateDt',		112


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = REPLACE(CONVERT(varchar, GetDate(), 1), '/', '')
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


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
			WHEN 12 THEN 'Error archiving data.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
