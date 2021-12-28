CREATE PROCEDURE stage.sp_Interface_SPL_C06_HCap_COBRA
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
			
			Jason Carden	06/03/2005		Modified (TD# 4113)
											Modified code to include Vision Cobra Product
											
			Thuy Bui		09/20/2005		Modified to use sp_br_ArchiveDataOut_COBRA instead of sp_br_ArchiveDataOut
											because ActionFlag is used to store data.
			
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 67
SET		@intJobsID 		= 595

exec 	dbo.sp_Interface_SPL_C06_HCap_COBRA 	@intEmployersID, 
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

DECLARE	@intTableRecordIDMedical	int
DECLARE	@intTableRecordIDDent	int
DECLARE	@intTableRecordIDFSA	int
DECLARE	@intTableRecordIDVision	int
DECLARE	@intTableRecordIDOth	int

DECLARE @varSQL					varchar(8000)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 67
	SET 	@intJobsID 			= 595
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
exec sp_DATAOUT_SPL_C06_HCap_COBRA	@intEmployersID, 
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
-- EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEmployerInterfaceName', 'FieldName',112


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/


/***********************************************************
		Delete People that we have already sent
***********************************************************/


/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/
IF @intTestMode = 0
	BEGIN
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	DISTINCT
				TableRecordIDMedical, TableRecordIDDental, TableRecordIDVision, TableRecordIDFSA
		FROM 	DataOutSPLC06HCapCOBRA 
		WHERE 	[ErrorFlag] IS NULL

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMedical, @intTableRecordIDDent, @intTableRecordIDVision, @intTableRecordIDFSA

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMedical IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMedical as varchar)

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

				
				--Check to see if there is a Vision Record
				IF @intTableRecordIDVision IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDVision as varchar)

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


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMedical, @intTableRecordIDDent, @intTableRecordIDVision, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate

		DEALLOCATE CobraUpdate


		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	DISTINCT
				TableRecordIDMedical, TableRecordIDDental, TableRecordIDVision, TableRecordIDFSA
		FROM 	DataOutSPLC06HCapCOBRA 
		WHERE 	[ErrorFlag] IS NOT NULL

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMedical, @intTableRecordIDDent, @intTableRecordIDVision, @intTableRecordIDFSA

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMedical IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 2, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMedical as varchar)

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

				
				--Check to see if there is a Vision Record
				IF @intTableRecordIDVision IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 2, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDVision as varchar)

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


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMedical, @intTableRecordIDDent, @intTableRecordIDVision, @intTableRecordIDFSA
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
WHERE 	[mapFileLoadLogID] = @intLogLoadID	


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
