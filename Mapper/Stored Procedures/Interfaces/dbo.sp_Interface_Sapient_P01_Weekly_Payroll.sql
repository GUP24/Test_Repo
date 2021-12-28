CREATE PROCEDURE stage.sp_Interface_Sapient_P01_Weekly_Payroll
								(
									@intEmployersID as int, 
									@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Sapient C01 Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			08/20/2002

History:	Hung Bui			08/20/2002	Created

Notes:		Thuy Bui			01/07/2005	Per Regina & ISD, do not send Opt out for product 21 & 22

			Richard Collins		07/22/2005	Seperated Out the Archive from the Track Changes section.
			
			Richard Collins		07/27/2005	Removed the following logic per TD #4378:
											* Error out Employee records without EmployeeClockNum
											* Error out Opt-Out records for Products 21,22
			

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 18
SET		@intJobsID 		= 230

exec 	sp_Interface_Sapient_P01_Weekly_Payroll @intEmployersID, @intJobsID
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
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 18
	SET 	@intJobsID 			= 230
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
exec sp_DATAOUT_Sapient_P01_Weekly_Payroll	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutSapientP01WeeklyPayroll'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
BUSINESS RULE
*************************************************************************/
-- BAFF products 14 and 16 deduction amounts need to be added together
create table #TempDeductionAmount
      (
      PersonsMapperID	uniqueidentifier,
      DeductionAmount	float
      )

INSERT	INTO #TempDeductionAmount

SELECT	PersonsMapperID, SUM(CONVERT(float, DeductionAmount))
FROM	DataOutSapientP02SemiMonthlyPayroll AS DO
WHERE	DeductionCode = 'SLIFE'
GROUP BY
		PersonsMapperID

UPDATE	DO
SET		DeductionAmount = CONVERT(varchar, TDA.DeductionAmount)
FROM	DataOutSapientP01WeeklyPayroll AS DO
		INNER JOIN #TempDeductionAmount AS TDA
			ON TDA.PersonsMapperID = DO.PersonsMapperID
WHERE	CAST(DO.ProductsID AS int) = 14

-- Don't send ProductsID 16
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutSapientP01WeeklyPayroll AS DO
WHERE	CAST(DO.ProductsID AS int) = 16

drop table #TempDeductionAmount

/*
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutSapientP01WeeklyPayroll AS DO
		INNER JOIN ArchiveDataOutSapientP01WeeklyPayroll AS ADO
			ON ADO.PersonsMapperID = DO.PersonsMapperID
WHERE	(
		(CAST(ADO.eePersonStatusID AS int) = 14) AND				-- Active
		(CAST(DO.eePersonStatusID AS int) IN (4, 10, 18)) AND 		-- LOA, LOA with Pay, FMLA
		(CONVERT(money, ADO.DeductionAmount) != CONVERT(money, DO.DeductionAmount))
		)
OR
		(
		(CAST(ADO.eePersonStatusID AS int) != 14) AND				-- Not Active
		(CAST(ADO.eePersonStatusID AS int) != CAST(DO.eePersonStatusID AS int)) AND
		(CONVERT(money, ADO.DeductionAmount) != CONVERT(money, DO.DeductionAmount))
		)		
*/

-- Err out records with null EmployeeClockNumber
-- REMOVED per TD #4378
/*
UPDATE	DO
SET		[ErrorFlag] = 10
FROM	DataOutSapientP01WeeklyPayroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[EmployeeClockNumber] IS NULL 
OR 		LEN([EmployeeClockNumber]) = 0
*/

-- Round DeductionAmount column to 2 decimals
EXEC sp_br_Roundto2Decimal @intEmployersID, @intJobsID, 'DataOutSapientP01WeeklyPayroll', 'DeductionAmount', 10

UPDATE	DataOutSapientP01WeeklyPayroll
SET		DeductionAmount = '-' + DeductionAmount
WHERE	mapJobsID = @intJobsID
AND		ProductsID = '1'
AND		OptionsID = '99'



/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Sapient_P01_Weekly_Payroll		@intEmployersID, 
														@intJobsID, 
														@intTestMode, 
														@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/***********************************************************
Notes:		Thuy Bui		01/07/2005	Per Regina & ISD, do not send Opt out for product 21 & 22
REMOVED Per TD #4378
***********************************************************/
/*
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutSapientP01WeeklyPayroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ProductsID] IN ('21', '22')
AND		[OptionsID] = '99'
*/

/*************************************************************************
		CONVERSION
		Runninng conversion again for the term record
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutSapientP01WeeklyPayroll'


-- Remove dashes from EmployeeClockNumber
EXEC sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutSapientP01WeeklyPayroll', 'EmployeeClockNumber', '-', ''
/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--		Log the Changes if we are not running in Test Mode
		Moved from Track Changes Stored Procedure on 7/22/2005
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/

EXEC [dbo].[sp_br_ArchiveDataOut]	@intEmployersID, 
									@intJobsID,
									@intTestMode,
									1,
									1
									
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
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID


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
