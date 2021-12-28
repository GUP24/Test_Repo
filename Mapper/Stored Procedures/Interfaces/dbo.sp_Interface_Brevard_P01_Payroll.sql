CREATE PROCEDURE stage.sp_Interface_Brevard_P01_Payroll
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the interface for CUTX P01 Payroll

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				10/14/2003

History:	Thuy Bui				10/14/2003	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 43
SET		@intJobsID 		= 417

exec 	dbo.sp_Interface_Brevard_P01_Payroll 	@intEmployersID, 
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

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 43
	SET 	@intJobsID 			= 417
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
Clean out unwanted records from each table
*************************************************************************/
DELETE
FROM	DataOutBrevardP01Payroll167
WHERE	[mapJobsID] = @intJobsID
AND		[ProductBAFFCode] NOT IN ('1', '2', '3')


DELETE
FROM	DataOutBrevardP01Payroll167
WHERE	[mapJobsID] = @intJobsID
AND		[ProductBAFFCode] IN ('2', '3')
AND		[OptionBAFFCode] = '99'


DELETE
FROM	DataOutBrevardP01Payroll168
WHERE	[mapJobsID] = @intJobsID
AND		[ProductBAFFCode] NOT IN ('14', '16', '18', '69')


DELETE
FROM	DataOutBrevardP01Payroll168
WHERE	[mapJobsID] = @intJobsID
AND		[OptionBAFFCode] = '99'


DELETE
FROM	DataOutBrevardP01Payroll170
WHERE	[mapJobsID] = @intJobsID
AND		[ProductBAFFCode] NOT IN ('19', '20')


DELETE
FROM	DataOutBrevardP01Payroll170
WHERE	[mapJobsID] = @intJobsID
AND		[OptionBAFFCode] = '99'


/*************************************************************************
Calculate Age for LTD/Sup Life Option
*************************************************************************/
UPDATE	DO
SET		[Age] = [dbo].[CalcAge](DO.[DateOfBirth], CAST('01/01/' + CAST(YEAR(GETDATE()) AS varchar) AS datetime))
FROM	DataOutBrevardP01Payroll168 AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


/*************************************************************************
LTD/Sup Life Option
*************************************************************************/
UPDATE	DO
SET		[LTDSupLifeOption] = 
			CASE
				WHEN [Age] BETWEEN 18 AND 29 THEN 'LT181'
				WHEN [Age] BETWEEN 30 AND 34 THEN 'LT182'
				WHEN [Age] BETWEEN 35 AND 39 THEN 'LT183'
				WHEN [Age] BETWEEN 40 AND 44 THEN 'LT184'
				WHEN [Age] BETWEEN 45 AND 49 THEN 'LT185'
				WHEN [Age] BETWEEN 50 AND 54 THEN 'LT186'
				WHEN [Age] BETWEEN 55 AND 59 THEN 'LT187'
				WHEN [Age] BETWEEN 60 AND 64 THEN 'LT188'
				WHEN [Age] > 65 THEN 'LT189'
				ELSE Null
			END
FROM	DataOutBrevardP01Payroll168 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductBAFFCode] = '69'				-- Voluntary LTD
AND		[OptionBAFFCode] = '2'					-- 180 Day Waiting Period


UPDATE	DO
SET		[LTDSupLifeOption] = 
			CASE
				WHEN [Age] BETWEEN 18 AND 29 THEN 'LT901'
				WHEN [Age] BETWEEN 30 AND 34 THEN 'LT902'
				WHEN [Age] BETWEEN 35 AND 39 THEN 'LT903'
				WHEN [Age] BETWEEN 40 AND 44 THEN 'LT904'
				WHEN [Age] BETWEEN 45 AND 49 THEN 'LT905'
				WHEN [Age] BETWEEN 50 AND 54 THEN 'LT906'
				WHEN [Age] BETWEEN 55 AND 59 THEN 'LT907'
				WHEN [Age] BETWEEN 60 AND 64 THEN 'LT908'
				WHEN [Age] > 65 THEN 'LT189'
				ELSE Null
			END
FROM	DataOutBrevardP01Payroll168 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductBAFFCode] = '69'				-- Voluntary LTD
AND		[OptionBAFFCode] = '1'					-- 90 Day Waiting Period


UPDATE	DO
SET		[LTDSupLifeOption] = 
			CASE
				WHEN [Age] BETWEEN  0 AND 24 THEN 'PE01'
				WHEN [Age] BETWEEN 25 AND 29 THEN 'PE02'
				WHEN [Age] BETWEEN 30 AND 34 THEN 'PE03'
				WHEN [Age] BETWEEN 35 AND 39 THEN 'PE04'
				WHEN [Age] BETWEEN 40 AND 44 THEN 'PE05'
				WHEN [Age] BETWEEN 45 AND 49 THEN 'PE06'
				WHEN [Age] BETWEEN 50 AND 54 THEN 'PE07'
				WHEN [Age] BETWEEN 55 AND 59 THEN 'PE08'
				WHEN [Age] BETWEEN 60 AND 64 THEN 'PE09'
				WHEN [Age] BETWEEN 65 AND 69 THEN 'PE10'
				WHEN [Age] > 70 THEN 'PE11'
				ELSE Null
			END
FROM	DataOutBrevardP01Payroll168 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductBAFFCode] = '14'				-- Supplemental Life for Employee
AND		[OptionBAFFCode] = '1'					-- Non Smoker


