CREATE PROCEDURE stage.sp_Interface_BAFF_Census_Load_SOM	
	(
		@intEmployersID 	as int,
		@intJobsID 			as int
	)

AS

/******************************************************************
Purpose :   This store procedure is use to load a standard BAFF Census inbound data.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		01/09/2006

History:	Thuy Bui		01/09/2006		Created from a copy of sp_Interface_BAFF_Census_Load
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int
DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)

DECLARE	@dteMaxDate				smalldatetime

DECLARE	@varAllowTerms			varchar(255)

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = 	86		
	SET @intJobsID = 		831	
*/

SET NOCOUNT ON

SELECT @varSPName = OBJECT_NAME(@@PROCID)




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
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, NULL, NULL, NULL, NULL


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
	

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
EXEC sp_get_BAFF_Standard_Tables		@intEmployersID, 
										@intJobsID,
										@intLogLoadID,
										@varLSPrefix,
										@intNextYearMode,
										@intCampusEmployersID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Transfer data from DataInStateofMichiganEM to BAFFInEmployees
*************************************************************************/
EXEC sp_DATAIN_SOM_Census_Load			@intEmployersID, 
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
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 			'EmployersLocationName'
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment', 	'EmployersLocationName'


EXEC sp_conversion_BAFF						@intEmployersID, @intJobsID, @intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
EDIT CHECKS
*************************************************************************/
--2/25/2003 -CCR - Paramatarized the Exclusion of Terms
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'AllowTermsToBeLoaded',  	@varAllowTerms OUTPUT
IF (@varAllowTerms IS NULL OR @varAllowTerms = '0')
	BEGIN
		EXEC	sp_ec_TermStatusOnCensus	@intEmployersID, @intJobsID
		

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 12
				GOTO 	ERRORHANDLER
			END
	END


EXEC sp_EditCheck_BAFF						@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID


-- Clean out the table first
-- TRUNCATE TABLE DataOrphanRecord
DELETE
FROM	DataOrphanRecord
WHERE	[mapJobsID] = @intJobsID


EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'ProductsID', 'OptionsID', 'SSN', 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInDependents', 'SSN', 'EmployeeSSN'
EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInEmployeeCoverage', 'SSN'

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID

-- Update CoverageLevelsID field with '0' if it is null
-- EXEC sp_br_SetFieldValueToDefaultValue 		@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'CoverageLevelsID', '0'

-- Update CoverageLevelsID field with '0' if it is null
-- EXEC sp_br_SetFieldValueToDefaultValue 		@intEmployersID, @intJobsID, 'BAFFInPendingEmployeeCoverage', 'CoverageLevelsID', '0'


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID
exec sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID
exec sp_populate_Dependents 				@intEmployersID, @intJobsID
exec sp_populate_DependentCoverage 			@intEmployersID, @intJobsID
exec sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID
exec sp_populate_PremiumPayment				@intEmployersID, @intJobsID
exec sp_populate_EOI						@intEmployersID, @intJobsID


EXEC sp_update_MapperData					@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 11
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
UPDATE ERROR TABLE NAME
*************************************************************************/
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
	

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 	THEN 'Error getting mapJob Pref Information'
			WHEN 3 	THEN 'Error getting the Log Log ID'
			WHEN 4 	THEN 'Error Deleting the Error Table'
			WHEN 5 	THEN 'Error getting the Linked Server Information'
			WHEN 6 	THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 	THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 	THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 	THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
			WHEN 12 THEN 'Error Executing sp_ec_TermStatusOnCensus'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
