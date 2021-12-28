CREATE  PROCEDURE stage.sp_Interface_FBO_Holman_C06_Ceridian_FSA_Weekly
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the interface for sp_Interface_FBO_Holman_C06_Ceridian_FSA_Weekly

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				03/30/2004

History:	Thuy Bui				03/30/2004	Created
			Thuy Bui				05/06/2004	Modified
												Trailer record: Added DataAsOfDate grouping
			Thuy Bui				07/09/2004	Modified
												Added FAST_FORWARD to cursor creation
			Richard W Collins		12/06/2004	Modified	
												Added Job Registry Key OE_Flag_DateAsOfDate to seperate OE from CY logic
			Richard W Collins		12/28/2005	Modified	
												TD # 842 - Fixed bug regarding the Termination Add back code.  OE_Flag_DateAsOfDate = NULL
												Fails since the code used to handle this registry key was added to the track changes and cannot be
												executed twice.  Removed code from Interface stored procedure.
												

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 50
SET		@intJobsID 		= 494

exec 	dbo.sp_Interface_FBO_Holman_C06_Ceridian_FSA_Weekly @intEmployersID, 
															@intJobsID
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


DECLARE @intHCRA				int
DECLARE @intDCRA				int

DECLARE @decHCRASum				decimal(18, 2)
DECLARE @decDCRASum				decimal(18, 2)

DECLARE	@varActivePlanYear19	varchar(255)
DECLARE	@varActivePlanYear20	varchar(255)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 50
	SET 	@intJobsID 			= 494
*/

SET NOCOUNT ON

SET @varTableName = 'DataOutFBOHolmanC06CeridianFSAWeeklyPart'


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
		Remove record that is not part of weekly paycycle "72"
*************************************************************************/
DELETE
FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE	[mapJobsID] = @intJobsID
AND		[EmployeePayCycle] != '72'


/*************************************************************************
		Remove '0' from Zip extension
*************************************************************************/
UPDATE	DO
SET		[Zip] = LEFT([Zip], 5)
FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([Zip]))) = 10
AND		RIGHT((LTRIM(RTRIM([Zip]))), 4) = '0000'


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables				@intEmployersID, 
											@intJobsID


/*************************************************************************
		DataAsOfDate
*************************************************************************/

/*

	Richard W Collins	12/06/2004
	Added Job Registry Key to logic to seperate OE file logic from
	CY file logic
	
 	If the job contains the job registry key OE_Flag_DateAsOfDate
	use the value passed in to override the CY logic for this value

*/
/*
	DONE in TRACK CHANGES - TD#842 / 843
	
DECLARE @dteForSP	smalldatetime
DECLARE @varOEFlag varchar(60)
EXEC	sp_mapGetDBRegValue @intEmployersID, 
				@intJobsID, 
				'OE_Flag_DateAsOfDate',  	
				@varOEFlag OUTPUT

SET @varOEFlag = IsNull(@varOEFlag, '') 

IF @varOEFlag = ''
	BEGIN
	-- No OE Flag set, use CY logic
		SELECT 	TOP 1 @dteForSP = PayrollSnapDate 
		FROM 	camPayCalendar CAL
				INNER JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID
		WHERE 	CYC.EmployerKey = '72'
		AND		CAL.PayrollFeedDate <= GetDate()
		ORDER BY 
				PayrollFeedDate DESC
				
		
		UPDATE	DO
		SET		[DataAsOfDate] = DATEADD(d, CAST([DataAsOfDate] AS int) * -1, @dteForSP)
		FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
		WHERE	[mapJobsID] = @intJobsID

	END
ELSE
	BEGIN
	-- 	OE Flag set, use value as the DateAsOfDate
		UPDATE	DO
		SET	[DataAsOfDate] = @varOEFlag
		FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
		WHERE	[mapJobsID] = @intJobsID
	END

*/


/*************************************************************************
		Round AnnualEmployeePreTaxGoalAmount up to the next whole dollar amount
		SELECT round(@AnnualSalary + ((@RoundScale / 100) * 49), -log10(@RoundScale))
*************************************************************************/
DECLARE	@RoundScale decimal(18, 2)

