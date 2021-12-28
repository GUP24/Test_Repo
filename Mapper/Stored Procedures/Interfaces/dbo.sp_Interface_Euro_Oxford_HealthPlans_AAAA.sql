CREATE PROCEDURE stage.sp_Interface_Euro_Oxford_HealthPlans_AAAA
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the interface for Euro Oxford HealthPlans AAAA

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				11/17/2003

History:	Thuy Bui				11/17/2003	Created
			Thuy Bui				04/05/2005	Add locationchangedate field to the end of the record.
			Richard W Collins		01/05/2005	Added ElectedLTD field to the end of the record. (TD #890, BAEDI and ITG #33476)
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 45
SET		@intJobsID 		= 443

exec 	dbo.sp_Interface_Euro_Oxford_HealthPlans_AAAA 	@intEmployersID, @intJobsID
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

DECLARE	@varTableName			varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 45
	SET 	@intJobsID 			= 443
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
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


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
									@intCampusEmployersID,
									0	--Include Pending Records from the App Table


--Move the Data from Campus to ...50 Tables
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
/*
exec sp_DATAOUT_$							@intEmployersID, 
											@intJobsID,
											@intLogLoadID
*/
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping					@intEmployersID, 
											@intJobsID, 
											@intLogLoadID, 
											1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
-- SalaryEffectiveDate
UPDATE	DO
SET		[SalaryEffectiveDate] = DO.[SalaryDataChangeDate]
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		LEFT JOIN ArchiveDataOutEuroOxfordHealthPlansAAAA AS ADO
			ON 	ADO.[mapJobsID]  				= DO.[mapJobsID] 
			AND	ADO.[MapperID] 					= DO.[MapperID]
			AND	ISNULL(ADO.[AnnualSalary], 0) 	!= ISNULL(DO.[AnnualSalary], 0)
WHERE	DO.[mapJobsID] = @intJobsID


-- AddressEffectiveDate
UPDATE	DO
SET		[AddressEffectiveDate] = DO.[AddressChangeDate]
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		LEFT JOIN ArchiveDataOutEuroOxfordHealthPlansAAAA AS ADO
			ON 	ADO.[mapJobsID]  	= DO.[mapJobsID] 
			AND	ADO.[MapperID] 		= DO.[MapperID]
			AND	(
					ISNULL(ADO.[Address1], '') 	!= ISNULL(DO.[Address1], '') OR
					ISNULL(ADO.[Address2], '') 	!= ISNULL(DO.[Address2], '') OR
					ISNULL(ADO.[City], '') 		!= ISNULL(DO.[City], '') OR
					ISNULL(ADO.[State], '') 	!= ISNULL(DO.[State], '') 
				)
WHERE	DO.[mapJobsID] = @intJobsID

-- ElectedLTD
UPDATE	DO
SET		[ElectedLTD] = 'Y'
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		INNER JOIN Persons50 AS P 
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND	P.[PersonsID] = DO.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON 	EL.[EmployersLocationID] = P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC
			ON 	PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '6'
AND		OPT.[EmployerKey] = '3'

SET	@varTableName = 'DataOutEuroOxfordHealthPlansAAAA'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth', 			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EligibilityDate', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'HireDate', 			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SalaryEffectiveDate', 	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'AddressEffectiveDate', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDate', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'LocationChangeDate', 	101


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 

	exec sp_TrackChanges_Euro_Oxford_HealthPlans_AAAA	@intEmployersID, 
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
SET 	[FileName] = CONVERT(varchar, GETDATE(), 112)
WHERE 	[mapJobsID] = @intJobsID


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