UPDATE	DO
SET		[LTDSupLifeOption] = 
			CASE
				WHEN [Age] BETWEEN  0 AND 24 THEN 'PE12'
				WHEN [Age] BETWEEN 25 AND 29 THEN 'PE13'
				WHEN [Age] BETWEEN 30 AND 34 THEN 'PE14'
				WHEN [Age] BETWEEN 35 AND 39 THEN 'PE15'
				WHEN [Age] BETWEEN 40 AND 44 THEN 'PE16'
				WHEN [Age] BETWEEN 45 AND 49 THEN 'PE17'
				WHEN [Age] BETWEEN 50 AND 54 THEN 'PE18'
				WHEN [Age] BETWEEN 55 AND 59 THEN 'PE19'
				WHEN [Age] BETWEEN 60 AND 64 THEN 'PE20'
				WHEN [Age] BETWEEN 65 AND 69 THEN 'PE21'
				WHEN [Age] > 70 THEN 'PE22'
				ELSE Null
			END
FROM	DataOutBrevardP01Payroll168 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductBAFFCode] = '14'				-- Supplemental Life for Employee
AND		[OptionBAFFCode] = '2'					-- Smoker


UPDATE	DO
SET		[LTDSupLifeOption] = 
			CASE
				WHEN [Age] BETWEEN  0 AND 24 THEN 'PS01'
				WHEN [Age] BETWEEN 25 AND 29 THEN 'PS02'
				WHEN [Age] BETWEEN 30 AND 34 THEN 'PS03'
				WHEN [Age] BETWEEN 35 AND 39 THEN 'PS04'
				WHEN [Age] BETWEEN 40 AND 44 THEN 'PS05'
				WHEN [Age] BETWEEN 45 AND 49 THEN 'PS06'
				WHEN [Age] BETWEEN 50 AND 54 THEN 'PS07'
				WHEN [Age] BETWEEN 55 AND 59 THEN 'PS08'
				WHEN [Age] BETWEEN 60 AND 64 THEN 'PS09'
				WHEN [Age] BETWEEN 65 AND 69 THEN 'PS10'
				WHEN [Age] > 70 THEN 'PS11'
				ELSE Null
			END
FROM	DataOutBrevardP01Payroll168 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductBAFFCode] = '16'				-- Supplemental Life for Spouse
AND		[OptionBAFFCode] = '1'					-- Non Smoker


UPDATE	DO
SET		[LTDSupLifeOption] = 
			CASE
				WHEN [Age] BETWEEN  0 AND 24 THEN 'PS12'
				WHEN [Age] BETWEEN 25 AND 29 THEN 'PS13'
				WHEN [Age] BETWEEN 30 AND 34 THEN 'PS14'
				WHEN [Age] BETWEEN 35 AND 39 THEN 'PS15'
				WHEN [Age] BETWEEN 40 AND 44 THEN 'PS16'
				WHEN [Age] BETWEEN 45 AND 49 THEN 'PS17'
				WHEN [Age] BETWEEN 50 AND 54 THEN 'PS18'
				WHEN [Age] BETWEEN 55 AND 59 THEN 'PS19'
				WHEN [Age] BETWEEN 60 AND 64 THEN 'PS20'
				WHEN [Age] BETWEEN 65 AND 69 THEN 'PS21'
				WHEN [Age] > 70 THEN 'PS22'
				ELSE Null
			END
FROM	DataOutBrevardP01Payroll168 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductBAFFCode] = '16'				-- Supplemental Life for Spouse
AND		[OptionBAFFCode] = '2'					-- Smoker


UPDATE	DO
SET		[LTDSupLifeOption] = 
			CASE
				WHEN PC.[Volume] = 1000 	THEN 'PC01'
				WHEN PC.[Volume] = 2000 	THEN 'PC02'
				WHEN PC.[Volume] = 3000 	THEN 'PC03'
				WHEN PC.[Volume] = 4000 	THEN 'PC04'
				WHEN PC.[Volume] = 5000 	THEN 'PC05'
				WHEN PC.[Volume] = 6000 	THEN 'PC06'
				WHEN PC.[Volume] = 7000 	THEN 'PC07'
				WHEN PC.[Volume] = 8000 	THEN 'PC08'
				WHEN PC.[Volume] = 9000 	THEN 'PC09'
				WHEN PC.[Volume] = 10000	THEN 'PC10'
				ELSE Null
			END
FROM	DataOutBrevardP01Payroll168 AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[ProductsID] = PC.[ProductsID]
			AND	PROD.[EmployerKey] = DO.[ProductBAFFCode]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '18'				-- Supplemental Life for Spouse


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET	@varTableName = 'DataOutBrevardP01Payroll167'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'HealthPlanStartDate', 	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'HealthPlanEndDate', 	101

SET	@varTableName = 'DataOutBrevardP01Payroll168'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'LTDSupLifeStartDate', 	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'LTDSupLifeEndDate', 	101

exec sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, @varTableName, 'LTDSupLifeCoverageAmount', 15, 0


SET	@varTableName = 'DataOutBrevardP01Payroll170'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'FSAStartDate', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'FSAEndDate', 			101

exec sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, @varTableName, 'FSAAmount', 				15, 0


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Brevard_P01_Payroll	@intEmployersID, 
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
