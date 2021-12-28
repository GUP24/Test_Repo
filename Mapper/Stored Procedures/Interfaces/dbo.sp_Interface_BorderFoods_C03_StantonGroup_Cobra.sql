CREATE PROCEDURE stage.sp_Interface_BorderFoods_C03_StantonGroup_Cobra
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a BorderFoods C03 StantonGroup Cobra Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		08/20/2002

History:	Hung Bui		08/20/2002	Created
			Thuy Bui		09/04/2003	Modified
										Added code to
										1. Err records that already sent.
										2. Set up mapExecuteStatements
			Thuy bui		07/09/2004	Modified
										Added FAST_FORWARD to cursor creation
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 29
SET	@intJobsID 			= 340

exec 	sp_Interface_BorderFoods_C03_StantonGroup_Cobra @intEmployersID, @intJobsID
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

DECLARE	@intTableRecordID		int

DECLARE @varSQL					varchar(8000)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 29
	SET 	@intJobsID 			= 340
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
exec sp_DATAOUT_BorderFoods_C03_StantonGroup_Cobra	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA'


--Update the Coverage Level where Spouse
/*
UPDATE	DO
SET		CoverageLevelCode = 'EE+SPOUSE'
FROM	DataOutBorderFoodsC03StantonGroupCOBRA DO
		INNER JOIN DataOutBorderFoodsC03StantonGroupCOBRA DEP ON DO.MapperID = DEP.PersonsMapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DEP.DependentsMapperID IS NOT NULL
AND		DEP.QBRelationshipCode = 'SPOUSE'
AND		DO.CampuseeCoverageLevelsID = 15
*/

-- Set CoverageLevleCode to blank for all Life Products and Health Care FSA
-- Products ID = 13, 14, 16, 18, or 19
UPDATE	DO
SET		CoverageLevelCode = Null
FROM	DataOutBorderFoodsC03StantonGroupCOBRA DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductEmployerKey] IN ('13', '14', '16', '17', '18', '19')

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_Chop_Field 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'MiddleInit', 1
EXEC sp_br_Chop_Field 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'EmpMiddleInit', 1

EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'AreaCode', '-', ''
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'HomePhone', '-', ''
EXEC sp_br_Chop_Field 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'AreaCode', 3

UPDATE	DataOutBorderFoodsC03StantonGroupCOBRA
SET		HomePhone = SUBSTRING(HomePhone,4,7)
WHERE	mapJobsID = @intJobsID

EXEC sp_br_Chop_Field 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'HomePhone', 7

EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'QBSSN'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'EmpSSN'
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'Zip', '-', ''

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'DateOfBirth', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'SpouseDateOfBirth', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'EmpHireDate', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'QualEventDate', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'CoverageBeginDate', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'CoverageEndDate', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC03StantonGroupCOBRA', 'LossOfCoverageDate', 101



/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
/*
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Sapient_P02_SemiMonthly_Payroll	@intEmployersID, 
															@intJobsID, 
															@intTestMode, 
															@intLogLoadID
*/
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- Delete People that we have already sent
UPDATE 	DO
SET 	[ErrorFlag] = 1
FROM 	DataOutBorderFoodsC03StantonGroupCOBRA AS DO
		INNER JOIN ArchiveDataOutBorderFoodsC03StantonGroupCOBRA AS ADO 
			ON 	ADO.[EmpSSN] 		= DO.[EmpSSN]
			AND ADO.[QualEventDate] = DO.[QualEventDate]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(
			DO.[ErrorFlag] IS NULL OR
			DO.[ErrorFlag] = 0
		)


--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE
IF @intTestMode = 0
	BEGIN
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordID
		FROM 	DataOutBorderFoodsC03StantonGroupCOBRA 
		WHERE 	(ErrorFlag IS NULL OR ErrorFlag <=0)

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordID

		WHILE @@FETCH_STATUS = 0
			BEGIN
				IF @intTableRecordID IS NOT NULL
					BEGIN
					SET @varSQL = 	'UPDATE [PersonDependentCobraCoverage] ' +
									'SET 	SendStatusFlag = 1, SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''', AuditLogonID = -99 ' +
									'WHERE 	TableRecordID = ' + CAST(@intTableRecordID as varchar)

						INSERT INTO mapExecuteStatements 
							(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
							Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				FETCH NEXT FROM CobraUpdate INTO @intTableRecordID
			END

		CLOSE CobraUpdate
		DEALLOCATE CobraUpdate


		SET @varSQL = 	'UPDATE PDCC ' +
						'SET 	SendStatusFlag = 2, AuditLogonID = -99 ' +
						'FROM 	[PersonDependentCobraCoverage] AS PDCC ' +
						'		INNER JOIN [Options] AS O 
									ON 	PDCC.ProductsID = O.ProductsID 
									AND PDCC.OptionsID = O.OptionsID ' +
						'WHERE 	PDCC.SendStatusFlag = 0 ' +
						'AND 	PDCC.RecordStatusFlag = 0 ' + 
						'AND 	O.OptOutFlag = 1'

		INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
		VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)


		-- Move the items to the Archive Table
		INSERT INTO ArchiveDataOutBorderFoodsC03StantonGroupCOBRA
		SELECT * FROM DataOutBorderFoodsC03StantonGroupCOBRA 
	END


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
SET 	FileName = CONVERT(varchar, GetDate(), 12)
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
