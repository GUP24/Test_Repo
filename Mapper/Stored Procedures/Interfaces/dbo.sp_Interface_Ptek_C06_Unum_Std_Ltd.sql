CREATE PROCEDURE stage.sp_Interface_Ptek_C06_Unum_Std_Ltd
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Belcan C05 Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	11/20/2002

History:	Christopher Richards 	11/20/2002	Created
			Thuy Bui				08/11/2003	Modified
												Don't send terms after 3 mos.

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 1
SET	@intJobsID 			= 146

exec 	sp_Interface_Ptek_C06_Unum_Std_Ltd @intEmployersID, @intJobsID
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
DECLARE	@varFirstFeed			varchar(255)
DECLARE	@varSecondFeed			varchar(255)
DECLARE	@intFirstFeed			int
DECLARE	@intSecondFeed			int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 1
	SET 	@intJobsID 			= 146
*/

SET NOCOUNT ON

--SET	@varTableName = 'DataOutNorthsideP01P02MedicalPayroll'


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
exec sp_DATAOUT_Ptek_C06_Unum_Std_Ltd	@intEmployersID, 
										@intJobsID
												
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutPtekC06UnumCoverage'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/***********************************************************
Business Rules
***********************************************************/
EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutPtekC06UnumHeader', 'ProcessDateTime', ' ','-'
EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutPtekC06UnumHeader', 'ProcessDateTime', ':','.'

EXEC sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID, 'UPPER'

EXEC sp_br_SSN_To_AllNumeric		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData', 'TaxPayerID'
EXEC sp_br_SSN_To_AllNumeric		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData', 'EmployeeID'
EXEC sp_br_SSN_To_AllNumeric		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumCoverage', 'EmployeeID'

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData','DateOfBirth',101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData','HireDate',101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData','EmploymentTerminationDate',101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData','DateOfLastSalaryChange',101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumEmployeeData','OriginalHireDate',101

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumCoverage','EffectiveDate',101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPtekC06UnumCoverage','CoverageTerminationDate',101

EXEC sp_br_Roundto2ImpliedDecimal 	@intEmployersID, @intJobsID, 'DataOutPtekC06UnumCoverage', 'Earnings'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
Detect the Changes
*************************************************************************/
IF @intTrackChanges = 1
	BEGIN
		exec sp_TrackChanges_Ptek_C06_Unum		@intEmployersID, 
												@intJobsID, 
												@intTestMode, 
												@intLogLoadID
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
INSERT	INTO DataOutPtekC06UnumHeader(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[ProcessDateTime],
		[CustomerNumber],
		[CustomerName],
		[EnrollmentType],
		[Filler6],
		[ErrorFlag],
		[ActionFlag]
	)
	(SELECT
			@intEmployersID,                             -- [mapEmployersID]
			@intJobsID,                                  -- [mapJobsID]
			-1,                                     -- [mapFileLoadLogID]
			--[RecordID],                                -- [RecordID]
			NULL,                                        -- [PersonsID]
			NULL,                                        -- [PersonsMapperID]
			NULL,                                        -- [DependentsMapperID]
			NULL,                                        -- [MapperID]
			'01',                                        -- [RecordType]
			CONVERT(varchar, GetDate(),121) + '000',             -- [ProcessDateTime]
			'330948957',                                 -- [CustomerNumber]
			'PTEK Holdings, Inc.',                       -- [CustomerName]
			'1',                                         -- [EnrollmentType]
			NULL,                                        -- [Filler6]
			NULL,                                        -- [ErrorFlag]
			NULL                                         -- [ActionFlag]
	)


INSERT	INTO DataOutPtekC06UnumTrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[CustomerNumber],
		[TotalIndividualBasicDataRecords],
		[TotalCoverageRecords],
		[TotalPaymentDeductionRecords],
		[TotalFMLA1DataRecords],
		[TotalFMLA2DataRecords],
		[Filler8],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT
			@intEmployersID,                     		-- [mapEmployersID]
			@intJobsID,                          		-- [mapJobsID]
			-1,                                  		-- [mapFileLoadLogID]
			--[RecordID],                        		-- [RecordID]
			NULL,                                		-- [PersonsID]
			NULL,                                		-- [PersonsMapperID]
			NULL,                                		-- [DependentsMapperID]
			NULL,                                		-- [MapperID]
			'99',                                		-- [RecordType]
			'330948957',                         		-- [CustomerNumber]
			(
				SELECT 	Count(*) 
				FROM 	DataOutPtekC06UnumEmployeeData 
				WHERE 	mapJobsID = @intJobsID
				AND		ErrorFlag IS NULL
			),											-- [TotalIndividualBasicDataRecords]
			(
				SELECT 	Count(*) 
				FROM 	DataOutPtekC06UnumCoverage 
				WHERE 	mapJobsID = @intJobsID
				AND		ErrorFlag IS NULL
			),     										-- [TotalCoverageRecords]
			'0',                                 		-- [TotalPaymentDeductionRecords]
			'0',                                 		-- [TotalFMLA1DataRecords]
			'0',                                 		-- [TotalFMLA2DataRecords]
			NULL,                                		-- [Filler8]
			NULL,		                         		-- [ErrorFlag]
			NULL		                         		-- [ActionFlag]
	)


/*************************************************************************
BUSINESS RULES
*************************************************************************/


--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
/*
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/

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
