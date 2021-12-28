CREATE PROCEDURE stage.sp_Interface_Brevard_C04_Aflac_FSA
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the interface for Brevard_C04_Aflac_FSA

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				12/02/2003

History:	Thuy Bui				12/02/2003	Created

			Thuy Bui				01/16/2004	Modified
												Remove filename for mapFileCreator

			Thuy Bui				05/26/2004	Modified
												Calculate YearToDateAmountDeducted for terminated record

			Thuy Bui				06/09/2004	Modified
												There should only be one record for both FSA products

			Richard W Collins			08/04/2004	Modified	Added code to filter Products to 840,841 as well as 
												deleting the DataOutFSAActive Table for prior jobs.

			Richard W Collins / Thuy Bui		08/09/2004	Modified	Rearraged code to allow for adding back terms as the only
												data source for populating the DataOutFSATerm table.
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 43
SET		@intJobsID 		= 447

exec 	dbo.sp_Interface_Brevard_C04_Aflac_FSA 	@intEmployersID, 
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

DECLARE	@varTableName			varchar(100)
DECLARE	@varTableNameTerm		varchar(100)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 43
	SET 	@intJobsID 			= 447
*/

SET NOCOUNT ON

SET	@varTableName = 'DataOutBrevardC04AflacFSAActive'
SET	@varTableNameTerm = 'DataOutBrevardC04AflacFSATerminate'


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
exec sp_DATAOUT_Brevard_C04_Aflac_FSA	@intEmployersID, 
										@intJobsID,
										@intLogLoadID
*/

--Added by Richard W Collins on 8/4/2004
/*
DELETE
FROM	DataOutBrevardC04AflacFSAActive
WHERE	mapJobsID = @intJobsID
*/

--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END



/************************************************************
		TNB 20040526
		Calculate YearToDateAmountDeducted for terminated record
************************************************************/
UPDATE	DOA
SET		[AdditionalInformation] = 
			CASE
				WHEN DATEDIFF(mm, CAST(DOA.[EffectiveDate] AS datetime), CAST(DOA.[CoverageEndDate] AS datetime)) > 0 
					THEN CAST(PC.[MonthlyCostPre] * DATEDIFF(mm, CAST(DOA.[EffectiveDate] AS datetime), CAST(DOA.[CoverageEndDate] AS datetime)) AS varchar(20))
				ELSE NULL				
			END
FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
		INNER JOIN camProducts 		AS PROD ON	PROD.[EmployerKey] 	IN 	('19', '20')
											AND PROD.[EmployerKey] 	= 	DOA.[ProductBAFFCode]
		INNER JOIN camOptions 		AS OPT	ON	OPT.[ProductsID] 	= 	PROD.[ProductsID]
											AND OPT.[OptOutFlag]	=	0
		INNER JOIN PersonCoverage50 AS PC	ON 	PC.[mapJobsID] 		=	DOA.[mapJobsID]
											AND	PC.[ProductsID]		=	PROD.[ProductsID]
WHERE	DOA.[mapJobsID] = @intJobsID
AND		DOA.[CoverageEndDate] IS NOT NULL


--Purge the data for the load
DELETE
FROM	DataOutBrevardC04AflacFSATerminate
WHERE	mapJobsID = @intJobsID


/*************************************************************************
		URM Election Amt (Per Paycheck and Annual)
*************************************************************************/
UPDATE	DOA
SET		[URMElectionAmtPerPaycheck] = 	PC.[PayPeriodCostPre],
		[URMElectionAmtAnnual] 		= 	PC.[GoalAmount],
		[NumberOfDeductions]		= 	CAST((PC.[GoalAmount] / [PayPeriodCostPre]) AS int)
FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[mapJobsID]		=	DOA.[mapJobsID]
			AND	PC.[PersonsID] 		= 	DOA.[PersonsID]
			AND	PC.[ProductsID] 	= 	DOA.[CampusProductsID]
		INNER JOIN camProducts AS PROD
			ON	PROD.[EmployerKey] 	= 	'19'
			AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey] 	=	DOA.[ProductBAFFCode]
WHERE	DOA.[mapJobsID] = @intJobsID


/*************************************************************************
		URM Election Amt (Per Paycheck and Annual)
*************************************************************************/
UPDATE	DOA
SET		[DDCElectionAmtPerPaycheck] = 	PC.[PayPeriodCostPre],
		[DDCElectionAmtAnnual] 		= 	PC.[GoalAmount],
		[NumberOfDeductions]		= 	
			CASE
				WHEN [NumberOfDeductions] IS NULL THEN CAST((PC.[GoalAmount] / [PayPeriodCostPre]) AS int)
				ELSE [NumberOfDeductions]
			END
FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[mapJobsID]		=	DOA.[mapJobsID]
			AND	PC.[PersonsID] 		= 	DOA.[PersonsID]
			AND	PC.[ProductsID] 	= 	DOA.[CampusProductsID]
		INNER JOIN camProducts AS PROD
			ON	PROD.[EmployerKey] 	= 	'20'
			AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey] 	=	DOA.[ProductBAFFCode]
WHERE	DOA.[mapJobsID] = @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 	'EffectiveDate', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableNameTerm, 'TermDate', 		101


-- EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderDOB', 			'/', ''


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Brevard_C04_Aflac_FSA	@intEmployersID, 
												@intJobsID, 
												@intTestMode, 
												@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Err records in DataOutBrevardC04AflacFSAActive with CoverageEndDate
*************************************************************************/
UPDATE	DOA
SET	[ErrorFlag] = 1
FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
WHERE	DOA.[mapJobsID] = @intJobsID
AND	DOA.[CoverageEndDate] IS NOT NULL


/************************************************************
		TNB 20040609
		Putting Product 20 information in Product 19 record
************************************************************/
UPDATE	DO19
SET	[DDCElectionAmtPerPaycheck]	= 	DO20.[DDCElectionAmtPerPaycheck],
	[DDCElectionAmtAnnual] 		= 	DO20.[DDCElectionAmtAnnual]
FROM 	DataOutBrevardC04AflacFSAActive	AS DO19
	INNER JOIN DataOutBrevardC04AflacFSAActive	AS DO20
		ON	DO20.[mapJobsID]		=	DO19.[mapJobsID]
		AND	DO20.[MapperID]			=	DO19.[MapperID]
		AND	DO20.[ProductBAFFCode]	=	'20'
WHERE	DO19.[mapJobsID] = @intJobsID
AND	DO19.[ProductBAFFCode] = '19'


/************************************************************
		TNB 20040609
		Do not send Product 20 record
************************************************************/
UPDATE	DO20
SET	[ErrorFlag]	= 2
FROM 	DataOutBrevardC04AflacFSAActive	AS DO19
	INNER JOIN DataOutBrevardC04AflacFSAActive	AS DO20
		ON	DO20.[mapJobsID]		=	DO19.[mapJobsID]
		AND	DO20.[MapperID]			=	DO19.[MapperID]
		AND	DO20.[ProductBAFFCode]	=	'20'
WHERE	DO19.[mapJobsID] = @intJobsID
AND	DO19.[ProductBAFFCode] = '19'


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
/*
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/


/* Convert TypeOfAcount from 19,20 to URM,DCC respectively */

UPDATE	DataOutBrevardC04AflacFSATerminate
SET	TypeOfAccount = 'URM'
Where	TypeOfAccount = '19'


UPDATE	DataOutBrevardC04AflacFSATerminate
SET	TypeOfAccount = 'DDC'
Where	TypeOfAccount = '20'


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
