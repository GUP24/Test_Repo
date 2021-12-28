CREATE PROCEDURE stage.sp_Interface_Ptek_C02_Metlife
									(
									@intEmployersID as int,
									@intJobsID as int
									)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for MetLife

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Christopher Richards		10/29/2001

History:	
		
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

DECLARE	@dteProductPlanStartDate	datetime

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 1
	SET @intJobsID 				= 106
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
exec sp_DATAOUT_Ptek_C02_Metlife	@intEmployersID, @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber'
exec sp_Conversion 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber', 'EmployeeNumber'
exec sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber', 'MemberSocialSecurityNumber'
exec sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent', 'EmployeeNumber'
exec sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent', 'MemberSocialSecurityNumber'

/*
UPDATE DataOutPtekC02MetLifeSubscriber
SET ErrorFlag = -1
WHERE CAST(CoverageStopDate1 as datetime) < '1/1/2001'

UPDATE DataOutPtekC02MetLifeDependent
SET ErrorFlag = -1
WHERE CAST(CoverageStopDate1 as datetime) < '1/1/2001'
*/

--Term the People that have Coverages that have ended last year
SELECT	@dteProductPlanStartDate = ProductPlanStartDate
FROM	camProducts
WHERE	EmployerKey = '1'		--Medical

UPDATE 	DataOutPtekC02MetLifeSubscriber
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		(
			CoverageStopDate1 IS NOT NULL
		AND	CAST(CoverageStopDate1 as datetime) < @dteProductPlanStartDate
		)

UPDATE 	DataOutPtekC02MetLifeDependent
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		(
			CoverageStopDate1 IS NOT NULL
		AND	CAST(CoverageStopDate1 as datetime) < @dteProductPlanStartDate
		)


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber','EmployeeEmploymentDate',999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber','MemberDateOfBirth',999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber','CoverageStartDate1',999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber','CoverageStopDate1',999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent','MemberDateOfBirth',999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent','CoverageStartDate1',999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent','CoverageStopDate1',999


/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_ZeroPad	@intEmployersID, @intJobsID

UPDATE 	DataOutPtekC02MetLifeSubscriber
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		OptionsID = 21

UPDATE 	DataOutPtekC02MetLifeDependent
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		OptionsID = 21


--Update ErrorTableName
UPDATE mapErrorReport
SET [FileName] = 'MetLife' + CONVERT(varchar, GetDate(),112) + '_wrn.html'
WHERE mapJobsID = @intJobsID

/*************************************************************************
BUSINESS RULES - Send Term's only once
*************************************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Ptek_C02_MetLife	@intEmployersID, 
											@intJobsID, 
											@intTestMode, 
											@intLogLoadID

--Put this after the Track Changes to error people who didn't have metlife this year.
UPDATE 	DataOutPtekC02MetLifeSubscriber
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		ISDATE(CoverageStopDate1) = 0
AND		(
			CoverageStopDate1 IS NOT NULL
		AND	CAST((SUBSTRING(CoverageStopDate1,1,2) + '/' + SUBSTRING(CoverageStopDate1,3,2) + '/' + SUBSTRING(CoverageStopDate1,5,4)) as datetime) < @dteProductPlanStartDate
		)

UPDATE 	DataOutPtekC02MetLifeDependent
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		ISDATE(CoverageStopDate1) = 0
AND		(
			CoverageStopDate1 IS NOT NULL
		AND	CAST((SUBSTRING(CoverageStopDate1,1,2) + '/' + SUBSTRING(CoverageStopDate1,3,2) + '/' + SUBSTRING(CoverageStopDate1,5,4)) as datetime) < @dteProductPlanStartDate
		)

/*
--Update all the people with EndDate to 1
UPDATE	DataOutPtekC02MetLifeSubscriber
SET		ActionFlag = '1'
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		CoverageStopDate1 IS NOT NULL

--Error out all the people who have already been sent 2 times (ActionFlag = 2)
UPDATE	DO
SET		ErrorFlag = '-1'
FROM	DataOutPtekC02MetLifeSubscriber DO
		INNER JOIN ArchiveDataOutPtekC02MetLifeSubscriber ADO ON DO.MemberSocialSecurityNumber = ADO.MemberSocialSecurityNumber
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		ADO.mapEmployersID = @intEmployersID
AND		ADO.mapJobsID = @intJobsID
AND		DO.CoverageStopDate1 IS NOT NULL
AND		ADO.ActionFlag = '2'


IF @intTestMode = 0
	BEGIN
	
	--Set the ActionFlag = 2 for people that are already in the Archive Table (we already sent once)
	UPDATE	ADO
	SET		ActionFlag = '2'
	FROM	DataOutPtekC02MetLifeSubscriber DO
			INNER JOIN ArchiveDataOutPtekC02MetLifeSubscriber ADO ON DO.MemberSocialSecurityNumber = ADO.MemberSocialSecurityNumber
	WHERE	DO.mapEmployersID = @intEmployersID
	AND		DO.mapJobsID = @intJobsID
	AND		ADO.mapEmployersID = @intEmployersID
	AND		ADO.mapJobsID = @intJobsID
	AND		(DO.ErrorFlag IS NULL OR DO.ErrorFlag =0)
	AND		DO.CoverageStopDate1 IS NOT NULL
	
	
	--Insert the records into the Archive Table
	INSERT INTO ArchiveDataOutPtekC02MetLifeSubscriber
	SELECT	*
	FROM 	DataOutPtekC02MetLifeSubscriber
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		CoverageStopDate1 IS NOT NULL
	AND		(ErrorFlag IS NULL OR ErrorFlag =0)
	AND		MemberSocialSecurityNumber NOT IN 
			(
			SELECT 	MemberSocialSecurityNumber
			FROM	ArchiveDataOutPtekC02MetLifeSubscriber
			WHERE	mapEmployersID = @intEmployersID
			AND		mapJobsID = @intJobsID
			)

	END
*/
			/***********************
			--Dependent Information
			***********************/
