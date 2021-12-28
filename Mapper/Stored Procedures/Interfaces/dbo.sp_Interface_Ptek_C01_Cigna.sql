CREATE PROCEDURE stage.sp_Interface_Ptek_C01_Cigna(		@intEmployersID as int,
							@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for Ptek C01 Cigna

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		10/30/2001

History:	Thuy Bui					08/06/2003
										Removed unused code for 2459718
										12/17/2003
										Added code for DependentRelationship = 8 under the conversion section

			Richard W Collins			06/28/2004	Added code to send Student status
										30 days prior to 19th birthday

			Richard W Collins			07/28/2004	Fixed bug in student status code not sending	
										30 days prior to 19th DOB.
										Rolled back changes on 6/28/2004
			Thuy Bui					10/20/2004
										Do not send term for more than 14 days instead of 4 months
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

DECLARE @intErrorCode 		int 

DECLARE @dteForSP		smalldatetime

DECLARE @dteBeginDate		smalldatetime
DECLARE	@dteEndDate		smalldatetime
DECLARE @intCountParticipant	int
DECLARE @intCountDependent	int

DECLARE @varLSServerName	varchar(255)
DECLARE @varLSDatabaseName	varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int

DECLARE @varSQL			varchar(8000)
DECLARE @varFileName		varchar(255)

DECLARE @intPersonsID		int


DECLARE @intRecordID		int
DECLARE @dteTempDate		datetime
DECLARE @intAge			int
DECLARE @dteCurrentDate		smalldatetime


SET NOCOUNT ON

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID 	= 1
	SET @intJobsID 			= 107
*/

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
exec sp_DATAOUT_Ptek_C01_Cigna	@intEmployersID, 
								@intJobsID


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Change the Student Status
SET @dteCurrentDate = CONVERT(varchar, GetDate(), 101)

DECLARE StudentCursor CURSOR FOR
	SELECT 	RecordID, DependentDateOfBirth 
	FROM 	DataOutPtekC01CignaDependent
	WHERE 	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		(
				ErrorFlag IS NULL 
			OR 	ErrorFlag <> 1
			)
	AND 	eeDependentStatusID = 3 
	AND 	DATEDIFF(yyyy,CAST(DependentDateOfBirth as datetime), GetDate()) <= 20
	
OPEN StudentCursor
FETCH NEXT FROM StudentCursor INTO @intRecordID, @dteTempDate
WHILE @@FETCH_STATUS = 0
BEGIN
	--Get the PersonsDOB
	exec sp_br_CalculateAge  @dteTempDate, @dteCurrentDate, @intAge OUTPUT
	IF @intAge < 19
	BEGIN
		UPDATE 	DataOutPtekC01CignaDependent
		SET 	eeDependentStatusID = 1
		WHERE 	RecordID = @intRecordID
	END
	
	FETCH NEXT FROM StudentCursor INTO @intRecordID, @dteTempDate
END
CLOSE StudentCursor
DEALLOCATE StudentCursor


/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPtekC01CignaSubscriber'
exec sp_Conversion 	@intEmployersID, @intJobsID, 'DataOutPtekC01CignaDependent'


/*
UPDATE	DOD
SET		[DependentRelationship] = 'AD'
FROM	DataOutPtekC01CignaSubscriber AS DOS
		INNER JOIN DataOutPtekC01CignaDependent AS DOD
			ON 	DOD.[PersonsMapperID] 	= DOS.[PersonsMapperID]
			AND	DOD.[DependentSex] 		= DOS.[SubscriberSex]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[DependentRelationship] = '8'

UPDATE	DOD
SET		[DependentRelationship] = 'SP'
FROM	DataOutPtekC01CignaSubscriber AS DOS
		INNER JOIN DataOutPtekC01CignaDependent AS DOD
			ON 	DOD.[PersonsMapperID] 	= DOS.[PersonsMapperID]
			AND	DOD.[DependentSex] 		!= DOS.[SubscriberSex]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[DependentRelationship] = '8'
*/

/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPtekC01CignaSubscriber', 'SubscriberKeyValue'
exec sp_br_Chop_Field			@intEmployersID, @intJobsID, 'DataOutPtekC01CignaSubscriber', 'SubscriberAddressZipCode', 5

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPtekC01CignaDependent', 'SubscriberKeyValue'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutPtekC01CignaDependent', 'DependentSocialSecurityNumber'

EXEC sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC01CignaSubscriber', 'HomePhoneNumber', '-', ''
EXEC sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC01CignaSubscriber', 'WorkPhoneNumber', '-', ''

EXEC sp_br_Chop_Field 		@intEmployersID, @intJobsID, 'DataOutPtekC01CignaSubscriber', 'HomePhoneNumber', 10
EXEC sp_br_Chop_Field 		@intEmployersID, @intJobsID, 'DataOutPtekC01CignaSubscriber', 'WorkPhoneNumber', 10

UPDATE 	DataOutPtekC01CignaSubscriber
SET 	EmployeeSalary = CAST(CAST(EmployeeSalary as money) as int)
WHERE 	mapJobsID = @intJobsID



/*************************************************************************
	Update CIGNA's Account Structure
*************************************************************************/
/*
--TNB	CODECHANGE	20030806
--PPO / OOA with States
UPDATE 	DO 
SET 	MedicalAccountNumber 			= CPCC.Account,
		MedicalBenefitCode 				= CPCC.BDC,
		MedicalPolicyCode 				= CPCC.Policy,
		--MedicalDivisionCode 			= CPCC.Division,
		MedicalCoverageSiteIndicator 	= CPCC.HMO_Code		
FROM	DataOutPtekC01CignaSubscriber DO
		INNER JOIN carPtekCignaConversion CPCC ON DO.ProductsID = CPCC.ProductEmployerKey
											AND DO.OptionsID = CPCC.OptionEmployerKey
											AND DO.Filler44 = CPCC.Locations
											AND DO.SubscriberAddressStateCode = CPCC.State
WHERE 	mapJobsID = @intJobsID
AND		CPCC.State IS NOT NULL
AND 	DO.OptionsID IN (18,19)
*/

--PPO / OOA without States
UPDATE 	DO 
SET 	MedicalAccountNumber 			= CPCC.Account,
		MedicalBenefitCode 				= CPCC.BDC,
		MedicalPolicyCode 				= CPCC.Policy,
		--MedicalDivisionCode 			= CPCC.Division,
		MedicalCoverageSiteIndicator 	= CPCC.HMO_Code		
FROM	DataOutPtekC01CignaSubscriber DO
		INNER JOIN carPtekCignaConversion CPCC ON DO.ProductsID = CPCC.ProductEmployerKey
											AND DO.OptionsID = CPCC.OptionEmployerKey
											AND ISNULL(DO.Filler44, 0) = ISNULL(CPCC.Locations, 0)
WHERE 	mapJobsID = @intJobsID
AND		CPCC.State IS NULL
AND 	DO.OptionsID IN (18,19)
--TNB	CODECHANGE	20030806
-- AND		DO.SubscriberAddressStateCode NOT IN ('MA','WA','UT','TX')


--HMO Hmo_Codes
UPDATE 	DO 
SET 	MedicalCoverageSiteIndicator 	= CPCZH.HMO_Code		
FROM	DataOutPtekC01CignaSubscriber DO
		INNER JOIN carPtekCignaZipHMO CPCZH ON DO.SubscriberAddressZipCode = CPCZH.Zip
WHERE 	mapJobsID = @intJobsID
AND 	DO.OptionsID = 17

--Get the Other HMO Codes
UPDATE 	DO 
SET 	MedicalAccountNumber 			= CPCC.Account,
		MedicalBenefitCode 				= CPCC.BDC,
		MedicalPolicyCode 				= CPCC.Policy--,
FROM	DataOutPtekC01CignaSubscriber DO
		INNER JOIN carPtekCignaConversion CPCC ON DO.ProductsID = CPCC.ProductEmployerKey
											AND DO.OptionsID = CPCC.OptionEmployerKey
											AND	DO.MedicalCoverageSiteIndicator = CPCC.HMO_Code	
											AND	DO.MedicalDivisionCode = CPCC.Division
WHERE 	mapJobsID = @intJobsID
AND		DO.OptionsID = 17


--Make sure the Dep's have the same Codes
UPDATE	DOD
SET		MedicalAccountNumber = DOS.MedicalAccountNumber
FROM	DataOutPtekC01CignaSubscriber DOS
		INNER JOIN DataOutPtekC01CignaDependent DOD ON DOS.PersonsID = DOD.PersonsID
WHERE	DOS.mapJobsID = @intJobsID



--	Update Dependents that are Students younger than 19
--	Update the people that are 18 and under

UPDATE 	DataOutPtekC01CignaDependent
SET 	DependentRelationship = 'CH'
WHERE 	mapJobsID = @intJobsID
AND	Cast(DependentDateOfBirth as datetime) > DATEADD(yyyy,-18,GetDate())
AND	DependentRelationship = 'ST'



--  Richard W Collins  - 7/28/2004
--  Update Dependents that are Flagged as Children at 30 days prior
--  to their 19th birthday as Students

UPDATE 	DataOutPtekC01CignaDependent
SET 	DependentRelationship = 'ST'
WHERE 	mapJobsID = @intJobsID
AND	Dateadd(d,-30,cast(DependentDateOfBirth as datetime)) <= DATEADD(yyyy,-19,GetDate())
AND	Cast(DependentDateOfBirth as datetime) > DATEADD(yyyy,-19,GetDate())
AND	DependentRelationship = 'CH'



/*
--Error the ones that Opt Out
UPDATE 	DataOutPtekC01CignaSubscriber 
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		OptionsID NOT IN (17,18,19)

UPDATE 	DataOutPtekC01CignaDependent
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		OptionsID NOT IN (17,18,19)
*/
--Delete the ones that Opt Out
DELETE	
FROM	DataOutPtekC01CignaSubscriber 
WHERE 	mapJobsID = @intJobsID
AND		OptionsID NOT IN (17,18,19)

DELETE	
FROM	DataOutPtekC01CignaDependent
WHERE 	mapJobsID = @intJobsID
AND		OptionsID NOT IN (17,18,19)


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-- Flag Dependents that are not covered
UPDATE 	A
SET 	ErrorFlag = -1
FROM 	DataOutPtekC01CignaDependent A 
		INNER JOIN DataOutPtekC01CignaSubscriber B ON A.PersonsID = B.PersonsID
WHERE 	A.mapEmployersID = @intEmployersID
AND		A.mapJobsID = @intJobsID
AND		B.MedicalCoverageCode = '00'
AND 	A.DependentMedicalBenefitCancellationDate IS NULL


UPDATE	DOD
SET		[ErrorFlag] = 1
FROM	DataOutPtekC01CignaDependent AS DOD
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[DependentRelationship] = '28'


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
UPDATE	DataOutPtekC01CignaSubscriber
SET		Filler44 = NULL
WHERE	mapJobsID = @intJobsID

exec sp_br_ZeroPad	@intEmployersID, @intJobsID

--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC01CignaSubscriber', 'SubscriberDateOfBirth', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC01CignaSubscriber', 'MedicalBenefitEffectiveDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC01CignaSubscriber', 'MedicalBenefitCancellationDate', 999

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC01CignaDependent', 'DependentDateOfBirth', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC01CignaDependent', 'DependentMedicalBenefitEffectiveDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC01CignaDependent', 'DependentMedicalBenefitCancellationDate', 999


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-- Flag people that were termd more than 4 months ago
-- Flag people that were termd more than 14 days ago
UPDATE 	DO
SET 	ErrorFlag = -1
FROM	DataOutPtekC01CignaSubscriber DO
		INNER JOIN ArchiveDataOutPtekC01CignaSubscriber ADO ON 	DO.mapJobsID 	= 	ADO.mapJobsID
															AND DO.MapperID 	= 	ADO.MapperID
WHERE 	DO.mapJobsID = @intJobsID
AND		DATEDIFF(d, CAST(SUBSTRING(DO.MedicalBenefitCancellationDate, 1, 2) + 
							'/' + 
							SUBSTRING(DO.MedicalBenefitCancellationDate, 3, 2) + 
							'/' + 
							SUBSTRING(DO.MedicalBenefitCancellationDate, 5, 4) as datetime), 
							GetDate()) >= 14
AND		DO.MedicalBenefitCancellationDate IS NOT NULL

UPDATE 	DO
SET 	ErrorFlag = -1
FROM	DataOutPtekC01CignaDependent DO
		INNER JOIN ArchiveDataOutPtekC01CignaDependent ADO 	ON 	DO.mapJobsID 	= 	ADO.mapJobsID
															AND DO.MapperID 	= 	ADO.MapperID
WHERE 	DO.mapJobsID = @intJobsID
AND		DATEDIFF(d, CAST(SUBSTRING(DO.DependentMedicalBenefitCancellationDate, 1, 2) + 
					'/' + 
					SUBSTRING(DO.DependentMedicalBenefitCancellationDate, 3, 2) + 
					'/' + 
					SUBSTRING(DO.DependentMedicalBenefitCancellationDate, 5, 4) as datetime), 
					GetDate()) >= 14
AND		DO.DependentMedicalBenefitCancellationDate IS NOT NULL


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--UPDATE FILENAME

--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = 'Cigna' + CONVERT(varchar, GetDate(),112) + '_err.html'
WHERE 	mapJobsID = @intJobsID

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Ptek_C01_Cigna		@intEmployersID, 
											@intJobsID, 
											@intTestMode, 
											@intLogLoadID
	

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
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
