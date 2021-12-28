CREATE PROCEDURE stage.sp_Interface_Marakon_C04_FlexAmerica_COBRA_NEW_HIRES
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Cobra New Hires pull for FlexAmerica from Marakon

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Richard W Collins	12/29/2004

History:	Richard W Collins	12/29/2004	Created

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID		int

SET 		@intEmployersID		= 66
SET		@intJobsID 		= 623

exec 		dbo.sp_Interface_Marakon_C04_FlexAmerica_COBRA_NEW_HIRES 	@intEmployersID, @intJobsID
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

/*
	DECLARE 	@intEmployersID 	int
	DECLARE		@intJobsID		int
	SET 		@intEmployersID 	= 66
	SET 		@intJobsID		= 623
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
/*
exec sp_DATAOUT_$							@intEmployersID, 
											@intJobsID,
											@intLogLoadID
*/
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END



-- Add Spouse if covered
UPDATE	DataOutMarakonC04FlexAmericaCOBRANewHires
SET	FamilyMemberRelationship = 'Spouse',
	FamilyMemberSSN = D.[SSN],
	FamilyMemberLastName = D.[LastName],
	FamilyMemberFirstName = D.[FirstName],
	FamilyMemberMiddleName = D.[MiddleName],
	FamilyMemberGender = D.[eeGenderID],
	FamilyMemberDateOfBirth = D.[DateOfBirth],
	SpouseAddress1 = D.[Address],
	SpouseAddress2 = D.[Address2],
	SpouseCity = D.[City],
	SpouseState = D.[State],
	SpouseZip = D.[Zip]

FROM	DataOutMarakonC04FlexAmericaCOBRANewHires AS DO
	INNER JOIN Persons50 AS P
		On  P.[mapJobsID] 		= DO.[mapJobsID]
		AND P.[SSN]			= DO.[EmployeeSSN]	
	INNER JOIN camEmployersLocation AS EL
		ON  EL.[EmployersID] 		= P.[EmployersID]
		AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]
/*
	INNER JOIN PersonCoverage50 AS PC
		ON  PC.[EmployersID] 		= P.[EmployersID]
		AND PC.[PersonsID] 		= P.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON  PROD.[EmployersID] 		= PC.[EmployersID]
		AND PROD.[ProductsID] 		= PC.[ProductsID]
	INNER JOIN camOptions AS OPT
		ON  OPT.[EmployersID] 		= PC.[EmployersID]
		AND OPT.[ProductsID] 		= PC.[ProductsID]
		AND OPT.[OptionsID]		= PC.[OptionsID]
	INNER JOIN cameeCoverageLevels AS CL
		ON 	CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
*/
	INNER JOIN Dependents50 AS D
		ON  D.[EmployersID]		= P.[EmployersID]
		AND D.[PersonsID] 		= P.[PersonsID]
/*
	INNER JOIN DependentCoverage50 AS DC
		ON 	DC.[EmployersID] 	= D.[EmployersID]
		AND	DC.[DependentsID] 	= D.[DependentsID]
		AND	DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
*/
WHERE	P.[mapJobsID] = @intJobsID 
AND 	EL.[LocationFlag] = 0
--AND	PROD.[EmployerKey] = '1'
--AND	OPT.[OptOutFlag] = 0
AND	D.[eeDependentRelationID] In (2,8)

-- NULL out Spouse Address if the same as Employee
UPDATE	DataOutMarakonC04FlexAmericaCOBRANewHires
SET	SpouseAddress1 = NULL,
	SpouseAddress2 = NULL,
	SpouseCity = NULL,
	SpouseState = NULL,
	SpouseZip = NULL
FROM	DataOutMarakonC04FlexAmericaCOBRANewHires
WHERE	SpouseAddress1 = Address1
AND	SpouseAddress2 = Address2
AND	SpouseCity = City
AND	SpouseState = State
AND	SpouseZip = Zip
AND	mapJobsID = @intJobsID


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
/*
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'SSN'
EXEC sp_br_Chop_Field		 @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'MiddleInitial', 1

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'OriginalHireDate',	101
*/

EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutMarakonC04FlexAmericaCOBRANewHires', 'EmployeeSSN'
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutMarakonC04FlexAmericaCOBRANewHires', 'FamilyMemberSSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC04FlexAmericaCOBRANewHires', 'DateOfBirth', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMarakonC04FlexAmericaCOBRANewHires', 'FamilyMemberDateofBirth', 101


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
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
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

		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutxxx', 'xxxxDate',	101

*/
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
/*		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
*/


	END

	
/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
				@intJobsID,
				@intTestMode,
				@intLogHistory	= 1,
				@intLogErrorsToArchive = 0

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
exec sp_br_ZeroPad	@intEmployersID, @intJobsID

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
