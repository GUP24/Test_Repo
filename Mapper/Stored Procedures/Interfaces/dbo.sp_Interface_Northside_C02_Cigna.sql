CREATE PROCEDURE stage.sp_Interface_Northside_C02_Cigna
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Northside C10 COBRA New Hires Weekly Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		10/23/2002

History:	Hung Bui		10/23/2002	Created
			Hung Bui		01/30/2003	Modified
										We're now tracking changes to detect new records
			Chris Richards	06/17/2003  Modified
										Changed Erroring of Records where trying to detect
										when CoverageBeginDate > CoverageEndDate, but the 
										DateDiff Results were reversed

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 24
SET	@intJobsID = 237

exec 	sp_Interface_Northside_C02_Cigna @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @intRecordID			int
DECLARE @intAge					int

DECLARE @dteCurrentDate			smalldatetime
DECLARE @dteTempDate			datetime

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= 237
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
exec sp_DATAOUT_Northside_C02_Cigna	@intEmployersID, 
									@intJobsID,
									@intLogLoadID
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


--Change the Student Status
SET @dteCurrentDate = CONVERT(varchar, GetDate(), 101)

DECLARE StudentCursor CURSOR FOR
	SELECT 	RecordID, 
			CAST(SUBSTRING(DateOfBirth, 5, 2) + 
					'/' + 
					SUBSTRING(DateOfBirth, 7, 2) + 
					'/' + 
					SUBSTRING(DateOfBirth, 1, 4) as datetime)
	FROM 	DataOutNorthsideC02CignaDependent
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		(ErrorFlag IS NULL OR ErrorFlag != 1)
	AND 	StudentStatusIndicator = 'F'
	AND 	DATEDIFF(yyyy, 
					CAST(SUBSTRING(DateOfBirth, 5, 2) + 
							'/' + 
							SUBSTRING(DateOfBirth, 7, 2) + 
							'/' + 
							SUBSTRING(DateOfBirth, 1, 4) as datetime), 
					GetDate()) <= 20
	
OPEN StudentCursor

FETCH NEXT FROM StudentCursor INTO @intRecordID, @dteTempDate

WHILE @@FETCH_STATUS = 0
	BEGIN
		--Get the PersonsDOB
		exec sp_br_CalculateAge  @dteTempDate, @dteCurrentDate, @intAge OUTPUT
		
		IF @intAge < 19
			BEGIN
				UPDATE 	DataOutNorthsideC02CignaDependent
				SET 	StudentStatusIndicator = '1'
				WHERE 	RecordID = @intRecordID
			END

		FETCH NEXT FROM StudentCursor INTO @intRecordID, @dteTempDate
	END

CLOSE StudentCursor
DEALLOCATE StudentCursor

--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'DateOfBirth', 					112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'MedicalCoverageEffectiveDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'MedicalCoverageCancelDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'MedicalCOBRAEffectiveDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'MedicalCOBRAPaidThruDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'DentalCoverageEffectiveDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'DentalCoverageCancelDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'DentalCOBRAEffectiveDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'DentalCOBRAPaidThruDate', 		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'PCPHMONetworkEffectiveDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'DeceasedDate', 				112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'RetireeDate', 					112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'SalaryEffectiveDate', 			112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'CoverageEffectiveDate', 		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'CoverageCancelDate', 			112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'COBRAEffectiveDate', 			112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'COBRAPaidThruDate', 			112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'HireDate', 					112

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'DateOfBirth', 					112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'MedicalCoverageEffectiveDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'MedicalCoverageCancelDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'DentalCoverageEffectiveDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'DentalCoverageCancelDate', 	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'DeceasedDate', 				112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'RetireeDate', 					112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'StudentVerificationDate', 		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'CoverageEffectiveDate', 		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'CoverageCancelDate', 			112

-- SSN fields
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'EmployeeKeyValue'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'SSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'OriginalEmployeeKeyValue'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant', 'PriorEmployeeKeyValue'

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'EmployeeKeyValue'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'SSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent', 	'PriorEmployeeKeyValue'


