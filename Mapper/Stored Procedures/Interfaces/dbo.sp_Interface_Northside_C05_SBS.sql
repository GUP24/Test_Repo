CREATE PROCEDURE stage.sp_Interface_Northside_C05_SBS
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Northside_C04_ColeVision Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			10/25/2002

History:	Hung Bui			10/25/2002	Created
			Hung Bui			11/21/2002	Modified
											Removed $ prefix from fields 11 to 26
			Hung Bui			01/09/2003	Modified
											We are now sending change only file.
			Thuy Bui			12/04/2003	Modified
											Revision 2004.1
											Field #13 & 19

Notes:		

Sample:

exec 	sp_Interface_Northside_C05_SBS 24, 247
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

DECLARE @varJobType				varchar(20)
DECLARE @intCountParticipant	int
DECLARE @intCountDependent		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= 247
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


--Move the Data from Campus to ...40 Tables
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
exec sp_DATAOUT_Northside_C05_SBS		@intEmployersID, @intJobsID, @intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
-- HMO High
UPDATE	DO
SET		[HMOHigh] = [MedicalPayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
AND		Prod1OptionsID = '1'

-- PPO
UPDATE	DO
SET		[PPO] = [MedicalPayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
AND		Prod1OptionsID = '2'

-- HMO Low --> PPO Low
UPDATE	DO
SET		[HMOLow] = [MedicalPayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
-- AND		Prod1OptionsID = '3'
AND		Prod1OptionsID = '5'

-- Core Hospital Indemnity Plan
UPDATE	DO
SET		[CoreHospitalIndemnityPlan] = [MedicalPayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
AND		Prod1OptionsID = '4'

-- Cigna PPO
UPDATE	DO
SET		[CignaPPO] = [DentalPayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
AND		Prod2OptionsID = '1'

-- Cigna DMO
UPDATE	DO
SET		[CignaDMO] = [DentalPayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
AND		Prod2OptionsID = '2'

-- QCD Dental Scheduled
UPDATE	DO
SET		[QCDDentalScheduled] = [DentalPayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
AND		Prod2OptionsID = '3'

-- QCD Discount Dental
UPDATE	DO
SET		[QCDDiscountDental] = [DentalPayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
AND		Prod2OptionsID = '4'

-- Cole Vision
UPDATE	DO
SET		[ColeVision] = [VisionPayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
AND		Prod3OptionsID = '1'

-- Supplemental Life
UPDATE	DO
SET		[SupplementalLife] = [SupplementalLifePayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
-- AND		Prod1OptionsID IN ('1', '2', '3')
AND		Prod1OptionsID IN ('1', '2', '5')
AND		Prod14OptionsID != '8'
AND		CAST([SupplementalLifeVolume] AS float) < 45000

UPDATE	DO
SET		[SupplementalLife] = '10.13'
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
-- AND		Prod1OptionsID IN ('1', '2', '3')
AND		Prod1OptionsID IN ('1', '2', '5')
AND		Prod14OptionsID != '8'
AND		CAST([SupplementalLifeVolume] AS float) >= 45000

-- Health Care Spending Account
UPDATE	DO
SET		[HealthCareSpendingAccount] = [HealthCarePayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
AND		Prod19OptionsID = '1'

-- Dependent Care Spending Account
UPDATE	DO
SET		[DependentCareSpendingAccount] = [DependentCarePayPeriodCostPretax]
FROM	DataOutNorthsideC05SBS AS DO
WHERE	Prod56OptionsID = '1'
AND		Prod20OptionsID = '1'


--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC05SBS', 'DateOfBirth', 		999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC05SBS', 'CoverageBeginDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC05SBS', 'CoverageEndDate', 	999

-- SSN fields
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutNorthsideC05SBS', 'SSN'

-- CampusNo (OrgField1ID)
UPDATE	DO
SET		[CampusNo] = OFV.[EmployerKey]
FROM	DataOutNorthsideC05SBS AS DO
		INNER JOIN camOrgFieldsValues31 AS OFV
			ON OFV.[OrgFieldID] = CAST(DO.[CampusNo] AS int)
WHERE	mapJobsID = @intJobsID

-- NumberOfMonthsInContract (OrgField2ID)
UPDATE	DO
SET		[NumberOfMonthsInContract] = OFV.[EmployerKey]
FROM	DataOutNorthsideC05SBS AS DO
		INNER JOIN camOrgFieldsValues31 AS OFV
			ON OFV.[OrgFieldID] = CAST(DO.[NumberOfMonthsInContract] AS int)
WHERE	mapJobsID = @intJobsID


exec sp_Conversion			@intEmployersID, @intJobsID, 'DataOutNorthsideC05SBS'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'HMOHigh',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0

exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'PPO',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0

exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'HMOLow',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0

exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'CoreHospitalIndemnityPlan',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0

exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'CignaPPO',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0

exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'CignaDMO',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0

exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'QCDDentalScheduled',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0

exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'QCDDiscountDental',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0

exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'ColeVision',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0

exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'SupplementalLife',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0

exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'HealthCareSpendingAccount',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0

exec sp_br_Roundto2Decimal	@intEmployersId 	= @intEmployersID,
					     	@intJobsId 			= @intJobsID,
					     	@varTableName 		= 'DataOutNorthsideC05SBS',
					     	@varFieldName 		= 'DependentCareSpendingAccount',
					     	@intMaxLength 		= 20,
					     	@intDollarPrexix	= 0


IF @intTrackChanges = 1 
	exec sp_TrackChanges_Northside_C05_SBS	@intEmployersID, 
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


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID


/*************************************************************************
EDIT CHECKS
*************************************************************************/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'mapFileCreator', 'FileName', 999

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
