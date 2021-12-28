CREATE PROCEDURE stage.sp_Interface_Blue_Oval_Unicare
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a standard BAFF Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		7/19/2002

History:	Thuy Bui					05/04/2005	Moved "Error Out people who Term'd > 90 Days Ago" code to after
													track changes code

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue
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

DECLARE	@sSQL 					varchar(1000)
DECLARE	@varLargeOrSmall		varchar(100)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 1000
	SET 	@intJobsID 			= 142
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


/***************************************
DELETE the DataOut Table for the Job
***************************************/
DELETE 	
FROM	DataOutBlueOvalUnicareDetail
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
*************************************************************************
Build the Cursor to get all the items for all the BO Companies
*************************************************************************
*************************************************************************/
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'LargeOrSmall', @varLargeOrSmall OUTPUT

SET @sSQL = 
	'
	DECLARE Csr CURSOR FORWARD_ONLY STATIC READ_ONLY FOR
	
	SELECT	DISTINCT E.[EmployerKey]
	FROM	' + @varLSPrefix + 'Employers AS E
			INNER JOIN ' + @varLSPrefix + 'Products AS PROD ON 	E.[EmployersID] 	= 	PROD.[EmployersID]
			INNER JOIN ' + @varLSPrefix + 'Options AS OPT 	ON 	PROD.[ProductsID]	= 	OPT.[ProductsID]
	WHERE	[GroupEmployerID] = 5
	AND		OPT.[CarriersID] = 34
	AND		ISNUMERIC(E.[EmployerKey]) = 1
	AND		E.[EmployerKey] IS NOT NULL
	AND		PROD.[EmployerKey] IN (''1'',''2'')
	AND		OPT.[OptOutFlag] = 0
	AND		OPT.[PolicyNumber] IS NOT NULL
	AND		OPT.[GroupNumber] = ''' + @varLargeOrSmall + '''
	'

EXEC (@sSQL)


DECLARE	@varTmpEmployersID 		varchar(50)
DECLARE	@intCursorEmployersID	int

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @varTmpEmployersID