-- Phone fields
UPDATE 	DataOutNorthsideC02CignaParticipant
SET 	HomeTelephoneNumber = 
			SUBSTRING(HomeTelephoneNumber, 1, 3) + 
			SUBSTRING(HomeTelephoneNumber, 5, 3) + 
			SUBSTRING(HomeTelephoneNumber, 9, 4)
WHERE 	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		HomeTelephoneNumber IS NOT NULL 


UPDATE 	DataOutNorthsideC02CignaParticipant
SET 	BusinessTelephoneNumber = 
			SUBSTRING(BusinessTelephoneNumber, 1, 3) + 
			SUBSTRING(BusinessTelephoneNumber, 5, 3) + 
			SUBSTRING(BusinessTelephoneNumber, 9, 4)
WHERE 	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		BusinessTelephoneNumber IS NOT NULL 


-- SSN changed. Store previous SSN to PriorEmployeeKey field.
UPDATE	DO
SET		PriorEmployeeKeyType = 'S',
		PriorEmployeeKeyValue = ADO.EmployeeKeyValue
FROM	DataOutNorthsideC02CignaParticipant AS DO
		INNER JOIN ArchiveDataOutNorthsideC02CignaParticipant ADO
			ON ADO.PersonsMapperID = DO.PersonsMapperID
WHERE	DO.EmployeeKeyValue != ADO.EmployeeKeyValue


/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaParticipant'
exec sp_Conversion 	@intEmployersID, @intJobsID, 'DataOutNorthsideC02CignaDependent'


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-- Flag people that were termd more than 4 months ago
UPDATE 	DO
SET 	ErrorFlag = -1
FROM	DataOutNorthsideC02CignaParticipant DO
		INNER JOIN ArchiveDataOutNorthsideC02CignaParticipant ADO 
			ON DO.EmployeeKeyValue = ADO.EmployeeKeyValue
			AND DO.DentalCoverageCancelDate = ADO.DentalCoverageCancelDate
			AND DO.mapEmployersID = ADO.mapEmployersID
			AND DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND		DATEDIFF(m, 
				CAST(	SUBSTRING(DO.DentalCoverageCancelDate, 5, 2) + 
						'/' + 
						SUBSTRING(DO.DentalCoverageCancelDate, 7, 2) + 
						'/' + 
						SUBSTRING(DO.DentalCoverageCancelDate, 1, 4) as datetime), 
				GetDate()) >= 4
AND		DO.DentalCoverageCancelDate IS NOT NULL

UPDATE 	DO
SET 	ErrorFlag = -1
FROM	DataOutNorthsideC02CignaDependent DO
		INNER JOIN ArchiveDataOutNorthsideC02CignaDependent ADO 
			ON DO.EmployeeKeyValue = ADO.EmployeeKeyValue
			AND DO.DentalCoverageCancelDate = ADO.DentalCoverageCancelDate
			AND DO.mapEmployersID = ADO.mapEmployersID
			AND DO.mapJobsID = ADO.mapJobsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND		DATEDIFF(m, 
				CAST(	SUBSTRING(DO.DentalCoverageCancelDate, 5, 2) + 
						'/' + 
						SUBSTRING(DO.DentalCoverageCancelDate, 7, 2) + 
						'/' + 
						SUBSTRING(DO.DentalCoverageCancelDate, 1, 4) as datetime), 
				GetDate()) >= 4
AND		DO.DentalCoverageCancelDate IS NOT NULL


