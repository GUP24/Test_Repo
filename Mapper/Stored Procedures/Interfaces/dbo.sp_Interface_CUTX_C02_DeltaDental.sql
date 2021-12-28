CREATE PROCEDURE stage.sp_Interface_CUTX_C02_DeltaDental
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the CuTx Delta Dental

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		8/15/2002

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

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
DECLARE	@intCountRecords		int
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 17
	SET 	@intJobsID 			= 131
*/

SET NOCOUNT ON

SET	@varTableName = 'DataOutCuTxC02DeltaDental'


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
exec sp_DATAOUT_CUTX_C02_DeltaDental		@intEmployersID, 
											@intJobsID
IF @@ERROR != 0 
	BEGIN
	SET		@intError = 8
	GOTO 	ERRORHANDLER
	END

/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, @varTableName

IF @@ERROR != 0 
	BEGIN
	SET		@intError = 9
	GOTO 	ERRORHANDLER
	END

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
UPDATE	DataOutCuTxC02DeltaDental
SET		ErrorFlag = 1
WHERE	mapJobsID = @intJobsID
AND		GroupNumber = '99'


IF @intTrackChanges = 1 
	exec sp_TrackChanges_Cutx_C02_DeltaDental		@intEmployersID, 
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
/*
exec sp_BAFF_Update_Trailer_40	@intEmployersID, 
								@intJobsID, 
								@intLogLoadID
*/
IF @@ERROR != 0 
	BEGIN
	SET		@intError = 11
	GOTO 	ERRORHANDLER
	END



/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'EmployeeSocialSecurityNumber'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'DependentSocialSecurity'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'BirthDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EffectiveDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDate',	112

exec sp_br_JobReplaceField		@intEmployersID, @intJobsID,',',' '

exec [dbo].[sp_br_ReplaceField]	@intEmployersId 	= 	@intEmployersID,
								@intJobsId 			=	@intJobsID,
								@varTableName 		=	@varTableName,
								@varFieldName 		= 	'PhoneNumber',
								@varFindStr 		=	'-',
								@varReplaceStr 		=	''
								
UPDATE	DO
SET		[PhoneNumber] =
			CASE
				WHEN LEN(LTRIM(RTRIM([PhoneNumber]))) >= 10 THEN 
					RIGHT(LTRIM(RTRIM([PhoneNumber])), LEN(LTRIM(RTRIM([PhoneNumber]))) - 3)
				ELSE [PhoneNumber]
			END
FROM	DataOutCuTxC02DeltaDental AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[PhoneNumber] IS NOT NULL

exec sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID, 'UPPER'

--Update the SortFlag
UPDATE	DataOutCuTxC02DeltaDental
SET		SortFlag = CASE RelationshipCode
						WHEN 'SU' 	THEN 1
						WHEN 'H'	THEN 2
						WHEN 'W'	THEN 3
						WHEN 'DP'	THEN 4
						WHEN 'S'	THEN 5
						WHEN 'D'	THEN 6
						ELSE NULL
						END
WHERE	mapJobsID = @intJobsID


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
UPDATE mapFileCreator
SET FileName = 'H01_' + CONVERT(varchar,GetDate(),112) + '.txt'
WHERE mapJobsID = @intJobsID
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
