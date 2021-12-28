   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_SOM_S20_InitialMailers_ESO]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_SOM_S20_InitialMailers_ESO]
GO



CREATE PROCEDURE [dbo].[sp_Interface_SOM_S20_InitialMailers_ESO]
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will pull an Initial Mailer file from Campus to ESO for State of Michigan

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		04/20/2006		Created per TD #1236 (BAEDI) and ITG #36088

History:	

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= x
SET		@intJobsID 		= x

exec 	sp_Interface_SOM_S20_InitialMailers_ESO 	@intEmployersID, 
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

DECLARE @dtePlanStartDate		datetime

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= x
	SET 	@intJobsID 			= x
*/


SET NOCOUNT ON

SET @dtePlanStartDate = cast('4-1-2006' as datetime)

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
	Consolidate Pending Coverages for EOI
*************************************************************************/
EXEC sp_br_Consolidate_Pending_And_PersonCoverage_Tables	@intEmployersID, @intJobsID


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

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS20InitialMailerESO', 'EE_Birth_Date',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS20InitialMailerESO', 'EE_Hire_Date', 101
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSOMS20InitialMailerESO', 'EE_Salary'


/*************************************************************************
		EE_Country
*************************************************************************/
UPDATE	DO
SET		[EE_Country] = 
			CASE
				WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [EE_State] = 'FC' THEN Upper([EE_Country])
				ELSE 'USA'
			END
FROM	DataOutSOMS20InitialMailerESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID

/*************************************************************************
		Create table to save age as of Plan Year Start Date
*************************************************************************/	

CREATE TABLE #Ages
(
	PersonsID int NOT NULL,
	Age		int NULL
)

INSERT INTO #Ages 
SELECT 	DO.[PersonsID], dbo.CalcAge(Cast(DO.[EE_Birth_Date] as datetime), @dtePlanStartDate)
FROM	DataOutSOMS20InitialMailerESO DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		Create table to hold Rates
*************************************************************************/

CREATE TABLE #Rates
(
	AgeMin		int NULL,
	AgeMax		int NULL,
	NonTobacco		float NULL,
	Tobacco		float NULL
	
)	

Insert into #Rates
SELECT 0,	24,		0.258,	0.462 	UNION ALL
SELECT 25,	29,		0.309,	0.526	UNION ALL
SELECT 30,	34,		0.411,	0.669 	UNION ALL
SELECT 35,	39,		0.466,	1.015 	UNION ALL
SELECT 40,	44,		0.618,	1.546 	UNION ALL
SELECT 45,	49,		0.905,	2.451 	UNION ALL
SELECT 50,	54,		1.643,	4.112 	UNION ALL
SELECT 55,	59,		3.369,	5.769 	UNION ALL
SELECT 60,	64,		5.308,	8.529 	UNION ALL
SELECT 65,	69,		9.462,	14.169 	UNION ALL
SELECT 70,	74,		17.229,	24.886 	UNION ALL
SELECT 75,	200,	35.225,	45.448


/*************************************************************************
		Update Rates in Misc Fields
*************************************************************************/

UPDATE	DO
SET		DO.[Misc1] = R.[Tobacco],
		DO.[Misc2] = R.[NonTobacco]
FROM	#Rates R, 
		DataOutSOMS20InitialMailerESO DO
			INNER JOIN	#Ages 	A 	
				ON 	A.[PersonsID] = DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		A.[Age] BETWEEN R.[AgeMin] AND R.[AgeMax]



DROP TABLE #Rates
DROP TABLE #Ages

/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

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
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/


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
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