/**********************************************************************************************	
--		Err the records that have the coverage end date before or equal the coverage begin date
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutNorthsideC02CignaParticipant DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		(
		DATEDIFF(d, 
				CAST(
						(
						SUBSTRING(DO.DentalCoverageEffectiveDate, 5, 2) + 
						'/' +
						SUBSTRING(DO.DentalCoverageEffectiveDate, 7, 2) + 
						'/' +
						SUBSTRING(DO.DentalCoverageEffectiveDate, 1, 4) 
						)
					AS datetime), 
				CAST(
						(
						SUBSTRING(DO.DentalCoverageCancelDate, 5, 2) + 
						'/' +
						SUBSTRING(DO.DentalCoverageCancelDate, 7, 2) + 
						'/' +
						SUBSTRING(DO.DentalCoverageCancelDate, 1, 4) 
						)
					AS datetime)
				) <= 0	--CCR - Changed > to <
		AND	DO.[DentalCoverageEffectiveDate] IS NOT NULL
		AND	DO.[DentalCoverageCancelDate] IS NOT NULL
		)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
--		Err the records that have the coverage end date before or equal the coverage begin date
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutNorthsideC02CignaDependent DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		(
		DATEDIFF(d, 
				CAST(
						(
						SUBSTRING(DO.DentalCoverageEffectiveDate, 5, 2) + 
						'/' +
						SUBSTRING(DO.DentalCoverageEffectiveDate, 7, 2) + 
						'/' +
						SUBSTRING(DO.DentalCoverageEffectiveDate, 1, 4) 
						)
					AS datetime), 
				CAST(
						(
						SUBSTRING(DO.DentalCoverageCancelDate, 5, 2) + 
						'/' +
						SUBSTRING(DO.DentalCoverageCancelDate, 7, 2) + 
						'/' +
						SUBSTRING(DO.DentalCoverageCancelDate, 1, 4) 
						)
					AS datetime)
				) <= 0 	--CCR - Changed > to <
		AND	DO.[DentalCoverageEffectiveDate] IS NOT NULL
		AND	DO.[DentalCoverageCancelDate] IS NOT NULL
		)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
	END
	

/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- HTB 20030130 CODECHANGE
-- Why was it here?????
/*
IF @intTestMode = 0
	BEGIN
		INSERT 	INTO ArchiveDataOutNorthsideC02CignaParticipant
		SELECT	DO.*
		FROM 	DataOutNorthsideC02CignaParticipant DO
				LEFT JOIN ArchiveDataOutNorthsideC02CignaParticipant ADO 
					ON DO.EmployeeKeyValue = ADO.EmployeeKeyValue
					AND DO.DentalCoverageCancelDate = ADO.DentalCoverageCancelDate
					AND DO.mapEmployersID = ADO.mapEmployersID
					AND DO.mapJobsID = ADO.mapJobsID
		WHERE	DO.mapEmployersID = @intEmployersID
		AND		DO.mapJobsID = @intJobsID
		AND		ADO.mapEmployersID IS NULL
		AND		DO.DentalCoverageCancelDate IS NOT NULL
		AND		DO.ErrorFlag IS NULL

		INSERT 	INTO ArchiveDataOutNorthsideC02CignaDependent
		SELECT	DO.*
		FROM 	DataOutNorthsideC02CignaDependent DO
				LEFT JOIN ArchiveDataOutNorthsideC02CignaDependent ADO 
					ON DO.EmployeeKeyValue = ADO.EmployeeKeyValue
					AND DO.DentalCoverageCancelDate = ADO.DentalCoverageCancelDate
					AND DO.mapEmployersID = ADO.mapEmployersID
					AND DO.mapJobsID = ADO.mapJobsID
		WHERE	DO.mapEmployersID = @intEmployersID
		AND		DO.mapJobsID = @intJobsID
		AND		ADO.mapEmployersID IS NULL
		AND		DO.DentalCoverageCancelDate IS NOT NULL
		AND		DO.ErrorFlag IS NULL
	END
*/


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Northside_C02_Cigna	@intEmployersID, 
												@intJobsID, 
												@intTestMode, 
												@intLogLoadID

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
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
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
			WHEN 12 THEN 'Error Err the records that have the coverage end date before or equal the coverage begin date subscriber'
			WHEN 13 THEN 'Error Err the records that have the coverage end date before or equal the coverage begin date dependent'
			ELSE 'Unknown error occured!!!!!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