--Update all the people with EndDate to 1
/*
UPDATE	DataOutPtekC02MetLifeDependent
SET		ActionFlag = '1'
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		CoverageStopDate1 IS NOT NULL

--Error out all the people who have already been sent 2 times (ActionFlag = 2)
UPDATE	DO
SET		ErrorFlag = '-1'
FROM	DataOutPtekC02MetLifeDependent DO
		INNER JOIN ArchiveDataOutPtekC02MetLifeDependent ADO 
					ON DO.mapJobsID = ADO.mapJobsID
					AND	ISNULL(DO.EmployeeNumber,'') = ISNULL(ADO.EmployeeNumber,'')
					AND	ISNULL(DO.MemberSocialSecurityNumber,'') = ISNULL(ADO.MemberSocialSecurityNumber,'')
					AND	ISNULL(DO.MemberDateOfBirth,'') = ISNULL(ADO.MemberDateOfBirth,'')
					AND	ISNULL(DO.MemberFirstName,'') = ISNULL(ADO.MemberFirstName,'')
					AND ISNULL(DO.MemberLastName,'') = ISNULL(ADO.MemberLastName,'')
WHERE	DO.mapJobsID = @intJobsID
AND		DO.CoverageStopDate1 IS NOT NULL
AND		ADO.ActionFlag = '2'


IF @intTestMode = 0
	BEGIN
	
	--Set the ActionFlag = 2 for people that are already in the Archive Table (we already sent once)
	UPDATE	ADO
	SET		ActionFlag = '2'
	FROM	DataOutPtekC02MetLifeDependent DO
			INNER JOIN ArchiveDataOutPtekC02MetLifeDependent ADO 
						ON DO.mapJobsID = ADO.mapJobsID
						AND	ISNULL(DO.EmployeeNumber,'') = ISNULL(ADO.EmployeeNumber,'')
						AND	ISNULL(DO.MemberSocialSecurityNumber,'') = ISNULL(ADO.MemberSocialSecurityNumber,'')
						AND	ISNULL(DO.MemberDateOfBirth,'') = ISNULL(ADO.MemberDateOfBirth,'')
						AND	ISNULL(DO.MemberFirstName,'') = ISNULL(ADO.MemberFirstName,'')
						AND ISNULL(DO.MemberLastName,'') = ISNULL(ADO.MemberLastName,'')
	WHERE	DO.mapJobsID = @intJobsID
	AND		(
				DO.ErrorFlag IS NULL 
			OR 	DO.ErrorFlag =0
			)
	AND		DO.CoverageStopDate1 IS NOT NULL
	
	
	--Insert the records into the Archive Table
	INSERT INTO ArchiveDataOutPtekC02MetLifeDependent 
	SELECT	*
	FROM 	DataOutPtekC02MetLifeDependent 
	WHERE	mapJobsID = @intJobsID
	AND		CoverageStopDate1 IS NOT NULL
	AND		(
				ErrorFlag IS NULL 
			OR 	ErrorFlag =0
			)
	AND		ISNULL(EmployeeNumber,'') + ISNULL(MemberSocialSecurityNumber,'') + ISNULL(MemberDateOfBirth,'') + ISNULL(MemberFirstName,'') + ISNULL(MemberLastName,'') NOT IN 
			(
			SELECT 	ISNULL(EmployeeNumber,'') + ISNULL(MemberSocialSecurityNumber,'') + ISNULL(MemberDateOfBirth,'') + ISNULL(MemberFirstName,'') + ISNULL(MemberLastName,'')
			FROM	ArchiveDataOutPtekC02MetLifeDependent
			WHERE	mapJobsID = @intJobsID
			)

	END
*/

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