SET		@RoundScale = 1.00

UPDATE	DO
-- SET		[AnnualEmployeePreTaxGoalAmount] = ROUND(CAST([AnnualEmployeePreTaxGoalAmount] AS decimal(18, 2)), -log10(1000.0))
SET		[AnnualEmployeePreTaxGoalAmount] = CAST(ROUND(CAST([AnnualEmployeePreTaxGoalAmount] AS decimal(18, 2)) + ((@RoundScale / 100) * 49), -log10(@RoundScale)) AS decimal(18, 2))
FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		CurrentBenefitEffectiveDate
*************************************************************************/
UPDATE	DO
SET		[CurrentBenefitEffectiveDate] = [dbo].[mapMaxDate](
															CAST([CurrentBenefitEffectiveDate] AS datetime),
															CAST([InitialBenefitEffectiveDate] AS datetime)
															)
FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET	@varTableName = 'DataOutFBOHolmanC06CeridianFSAWeeklyPart'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DataAsOfDate', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'ActivePlanYear', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EmployeeTerminationDate', 		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'InitialBenefitEffectiveDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CurrentBenefitEffectiveDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'BenefitTerminationDate', 		112


EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'SocialSecurityNumber', 			'-', ''
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'Zip', 								'-', ''


/*************************************************************************
		ActivePlanYear
*************************************************************************/
UPDATE	DO
SET		[ActivePlanYear] = SUBSTRING([ActivePlanYear], 3, 2)
FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
WHERE	[mapJobsID] = @intJobsID


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_FBO_Holman_C06_Ceridian_FSA_Weekly	@intEmployersID, 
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
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE 
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyHeader 
WHERE 	[mapJobsID] = @intJobsID
	

--Insert the New Header
INSERT 	INTO DataOutFBOHolmanC06CeridianFSAWeeklyHeader 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[FileCreationDate],
		[TypeOfService],
		[GroupNumber],
		[EmployerName]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'HDR',
		CONVERT(varchar, GETDATE(), 112) + CONVERT(varchar, GETDATE(), 108),
		'FSA',
		'061495',
		'HOLMAN ENTERPRISES'
		)


EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, 'DataOutFBOHolmanC06CeridianFSAWeeklyHeader', 'FileCreationDate',	':', ''


/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyTrailer 
WHERE 	[mapJobsID] = @intJobsID


--Get Counts of the Records
/*
SELECT 	@intHCRA = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[ProductBAFFCode] = '19'

	
SELECT 	@intDCRA = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[ProductBAFFCode] = '20'
*/

--Get Sum of AnnualEmployeePreTaxGoalAmount
/*
SELECT 	@decHCRASum = SUM(CAST([AnnualEmployeePreTaxGoalAmount] AS decimal(18, 2)))
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[ProductBAFFCode] = '19'

	
SELECT 	@decDCRASum = SUM(CAST([AnnualEmployeePreTaxGoalAmount] AS decimal(18, 2)))
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[ProductBAFFCode] = '20'
*/

--Get ActivePlanYear
SELECT	@varActivePlanYear19 = SUBSTRING(CONVERT(varchar, [ProductPlanStartDate], 112), 3, 2)
FROM	camProducts
WHERE	[EmployerKey] = '19'


SELECT	@varActivePlanYear20 = SUBSTRING(CONVERT(varchar, [ProductPlanStartDate], 112), 3, 2)
FROM	camProducts
WHERE	[EmployerKey] = '20'


DECLARE Csr CURSOR FAST_FORWARD FOR
SELECT 	
		ProductBaffCode,
		DivisionCode, 
		DataAsOfDate,
		ISNULL(Count(*), 0) AS 'RecordCount',
		SUM(CAST([AnnualEmployeePreTaxGoalAmount] AS decimal(18, 2))) AS 'AnnualEmployeePreTaxGoalAmount'
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
GROUP BY
		ProductBaffCode,
		DivisionCode,
		DataAsOfDate

