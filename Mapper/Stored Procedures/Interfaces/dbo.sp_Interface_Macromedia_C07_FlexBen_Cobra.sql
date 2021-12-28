CREATE PROCEDURE stage.sp_Interface_Macromedia_C07_FlexBen_Cobra
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will pull Cobra data for Macromedia to Flexben

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	11/29/2004

History:	Richard W Collins	11/29/2004	Created

			Richard W Collins	02/28/2005	Updated to support new COBRA EAP Product per ISD 2005.03
			
			Richard W Collins	04/04/2005	Updated to support Dental, Vision and FSA per ISD 2005.05

			Thuy Bui			04/14/2005	Added Benefit Effective Date fields per ISD 2005.06	
			
			Thuy Bui			04/18/2005	Please make this change:
											If Event id is 37, and the employee does not have any dependents, then do not 
											send any record

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int

SET 		@intEmployersID		= 62
SET			@intJobsID 			= 603

exec 		sp_Interface_Macromedia_C07_FlexBen_Cobra 	@intEmployersID, 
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
DECLARE	@intTableRecordIDDental	int
DECLARE	@intTableRecordIDVision	int
DECLARE	@intTableRecordIDFSA	int
DECLARE	@intTableRecordIDEAP	int

DECLARE @varSQL					varchar(8000)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 62
	SET 	@intJobsID 			= 603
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
										@varLSServerName 		OUTPUT, 
										@varLSDatabaseName 		OUTPUT, 
										@intLSCurrentDatabase 	OUTPUT, 
										@intLSServerAddressesID OUTPUT

exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix 			OUTPUT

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
									@intCampusEmployersID 		OUTPUT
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
exec sp_DATAOUT_Macromedia_C07_FlexBen_Cobra	@intEmployersID, 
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
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'EmployeeSocialSecurityNumber'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'SpouseSocialSecurityNumber'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant1SocialSecurityNum'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant2SocialSecurityNum'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant3SocialSecurityNum'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant4SocialSecurityNum'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant5SocialSecurityNum'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant6SocialSecurityNum'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant7SocialSecurityNum'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant8SocialSecurityNum'

-- mm/dd/yy
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'EmployeeDateofHire',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'EmployeeDateofTermination',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'EmployeeDateofBirth',			101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'BenefitEffectiveDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'BenefitEffectiveDate1',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'BenefitEffectiveDate2',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'BenefitEffectiveDate3',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'BenefitEffectiveDate4',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'BenefitEffectiveDate5',		101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'QualifyingEventDate',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'CobraStartDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'CobraPaidThroughDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'SpouseDateofBirth',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant1DateofBirth',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant2DateofBirth',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant3DateofBirth',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant4DateofBirth',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant5DateofBirth',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant6DateofBirth',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant7DateofBirth',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'Dependant8DateofBirth',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'EAPEffectiveDate',			101

EXEC sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, 'DataOutMacromediaC07FlexBenCobra', 'BenefitTier4'

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/


