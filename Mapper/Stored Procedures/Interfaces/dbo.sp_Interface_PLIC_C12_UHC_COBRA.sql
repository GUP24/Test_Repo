CREATE PROCEDURE stage.sp_Interface_PLIC_C12_UHC_COBRA(	@intEmployersID as int,
															@intJobsID 		as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for PLIC UHC Sentry COBRA pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		06/05/2003

History:	Hung Bui 		06/05/2003	Created

			Thuy Bui		06/08/2004	Modified
										Correct "Err People that we have already sent" logic
										Use the coverage end date for the products instead of QUALIFYING_EVENT_DATE
			Thuy Bui		09/09/2004	Mark err record with different sent flag value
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

DECLARE	@intTableRecordIDMed	int
DECLARE	@intTableRecordIDDent	int
DECLARE	@intTableRecordIDVis	int
DECLARE	@intTableRecordIDFSA	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 49
	SET @intJobsID 				= 376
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
exec sp_DATAOUT_PLIC_C12_UHC_COBRA	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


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
-- A13 HIRE_DATE
UPDATE	DO
SET		[HIRE_DATE] = NULL
FROM 	DataOutPLICC12UHCCOBRA AS DO
WHERE 	[mapJobsID] = @intJobsID
AND		[ACTION_CODE] = '02'


-- A28 WAITING_START_DATE
UPDATE	DO
SET		[WAITING_START_DATE] = [HIRE_DATE]
FROM 	DataOutPLICC12UHCCOBRA AS DO
WHERE 	[mapJobsID] = @intJobsID
AND		[ACTION_CODE] IN ('03', '06')


-- C1..C5 PLAN_NAME1 ...
UPDATE	DO
SET		[PLAN_NAME1] = NULL,
		[PLAN_NAME2] = NULL,
		[PLAN_NAME3] = NULL,
		[PLAN_NAME4] = NULL,
		[PLAN_COV_CODE1] = NULL,
		[PLAN_COV_CODE2] = NULL,
		[PLAN_COV_CODE3] = NULL,
		[PLAN_COV_CODE4] = NULL,
		[PLAN_COV_START1] = NULL,
		[PLAN_COV_START2] = NULL,
		[PLAN_COV_START3] = NULL,
		[PLAN_COV_START4] = NULL,
		[PLAN_COV_END1] = NULL,
		[PLAN_COV_END2] = NULL,
		[PLAN_COV_END3] = NULL,
		[PLAN_COV_END4] = NULL,
		[PLAN_RATE1] = NULL,
		[PLAN_RATE2] = NULL,
		[PLAN_RATE3] = NULL,
		[PLAN_RATE4] = NULL
FROM 	DataOutPLICC12UHCCOBRA AS DO
WHERE 	[mapJobsID] = @intJobsID
AND		[ACTION_CODE] = '04'


-- MM/DD/CCYY
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'HIRE_DATE', 					101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'BIRTH_DATE',					101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'WAITING_START_DATE', 			101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'COVERAGE_BEGIN_DATE', 			101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'QUALIFYING_EVENT_DATE', 		101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'LAST_PRECOBRA_COVERED', 		101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'ELIGIBILITY_END_DATE', 			101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'SEVERANCE_THROUGH', 			101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'BILLING_START_DATE', 			101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'ELECTION_NOTICE_MAILED_DATE', 	101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'ELECTION_DATE', 				101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'PLAN_COV_START1', 				101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'PLAN_COV_END1', 				101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'PLAN_COV_START2', 				101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'PLAN_COV_END2', 				101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'PLAN_COV_START3', 				101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'PLAN_COV_END3', 				101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'PLAN_COV_START4', 				101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPLICC12UHCCOBRA', 'PLAN_COV_END4', 				101


-- Delete People that we have already sent
UPDATE 	DO
SET 	[ErrorFlag] = 5
FROM 	DataOutPLICC12UHCCOBRA AS DO
		INNER JOIN ArchiveDataOutPLICC12UHCCOBRA AS ADO 
			-- ON 	ADO.[EMPLOYEE_SSN] 			= DO.[EMPLOYEE_SSN]
			ON 	ADO.[MapperID] 				= DO.[MapperID]
			AND ADO.[QUALIFYING_EVENT_DATE] = DO.[QUALIFYING_EVENT_DATE]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(
			DO.[ErrorFlag] IS NULL OR
			DO.[ErrorFlag] = 0
		)


--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE
IF @intTestMode = 0
BEGIN
	DECLARE CobraUpdate CURSOR FAST_FORWARD FOR
	
	SELECT 	TableRecordIDMedical, TableRecordIDDental, TableRecordIDVision, TableRecordIDFSA
	FROM 	DataOutPLICC12UHCCOBRA 
	WHERE 	[mapJobsID] = @intJobsID
	AND		([ErrorFlag] IS NULL OR [ErrorFlag] <=0)
		
	OPEN CobraUpdate
	
	FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA
	
	WHILE @@FETCH_STATUS = 0
		BEGIN
			--Check to see if there is a Medical Record
			IF @intTableRecordIDMed IS NOT NULL
				BEGIN
					SET @varSQL = 	
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	SendStatusFlag = 1, 
								SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
								AuditLogonID = -99 
						WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMed as varchar)

					INSERT INTO mapExecuteStatements 
						(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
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

					INSERT INTO mapExecuteStatements 
						(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

			--Check to see if there is a Vision Record
			IF @intTableRecordIDVis IS NOT NULL
				BEGIN
					SET @varSQL = 	
						'
						UPDATE 	[PersonDependentCobraCoverage]
						SET 	SendStatusFlag = 1, 
								SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
								AuditLogonID = -99 
						WHERE 	TableRecordID = ' + CAST(@intTableRecordIDVis as varchar)

					INSERT INTO mapExecuteStatements 
						(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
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

					INSERT INTO mapExecuteStatements 
						(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END


			FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA
		END
	
	CLOSE CobraUpdate
	DEALLOCATE CobraUpdate


	DECLARE CobraUpdate CURSOR FAST_FORWARD FOR
	
	SELECT 	TableRecordIDMedical, TableRecordIDDental, TableRecordIDVision, TableRecordIDFSA
	FROM 	DataOutPLICC12UHCCOBRA 
	WHERE 	[mapJobsID] = @intJobsID
	AND		(
				ISNULL([ErrorFlag], 0) > 0 AND
				ISNULL([ErrorFlag], 0) != 5 
			)
		
	OPEN CobraUpdate
	
	FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA
	
	WHILE @@FETCH_STATUS = 0
		BEGIN
			--Check to see if there is a Medical Record
			IF @intTableRecordIDMed IS NOT NULL
				BEGIN
					SET @varSQL = 	
						'
						UPDATE 	[PersonDependentCobraCoverage] 
						SET 	SendStatusFlag = 2, 
								SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
								AuditLogonID = -99 
						WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMed as varchar)

					INSERT INTO mapExecuteStatements 
						(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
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

					INSERT INTO mapExecuteStatements 
						(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END

			--Check to see if there is a Vision Record
			IF @intTableRecordIDVis IS NOT NULL
				BEGIN
					SET @varSQL = 	
						'
						UPDATE 	[PersonDependentCobraCoverage]
						SET 	SendStatusFlag = 2, 
								SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
								AuditLogonID = -99 
						WHERE 	TableRecordID = ' + CAST(@intTableRecordIDVis as varchar)

					INSERT INTO mapExecuteStatements 
						(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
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

					INSERT INTO mapExecuteStatements 
						(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
				END


			FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA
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
					AND PDCC.OptionsID 	= O.OptionsID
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
EXEC dbo.sp_br_ArchiveDataOut	@intEmployersID, 
								@intJobsID,
								@intTestMode,
								1,
								1


EXEC 	sp_br_ZeroPad				@intEmployersID, @intJobsID


/*************************************************************************
	File Name
*************************************************************************/
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GETDATE(), 112)
WHERE 	mapJobsID = @intJobsID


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