DECLARE
    @vcProductBaffCode				varchar(30),
    @vcDivisionCode					varchar(3),
	@vcDataAsOfDate					varchar(25),
    @iRecordCount					int,
    @AnnualEmployeePreTaxGoalAmount	decimal(18, 2),
    @PlanElectionCode				char(4)

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @vcProductBaffCode, @vcDivisionCode, @vcDataAsOfDate, @iRecordCount, @AnnualEmployeePreTaxGoalAmount

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
    	IF @vcProductBaffCode = '19'
    		SET @PlanElectionCode = 'HCRA'
    	ELSE
    		SET @PlanElectionCode = 'DCRA'

		--Insert the new Trailer
		INSERT INTO DataOutFBOHolmanC06CeridianFSAWeeklyTrailer 
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[FileTypeIdentifier],
				[DataType],
				[DataAsOfDate],
				[GroupNumber],
				[DivisionCode],
				[ActivePlanYear],
				[PlanElectionCode],
				[ItemCount],
				[AnnualEmployeePreTaxGoalAmount]
				)
		VALUES
				(
				@intEmployersID,
				@intJobsID,
				@intLogLoadID,
				'EDT',
				'TT',
				@vcDataAsOfDate,
				'061495',
				@vcDivisionCode,
				@varActivePlanYear19,
				@PlanElectionCode,
				CAST(@iRecordCount AS varchar),
				LEFT(CAST(@AnnualEmployeePreTaxGoalAmount AS varchar), 12)
				)
    END

	FETCH NEXT FROM Csr INTO @vcProductBaffCode, @vcDivisionCode, @vcDataAsOfDate, @iRecordCount, @AnnualEmployeePreTaxGoalAmount
    
END

CLOSE Csr
DEALLOCATE Csr


--Insert the new Trailer
/*
INSERT INTO DataOutFBOHolmanC06CeridianFSAWeeklyTrailer 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[FileTypeIdentifier],
		[DataType],
		[DataAsOfDate],
		[GroupNumber],
		[DivisionCode],
		[ActivePlanYear],
		[PlanElectionCode],
		[ItemCount],
		[AnnualEmployeePreTaxGoalAmount]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'EDT',
		'TT',
		@dteForSP,
		'061495',
		'001',
		@varActivePlanYear19,
		'HCRA',
		CAST(@intHCRA AS varchar),
		LEFT(CAST(@decHCRASum AS varchar), 12)
		)


INSERT INTO DataOutFBOHolmanC06CeridianFSAWeeklyTrailer 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[FileTypeIdentifier],
		[DataType],
		[DataAsOfDate],
		[GroupNumber],
		[DivisionCode],
		[ActivePlanYear],
		[PlanElectionCode],
		[ItemCount],
		[AnnualEmployeePreTaxGoalAmount]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'EDT',
		'TT',
		@dteForSP,
		'061495',
		'001',
		@varActivePlanYear20,
		'DCRA',
		CAST(@intDCRA AS varchar),
		LEFT(CAST(@decDCRASum AS varchar), 12)
		)

*/

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFBOHolmanC06CeridianFSAWeeklyTrailer', 'DataAsOfDate', 112

EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, 'DataOutFBOHolmanC06CeridianFSAWeeklyPart', 	'AnnualEmployeePreTaxGoalAmount',	'.', ''
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, 'DataOutFBOHolmanC06CeridianFSAWeeklyTrailer', 'AnnualEmployeePreTaxGoalAmount',	'.', ''


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
EXEC sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


EXEC sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID, 'UPPER'


/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/

--UPDATE FILENAME
UPDATE 	mapFileCreator
-- SET 	[FileName] = CONVERT(varchar, GETDATE(), 108) + RIGHT(CONVERT(varchar, GETDATE(), 112), 4) + SUBSTRING(CONVERT(varchar, GETDATE(), 112), 3, 2)
SET 	[FileName] = RIGHT(CONVERT(varchar, GETDATE(), 112), 4) + SUBSTRING(CONVERT(varchar, GETDATE(), 112), 3, 2)
WHERE 	[mapJobsID] = @intJobsID

EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, 'mapFileCreator', 'FileName', ':', ''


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