/***********************************************************
		If Event id is 37, and the employee does not have any dependents, then do not 
		send any record
***********************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutMacromediaC07FlexBenCobra AS DO
		LEFT JOIN Dependents50 AS D ON 	D.[mapJobsID]	= 	DO.[mapJobsID]
									AND D.[PersonsID] 	= 	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[QualifyingEventType] = '100'
AND		D.[PersonsID] IS NULL


/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/
IF @intTestMode = 0
	BEGIN
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	[TableRecordIDMedical],
				[TableRecordIDDental],
				[TableRecordIDVision],
				[TableRecordIDFSA],
				[TableRecordIDEAP]
		FROM 	DataOutMacromediaC07FlexBenCobra 
		WHERE 	[mapJobsID]	= @intJobsID
		AND		[ErrorFlag] IS NULL

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDental, @intTableRecordIDVision, @intTableRecordIDFSA, @intTableRecordIDEAP
		
		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMed IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	[SendStatusFlag] = 1, 
									[SendToCobraDate] = ''' + CAST(GetDate() as varchar) + ''',
									[AuditLogonID] = -99 
							WHERE 	[TableRecordID] = ' + CAST(@intTableRecordIDMed as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Dental Record
				IF @intTableRecordIDDental IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	[SendStatusFlag] = 1, 
									[SendToCobraDate] = ''' + CAST(GetDate() as varchar) + ''',
									[AuditLogonID] = -99 
							WHERE 	[TableRecordID] = ' + CAST(@intTableRecordIDDental as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END
					
				--Check to see if there is a Vision Record
				IF @intTableRecordIDVision IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	[SendStatusFlag] = 1, 
									[SendToCobraDate] = ''' + CAST(GetDate() as varchar) + ''',
									[AuditLogonID] = -99 
							WHERE 	[TableRecordID] = ' + CAST(@intTableRecordIDVision as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END
					
				--Check to see if there is an FSA Record
				IF @intTableRecordIDFSA IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	[SendStatusFlag] = 1, 
									[SendToCobraDate] = ''' + CAST(GetDate() as varchar) + ''',
									[AuditLogonID] = -99 
							WHERE 	[TableRecordID] = ' + CAST(@intTableRecordIDFSA as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END
					
				--Check to see if there is a EAP Record
				IF @intTableRecordIDEAP IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	[SendStatusFlag] = 1, 
									[SendToCobraDate] = ''' + CAST(GetDate() as varchar) + ''',
									[AuditLogonID] = -99 
							WHERE 	[TableRecordID] = ' + CAST(@intTableRecordIDEAP as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDental, @intTableRecordIDVision, @intTableRecordIDFSA, @intTableRecordIDEAP
			END

		CLOSE CobraUpdate

		DEALLOCATE CobraUpdate


		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	[TableRecordIDMedical],
				[TableRecordIDDental],
				[TableRecordIDVision],
				[TableRecordIDFSA],
				[TableRecordIDEAP]
		FROM 	DataOutMacromediaC07FlexBenCobra 
		WHERE 	[mapJobsID]	= @intJobsID
		AND		[ErrorFlag] IS NOT NULL

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDental, @intTableRecordIDVision, @intTableRecordIDFSA, @intTableRecordIDEAP
		
		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMed IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	[SendStatusFlag] = 2, 
									[SendToCobraDate] = ''' + CAST(GetDate() as varchar) + ''',
									[AuditLogonID] = -99 
							WHERE 	[TableRecordID] = ' + CAST(@intTableRecordIDMed as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END
					
				--Check to see if there is a Dental Record
				IF @intTableRecordIDDental IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	[SendStatusFlag] = 2, 
									[SendToCobraDate] = ''' + CAST(GetDate() as varchar) + ''',
									[AuditLogonID] = -99 
							WHERE 	[TableRecordID] = ' + CAST(@intTableRecordIDDental as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Vision Record
				IF @intTableRecordIDVision IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	[SendStatusFlag] = 2, 
									[SendToCobraDate] = ''' + CAST(GetDate() as varchar) + ''',
									[AuditLogonID] = -99 
							WHERE 	[TableRecordID] = ' + CAST(@intTableRecordIDVision as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

					--Check to see if there is an FSA Record
				IF @intTableRecordIDFSA IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	[SendStatusFlag] = 2, 
									[SendToCobraDate] = ''' + CAST(GetDate() as varchar) + ''',
									[AuditLogonID] = -99 
							WHERE 	[TableRecordID] = ' + CAST(@intTableRecordIDFSA as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a EAP Record
				IF @intTableRecordIDEAP IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	[SendStatusFlag] = 2, 
									[SendToCobraDate] = ''' + CAST(GetDate() as varchar) + ''',
									[AuditLogonID] = -99 
							WHERE 	[TableRecordID] = ' + CAST(@intTableRecordIDEAP as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END


				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDental, @intTableRecordIDVision, @intTableRecordIDFSA, @intTableRecordIDEAP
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
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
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


/************************************************************
		Insert Data into  -- DataOutBelcanCeridianCobraHeader --
************************************************************/


/************************************************************
		Insert the Data into  -- DataOutBelcanCeridianCobraTrailer --
************************************************************/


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
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID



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
