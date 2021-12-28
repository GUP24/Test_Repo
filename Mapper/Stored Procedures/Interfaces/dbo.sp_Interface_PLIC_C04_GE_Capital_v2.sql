CREATE PROCEDURE stage.sp_Interface_PLIC_C04_GE_Capital_v2
										(
										@intEmployersID as int,
										@intJobsID as int
										)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for PLIC C04 GE Capital Interface

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui	11/05/2001

History:	Hung Bui	11/14/2001	Added code to remove COBRA employees (Account = '7')
			Hung Bui	11/19/2001	Added code to put '   ' in DNOC
			Hung Bui	12/12/2001	Removed code that set DNClass = 'P' according to spec doc version 1.7
			Hung Bui	01/14/2002	Added logic for 5.3.1, 5.3.2, and 5.3.3.
			Hung Bui	04/12/2002	Added logic for version 1.13.
									If the employee is deceased and the BAFF Dental Coverage Level code is 6, 7, or 8 then
									the demographic data on the record s/b sent from the surviving spouse record.
									A termination record needs to be sent for employee information.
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
	DECLARE @intJobsID		int
	SET @intEmployersID = 49
	SET @intJobsID = 200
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
exec sp_get_Mapper40_Tables			@intEmployersID,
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
exec sp_DATAOUT_PLIC_C04_GECapital_v2	@intEmployersID, 
										@intJobsID,
										@intNextYearMode


/*************************************************************************
CONVERSIONS
*************************************************************************/
exec sp_Conversion	@intEmployersID, 
					@intJobsID, 
					'DataOutPLICC04GECapital'


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Update Dates to the Correct format
/*
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DOB', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'EffectiveDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'RehireDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'LBChangeDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DNChangeDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'WIChangeDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DPChangeDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'ArrearsDate', 112
*/

/*************************************************************************
EDIT CHECKS
*************************************************************************/

/*************************************************************************
ARCHIVE TABLE
*************************************************************************/
exec sp_TrackChanges_PLIC_C04	@intEmployersID,
								@intJobsID,
								@intTestMode,
								@intLogLoadID

--Delete the Cobra People that got added back
DELETE	DO
FROM	DataOutPLICC04GECapital DO
		INNER JOIN camClasses C ON DO.eeClassID = C.eeClassID
WHERE	(
			CAST(Account AS int) = 7	-- This is COBRA employee
		OR	C.EmployerKey = '7') 		-- CCR - Eliminate Class 7 (COBRA)
AND		DO.mapJobsID = @intJobsID

/*****************************
Update the ChangeDates
*****************************/
UPDATE	DataOutPLICC04GECapital
SET		LBChangeDate = EffectiveDate
WHERE	mapJobsID = @intJobsID
AND		CAST(LBChangeDate as datetime) < CAST(EffectiveDate as datetime)
AND		LBChangeDate IS NOT NULL

UPDATE	DataOutPLICC04GECapital
SET		DNChangeDate = EffectiveDate
WHERE	mapJobsID = @intJobsID
AND		CAST(DNChangeDate as datetime) < CAST(EffectiveDate as datetime)
AND		DNChangeDate IS NOT NULL

UPDATE	DataOutPLICC04GECapital
SET		WIChangeDate = EffectiveDate
WHERE	mapJobsID = @intJobsID
AND		CAST(WIChangeDate as datetime) < CAST(EffectiveDate as datetime)
AND		WIChangeDate IS NOT NULL

UPDATE	DataOutPLICC04GECapital
SET		DPChangeDate = EffectiveDate
WHERE	mapJobsID = @intJobsID
AND		CAST(DPChangeDate as datetime) < CAST(EffectiveDate as datetime)
AND		DPChangeDate IS NOT NULL


/*****************************************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Effective Date
*****************************************************************************************/


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DOB', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'EffectiveDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'RehireDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'LBChangeDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DNChangeDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'WIChangeDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'DPChangeDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'ArrearsDate', 112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'TermDate', 112

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'TermDate', 112
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutPLICC04GECapital', 'SSN', '-', NULL

exec sp_br_ZeroPad				@intEmployersID, @intJobsID

--Make sure that all the fields are Upper Case
exec sp_br_JobApplyFunctionToFields @intEmployersID, @intJobsID, 'UPPER'


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


/*************************************************************************
UPDATE OUTPUT FILE NAME
*************************************************************************/
-- Get current file name
/*
UPDATE	mapFileCreator
SET		FileName = 'PHNXELIG.TXT'
FROM	mapFileCreator
WHERE	mapJobsID = @intJobsID
*/

--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
