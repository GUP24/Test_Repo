CREATE PROCEDURE stage.sp_Interface_Northside_C11_SBS_COBRA
								(
									@intEmployersID as int, 
									@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Northside C11 COBRA New Hires Weekly Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		10/23/2002

History:	Hung Bui		10/23/2002	Created

			Thuy Bui		07/09/2004	Added FAST_FORWARD to cursor creation

			Thuy Bui		06/28/2005	Added mapJobsID to join

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 24
SET	@intJobsID 			= 253

exec 	sp_Interface_Northside_C11_SBS_COBRA @intEmployersID, @intJobsID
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
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= 248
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
exec sp_DATAOUT_Northside_C11_SBS_COBRA		@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent'


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'HireDate', 				999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'DateOfBirth', 				999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'EventDate', 				999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'MedicalProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'MedicalCoverageEndDate', 	999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'DentalProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'DentalCoverageEndDate', 	999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'VisionProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'VisionCoverageEndDate', 	999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'DateOfBirth', 				999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'EventDate', 				999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'MedicalProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'MedicalCoverageEndDate', 	999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'DentalProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'DentalCoverageEndDate', 	999

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'VisionProductStartDate', 	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'VisionCoverageEndDate', 	999


-- SSN fields
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 	'SSN'

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'EmployeeSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRADependent', 	'SSN'

EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutNorthsideC11COBRASubscriber', 'PayPeriodCost', 20, 1


--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
/*
IF @intTrackChanges = 1 
	exec sp_TrackChanges_BAFF_Coverage_Options_Standard		@intEmployersID, 
															@intJobsID, 
															@intTestMode, 
															@intLogLoadID
*/

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert termed records
************************************************************/
-- UPDATE THE CAMPUS with People that have been sent to COBRA
-- Do Not Update the Campus if We are in TEST MODE
IF @intTestMode = 0
	BEGIN
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordIDMedical, TableRecordIDDental, TableRecordIDVision, TableRecordIDFSA
		FROM 	DataOutNorthsideC11COBRASubscriber 
		WHERE 	[mapJobsID] = @intJobsID
		AND		(ErrorFlag IS NULL OR ErrorFlag <=0)

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMed IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage]
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMed as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Dental Record
				IF @intTableRecordIDDent IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage]
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDDent as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Vision Record
				IF @intTableRecordIDVis IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage] 
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDVis as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a FSA Record
				IF @intTableRecordIDFSA IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage] 
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDFSA as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate
		DEALLOCATE CobraUpdate


		-- Dependents
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordIDMedical, 
				TableRecordIDDental, 
				TableRecordIDVision, 
				TableRecordIDFSA
		FROM 	DataOutNorthsideC11COBRADependent 
		WHERE 	[mapJobsID] = @intJobsID
		AND		(ErrorFlag IS NULL OR ErrorFlag <=0)

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMed IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage]
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMed as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Dental Record
				IF @intTableRecordIDDent IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage]
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDDent as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Vision Record
				IF @intTableRecordIDVis IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage] 
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDVis as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a FSA Record
				IF @intTableRecordIDFSA IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage] 
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDFSA as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate
		DEALLOCATE CobraUpdate


		-- Dependents 2
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	
				D.TableRecordIDMedical, 
				D.TableRecordIDDental, 
				D.TableRecordIDVision, 
				D.TableRecordIDFSA
		FROM 	[DataOutNorthsideC11COBRADependent] AS D
				LEFT JOIN DataOutNorthsideC11COBRASubscriber AS S 	ON	S.[mapJobsID]	=	D.[mapJobsID]
																	AND	S.[PersonsID]	=	D.[PersonsID]
																	AND	ISNULL(S.[ErrorFlag], 0) = 0
		WHERE 	D.[mapJobsID] = @intJobsID
		AND		(D.[ErrorFlag] IS NULL OR D.[ErrorFlag] <=0)
		AND		(
					D.[EventName] LIKE '%Death%' OR
					D.[EventName] LIKE '%Term%' 
				)
		AND		S.[PersonsID] IS NULL
		
		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMed IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage]
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMed as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Dental Record
				IF @intTableRecordIDDent IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage]
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDDent as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Vision Record
				IF @intTableRecordIDVis IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage] 
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDVis as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a FSA Record
				IF @intTableRecordIDFSA IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage] 
										SET 	SendStatusFlag = 1, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDFSA as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate
		DEALLOCATE CobraUpdate


		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordIDMedical, TableRecordIDDental, TableRecordIDVision, TableRecordIDFSA
		FROM 	DataOutNorthsideC11COBRASubscriber 
		WHERE 	[mapJobsID] = @intJobsID
		AND		ISNULL([ErrorFlag], 0) > 0

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMed IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage]
										SET 	SendStatusFlag = 2, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMed as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Dental Record
				IF @intTableRecordIDDent IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage]
										SET 	SendStatusFlag = 2, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDDent as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Vision Record
				IF @intTableRecordIDVis IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage] 
										SET 	SendStatusFlag = 2, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDVis as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a FSA Record
				IF @intTableRecordIDFSA IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage] 
										SET 	SendStatusFlag = 2, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDFSA as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate
		DEALLOCATE CobraUpdate


		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordIDMedical, TableRecordIDDental, TableRecordIDVision, TableRecordIDFSA
		FROM 	DataOutNorthsideC11COBRADependent 
		WHERE 	[mapJobsID] = @intJobsID
		AND		ISNULL([ErrorFlag], 0) > 0

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMed IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage]
										SET 	SendStatusFlag = 2, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMed as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Dental Record
				IF @intTableRecordIDDent IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage]
										SET 	SendStatusFlag = 2, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDDent as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Vision Record
				IF @intTableRecordIDVis IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage] 
										SET 	SendStatusFlag = 2, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDVis as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a FSA Record
				IF @intTableRecordIDFSA IS NOT NULL
					BEGIN
						SET @varSQL = 	'
										UPDATE 	[PersonDependentCobraCoverage] 
										SET 	SendStatusFlag = 2, 
												SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
												AuditLogonID = -99
										WHERE 	TableRecordID = ' + CAST(@intTableRecordIDFSA as varchar)

						INSERT INTO mapExecuteStatements(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA
			END

		CLOSE CobraUpdate
		DEALLOCATE CobraUpdate


		SET @varSQL = 	'
						UPDATE PDCC 
						SET 	SendStatusFlag = 2, 
								AuditLogonID = -99
						FROM 	[PersonDependentCobraCoverage] AS PDCC
								INNER JOIN [Options] AS O	ON 	PDCC.ProductsID = O.ProductsID 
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
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
EXEC dbo.sp_br_ArchiveDataOut	@intEmployersID, 
								@intJobsID,
								@intTestMode,
								1,
								1
								
IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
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
			ELSE 'Unknown error occured!!!!!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