WHILE (@@FETCH_STATUS <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN
		SET	@intCursorEmployersID = CAST(@varTmpEmployersID as int)

		/*************************************************************************
		GET CAMPUS TABLES
		*************************************************************************/
		exec sp_get_BAFF_CampusConfigTables	@intCursorEmployersID, 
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
		exec sp_get_BAFF_Standard_Tables	@intCursorEmployersID, 
											@intJobsID,
											@intLogLoadID,
											@varLSPrefix,
											@intNextYearMode,
											@intCampusEmployersID


		--Move the Data from Campus to ...40 Tables
		exec sp_get_Mapper45_Tables			@intCursorEmployersID,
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
		exec sp_DATAOUT_Blue_Oval_Unicare	@intCursorEmployersID, 
											@intJobsID,
											@intEmployersID


		/*************************************************************************
		BUSINESS RULES
		*************************************************************************/
		exec sp_br_SSN_To_AllNumeric @intCursorEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','SubscriberID'
		exec sp_br_SSN_To_AllNumeric @intCursorEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','MemberSSN'

		exec sp_br_ReplaceField @intCursorEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','ZipCode', '-', NULL
		exec sp_br_ReplaceField @intCursorEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','ZipCode4', '-', NULL
		exec sp_br_ReplaceField @intCursorEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','PhoneNumber', '-', NULL
		exec sp_br_ReplaceField @intCursorEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail','PhoneNumberExtension', '-', NULL


		/*************************************************************************
		BUSINESS RULES
		*************************************************************************/
		--Update Dates to the Correct format
		exec sp_br_ChangeDateFormat 	@intCursorEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail', 	'BirthDate'	,112
		exec sp_br_ChangeDateFormat 	@intCursorEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail', 	'CoverageEffectiveDate'	,112
		exec sp_br_ChangeDateFormat 	@intCursorEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail', 	'CoverageTerminationDate'	,112
		exec sp_br_ChangeDateFormat 	@intCursorEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail', 	'RetireDate'	,112
		exec sp_br_ChangeDateFormat 	@intCursorEmployersID, @intJobsID, 'DataOutBlueOvalUnicareDetail', 	'ChangeEffectiveDate'	,112


		/*************************************************************************
		BUSINESS RULES
		*************************************************************************/
		--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
		exec sp_br_ZeroPad	@intCursorEmployersID, 
							@intJobsID
    END

    FETCH NEXT FROM Csr INTO @varTmpEmployersID
END

CLOSE Csr
DEALLOCATE Csr


/*************************************************************************
BUSINESS RULES 
	- Apply to the Whole Job / All Employers
*************************************************************************/
--Update the ZipCode + 4 field
UPDATE	DataOutBlueOvalUnicareDetail
SET		ZipCode4 = NULL
WHERE	mapJobsID = @intJobsID
AND		LEN(ZipCode4) = 5


UPDATE	DataOutBlueOvalUnicareDetail
SET		ZipCode4 = SUBSTRING(ZipCode4,6,4)
WHERE	mapJobsID = @intJobsID
AND		LEN(ZipCode4)>5


--Set the Coverage Term Code = NULL WHERE Not = 05
UPDATE	DataOutBlueOvalUnicareDetail
SET		CoverageTerminationCode = NULL
WHERE	mapJobsID = @intJobsID
AND		CoverageTerminationCode != '05'


--Update the PhoneNumberExtension
UPDATE	DataOutBlueOvalUnicareDetail
SET		PhoneNumberExtension = NULL
WHERE	mapJobsID = @intJobsID
AND		LEN(PhoneNumberExtension) = 10


UPDATE	DataOutBlueOvalUnicareDetail
SET		PhoneNumberExtension = SUBSTRING(PhoneNumberExtension,11,LEN(PhoneNumberExtension)-10)
WHERE	mapJobsID = @intJobsID
AND		LEN(PhoneNumberExtension) > 10


UPDATE	DataOutBlueOvalUnicareDetail
SET		PhoneNumber = NULL
WHERE	mapJobsID = @intJobsID
AND		PhoneNumber = '0000000000'


UPDATE	DataOutBlueOvalUnicareDetail
SET		CoverageTerminationCode = '05'
WHERE	mapJobsID = @intJobsID
AND		CoverageTerminationCode = '1'


UPDATE	DataOutBlueOvalUnicareDetail
SET		RelationshipCode = '2'
WHERE	RelationshipCode  IN ('8','28')


UPDATE	DataOutBlueOvalUnicareDetail
SET		RelationshipCode = '4'
WHERE	mapJobsID = @intJobsID
AND		RelationshipCode = '1'
AND 	eeDependentStatusID = 3 
AND 	DependentsID IS NOT NULL


UPDATE	DataOutBlueOvalUnicareDetail
SET		RelationshipCode = '3'
WHERE	mapJobsID = @intJobsID
AND		RelationshipCode = '1'
AND 	eeDependentStatusID NOT IN (2,3,4) 
AND 	DependentsID IS NOT NULL


UPDATE	DataOutBlueOvalUnicareDetail
SET		RelationshipCode = '3'
WHERE	mapJobsID = @intJobsID
AND		RelationshipCode = '27'


UPDATE	DataOutBlueOvalUnicareDetail
SET		RelationshipCode = '5'
WHERE	mapJobsID = @intJobsID
AND		RelationshipCode = '1'
AND 	eeDependentStatusID IN (2,4) 
AND 	DependentsID IS NOT NULL


UPDATE	DataOutBlueOvalUnicareDetail
SET		Sex = 
			CASE Sex 	
				WHEN '1' THEN 'M'
				WHEN '2' THEN 'F'
			END
WHERE	mapJobsID = @intJobsID


UPDATE	DataOutBlueOvalUnicareDetail
SET		State = 'FN'
WHERE	mapJobsID = @intJobsID
AND		State = 'FC'


IF @intTrackChanges = 1 
	exec sp_TrackChanges_BlueOval_Unicare	@intEmployersID, 
											@intJobsID, 
											@intTestMode, 
											@intLogLoadID,
											@varLSPrefix


/****************Error Out people who Term'd > 90 Days Ago*************************/
UPDATE	DataOutBlueOvalUnicareDetail
SET		[ErrorFlag] = 1
WHERE	[mapJobsID] = @intJobsID
AND		[CoverageTerminationDate] IS NOT NULL
AND		(
			ISDATE([CoverageTerminationDate]) = 1 AND	
			DATEDIFF(day, CAST([CoverageTerminationDate] as datetime), GETDATE()) > 90
		)


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
DELETE 	DataOutBlueOvalUnicareHeader
WHERE 	mapJobsID = @intJobsID


INSERT INTO [DataOutBlueOvalUnicareHeader] 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		--[PersonsID],
		--[Filler1],
		[RecordType],
		[HeaderEffectiveDate],
		[FileCreationDate],
		[FullFileIndicator],
		--[Filler6],
		[CaseNumber]
		--[Filler8],
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		--
		--
		'0',
		GetDate(),
		GetDate(),
		'F',
		--
		'0000130807'
		--
		)


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareHeader', 	'HeaderEffectiveDate'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBlueOvalUnicareHeader', 	'FileCreationDate'		,112


/*************************************************************************
Update ErrorTableName
*************************************************************************/
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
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
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
